#!/bin/bash
set -uo pipefail
PANEL="${PANEL_DIR:-/var/www/pterodactyl}"
BACKUP_DIR="${BACKUP_DIR:-/root}"
RUNNER="${PROTECT_RUNNER:-/usr/local/sbin/pterodactyl-protect-runner}"
SUDOERS="${PROTECT_SUDOERS:-/etc/sudoers.d/pterodactyl-protect}"
PHP_BIN="${PHP_BIN:-php}"
PYTHON_BIN="${PYTHON_BIN:-python3}"
[ -f "$PANEL/artisan" ] && [ -f "$PANEL/.env" ] || { echo "PANEL_TIDAK_KETEMU: $PANEL"; exit 1; }
if [ "${UNINSTALLPROTECT_TEST:-}" != "1" ] && [ "$(id -u)" != "0" ]; then echo "Jalankan sebagai root"; exit 1; fi
command -v "$PYTHON_BIN" >/dev/null 2>&1 || { echo "PYTHON3_TIDAK_ADA: uninstall dibatalkan agar tema tidak rusak"; exit 1; }
command -v "$PHP_BIN" >/dev/null 2>&1 || { echo "PHP_TIDAK_ADA"; exit 1; }
cd "$PANEL" || exit 1
TS=$(date +%Y%m%d-%H%M%S)
mkdir -p "$BACKUP_DIR" || { echo "BACKUP_DIR_GAGAL: $BACKUP_DIR"; exit 4; }
BACKUP="$BACKUP_DIR/jhonaley-protect-uninstall-backup-$TS.tar.gz"
SYSBACKUP="$BACKUP_DIR/jhonaley-protect-uninstall-system-$TS"
TMPD=$(mktemp -d /tmp/jhonaley-unprotect.XXXXXX) || exit 1
trap 'rm -rf "$TMPD"' EXIT
FILES="app/Services/Servers/ServerDeletionService.php app/Models/Server.php app/Http/Controllers/Api/Application/Servers/ServerController.php app/Http/Controllers/Admin/UserController.php resources/views/admin/users/index.blade.php app/Http/Controllers/Admin/LocationController.php app/Http/Controllers/Api/Application/Locations/LocationController.php app/Http/Controllers/Admin/Nodes/NodeController.php app/Http/Controllers/Admin/Nodes/NodeViewController.php app/Http/Controllers/Admin/Nodes/NodeSettingsController.php app/Http/Controllers/Admin/Nodes/NodeConfigurationController.php app/Http/Controllers/Admin/Nodes/NodeAutoDeployController.php app/Http/Controllers/Admin/Nodes/AllocationsController.php app/Http/Controllers/Admin/Nests/NestController.php app/Http/Controllers/Admin/Nests/EggController.php resources/views/partials/admin/sidebar.blade.php resources/views/layouts/admin.blade.php resources/views/layouts/app.blade.php resources/views/layouts/master.blade.php resources/views/templates/wrapper.blade.php app/Http/Controllers/Admin/Settings/IndexController.php app/Http/Controllers/Admin/Settings/MailController.php app/Http/Controllers/Admin/Settings/AdvancedController.php app/Http/Controllers/Api/Client/Servers/FileController.php app/Http/Controllers/Api/Client/Servers/FileUploadController.php app/Http/Controllers/Api/Client/Servers/ServerController.php app/Services/Servers/DetailsModificationService.php resources/views/admin/servers/index.blade.php resources/views/admin/servers/view/index.blade.php app/Http/Controllers/Admin/Servers/ServerController.php app/Http/Controllers/Api/Client/AccountController.php app/Http/Controllers/Api/Application/Users/UserController.php app/Http/Kernel.php app/Http/Controllers/Admin/ApiController.php resources/views/admin/api/index.blade.php app/Http/Controllers/Api/Client/Users/UserController.php app/Services/Users/UserCreationService.php app/Services/Users/UserUpdateService.php app/Services/Users/UserDeletionService.php app/Models/User.php routes/admin.php"
MARKER_RE='PROTEKSI_JHONALEY|PROTEKSI_NESTS_SIDEBAR|PROTEKSI_NODES_SIDEBAR|BRANDING_JHONALEY|WELCOME_JHONALEY|ProtectManagerController|admin\.protect-manager|ProtectAdminUser|ProtectAdminOneApi'
VERSION=$(grep -oE "'version'[^,]*" config/app.php 2>/dev/null | grep -oE "[0-9]+\.[0-9]+\.[0-9]+" | head -1)
if [ -n "${STOCK_TARBALL:-}" ]; then
  [ -f "$STOCK_TARBALL" ] || { echo "STOCK_TARBALL_TIDAK_KETEMU: $STOCK_TARBALL"; exit 2; }
  cp -f "$STOCK_TARBALL" "$TMPD/panel.tar.gz" || { echo "STOCK_TARBALL_GAGAL_DIBACA"; exit 2; }
  echo "Panel resmi bersih dari file lokal: $STOCK_TARBALL"
