#!/bin/bash
set -uo pipefail
PANEL="${PANEL_DIR:-/var/www/pterodactyl}"
[ -f "$PANEL/artisan" ] && [ -f "$PANEL/.env" ] || { echo "PANEL_TIDAK_KETEMU: $PANEL"; exit 1; }
[ "$(id -u)" = "0" ] || { echo "Jalankan sebagai root"; exit 1; }
cd "$PANEL" || exit 1
TS=$(date +%Y%m%d-%H%M%S)
BACKUP="/root/jhonaley-protect-uninstall-backup-$TS.tar.gz"
TMPD=$(mktemp -d /tmp/jhonaley-unprotect.XXXXXX) || exit 1
trap 'rm -rf "$TMPD"' EXIT
VERSION=$(grep -oE "'version'[^,]*" config/app.php 2>/dev/null | grep -oE "[0-9]+\.[0-9]+\.[0-9]+" | head -1)
if [ -n "$VERSION" ]; then
  URL="https://github.com/pterodactyl/panel/releases/download/v$VERSION/panel.tar.gz"
else
  URL="https://github.com/pterodactyl/panel/releases/latest/download/panel.tar.gz"
fi
echo "Download panel resmi: $URL"
curl -fsSL --retry 2 -o "$TMPD/panel.tar.gz" "$URL" || { echo "DOWNLOAD_PANEL_GAGAL"; exit 2; }
tar -tzf "$TMPD/panel.tar.gz" > "$TMPD/list.txt" || { echo "ARSIP_PANEL_RUSAK"; exit 3; }
grep -qx "artisan" "$TMPD/list.txt" || grep -qx "./artisan" "$TMPD/list.txt" || { echo "ARSIP_PANEL_TIDAK_VALID"; exit 3; }
mkdir -p "$TMPD/stock" && tar -xzf "$TMPD/panel.tar.gz" -C "$TMPD/stock" || { echo "EKSTRAK_PANEL_GAGAL"; exit 3; }
[ -f "$TMPD/stock/artisan" ] || { echo "ARSIP_PANEL_TIDAK_VALID"; exit 3; }
tar -czf "$BACKUP" --ignore-failed-read app resources routes config storage/app/protect-config.json storage/app/protect-scripts storage/protect-installed 2>/dev/null
[ -s "$BACKUP" ] || { echo "BACKUP_GAGAL"; exit 4; }
echo "Backup: $BACKUP"
rollback() {
  echo "ROLLBACK dari $BACKUP"
  tar -xzf "$BACKUP" -C "$PANEL" 2>/dev/null
  chown -R www-data:www-data "$PANEL/app" "$PANEL/resources" "$PANEL/routes" 2>/dev/null
  php artisan up >/dev/null 2>&1 || true
}
FILES="app/Services/Servers/ServerDeletionService.php app/Models/Server.php app/Http/Controllers/Api/Application/Servers/ServerController.php app/Http/Controllers/Admin/UserController.php resources/views/admin/users/index.blade.php app/Http/Controllers/Admin/LocationController.php app/Http/Controllers/Admin/Nodes/NodeController.php app/Http/Controllers/Admin/Nodes/NodeViewController.php app/Http/Controllers/Admin/Nests/NestController.php app/Http/Controllers/Admin/Nests/EggController.php resources/views/partials/admin/sidebar.blade.php resources/views/layouts/admin.blade.php resources/views/layouts/app.blade.php resources/views/templates/wrapper.blade.php resources/views/layouts/master.blade.php app/Http/Controllers/Admin/Settings/IndexController.php app/Http/Controllers/Api/Client/Servers/FileController.php app/Http/Controllers/Api/Client/Servers/ServerController.php app/Services/Servers/DetailsModificationService.php resources/views/admin/servers/index.blade.php app/Http/Controllers/Api/Client/AccountController.php app/Http/Controllers/Api/Application/Users/UserController.php app/Http/Kernel.php app/Http/Controllers/Admin/ApiController.php resources/views/admin/api/index.blade.php app/Http/Controllers/Api/Client/Users/UserController.php app/Services/Users/UserCreationService.php app/Services/Users/UserUpdateService.php app/Services/Users/UserDeletionService.php app/Models/User.php routes/admin.php"
php artisan down >/dev/null 2>&1 || true
for f in $FILES; do
  if [ -f "$TMPD/stock/$f" ]; then
    mkdir -p "$PANEL/$(dirname "$f")"
    cp -f "$TMPD/stock/$f" "$PANEL/$f" || { rollback; echo "RESTORE_GAGAL $f"; exit 5; }
  fi
done
for f in app/Http/Requests/Api/Application/Users/*.php; do
  [ -f "$f" ] || continue
  if [ -f "$TMPD/stock/$f" ]; then cp -f "$TMPD/stock/$f" "$PANEL/$f" || { rollback; echo "RESTORE_GAGAL $f"; exit 5; }; fi
done
rm -f app/Http/Controllers/Admin/ProtectManagerController.php resources/views/admin/protect-manager.blade.php app/Http/Middleware/ProtectAdminUser.php app/Http/Middleware/ProtectAdminOneApi.php
rm -rf storage/app/protect-scripts storage/protect-installed storage/app/protect-config.json
rm -f /etc/sudoers.d/pterodactyl-protect /usr/local/sbin/pterodactyl-protect-runner
for f in $FILES; do
  case "$f" in
    *.php) [ -f "$f" ] && php -l "$f" >/dev/null || { rollback; echo "PHP_SYNTAX_GAGAL $f"; exit 6; } ;;
  esac
done
chown -R www-data:www-data app resources routes storage bootstrap/cache 2>/dev/null || true
chmod -R 775 storage bootstrap/cache 2>/dev/null || true
php artisan view:clear >/dev/null 2>&1
php artisan config:clear >/dev/null 2>&1
php artisan route:clear >/dev/null 2>&1
php artisan about >/dev/null 2>&1 || { rollback; echo "PANEL_TIDAK_BOOT"; exit 7; }
if grep -rq "ProtectManagerController\|admin.protect-manager" routes app/Http/Controllers/Admin 2>/dev/null; then
  rollback; echo "SISA_PROTECT_ROUTE_CONTROLLER"; exit 8
fi
if [ -e storage/app/protect-scripts ] || [ -e /etc/sudoers.d/pterodactyl-protect ] || [ -e /usr/local/sbin/pterodactyl-protect-runner ]; then
  rollback; echo "SISA_PROTECT_FILE"; exit 8
fi
php artisan queue:restart >/dev/null 2>&1 || true
php artisan up >/dev/null 2>&1 || { rollback; echo "PANEL_UP_GAGAL"; exit 9; }
echo "PROTECT_UNINSTALL_OK"
echo "Backup tersimpan: $BACKUP"