else
  [ -n "$VERSION" ] || { echo "VERSI_PANEL_TIDAK_KETEMU: uninstall dibatalkan, tidak memakai panel latest"; exit 2; }
  URL="https://github.com/pterodactyl/panel/releases/download/v$VERSION/panel.tar.gz"
  echo "Download panel resmi versi sama: $URL"
  curl -fsSL --compressed --retry 2 -o "$TMPD/panel.tar.gz" "$URL" || { echo "DOWNLOAD_PANEL_GAGAL"; exit 2; }
fi
tar -tzf "$TMPD/panel.tar.gz" > "$TMPD/list.txt" || { echo "ARSIP_PANEL_RUSAK"; exit 3; }
grep -qx "artisan" "$TMPD/list.txt" || grep -qx "./artisan" "$TMPD/list.txt" || { echo "ARSIP_PANEL_TIDAK_VALID"; exit 3; }
mkdir -p "$TMPD/stock"
PREFIX=""
grep -qx "./artisan" "$TMPD/list.txt" && PREFIX="./"
MEMBERS="${PREFIX}artisan"
for f in $FILES; do
  grep -qx "${PREFIX}$f" "$TMPD/list.txt" && MEMBERS="$MEMBERS ${PREFIX}$f"
done
for f in $(grep -E "^${PREFIX}app/Http/Requests/Api/Application/Users/[^/]+\.php$" "$TMPD/list.txt" || true); do
  MEMBERS="$MEMBERS $f"
done
tar -xzf "$TMPD/panel.tar.gz" -C "$TMPD/stock" $MEMBERS || { echo "EKSTRAK_PANEL_GAGAL"; exit 3; }
[ -f "$TMPD/stock/artisan" ] || { echo "ARSIP_PANEL_TIDAK_VALID"; exit 3; }
for f in $FILES; do
  if [ -f "$TMPD/stock/$f" ] && grep -qE "$MARKER_RE" "$TMPD/stock/$f"; then
    echo "PANEL_BERSIH_MENGANDUNG_PROTECT: $f"
    exit 3
  fi
done
echo "Panel bersih terverifikasi: tidak ada marker Protect di file resmi."
theme_manifest() {
  local out="$1"
  : > "$out"
  for d in .blueprint/extensions public/assets/extensions; do
    if [ -d "$PANEL/$d" ]; then
      (cd "$PANEL" && find "$d" -type f -print0 | sort -z | xargs -0 sha256sum 2>/dev/null) >> "$out"
    fi
  done
}
theme_manifest "$TMPD/theme-before.txt"
THEME_LIST=""
if [ -d "$PANEL/.blueprint/extensions" ]; then
  THEME_LIST=$(ls "$PANEL/.blueprint/extensions" 2>/dev/null | tr '\n' ' ')
fi
echo "Tema/extension sebelum: ${THEME_LIST:-tidak ada}"
EXTRA_BEFORE=$(grep -rlE --exclude='*.bak_*' "$MARKER_RE" app resources routes 2>/dev/null || true)
BACKUP_ITEMS=""
for item in $FILES $EXTRA_BEFORE config/app.php app/Http/Controllers/Admin/ProtectManagerController.php resources/views/admin/protect-manager.blade.php app/Http/Middleware/ProtectAdminUser.php app/Http/Middleware/ProtectAdminOneApi.php storage/app/protect-config.json storage/app/protect-scripts storage/protect-installed; do
  case " $BACKUP_ITEMS " in *" $item "*) continue ;; esac
  [ -e "$PANEL/$item" ] && BACKUP_ITEMS="$BACKUP_ITEMS $item"
done
for item in .blueprint/extensions/*/wrappers; do
  [ -d "$PANEL/$item" ] && BACKUP_ITEMS="$BACKUP_ITEMS $item"
done
tar -czf "$BACKUP" --ignore-failed-read $BACKUP_ITEMS 2>/dev/null
[ -s "$BACKUP" ] || { echo "BACKUP_GAGAL"; exit 4; }
tar -tzf "$BACKUP" > "$TMPD/backup-list.txt" || { echo "BACKUP_RUSAK: $BACKUP"; exit 4; }
for need in $BACKUP_ITEMS; do
  grep -q "^$need" "$TMPD/backup-list.txt" || { echo "BACKUP_TIDAK_LENGKAP: $need tidak ada di $BACKUP"; exit 4; }
done
echo "Backup terverifikasi (hanya untuk rollback, bukan sumber file bersih): $BACKUP"
sha256sum "$BACKUP"
mkdir -p "$SYSBACKUP" || { echo "BACKUP_SYSTEM_GAGAL"; exit 4; }
if [ -f "$RUNNER" ]; then
  cp -a "$RUNNER" "$SYSBACKUP/pterodactyl-protect-runner" || { echo "BACKUP_RUNNER_GAGAL"; exit 4; }
  cmp -s "$RUNNER" "$SYSBACKUP/pterodactyl-protect-runner" || { echo "BACKUP_RUNNER_TIDAK_SAMA"; exit 4; }
fi
if [ -f "$SUDOERS" ]; then
  cp -a "$SUDOERS" "$SYSBACKUP/pterodactyl-protect.sudoers" || { echo "BACKUP_SUDOERS_GAGAL"; exit 4; }
  cmp -s "$SUDOERS" "$SYSBACKUP/pterodactyl-protect.sudoers" || { echo "BACKUP_SUDOERS_TIDAK_SAMA"; exit 4; }
fi
restore_system_files() {
  if [ -f "$SYSBACKUP/pterodactyl-protect-runner" ]; then
    mkdir -p "$(dirname "$RUNNER")" 2>/dev/null || true
    install -m 755 "$SYSBACKUP/pterodactyl-protect-runner" "$RUNNER" 2>/dev/null || cp -a "$SYSBACKUP/pterodactyl-protect-runner" "$RUNNER" 2>/dev/null || true
  fi
  if [ -f "$SYSBACKUP/pterodactyl-protect.sudoers" ]; then
    mkdir -p "$(dirname "$SUDOERS")" 2>/dev/null || true
    install -m 440 "$SYSBACKUP/pterodactyl-protect.sudoers" "$SUDOERS" 2>/dev/null || cp -a "$SYSBACKUP/pterodactyl-protect.sudoers" "$SUDOERS" 2>/dev/null || true
  fi
}
rollback() {
  echo "ROLLBACK dari backup terverifikasi: $BACKUP"
  if tar -tzf "$BACKUP" >/dev/null 2>&1; then
    tar -xzf "$BACKUP" -C "$PANEL" 2>/dev/null
  else
    echo "ROLLBACK_GAGAL: backup rusak $BACKUP"
  fi
  restore_system_files
  if id www-data >/dev/null 2>&1; then
    for f in $FILES; do [ -e "$PANEL/$f" ] && chown www-data:www-data "$PANEL/$f" 2>/dev/null || true; done
  fi
  "$PHP_BIN" artisan up >/dev/null 2>&1 || true
}
cat > "$TMPD/merge.py" <<'PYEOF'
import difflib
import os
import re
import sys

mode = sys.argv[1]
if mode == "strip":
    stock_path, current_path = None, sys.argv[2]
else:
    stock_path, current_path = sys.argv[1], sys.argv[2]
if stock_path:
    with open(stock_path, encoding="utf-8", errors="surrogateescape") as fh:
        stock = fh.readlines()
with open(current_path, encoding="utf-8", errors="surrogateescape") as fh:
    current = fh.readlines()
pattern = re.compile(
    r"PROTEKSI_|BRANDING_JHONALEY|WELCOME_JHONALEY|ProtectManager|protect-manager|"
    r"ProtectAdmin|protect-config|protect-scripts|jhonaley|"
    r"auth\(\)->user\(\)->id\s*(===|!==|==|!=)\s*1|"
    r"Auth::user\(\)->id\s*(===|!==|==|!=)\s*1|"
    r"root_admin",
    re.IGNORECASE,
)
theme_pattern = re.compile(r"blueprint|abyss|lumen|techtyl|darkenate|neverpanel|extensions/", re.IGNORECASE)
def protect_block(lines):
    if len(lines) == 1 and re.match(r"^\s*(@endif|})\s*$", lines[0]):
        return True
    return any(pattern.search(line) for line in lines)
def clean_line(line):
    line = re.sub(r",\s*\\?App\\Http\\Middleware\\Protect\w+::class", "", line)
    line = re.sub(r"\\?App\\Http\\Middleware\\Protect\w+::class\s*,\s*", "", line)
    line = re.sub(r",\s*'Protect\w+'", "", line)
    line = re.sub(r"'Protect\w+'\s*,\s*", "", line)
    return line
def statement_end(lines, i):
    depth = 0
    started = False
    for j in range(i, len(lines)):
        text = re.sub(r"'(?:\\.|[^'\\])*'|\"(?:\\.|[^\"\\])*\"", "''", lines[j])
        for ch in text:
            if ch in "([{":
                depth += 1
                started = True
            elif ch in ")]}":
                depth -= 1
        if started and depth <= 0 and ";" in text:
            return j + 1
        if not started and ";" in text:
            return j + 1
    return len(lines)
def remove_protect_units(lines):
    out = []
    i = 0
    while i < len(lines):
        line = lines[i]
        if re.match(r"\s*/\*", line):
            j = i
            while j < len(lines) and "*/" not in lines[j]:
                j += 1
            j = min(j + 1, len(lines))
            if any(pattern.search(x) for x in lines[i:j]):
                i = j
                continue
            out.extend(lines[i:j])
            i = j
            continue
        if re.search(r"\bRoute::", line):
            j = statement_end(lines, i)
            if any(pattern.search(x) for x in lines[i:j]):
                i = j
                continue
            out.extend(lines[i:j])
            i = j
            continue
        if re.match(r"\s*if\s*\(", line) and pattern.search(line):
            j = statement_end(lines, i)
            i = j
            continue
        if pattern.search(line):
            if theme_pattern.search(line):
                cleaned = clean_line(line)
                if cleaned.strip() and not pattern.search(cleaned):
                    out.append(cleaned)
            i += 1
            continue
        out.append(line)
        i += 1
    return out
def kept_lines(lines):
    if not protect_block(lines):
        return list(lines)
    kept = remove_protect_units(lines)
    if not any(theme_pattern.search(line) for line in kept):
        return []
    if all(not line.strip() or re.match(r"^\s*(@endif|}|}\);|-->)\s*$", line) for line in kept):
        return []
    return kept
if mode == "strip":
    out = remove_protect_units(current)
    out = [line for line in out if not pattern.search(line) or theme_pattern.search(line) and not pattern.search(clean_line(line))]
    out = [clean_line(line) if pattern.search(line) else line for line in out]
else:
    out = []
    matcher = difflib.SequenceMatcher(a=stock, b=current, autojunk=False)
    for tag, i1, i2, j1, j2 in matcher.get_opcodes():
        if tag == "equal":
            out.extend(stock[i1:i2])
        elif tag == "delete":
            out.extend(stock[i1:i2])
        elif tag == "insert":
            out.extend(kept_lines(current[j1:j2]))
        elif tag == "replace":
            kept = kept_lines(current[j1:j2])
            stock_block = stock[i1:i2]
            if kept and len(kept) == len(stock_block) and all(
                ("=" in a and "=" in b and a.split("=", 1)[0].strip() == b.split("=", 1)[0].strip())
                for a, b in zip(stock_block, kept)
            ):
                out.extend(kept)
            elif kept and all(line in stock_block for line in kept):
                out.extend(stock_block)
            else:
                out.extend(stock_block)
                out.extend(kept)
tmp_path = current_path + ".jhonaley-unprotect-tmp"
with open(tmp_path, "w", encoding="utf-8", errors="surrogateescape") as fh:
    fh.writelines(out)
os.replace(tmp_path, current_path)
PYEOF
"$PYTHON_BIN" -m py_compile "$TMPD/merge.py" || { echo "MERGE_SCRIPT_RUSAK"; exit 5; }
php_syntax_ok() {
  case "$1" in
    *.blade.php) blade_balance_ok "$1" ;;
    *.php) "$PHP_BIN" -l "$1" >/dev/null 2>&1 ;;
    *) return 0 ;;
  esac
}
blade_balance_ok() {
  "$PYTHON_BIN" - "$1" <<'PYBLADE'
import re, sys
try:
    c = open(sys.argv[1], encoding='utf-8', errors='ignore').read()
except OSError:
    sys.exit(1)
pairs = {'if':'endif','foreach':'endforeach','forelse':'endforelse','for':'endfor',
 'while':'endwhile','section':'endsection','php':'endphp','auth':'endauth',
 'guest':'endguest','isset':'endisset','empty':'endempty','switch':'endswitch',
 'component':'endcomponent','slot':'endslot','push':'endpush','prepend':'endprepend',
 'once':'endonce','verbatim':'endverbatim','can':'endcan','cannot':'endcannot',
 'canany':'endcanany','error':'enderror','env':'endenv','production':'endproduction'}
counts = {}
for line in c.splitlines():
    if re.search(r'@section\s*\(.*,.*\)', line):
        continue
    if re.search(r'@php\s*\(', line):
        continue
    for name in set(list(pairs.keys()) + list(pairs.values())):
        counts[name] = counts.get(name, 0) + len(re.findall(r'@' + name + r'\b', line))
bad = [o for o, cl in pairs.items() if counts.get(o, 0) != counts.get(cl, 0)]
if c.count('{{') != c.count('}}'):
    bad.append('{{}}')
if c.count('{!!') != c.count('!!}'):
    bad.append('{!!!!}')
sys.exit(1 if bad else 0)
PYBLADE
}
merge_file() {
  local f="$1"
  if [ ! -f "$TMPD/stock/$f" ]; then
    if [ -f "$PANEL/$f" ] && grep -qE "$MARKER_RE" "$PANEL/$f"; then
      cp -f "$PANEL/$f" "$TMPD/orig-file" || return 1
      "$PYTHON_BIN" "$TMPD/merge.py" strip "$PANEL/$f" || { cp -f "$TMPD/orig-file" "$PANEL/$f"; return 1; }
      if php_syntax_ok "$PANEL/$f" && ! grep -qE "$MARKER_RE" "$PANEL/$f"; then
        return 0
      fi
      cp -f "$TMPD/orig-file" "$PANEL/$f"
      echo "FILE_BERSIH_TIDAK_ADA_DI_PANEL_RESMI: $f"
      return 1
    fi
    return 0
  fi
  mkdir -p "$PANEL/$(dirname "$f")"
  if [ ! -f "$PANEL/$f" ]; then
    cp -f "$TMPD/stock/$f" "$PANEL/$f" || return 1
    return 0
  fi
  cp -f "$PANEL/$f" "$TMPD/orig-file" || return 1
  if "$PYTHON_BIN" "$TMPD/merge.py" "$TMPD/stock/$f" "$PANEL/$f" && php_syntax_ok "$PANEL/$f"; then
    return 0
  fi
  echo "MERGE_SYNTAX_GAGAL $f, coba strip blok Protect langsung"
  cp -f "$TMPD/orig-file" "$PANEL/$f" || return 1
  if "$PYTHON_BIN" "$TMPD/merge.py" strip "$PANEL/$f" && php_syntax_ok "$PANEL/$f" && ! grep -qE "$MARKER_RE" "$PANEL/$f"; then
    return 0
  fi
  echo "STRIP_SYNTAX_GAGAL $f, pakai file panel resmi versi sama"
  cp -f "$TMPD/stock/$f" "$PANEL/$f" || return 1
  php_syntax_ok "$PANEL/$f" || { cp -f "$TMPD/orig-file" "$PANEL/$f"; return 1; }
  return 0
}
"$PHP_BIN" artisan down >/dev/null 2>&1 || true
for f in $FILES; do
  merge_file "$f" || { rollback; echo "RESTORE_GAGAL $f"; exit 5; }
done
for f in app/Http/Requests/Api/Application/Users/*.php; do
  [ -f "$f" ] || continue
  merge_file "$f" || { rollback; echo "RESTORE_GAGAL $f"; exit 5; }
done
EXTRA_FILES=$(grep -rlE --exclude='*.bak_*' "$MARKER_RE" app resources routes 2>/dev/null || true)
for f in $EXTRA_FILES; do
  case "$f" in
    app/Http/Controllers/Admin/ProtectManagerController.php|resources/views/admin/protect-manager.blade.php|app/Http/Middleware/ProtectAdminUser.php|app/Http/Middleware/ProtectAdminOneApi.php) continue ;;
  esac
  merge_file "$f" || { rollback; echo "RESTORE_GAGAL $f"; exit 5; }
done
rm -f app/Http/Controllers/Admin/ProtectManagerController.php resources/views/admin/protect-manager.blade.php app/Http/Middleware/ProtectAdminUser.php app/Http/Middleware/ProtectAdminOneApi.php
rm -rf storage/app/protect-scripts storage/protect-installed storage/app/protect-config.json
rm -f "$SUDOERS" "$RUNNER"
# Blade stock Application API dan daftar server sendiri rawan 500:
# owner API key yang sudah terhapus, token key yang tidak bisa
# didekripsi (APP_KEY berubah), relasi server kosong, atau value
# filter bukan string. Uninstall Protect mengembalikan file stock,
# jadi pengaman ini harus dipasang lagi sesudah merge agar halaman
# tidak tetap 500 walau Protect sudah bersih. Bukan marker Protect.
"$PYTHON_BIN" - "$PANEL" <<'PYSAFEBLADE'
import os, sys
panel = sys.argv[1]
def fix(rel, pairs, rescue=False):
    path = os.path.join(panel, rel)
    if not os.path.isfile(path):
        return
    c = open(path, encoding='utf-8', errors='ignore').read()
    orig = c
    for a, b in pairs:
        c = c.replace(a, b)
    if rescue and 'rescue(' not in c:
        c = c.replace('decrypt($key->token)', "rescue(fn () => decrypt($key->token), '****')")
    if c != orig:
        with open(path, 'w', encoding='utf-8') as f:
            f.write(c)
        print('Blade dibuat aman sesudah uninstall Protect: ' + rel)
fix('resources/views/admin/api/index.blade.php', [
    ('<a href="{{ route(\'admin.users.view\', $key->user->id) }}">{{ $key->user->username }}</a>',
     '@if($key->user)<a href="{{ route(\'admin.users.view\', $key->user->id) }}">{{ $key->user->username }}</a>@else &mdash; @endif'),
    ('@if (Auth::user()->is($key->user))',
     '@if (Auth::user() && $key->user && Auth::user()->is($key->user))'),
    ('$__currentUserId = (int) Auth::user()->id;',
     '$__currentUserId = (int) (Auth::user()?->id ?? 0);'),
    ('$key->user->username', '$key->user?->username'),
], rescue=True)
fix('resources/views/admin/servers/index.blade.php', [
    ('name="query"', 'name="filter[*]"'),
    ("value=\"{{ request()->input('query') }}\"",
     "value=\"{{ is_string(request()->input('filter.*')) ? request()->input('filter.*') : '' }}\""),
    ("value=\"{{ request()->input('filter.*') }}\"",
     "value=\"{{ is_string(request()->input('filter.*')) ? request()->input('filter.*') : '' }}\""),
    ("$servers->appends(['query' => Request::input('query')])->render()",
     "$servers->withQueryString()->render()"),
    ('$server->user->username', '$server->user?->username'),
    ('$server->node->name', '$server->node?->name'),
    ('$server->allocation->alias', '$server->allocation?->alias'),
    ('$server->allocation->port', '$server->allocation?->port'),
    ('auth()->user()->id', 'auth()->user()?->id'),
])
PYSAFEBLADE
for f in $FILES; do
  case "$f" in
    *.blade.php)
      if [ -f "$f" ] && ! blade_balance_ok "$f"; then
        rollback; echo "BLADE_TIDAK_SEIMBANG $f"; exit 6
      fi
      ;;
    *.php)
      if [ -f "$f" ] && ! "$PHP_BIN" -l "$f" >/dev/null 2>&1; then
        rollback; echo "PHP_SYNTAX_GAGAL $f"; exit 6
      fi
      ;;
  esac
done
theme_manifest "$TMPD/theme-after.txt"
if ! cmp -s "$TMPD/theme-before.txt" "$TMPD/theme-after.txt"; then
  rollback; echo "TEMA_BERUBAH: file tema/extension ikut berubah, rollback"; exit 8
fi
echo "Tema/extension utuh: ${THEME_LIST:-tidak ada}"
if id www-data >/dev/null 2>&1; then
  for f in $FILES; do [ -e "$f" ] && chown www-data:www-data "$f" 2>/dev/null || true; done
  chown -R www-data:www-data storage bootstrap/cache 2>/dev/null || true
fi
chmod -R 775 storage bootstrap/cache 2>/dev/null || true
"$PHP_BIN" artisan view:clear >/dev/null 2>&1 || true
"$PHP_BIN" artisan config:clear >/dev/null 2>&1 || true
"$PHP_BIN" artisan route:clear >/dev/null 2>&1 || true
"$PHP_BIN" artisan about >/dev/null 2>&1 || { rollback; echo "PANEL_TIDAK_BOOT"; exit 7; }
if grep -rqE --exclude='*.bak_*' "ProtectManagerController|admin\.protect-manager" routes app/Http/Controllers/Admin 2>/dev/null; then
  rollback; echo "SISA_PROTECT_ROUTE_CONTROLLER"; exit 8
fi
if [ -e storage/app/protect-scripts ] || [ -e storage/protect-installed ] || [ -e storage/app/protect-config.json ] || [ -e "$SUDOERS" ] || [ -e "$RUNNER" ]; then
  rollback; echo "SISA_PROTECT_FILE"; exit 8
fi
SISA_MARKER=$(grep -rlE --exclude='*.bak_*' "$MARKER_RE" app resources routes 2>/dev/null || true)
if [ -n "$SISA_MARKER" ]; then
  echo "SISA_MARKER_GUARD:"
  echo "$SISA_MARKER"
  rollback; echo "SISA_MARKER_GUARD"; exit 8
fi
"$PHP_BIN" artisan queue:restart >/dev/null 2>&1 || true
"$PHP_BIN" artisan up >/dev/null 2>&1 || { rollback; echo "PANEL_UP_GAGAL"; exit 9; }
echo "PROTECT_UNINSTALL_OK"
echo "Backup tersimpan: $BACKUP"
echo "Backup runner/sudoers tersimpan: $SYSBACKUP"
echo "Tema tetap: ${THEME_LIST:-tidak ada}"
