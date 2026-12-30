#!/bin/bash
# ============================================
# installmaster.sh
# Master Installer: Inject Protect Manager ke Pterodactyl Admin Panel
# Menambahkan sidebar menu + halaman untuk install/uninstall proteksi
# Hanya tampil untuk Admin ID 1
# ============================================

set -e

PANEL_DIR="/var/www/pterodactyl"
TIMESTAMP=$(date +%Y-%m-%d-%H-%M-%S)
SCRIPTS_DIR="$PANEL_DIR/storage/app/protect-scripts"
CONFIG_FILE="$PANEL_DIR/storage/app/protect-config.json"
CONTROLLER_PATH="$PANEL_DIR/app/Http/Controllers/Admin/ProtectManagerController.php"
VIEW_PATH="$PANEL_DIR/resources/views/admin/protect-manager.blade.php"

echo "==========================================="
echo "🛡️  MASTER INSTALLER: Protect Manager Panel"
echo "==========================================="
echo ""
echo "📦 Membuat halaman Protect Manager di Admin Panel"
echo "📦 Sidebar hanya tampil untuk Admin ID 1"
echo ""

# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
# BAGIAN 1: Buat direktori dan config
# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📁 BAGIAN 1: Setup direktori & konfigurasi"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

mkdir -p "$SCRIPTS_DIR"
chown -R www-data:www-data "$SCRIPTS_DIR" 2>/dev/null || true
chmod 775 "$SCRIPTS_DIR"

# Sumber script: API Lovable (butuh API key) dengan fallback ke GitHub.
# API key bisa diberikan lewat env PROTECT_API_KEY sebelum menjalankan installer:
#   PROTECT_API_KEY="jhy_xxx" bash installmaster.sh
API_BASE="${PROTECT_API_BASE:-https://hzgavthvdnlrihdrigyt.supabase.co/functions/v1/download}"
PROTECT_API_KEY="${PROTECT_API_KEY:-}"
GITHUB_URL="${GITHUB_URL:-https://raw.githubusercontent.com/danangvalentp/protect-panel/refs/heads/main}"
CACHE_BUSTER="$(date +%s)"

# Simpan API key agar Protect Manager bisa memakainya lagi saat update.
if [ -n "$PROTECT_API_KEY" ]; then
    echo "$PROTECT_API_KEY" > "$SCRIPTS_DIR/.protect_api_key"
    chmod 600 "$SCRIPTS_DIR/.protect_api_key" 2>/dev/null || true
elif [ -f "$SCRIPTS_DIR/.protect_api_key" ]; then
    PROTECT_API_KEY="$(cat "$SCRIPTS_DIR/.protect_api_key" 2>/dev/null)"
fi

# Validator: file hasil download harus diawali shebang `#!`.
# Kalau isinya HTML (mis. halaman auth), tolak.
is_valid_script() {
    local f="$1"
    [ -s "$f" ] || return 1
    local head
    head="$(head -c 2 "$f" 2>/dev/null)"
    [ "$head" = "#!" ] || return 1
    # Pastikan tidak mengandung tag HTML di awal file
    if head -c 4096 "$f" 2>/dev/null | grep -qiE '<(html|head|body|!doctype)'; then
        return 1
    fi
    return 0
}

download_script_file() {
    # $1 = nama file, $2 = tujuan. GitHub kanonis (paling baru), API fallback.
    local name="$1" dest="$2" cfg
    if curl -fsSL --retry 2 --retry-delay 2 \
        -H 'Cache-Control: no-cache' -H 'Pragma: no-cache' \
        -o "$dest" "${GITHUB_URL%/}/${name}?v=${CACHE_BUSTER}" 2>/dev/null; then
        return 0
    fi
    if [ -n "$PROTECT_API_KEY" ]; then
        cfg=$(mktemp) || return 1
        chmod 600 "$cfg"
        printf 'header = "X-API-Key: %s"\n' "$PROTECT_API_KEY" > "$cfg"
        curl -fsSL --retry 2 --retry-delay 2 -K "$cfg" \
            -H 'Cache-Control: no-cache' -H 'Pragma: no-cache' \
            -o "$dest" "${API_BASE}?file=${name}&v=${CACHE_BUSTER}" 2>/dev/null
        local rc=$?
        rm -f "$cfg"
        return $rc
    fi
    return 1
}

echo "📥 Mendownload installprotect.sh dari GitHub (kanonis), API jadi fallback..."
TARGET="$SCRIPTS_DIR/installprotect.sh"
DOWNLOADED=false
for attempt in 1 2 3; do
    if download_script_file "installprotect.sh" "$TARGET"; then
        if is_valid_script "$TARGET" && grep -q "protect5c)" "$TARGET"; then
            chmod +x "$TARGET"
            echo "   ✅ installprotect.sh (semua fitur dalam 1 file)"
            DOWNLOADED=true
            break
        fi
        echo "   ⚠️ Konten installprotect.sh tidak valid/versi lama, coba ulang..."
        rm -f "$TARGET"
    fi
    echo "   ⏳ Retry ${attempt}/3 untuk installprotect.sh..."
    sleep 2
done

if [ "$DOWNLOADED" = false ]; then
    rm -f "$TARGET"
    echo "   ❌ Gagal download installprotect.sh."
    echo "      Pastikan PROTECT_API_KEY benar & aktif, atau repo GitHub bisa diakses."
    exit 1
fi

# Bersihkan script lama per-fitur agar tidak membingungkan
rm -f "$SCRIPTS_DIR"/installprotect[0-9]*.sh 2>/dev/null || true

find "$SCRIPTS_DIR" -type f -name "*.sh" -exec chmod 755 {} \; 2>/dev/null || true

write_bundled_hotfix_script() {
    # GitHub-only mode: jangan pernah menulis fallback/bundle lokal.
    return 0
}

echo "📦 Fallback bundle dimatikan: semua script wajib dari GitHub."
# GitHub-only mode: tidak ada fallback/base64 lokal agar script selalu dari repository utama.

DEFAULT_CONFIG_TMP=$(mktemp)
cat > "$DEFAULT_CONFIG_TMP" << 'CONFIGEOF'
{
    "brand_name": "Jhonaley Store",
    "brand_text": "Protect By Jhonaley",
    "contact_telegram": "@JhonaleyStoreId",
    "contact_telegram_2": "@jhonaleytesti3",
    "brand_label": "Jhonaley Store",
    "bot_link": "@upgradeuser_bot",
    "welcome_title": "Welcome To Server Jhonaley Store",
    "welcome_message": "Butuh panel legal yang anti mokad? langsung aja ke <a href=\"https://t.me/upgradeuser_bot\">@upgradeuser_bot</a>. Jangan Lupa join Channel <a href=\"https://t.me/jhonaleytesti3\">@jhonaleytesti3</a>.",
    "protections": {
        "protect1": {
            "name": "Anti Delete Server",
            "description": "Mencegah penghapusan server oleh admin selain ID 1",
            "marker": "PROTEKSI_JHONALEY",
            "target_file": "app/Services/Servers/ServerDeletionService.php",
            "extra_files": [
                "app/Models/Server.php",
                "app/Http/Controllers/Api/Application/Servers/ServerController.php"
            ],
            "enabled": false
        },
        "protect2": {
            "name": "Anti Hapus/Ubah User",
            "description": "Melindungi data user dari penghapusan dan modifikasi oleh admin lain",
            "marker": "PROTEKSI_JHONALEY",
            "target_file": "app/Http/Controllers/Admin/UserController.php",
            "extra_files": ["resources/views/admin/users/index.blade.php"],
            "enabled": false
        },
        "protect3": {
            "name": "Anti Akses Location",
            "description": "Memblokir akses menu Location untuk admin selain ID 1",
            "marker": "PROTEKSI_JHONALEY_LOCATION_GUARD",
            "target_file": "app/Http/Controllers/Admin/LocationController.php",
            "enabled": false
        },
        "protect4": {
            "name": "Anti Akses Nodes",
            "description": "Memblokir akses menu Nodes untuk admin selain ID 1",
            "marker": "PROTEKSI_JHONALEY_NODES_GUARD",
            "target_file": "app/Http/Controllers/Admin/Nodes/NodeController.php",
            "enabled": false
        },
        "protect5a": {
            "name": "Sembunyikan & Block Menu Nests",
            "description": "Sembunyikan menu Nests dari sidebar dan blokir akses Nest/Egg controller selain ID 1",
            "marker": "PROTEKSI_JHONALEY",
            "target_file": "app/Http/Controllers/Admin/Nests/NestController.php",
            "extra_files": [
                "app/Http/Controllers/Admin/Nests/EggController.php",
                "resources/views/partials/admin/sidebar.blade.php",
                "resources/views/layouts/admin.blade.php",
                "resources/views/layouts/app.blade.php"
            ],
            "enabled": false
        },
        "protect5b": {
            "name": "Branding Footer Panel",
            "description": "Pasang footer branding + ubah judul panel di layout admin",
            "marker": "BRANDING_JHONALEY",
            "target_file": "resources/views/layouts/admin.blade.php",
            "extra_files": [
                "resources/views/layouts/app.blade.php"
            ],
            "enabled": false
        },
        "protect5c": {
            "name": "Welcome Banner Client",
            "description": "Tampilkan welcome banner di dashboard client",
            "marker": "WELCOME_JHONALEY",
            "target_file": "resources/views/templates/wrapper.blade.php",
            "extra_files": [
                "resources/views/layouts/master.blade.php"
            ],
            "enabled": false
        },
        "protect6": {
            "name": "Anti Akses Settings",
            "description": "Memblokir akses Settings panel untuk admin selain ID 1",
            "marker": "PROTEKSI_JHONALEY_SETTINGS_GUARD",
            "target_file": "app/Http/Controllers/Admin/Settings/IndexController.php",
            "enabled": false
        },
        "protect7": {
            "name": "Anti Akses Server File",
            "description": "Proteksi file controller server dari akses tidak sah",
            "marker": "PROTEKSI_JHONALEY_SERVER_FILE_GUARD",
            "target_file": "app/Http/Controllers/Api/Client/Servers/FileController.php",
            "enabled": false
        },
        "protect8": {
            "name": "Anti Akses Server Controller",
            "description": "Proteksi server controller dari akses tidak sah",
            "marker": "PROTEKSI_JHONALEY_SERVER_CTRL_GUARD",
            "target_file": "app/Http/Controllers/Api/Client/Servers/ServerController.php",
            "enabled": false
        },
        "protect9": {
            "name": "Anti Modifikasi Server",
            "description": "Mencegah modifikasi detail server oleh admin lain",
            "marker": "PROTEKSI_JHONALEY_MODIFY_SERVER_GUARD",
            "target_file": "app/Services/Servers/DetailsModificationService.php",
            "enabled": false
        },
        "protect10": {
            "name": "Anti Tautan Server (v1)",
            "description": "Mencegah perubahan tautan/link server di admin panel",
            "marker": "PROTEKSI_JHONALEY_SERVERS_V1",
            "target_file": "resources/views/admin/servers/index.blade.php",
            "enabled": false
        },
        "protect11": {
            "name": "Anti Tautan Server (v2)",
            "description": "Versi lanjutan proteksi tautan server",
            "marker": "PROTEKSI_JHONALEY_SERVERS_V2",
            "target_file": "resources/views/admin/servers/index.blade.php",
            "enabled": false
        },
        "protect12a": {
            "name": "Proteksi Nodes (Sidebar + Akses)",
            "description": "Sembunyikan menu Nodes dari sidebar dan blokir akses halaman Nodes selain ID 1",
            "marker": "PROTEKSI_JHONALEY",
            "target_file": "app/Http/Controllers/Admin/Nodes/NodeController.php",
            "extra_files": [
                "app/Http/Controllers/Admin/Nodes/NodeViewController.php",
                "resources/views/layouts/admin.blade.php",
                "resources/views/partials/admin/sidebar.blade.php"
            ],
            "enabled": false
        },
        "protect12b": {
            "name": "Proteksi Client Account API",
            "description": "Blokir ubah password/email admin ID 1 lewat Client API",
            "marker": "PROTEKSI_JHONALEY_ACCOUNT",
            "target_file": "app/Http/Controllers/Api/Client/AccountController.php",
            "enabled": false
        },
        "protect12c": {
            "name": "Proteksi Application API User",
            "description": "Blokir akses/ubah data admin ID 1 lewat Application API (form request + middleware)",
            "marker": "PROTEKSI_JHONALEY_APPUSER",
            "target_file": "app/Http/Controllers/Api/Application/Users/UserController.php",
            "extra_files": ["app/Http/Kernel.php"],
            "enabled": false
        },
        "protect12d": {
            "name": "Proteksi API Key Admin",
            "description": "Blokir buat/lihat API key atas nama User ID 1",
            "marker": "PROTEKSI_JHONALEY_APIKEY",
            "target_file": "app/Http/Controllers/Admin/ApiController.php",
            "extra_files": ["resources/views/admin/api/index.blade.php"],
            "enabled": false
        },
        "protect12e": {
            "name": "Proteksi Locations (Sidebar + Akses)",
            "description": "Sembunyikan menu Locations dari sidebar dan blokir aksesnya selain ID 1",
            "marker": "PROTEKSI_JHONALEY",
            "target_file": "app/Http/Controllers/Admin/LocationController.php",
            "extra_files": [
                "resources/views/layouts/admin.blade.php",
                "resources/views/partials/admin/sidebar.blade.php"
            ],
            "enabled": false
        },
        "protect13a": {
            "name": "Sembunyikan Menu Application API",
            "description": "Sembunyikan menu Application API dari sidebar selain ID 1",
            "marker": "PROTEKSI_JHONALEY_APPAPI_MENU",
            "target_file": "resources/views/layouts/admin.blade.php",
            "extra_files": [
                "resources/views/partials/admin/sidebar.blade.php",
                "resources/views/layouts/app.blade.php"
            ],
            "enabled": false
        },
        "protect13b": {
            "name": "Block Application API Controller",
            "description": "Blokir akses controller Application API selain ID 1",
            "marker": "PROTEKSI_JHONALEY_APPAPI_BLOCK",
            "target_file": "app/Http/Controllers/Admin/ApiController.php",
            "enabled": false
        },
        "protect13c": {
            "name": "Proteksi API Users root_admin",
            "description": "Cegah non-ID 1 mengubah root_admin via /api/application/users",
            "marker": "PROTEKSI_JHONALEY_API_ROOTADMIN",
            "target_file": "app/Http/Controllers/Api/Application/Users/UserController.php",
            "enabled": false
        },
        "protect14": {
            "name": "Anti Create/Delete Admin Panel",
            "description": "Selain Admin ID 1 tidak bisa create admin/root_admin atau delete user/admin panel; jalur API/bot/panel.js diblokir",
            "marker": "PROTEKSI_JHONALEY_USER_ADMIN_PANEL_GUARD_V6",
            "target_file": "app/Http/Controllers/Admin/UserController.php",
            "extra_files": [
                "app/Http/Controllers/Api/Application/Users/UserController.php",
                "app/Http/Controllers/Api/Client/Users/UserController.php",
                "app/Services/Users/UserCreationService.php",
                "app/Services/Users/UserUpdateService.php",
                "app/Services/Users/UserDeletionService.php",
                "app/Models/User.php"
            ],
            "enabled": false
        }
    }
}
CONFIGEOF

if [ "${PRESERVE_PROTECT_CONFIG:-0}" = "1" ] && [ -f "$CONFIG_FILE" ]; then
    echo "⚠️ Config lama dipertahankan karena PRESERVE_PROTECT_CONFIG=1"
elif [ -f "$CONFIG_FILE" ] && [ "${RESET_PROTECT_CONFIG:-0}" != "1" ]; then
    cp "$CONFIG_FILE" "${CONFIG_FILE}.bak_${TIMESTAMP}" 2>/dev/null || true
    echo "📦 Backup config lama: ${CONFIG_FILE}.bak_${TIMESTAMP}"
    MERGED_CONFIG_TMP=$(mktemp)
    if command -v php >/dev/null 2>&1 && php -r '
        $old = json_decode((string) @file_get_contents($argv[1]), true);
        $new = json_decode((string) @file_get_contents($argv[2]), true);
        if (!is_array($old) || !is_array($new)) exit(1);
        foreach (["brand_name","brand_text","contact_telegram","contact_telegram_2","brand_label","bot_link","welcome_title","welcome_message","panel_title","deny_msg_admin","deny_msg_server","deny_msg_file","deny_msg_modify"] as $f) {
            if (isset($old[$f]) && is_string($old[$f])) $new[$f] = $old[$f];
        }
        if (isset($old["protections"]) && is_array($old["protections"])) {
            foreach ($new["protections"] as $k => $prot) {
                if (!isset($old["protections"][$k]) || !is_array($old["protections"][$k])) continue;
                foreach (["name","description"] as $f) {
                    if (isset($old["protections"][$k][$f]) && is_string($old["protections"][$k][$f])) $new["protections"][$k][$f] = $old["protections"][$k][$f];
                }
                if (isset($old["protections"][$k]["enabled"]) && is_bool($old["protections"][$k]["enabled"])) $new["protections"][$k]["enabled"] = $old["protections"][$k]["enabled"];
            }
        }
        $json = json_encode($new, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);
        if ($json === false || @file_put_contents($argv[3], $json . "\n") === false) exit(1);
    ' "$CONFIG_FILE" "$DEFAULT_CONFIG_TMP" "$MERGED_CONFIG_TMP"; then
        mv -f "$MERGED_CONFIG_TMP" "$CONFIG_FILE"
        echo "✅ Config diperbarui, brand/kontak/welcome lama dipertahankan (RESET_PROTECT_CONFIG=1 untuk reset total)."
    else
        rm -f "$MERGED_CONFIG_TMP"
        cp "$DEFAULT_CONFIG_TMP" "$CONFIG_FILE"
        echo "⚠️ Config lama tidak terbaca, config default ditulis."
    fi
else
    if [ -f "$CONFIG_FILE" ]; then
        cp "$CONFIG_FILE" "${CONFIG_FILE}.bak_${TIMESTAMP}" 2>/dev/null || true
        echo "📦 Backup config lama: ${CONFIG_FILE}.bak_${TIMESTAMP}"
        echo "🧹 Config di-reset karena RESET_PROTECT_CONFIG=1."
    fi
    cp "$DEFAULT_CONFIG_TMP" "$CONFIG_FILE"
    echo "✅ Config default versi terbaru ditulis: $CONFIG_FILE"
fi
rm -f "$DEFAULT_CONFIG_TMP"

chown www-data:www-data "$CONFIG_FILE" 2>/dev/null || true
chmod 664 "$CONFIG_FILE"
chown -R www-data:www-data "$SCRIPTS_DIR" 2>/dev/null || true
find "$SCRIPTS_DIR" -type d -exec chmod 775 {} \; 2>/dev/null || true
find "$SCRIPTS_DIR" -type f -name "*.sh" -exec chmod 755 {} \; 2>/dev/null || true

# Fix permission semua layout/view files agar www-data bisa menulis
echo "🔧 Fixing permissions pada layout files..."
LAYOUT_TARGETS=(
  "$PANEL_DIR/resources/views/layouts/admin.blade.php"
  "$PANEL_DIR/resources/views/layouts/app.blade.php"
  "$PANEL_DIR/resources/views/layouts/master.blade.php"
  "$PANEL_DIR/resources/views/layouts/auth.blade.php"
  "$PANEL_DIR/resources/views/templates/wrapper.blade.php"
  "$PANEL_DIR/resources/views/partials/admin/sidebar.blade.php"
)
for LF in "${LAYOUT_TARGETS[@]}"; do
  if [ -f "$LF" ]; then
    chown www-data:www-data "$LF" 2>/dev/null || true
    chmod 664 "$LF" 2>/dev/null || true
    echo "   ✅ $(basename "$LF")"
  fi
done
# Juga fix permission pada views directory secara rekursif
chown -R www-data:www-data "$PANEL_DIR/resources/views/" 2>/dev/null || true
find "$PANEL_DIR/resources/views/" -type f -name "*.blade.php" -exec chmod 664 {} \; 2>/dev/null || true
find "$PANEL_DIR/resources/views/" -type d -exec chmod 775 {} \; 2>/dev/null || true
echo "✅ Semua layout files sekarang writable oleh www-data"

# Fixed root-owned launcher: compatible with sudo and sudo-rs (no argument globs).
# Runner root hanya menjalankan modul whitelist; wrapper web-writable tidak lagi dieksekusi root.
PROTECT_RUNNER="/usr/local/sbin/pterodactyl-protect-runner"
SUDOERS_FILE="/etc/sudoers.d/pterodactyl-protect"
VISUDO="$(command -v visudo || true)"
if [ -z "$VISUDO" ] && [ -x /usr/sbin/visudo ]; then VISUDO=/usr/sbin/visudo; fi
if [ -z "$VISUDO" ]; then
  echo "❌ visudo tidak tersedia. Pasang paket sudo lalu jalankan ulang installer sebagai root."
  exit 1
fi
mkdir -p /usr/local/sbin /etc/sudoers.d
RUNNER_TMP=$(mktemp /usr/local/sbin/.protect-runner.XXXXXX)
cat > "$RUNNER_TMP" << 'RUNNEREOF'
#!/bin/bash
set -euo pipefail
PANEL=/var/www/pterodactyl
SCRIPTS="$PANEL/storage/app/protect-scripts"
fail() { echo "Protect Manager: operasi atau path tidak diizinkan" >&2; exit 1; }
regular_path() {
    [ -f "$1" ] && [ ! -L "$1" ] || fail
    realpath -e -- "$1"
}
panel_file() {
    local path
    path=$(regular_path "$1") || return 1
    case "$path" in
        "$PANEL"/app/*|"$PANEL"/resources/views/*|"$PANEL"/routes/*) printf '%s\n' "$path" ;;
        *) fail ;;
    esac
}
[ "$#" -ge 1 ] || fail
operation="$1"
shift
case "$operation" in
    run-module)
        [ "$#" -eq 1 ] || fail
        key="$1"
        case "$key" in
            protect1|protect2|protect3|protect4|protect5a|protect5b|protect5c|protect6|protect7|protect8|protect9|protect10|protect11|protect12a|protect12b|protect12c|protect12d|protect12e|protect13a|protect13b|protect13c|protect14) ;;
            *) fail ;;
        esac
        mkdir -p "$SCRIPTS"
        tmp=$(mktemp "$SCRIPTS/.installprotect.XXXXXX") || fail
        trap 'rm -f "$tmp"' EXIT
        downloaded=0
        if curl -fsSL --retry 2 -o "$tmp" "https://raw.githubusercontent.com/danangvalentp/protect-panel/refs/heads/main/installprotect.sh?v=$(date +%s)" 2>/dev/null; then
            downloaded=1
        elif [ -f "$SCRIPTS/.protect_api_key" ]; then
            cfg=$(mktemp) || fail
            chmod 600 "$cfg"
            printf 'header = "X-API-Key: %s"\n' "$(cat "$SCRIPTS/.protect_api_key")" > "$cfg"
            if curl -fsSL --retry 2 -K "$cfg" -o "$tmp" "https://hzgavthvdnlrihdrigyt.supabase.co/functions/v1/download?file=installprotect.sh&v=$(date +%s)" 2>/dev/null; then
                downloaded=1
            fi
            rm -f "$cfg"
        fi
        if [ "$downloaded" = 1 ] && [ "$(head -c 2 "$tmp")" = "#!" ] && grep -q "protect5c)" "$tmp" && bash -n "$tmp"; then
            chown root:root "$tmp"
            chmod 750 "$tmp"
            mv -f "$tmp" "$SCRIPTS/installprotect.sh"
            trap - EXIT
        elif [ -f "$SCRIPTS/installprotect.sh" ] && [ "$(stat -c %U "$SCRIPTS/installprotect.sh")" = "root" ]; then
            echo "Protect Manager: download gagal, pakai installprotect.sh root yang sudah ada" >&2
        else
            echo "Protect Manager: gagal download installprotect.sh valid" >&2
            exit 1
        fi
        if command -v php >/dev/null 2>&1 && [ -f "$PANEL/storage/app/protect-config.json" ]; then
            eval "$(php -r '
                $c = json_decode((string) @file_get_contents($argv[1]), true);
                if (!is_array($c)) exit(0);
                $map = ["BRAND_NAME"=>"brand_name","BRAND_TEXT"=>"brand_text","CONTACT_TELEGRAM"=>"contact_telegram","CONTACT_TELEGRAM_2"=>"contact_telegram_2","BRAND_LABEL"=>"brand_label","BOT_LINK"=>"bot_link","WELCOME_TITLE"=>"welcome_title","WELCOME_MESSAGE"=>"welcome_message","PANEL_TITLE"=>"panel_title","DENY_MSG_ADMIN"=>"deny_msg_admin","DENY_MSG_SERVER"=>"deny_msg_server","DENY_MSG_FILE"=>"deny_msg_file","DENY_MSG_MODIFY"=>"deny_msg_modify"];
                foreach ($map as $env => $field) {
                    if (isset($c[$field]) && is_scalar($c[$field])) echo "export $env=" . escapeshellarg((string) $c[$field]) . "\n";
                }
            ' "$PANEL/storage/app/protect-config.json")"
        fi
        cd "$PANEL"
        exec /bin/bash "$SCRIPTS/installprotect.sh" "$key"
        ;;
    copy)
        [ "$#" -eq 2 ] || fail
        source=$(regular_path "$1")
        target=$(panel_file "$2")
        case "$source" in
            "$PANEL"/app/*.bak_*|"$PANEL"/resources/views/*.bak_*|"$PANEL"/routes/*.bak_*|"$SCRIPTS"/pm_strip_*) ;;
            *) fail ;;
        esac
        cp -- "$source" "$target"
        chown www-data:www-data -- "$target"
        chmod 664 -- "$target"
        ;;
    permissions)
        [ "$#" -eq 1 ] || fail
        target=$(panel_file "$1")
        chown www-data:www-data -- "$target"
        chmod 664 -- "$target"
        ;;
    remove)
        [ "$#" -eq 1 ] || fail
        target=$(regular_path "$1")
        case "$target" in
            "$PANEL"/app/Http/Middleware/ProtectAdminUser.php|"$PANEL"/app/Http/Middleware/ProtectAdminOneApi.php) ;;
            "$PANEL"/storage/protect-installed/*)
                [ "$(dirname "$target")" = "$PANEL/storage/protect-installed" ] || fail ;;
            *) fail ;;
        esac
        rm -f -- "$target"
        ;;
    *) fail ;;
esac
RUNNEREOF
bash -n "$RUNNER_TMP"
chown root:root "$RUNNER_TMP"
chmod 755 "$RUNNER_TMP"
SUDOERS_TMP=$(mktemp /etc/sudoers.d/.pterodactyl-protect.XXXXXX)
cat > "$SUDOERS_TMP" << 'SUDOEOF'
# Arguments are validated by the root-owned Protect Manager launcher.
www-data ALL=(root) NOPASSWD: /usr/local/sbin/pterodactyl-protect-runner
SUDOEOF
chown root:root "$SUDOERS_TMP"
chmod 440 "$SUDOERS_TMP"
if ! "$VISUDO" -cf "$SUDOERS_TMP"; then
    rm -f "$SUDOERS_TMP" "$RUNNER_TMP"
    echo "❌ Aturan sudo tidak valid; aturan lama tidak diubah."
    exit 1
fi
# Always replace the old rules, including installations previously skipped.
mv -f "$RUNNER_TMP" "$PROTECT_RUNNER"
mv -f "$SUDOERS_TMP" "$SUDOERS_FILE"
echo "✅ Aturan sudo Protect Manager diperbarui dan lolos validasi"

echo "✅ BAGIAN 1 SELESAI"

# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
# BAGIAN 2: Buat Controller
# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🎮 BAGIAN 2: Buat ProtectManagerController"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [ -f "$CONTROLLER_PATH" ]; then
    cp "$CONTROLLER_PATH" "${CONTROLLER_PATH}.bak_${TIMESTAMP}"
    echo "💾 Backup controller lama"
fi

cat > "$CONTROLLER_PATH" << 'PHPEOF'
<?php

namespace Pterodactyl\Http\Controllers\Admin;

use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\File;
use Pterodactyl\Http\Controllers\Controller;

class ProtectManagerController extends Controller
{
    private $configPath;
    private $scriptsDir;
    private $panelDir;
    private $phpBinary;
    private $nohupBinary;

    public function __construct()
    {
        $this->panelDir = base_path();
        $this->configPath = storage_path('app/protect-config.json');
        $this->scriptsDir = storage_path('app/protect-scripts');
        $this->phpBinary = $this->resolveBinary(['PHP_BINARY', '/usr/bin/php', '/usr/local/bin/php', '/bin/php'], 'php');
        $this->nohupBinary = $this->resolveBinary(['/usr/bin/nohup', '/bin/nohup'], 'nohup');
    }

    /**
     * Cari binary absolut agar proses background tidak gagal karena PATH kosong dari PHP-FPM.
     */
    private function resolveBinary(array $candidates, string $fallback): string
    {
        foreach ($candidates as $candidate) {
            if ($candidate === 'PHP_BINARY') {
                if (defined('PHP_BINARY') && PHP_BINARY && @is_executable(PHP_BINARY)) {
                    return PHP_BINARY;
                }

                continue;
            }

            if ($candidate && @is_executable($candidate)) {
                return $candidate;
            }
        }

        return $fallback;
    }

    /**
     * Buat perintah clear cache Laravel yang aman dipanggil dari background.
     */
    private function buildLaravelCacheClearCommand(): string
    {
        return sprintf(
            'cd %s && %s artisan view:clear && %s artisan route:clear && %s artisan config:clear && %s artisan cache:clear',
            escapeshellarg($this->panelDir),
            escapeshellarg($this->phpBinary),
            escapeshellarg($this->phpBinary),
            escapeshellarg($this->phpBinary),
            escapeshellarg($this->phpBinary)
        );
    }

    /**
     * Kompatibilitas Laravel lama: hindari File::ensureDirectoryExists() yang bisa memicu 500.
     */
    private function ensureDirectory(string $path): void
    {
        if ($path === '' || is_dir($path)) {
            return;
        }

        if (!@mkdir($path, 0755, true) && !is_dir($path)) {
            throw new \RuntimeException('Gagal membuat direktori: ' . $path);
        }
    }

    /**
     * Lepas proses ke background dengan binary absolut dan log file supaya tidak silent fail.
     */
    private function launchDetachedPhpJob(string $jobFile, string $logFile): bool
    {
        $this->ensureDirectory(dirname($logFile));

        $launcherFile = $this->scriptsDir . '/launch-bulk-install-' . uniqid() . '.sh';
        $launcherContent = "#!/bin/bash\n"
            . "set -e\n"
            . 'cd ' . escapeshellarg($this->panelDir) . "\n"
            . 'exec ' . escapeshellarg($this->phpBinary) . ' ' . escapeshellarg($jobFile) . ' >> ' . escapeshellarg($logFile) . ' 2>&1' . "\n";

        File::put($launcherFile, $launcherContent);
        @chmod($launcherFile, 0755);

        $command = sprintf(
            '%s /bin/bash %s >/dev/null 2>&1 & echo $!',
            escapeshellarg($this->nohupBinary),
            escapeshellarg($launcherFile)
        );

        $output = [];
        $returnVar = 0;
        exec($command, $output, $returnVar);

        return $returnVar === 0 && !empty($output[0]);
    }

    /**
     * Cek apakah user adalah admin ID 1
     */
    private function authorizeAccess()
    {
        $user = Auth::user();
        if (!$user || (int) $user->id !== 1) {
            abort(403, '🚫 Akses ditolak! Hanya admin ID 1 yang dapat mengakses Protect Manager.');
        }
    }

    /**
     * Cari file sidebar admin yang benar-benar dipakai panel
     */
    private function resolveAdminSidebarFile()
    {
        $candidates = [
            $this->panelDir . '/resources/views/partials/admin/sidebar.blade.php',
            $this->panelDir . '/resources/views/layouts/admin.blade.php',
            $this->panelDir . '/resources/views/layouts/app.blade.php',
            $this->panelDir . '/resources/views/layouts/master.blade.php',
        ];

        foreach ($candidates as $candidate) {
            if (!File::exists($candidate)) {
                continue;
            }

            $content = File::get($candidate);
            if (
                strpos($content, 'admin.settings') !== false
                || strpos($content, 'admin.nests') !== false
                || strpos($content, 'sidebar-menu') !== false
                || strpos($content, 'admin.protect-manager') !== false
            ) {
                return $candidate;
            }
        }

        foreach ($candidates as $candidate) {
            if (File::exists($candidate)) {
                return $candidate;
            }
        }

        return null;
    }

    /**
     * Re-inject sidebar Protect Manager jika hilang (misalnya setelah restore backup)
     */
    private function ensureProtectManagerSidebar()
    {
        $layoutFile = $this->resolveAdminSidebarFile();
        if (!$layoutFile || !File::exists($layoutFile)) {
            return;
        }

        $content = File::get($layoutFile);
        if (strpos($content, 'PROTEKSI_JHONALEY_MASTER_SIDEBAR') !== false) {
            return;
        }

        $sidebarSnippet = "\n" .
            '                {{-- PROTEKSI_JHONALEY_MASTER_SIDEBAR: Protect Manager Menu --}}' . "\n" .
            '                @if(Auth::user() && Auth::user()->id === 1)' . "\n" .
            '                <li class="{{ Route::currentRouteName() === \'admin.protect-manager\' ? \'active\' : \'\' }}">' . "\n" .
            '                    <a href="{{ route(\'admin.protect-manager\') }}">' . "\n" .
            '                        <i class="fa fa-shield"></i> <span>Protect Manager</span>' . "\n" .
            '                    </a>' . "\n" .
            '                </li>' . "\n" .
            '                @endif' . "\n" .
            '                {{-- END PROTEKSI_JHONALEY_MASTER_SIDEBAR --}}';

        $anchorPos = false;
        foreach (['admin.settings', 'Configuration', 'Settings', 'settings'] as $anchor) {
            $candidatePos = stripos($content, $anchor);
            if ($candidatePos !== false) {
                $anchorPos = $candidatePos;
                break;
            }
        }

        if ($anchorPos !== false) {
            $insertPos = strrpos(substr($content, 0, $anchorPos), '<li');
            if ($insertPos !== false) {
                $content = substr($content, 0, $insertPos) . $sidebarSnippet . "\n" . substr($content, $insertPos);
            }
        }

        if (strpos($content, 'PROTEKSI_JHONALEY_MASTER_SIDEBAR') === false) {
            $lastUlPos = strrpos($content, '</ul>');
            if ($lastUlPos === false) {
                return;
            }

            $content = substr($content, 0, $lastUlPos) . $sidebarSnippet . "\n" . substr($content, $lastUlPos);
        }

        File::put($layoutFile, $content);
    }

    /**
     * Baca konfigurasi
     */
    private function getConfig()
    {
        $defaults = [
            'protections' => [],
            'brand_name' => 'Jhonaley Store',
            'brand_text' => 'Protect By Jhonaley',
            'contact_telegram' => '@JhonaleyStoreId',
            'contact_telegram_2' => '@jhonaleytesti3',
            'brand_label' => 'Jhonaley Store',
            'bot_link' => '@upgradeuser_bot',
            'welcome_title' => 'Welcome To Server Jhonaley Store',
            'welcome_message' => 'Butuh panel legal yang anti mokad? langsung aja ke <a href="https://t.me/upgradeuser_bot">@upgradeuser_bot</a>. Jangan Lupa join Channel <a href="https://t.me/jhonaleytesti3">@jhonaleytesti3</a>.',
            'panel_title' => 'Jhonaley Store',
            'deny_msg_admin' => '',
            'deny_msg_server' => '',
            'deny_msg_file' => '',
            'deny_msg_modify' => '',
        ];

        if (!File::exists($this->configPath)) {
            return $defaults;
        }

        $decoded = json_decode(File::get($this->configPath), true);
        if (!is_array($decoded)) {
            return $defaults;
        }

        $config = array_merge($defaults, $decoded);
        foreach ($defaults as $field => $default) {
            if ($field === 'protections') continue;
            if (!is_string($config[$field] ?? null)) {
                $config[$field] = is_scalar($config[$field] ?? null) ? (string) $config[$field] : $default;
            }
        }

        if (!is_array($config['protections'] ?? null)) {
            $config['protections'] = [];
        }
        foreach ($config['protections'] as $key => $prot) {
            if (!is_array($prot)) {
                unset($config['protections'][$key]);
                continue;
            }
            foreach (['name', 'description', 'marker', 'target_file'] as $field) {
                if (!is_string($prot[$field] ?? null)) {
                    $prot[$field] = is_scalar($prot[$field] ?? null) ? (string) $prot[$field] : '';
                }
            }
            $prot['extra_files'] = array_values(array_filter(is_array($prot['extra_files'] ?? null) ? $prot['extra_files'] : [], 'is_string'));
            $prot['enabled'] = !empty($prot['enabled']);
            $config['protections'][$key] = $prot;
        }

        return $config;
    }

    /**
     * Simpan konfigurasi secara atomik (temp + rename) di bawah lock,
     * agar request bersamaan tidak saling menimpa file setengah jadi.
     */
    private function saveConfig(array $config): bool
    {
        $json = json_encode($config, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);
        if ($json === false) {
            throw new \RuntimeException('Gagal meng-encode konfigurasi: ' . json_last_error_msg());
        }

        $this->ensureDirectory(dirname($this->configPath));
        $lock = @fopen($this->configPath . '.lock', 'c');
        if ($lock !== false) {
            flock($lock, LOCK_EX);
        }

        try {
            $tmp = tempnam(dirname($this->configPath), '.protect-config.');
            if ($tmp === false || @file_put_contents($tmp, $json . "\n") === false) {
                if ($tmp !== false) @unlink($tmp);
                throw new \RuntimeException('Gagal menulis konfigurasi sementara.');
            }
            @chmod($tmp, 0664);
            if (!@rename($tmp, $this->configPath)) {
                @unlink($tmp);
                throw new \RuntimeException('Gagal menyimpan konfigurasi.');
            }
        } finally {
            if ($lock !== false) {
                flock($lock, LOCK_UN);
                fclose($lock);
            }
        }

        return true;
    }

    /**
     * Validasi + dedupe daftar proteksi terpilih dari request bulk.
     * Mengembalikan null bila input bukan array.
     */
    private function normalizeSelected($selected, array $config): ?array
    {
        if (!is_array($selected)) {
            return null;
        }
        $out = [];
        foreach ($selected as $key) {
            if (!is_string($key) || !isset($config['protections'][$key])) continue;
            if (!in_array($key, $out, true)) $out[] = $key;
        }
        return $out;
    }

    /**
     * Lokasi file status bulk install agar hasil async bisa ditampilkan setelah redirect.
     */
    private function getBulkStatusPath(): string
    {
        return $this->scriptsDir . '/bulk-install-status.json';
    }

    /**
     * Simpan status bulk install.
     */
    private function saveBulkStatus(array $status): void
    {
        $this->ensureDirectory($this->scriptsDir);
        File::put($this->getBulkStatusPath(), json_encode($status, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE));
    }

    /**
     * Ambil status bulk install terakhir.
     */
    private function getBulkStatus(): ?array
    {
        $path = $this->getBulkStatusPath();
        if (!File::exists($path)) {
            return null;
        }

        $decoded = json_decode(File::get($path), true);

        return is_array($decoded) ? $decoded : null;
    }

    /**
     * Hapus status bulk install setelah selesai ditampilkan.
     */
    private function clearBulkStatus(): void
    {
        $path = $this->getBulkStatusPath();
        if (File::exists($path)) {
            @unlink($path);
        }
    }

    /**
     * Batasi output agar session flash tidak meledak dan memicu 500.
     */
    private function normalizeOutput(array $output, int $maxLines = 120, int $maxChars = 12000): string
    {
        $text = trim(implode("\n", array_slice($output, -$maxLines)));

        if ($text === '') {
            return '';
        }

        if (strlen($text) > $maxChars) {
            $text = substr($text, -$maxChars);
            $newlinePos = strpos($text, "\n");
            if ($newlinePos !== false) {
                $text = substr($text, $newlinePos + 1);
            }
            $text = "...[output dipotong agar panel stabil]...\n" . $text;
        }

        return $text;
    }

    /**
     * Jalankan clear cache setelah response selesai agar request aktif tidak 500.
     */
    private function queueLaravelCacheClear(): void
    {
        if (function_exists('register_shutdown_function')) {
            register_shutdown_function(function () {
                @exec($this->buildLaravelCacheClearCommand() . ' >/dev/null 2>&1 &');
            });
        }
    }

    /**
     * Bundle script lokal agar install pertama selalu pakai versi yang konsisten.
     */
    private function getBundledScriptContent(string $filename): ?string
    {
        $bundled = [
            'installprotect1.sh' => <<<'SCRIPT_INSTALLPROTECT1_SH'
IyEvYmluL2Jhc2gKCkJSQU5EX05BTUU9IiR7QlJBTkRfTkFNRTotSmhvbmFsZXkgVGVjaH0iCkJSQU5EX1RFWFQ9IiR7QlJBTkRfVEVYVDotUHJvdGVjdCBCeSBKaG9uYWxleX0iCgpSRU1PVEVfUEFUSD0iL3Zhci93d3cvcHRlcm9kYWN0eWwvYXBwL1NlcnZpY2VzL1NlcnZlcnMvU2VydmVyRGVsZXRpb25TZXJ2aWNlLnBocCIKVElNRVNUQU1QPSQoZGF0ZSAtdSArIiVZLSVtLSVkLSVILSVNLSVTIikKQkFDS1VQX1BBVEg9IiR7UkVNT1RFX1BBVEh9LmJha18ke1RJTUVTVEFNUH0iCgplY2hvICLwn5qAIE1lbWFzYW5nIHByb3Rla3NpIEFudGkgRGVsZXRlIFNlcnZlci4uLiIKCmlmIFsgLWYgIiRSRU1PVEVfUEFUSCIgXTsgdGhlbgogIG12ICIkUkVNT1RFX1BBVEgiICIkQkFDS1VQX1BBVEgiCiAgZWNobyAi8J+TpiBCYWNrdXAgZmlsZSBsYW1hIGRpYnVhdCBkaSAkQkFDS1VQX1BBVEgiCmZpCgpta2RpciAtcCAiJChkaXJuYW1lICIkUkVNT1RFX1BBVEgiKSIKY2htb2QgNzU1ICIkKGRpcm5hbWUgIiRSRU1PVEVfUEFUSCIpIgoKY2F0ID4gIiRSRU1PVEVfUEFUSCIgPDwgJ0VPRicKPD9waHAKCm5hbWVzcGFjZSBQdGVyb2RhY3R5bFxTZXJ2aWNlc1xTZXJ2ZXJzOwoKdXNlIElsbHVtaW5hdGVcU3VwcG9ydFxGYWNhZGVzXEF1dGg7CnVzZSBQdGVyb2RhY3R5bFxFeGNlcHRpb25zXERpc3BsYXlFeGNlcHRpb247CnVzZSBJbGx1bWluYXRlXEh0dHBcUmVzcG9uc2U7CnVzZSBQdGVyb2RhY3R5bFxNb2RlbHNcU2VydmVyOwp1c2UgSWxsdW1pbmF0ZVxTdXBwb3J0XEZhY2FkZXNcTG9nOwp1c2UgSWxsdW1pbmF0ZVxEYXRhYmFzZVxDb25uZWN0aW9uSW50ZXJmYWNlOwp1c2UgUHRlcm9kYWN0eWxcUmVwb3NpdG9yaWVzXFdpbmdzXERhZW1vblNlcnZlclJlcG9zaXRvcnk7CnVzZSBQdGVyb2RhY3R5bFxTZXJ2aWNlc1xEYXRhYmFzZXNcRGF0YWJhc2VNYW5hZ2VtZW50U2VydmljZTsKdXNlIFB0ZXJvZGFjdHlsXEV4Y2VwdGlvbnNcSHR0cFxDb25uZWN0aW9uXERhZW1vbkNvbm5lY3Rpb25FeGNlcHRpb247CgpjbGFzcyBTZXJ2ZXJEZWxldGlvblNlcnZpY2UKewogICAgcHJvdGVjdGVkIGJvb2wgJGZvcmNlID0gZmFsc2U7CgogICAgLyoqCiAgICAgKiBTZXJ2ZXJEZWxldGlvblNlcnZpY2UgY29uc3RydWN0b3IuCiAgICAgKi8KICAgIHB1YmxpYyBmdW5jdGlvbiBfX2NvbnN0cnVjdCgKICAgICAgICBwcml2YXRlIENvbm5lY3Rpb25JbnRlcmZhY2UgJGNvbm5lY3Rpb24sCiAgICAgICAgcHJpdmF0ZSBEYWVtb25TZXJ2ZXJSZXBvc2l0b3J5ICRkYWVtb25TZXJ2ZXJSZXBvc2l0b3J5LAogICAgICAgIHByaXZhdGUgRGF0YWJhc2VNYW5hZ2VtZW50U2VydmljZSAkZGF0YWJhc2VNYW5hZ2VtZW50U2VydmljZQogICAgKSB7CiAgICB9CgogICAgLyoqCiAgICAgKiBTZXQgaWYgdGhlIHNlcnZlciBzaG91bGQgYmUgZm9yY2libHkgZGVsZXRlZCBmcm9tIHRoZSBwYW5lbCAoaWdub3JpbmcgZGFlbW9uIGVycm9ycykgb3Igbm90LgogICAgICovCiAgICBwdWJsaWMgZnVuY3Rpb24gd2l0aEZvcmNlKGJvb2wgJGJvb2wgPSB0cnVlKTogc2VsZgogICAgewogICAgICAgICR0aGlzLT5mb3JjZSA9ICRib29sOwogICAgICAgIHJldHVybiAkdGhpczsKICAgIH0KCiAgICAvKioKICAgICAqIERlbGV0ZSBhIHNlcnZlciBmcm9tIHRoZSBwYW5lbCBhbmQgcmVtb3ZlIGFueSBhc3NvY2lhdGVkIGRhdGFiYXNlcyBmcm9tIGhvc3RzLgogICAgICoKICAgICAqIEB0aHJvd3MgXFRocm93YWJsZQogICAgICogQHRocm93cyBcUHRlcm9kYWN0eWxcRXhjZXB0aW9uc1xEaXNwbGF5RXhjZXB0aW9uCiAgICAgKi8KICAgIHB1YmxpYyBmdW5jdGlvbiBoYW5kbGUoU2VydmVyICRzZXJ2ZXIpOiB2b2lkCiAgICB7CiAgICAgICAgJHVzZXIgPSBBdXRoOjp1c2VyKCk7CgogICAgICAgIC8vIPCflJIgUHJvdGVrc2k6IGhhbnlhIEFkbWluIElEID0gMSBib2xlaCBtZW5naGFwdXMgc2VydmVyIHNpYXBhIHNhamEuCiAgICAgICAgLy8gU2VsYWluIGl0dSwgdXNlciBiaWFzYSBoYW55YSBib2xlaCBtZW5naGFwdXMgc2VydmVyIE1JTElLTllBIFNFTkRJUkkuCiAgICAgICAgLy8gSmlrYSB0aWRhayBhZGEgaW5mb3JtYXNpIHBlbWlsaWsgZGFuIHBlbmdndW5hIGJ1a2FuIGFkbWluLCB0b2xhay4KICAgICAgICBpZiAoJHVzZXIpIHsKICAgICAgICAgICAgaWYgKCR1c2VyLT5pZCAhPT0gMSkgewogICAgICAgICAgICAgICAgLy8gQ29iYSBkZXRla3NpIG93bmVyIGRlbmdhbiBiZWJlcmFwYSBmYWxsYmFjayB5YW5nIHVtdW0uCiAgICAgICAgICAgICAgICAkb3duZXJJZCA9ICRzZXJ2ZXItPm93bmVyX2lkCiAgICAgICAgICAgICAgICAgICAgPz8gJHNlcnZlci0+dXNlcl9pZAogICAgICAgICAgICAgICAgICAgID8/ICgkc2VydmVyLT5vd25lcj8tPmlkID8/IG51bGwpCiAgICAgICAgICAgICAgICAgICAgPz8gKCRzZXJ2ZXItPnVzZXI/LT5pZCA/PyBudWxsKTsKCiAgICAgICAgICAgICAgICBpZiAoJG93bmVySWQgPT09IG51bGwpIHsKICAgICAgICAgICAgICAgICAgICAvLyBUaWRhayBqZWxhcyBzaWFwYSBwZW1pbGlrbnlhIOKAlCBqYW5nYW4gaXppbmthbiBwZW5nZ3VuYSBiaWFzYSBtZW5naGFwdXMuCiAgICAgICAgICAgICAgICAgICAgdGhyb3cgbmV3IERpc3BsYXlFeGNlcHRpb24oJ0Frc2VzIGRpdG9sYWs6IGluZm9ybWFzaSBwZW1pbGlrIHNlcnZlciB0aWRhayB0ZXJzZWRpYS4nKTsKICAgICAgICAgICAgICAgIH0KCiAgICAgICAgICAgICAgICBpZiAoJG93bmVySWQgIT09ICR1c2VyLT5pZCkgewogICAgICAgICAgICAgICAgICAgIHRocm93IG5ldyBEaXNwbGF5RXhjZXB0aW9uKCdBa3NlcyBkaXRvbGFrOiBBbmRhIGhhbnlhIGRhcGF0IG1lbmdoYXB1cyBzZXJ2ZXIgbWlsaWsgQW5kYSBzZW5kaXJpIEAg8J2Qj/CdkJHwnZCO8J2Qk/CdkITwnZCC8J2QkyDwnZCB8J2QmCDwnZCJ8J2Qh/CdkI7wnZCN8J2QgPCdkIvwnZCE8J2QmCDwnZCT8J2QhPCdkILwnZCHLicpOwogICAgICAgICAgICAgICAgfQogICAgICAgICAgICB9CiAgICAgICAgICAgIC8vIGppa2EgJHVzZXItPmlkID09PSAxLCBsYW5qdXRrYW4gKGFkbWluIHN1cGVyKQogICAgICAgIH0KICAgICAgICAvLyBKaWthIHRpZGFrIGFkYSAkdXNlciAobWlzLiBDTEkvYmFja2dyb3VuZCBqb2IpLCBiaWFya2FuIHByb3NlcyBiZXJqYWxhbi4KCiAgICAgICAgdHJ5IHsKICAgICAgICAgICAgJHRoaXMtPmRhZW1vblNlcnZlclJlcG9zaXRvcnktPnNldFNlcnZlcigkc2VydmVyKS0+ZGVsZXRlKCk7CiAgICAgICAgfSBjYXRjaCAoRGFlbW9uQ29ubmVjdGlvbkV4Y2VwdGlvbiAkZXhjZXB0aW9uKSB7CiAgICAgICAgICAgIC8vIEFiYWlrYW4gZXJyb3IgNDA0LCB0YXBpIGxlbXBhciBlcnJvciBsYWluIGppa2EgdGlkYWsgbW9kZSBmb3JjZQogICAgICAgICAgICBpZiAoISR0aGlzLT5mb3JjZSAmJiAkZXhjZXB0aW9uLT5nZXRTdGF0dXNDb2RlKCkgIT09IFJlc3BvbnNlOjpIVFRQX05PVF9GT1VORCkgewogICAgICAgICAgICAgICAgdGhyb3cgJGV4Y2VwdGlvbjsKICAgICAgICAgICAgfQoKICAgICAgICAgICAgTG9nOjp3YXJuaW5nKCRleGNlcHRpb24pOwogICAgICAgIH0KCiAgICAgICAgJHRoaXMtPmNvbm5lY3Rpb24tPnRyYW5zYWN0aW9uKGZ1bmN0aW9uICgpIHVzZSAoJHNlcnZlcikgewogICAgICAgICAgICBmb3JlYWNoICgkc2VydmVyLT5kYXRhYmFzZXMgYXMgJGRhdGFiYXNlKSB7CiAgICAgICAgICAgICAgICB0cnkgewogICAgICAgICAgICAgICAgICAgICR0aGlzLT5kYXRhYmFzZU1hbmFnZW1lbnRTZXJ2aWNlLT5kZWxldGUoJGRhdGFiYXNlKTsKICAgICAgICAgICAgICAgIH0gY2F0Y2ggKFxFeGNlcHRpb24gJGV4Y2VwdGlvbikgewogICAgICAgICAgICAgICAgICAgIGlmICghJHRoaXMtPmZvcmNlKSB7CiAgICAgICAgICAgICAgICAgICAgICAgIHRocm93ICRleGNlcHRpb247CiAgICAgICAgICAgICAgICAgICAgfQoKICAgICAgICAgICAgICAgICAgICAvLyBKaWthIGdhZ2FsIGRlbGV0ZSBkYXRhYmFzZSBkaSBob3N0LCB0ZXRhcCBoYXB1cyBkYXJpIHBhbmVsCiAgICAgICAgICAgICAgICAgICAgJGRhdGFiYXNlLT5kZWxldGUoKTsKICAgICAgICAgICAgICAgICAgICBMb2c6Ondhcm5pbmcoJGV4Y2VwdGlvbik7CiAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgIH0KCiAgICAgICAgICAgICRzZXJ2ZXItPmRlbGV0ZSgpOwogICAgICAgIH0pOwogICAgfQp9CkVPRgoKY2htb2QgNjQ0ICIkUkVNT1RFX1BBVEgiCgojIEFwcGx5IGJyYW5kIGN1c3RvbWl6YXRpb24Kc2VkIC1pICJzfFByb3RlY3QgQnkgSmhvbmFsZXl8JHtCUkFORF9URVhUfXxnIiAiJFJFTU9URV9QQVRIIiAyPi9kZXYvbnVsbCB8fCB0cnVlCnNlZCAtaSAic3xKaG9uYWxleSBUZWNofCR7QlJBTkRfTkFNRX18ZyIgIiRSRU1PVEVfUEFUSCIgMj4vZGV2L251bGwgfHwgdHJ1ZQpzZWQgLWkgInN88J2Qj/CdkJHwnZCO8J2Qk/CdkITwnZCC8J2QkyDwnZCB8J2QmCDwnZCJ8J2Qh/CdkI7wnZCN8J2QgPCdkIvwnZCE8J2QmCDwnZCT8J2QhPCdkILwnZCHfCR7QlJBTkRfVEVYVH18ZyIgIiRSRU1PVEVfUEFUSCIgMj4vZGV2L251bGwgfHwgdHJ1ZQoKZWNobyAi4pyFIFByb3Rla3NpIEFudGkgRGVsZXRlIFNlcnZlciBiZXJoYXNpbCBkaXBhc2FuZyEiCmVjaG8gIvCfk4IgTG9rYXNpIGZpbGU6ICRSRU1PVEVfUEFUSCIKZWNobyAi8J+Xgu+4jyBCYWNrdXAgZmlsZSBsYW1hOiAkQkFDS1VQX1BBVEggKGppa2Egc2ViZWx1bW55YSBhZGEpIgplY2hvICLwn5SSIEhhbnlhIEFkbWluIChJRCAxKSB5YW5nIGJpc2EgaGFwdXMgc2VydmVyIGxhaW4uIgo=
SCRIPT_INSTALLPROTECT1_SH,
            'installprotect2.sh' => <<<'SCRIPT_INSTALLPROTECT2_SH'
IyEvYmluL2Jhc2gKCkJSQU5EX05BTUU9IiR7QlJBTkRfTkFNRTotSmhvbmFsZXkgVGVjaH0iCkJSQU5EX1RFWFQ9IiR7QlJBTkRfVEVYVDotUHJvdGVjdCBCeSBKaG9uYWxleX0iCkNPTlRBQ1RfVEVMRUdSQU09IiR7Q09OVEFDVF9URUxFR1JBTTotQGRhbmFuZ3ZhbGVudHB9IgoKUkVNT1RFX1BBVEg9Ii92YXIvd3d3L3B0ZXJvZGFjdHlsL2FwcC9IdHRwL0NvbnRyb2xsZXJzL0FkbWluL1VzZXJDb250cm9sbGVyLnBocCIKVElNRVNUQU1QPSQoZGF0ZSAtdSArIiVZLSVtLSVkLSVILSVNLSVTIikKQkFDS1VQX1BBVEg9IiR7UkVNT1RFX1BBVEh9LmJha18ke1RJTUVTVEFNUH0iCgplY2hvICLwn5qAIE1lbWFzYW5nIHByb3Rla3NpIFVzZXJDb250cm9sbGVyLnBocCBhbnRpIGhhcHVzIGRhbiBhbnRpIHViYWggZGF0YSB1c2VyLi4uIgoKIyBCYWNrdXAgZmlsZSBsYW1hIGppa2EgYWRhCmlmIFsgLWYgIiRSRU1PVEVfUEFUSCIgXTsgdGhlbgogIG12ICIkUkVNT1RFX1BBVEgiICIkQkFDS1VQX1BBVEgiCiAgZWNobyAi8J+TpiBCYWNrdXAgZmlsZSBsYW1hIGRpYnVhdCBkaSAkQkFDS1VQX1BBVEgiCmZpCgpta2RpciAtcCAiJChkaXJuYW1lICIkUkVNT1RFX1BBVEgiKSIKY2htb2QgNzU1ICIkKGRpcm5hbWUgIiRSRU1PVEVfUEFUSCIpIgoKY2F0ID4gIiRSRU1PVEVfUEFUSCIgPDwnRU9GJwo8P3BocAoKbmFtZXNwYWNlIFB0ZXJvZGFjdHlsXEh0dHBcQ29udHJvbGxlcnNcQWRtaW47Cgp1c2UgSWxsdW1pbmF0ZVxWaWV3XFZpZXc7CnVzZSBJbGx1bWluYXRlXEh0dHBcUmVxdWVzdDsKdXNlIFB0ZXJvZGFjdHlsXE1vZGVsc1xVc2VyOwp1c2UgUHRlcm9kYWN0eWxcTW9kZWxzXE1vZGVsOwp1c2UgSWxsdW1pbmF0ZVxTdXBwb3J0XENvbGxlY3Rpb247CnVzZSBJbGx1bWluYXRlXEh0dHBcUmVkaXJlY3RSZXNwb25zZTsKdXNlIFByb2xvZ3VlXEFsZXJ0c1xBbGVydHNNZXNzYWdlQmFnOwp1c2UgU3BhdGllXFF1ZXJ5QnVpbGRlclxRdWVyeUJ1aWxkZXI7CnVzZSBJbGx1bWluYXRlXFZpZXdcRmFjdG9yeSBhcyBWaWV3RmFjdG9yeTsKdXNlIFB0ZXJvZGFjdHlsXEV4Y2VwdGlvbnNcRGlzcGxheUV4Y2VwdGlvbjsKdXNlIFB0ZXJvZGFjdHlsXEh0dHBcQ29udHJvbGxlcnNcQ29udHJvbGxlcjsKdXNlIElsbHVtaW5hdGVcQ29udHJhY3RzXFRyYW5zbGF0aW9uXFRyYW5zbGF0b3I7CnVzZSBQdGVyb2RhY3R5bFxTZXJ2aWNlc1xVc2Vyc1xVc2VyVXBkYXRlU2VydmljZTsKdXNlIFB0ZXJvZGFjdHlsXFRyYWl0c1xIZWxwZXJzXEF2YWlsYWJsZUxhbmd1YWdlczsKdXNlIFB0ZXJvZGFjdHlsXFNlcnZpY2VzXFVzZXJzXFVzZXJDcmVhdGlvblNlcnZpY2U7CnVzZSBQdGVyb2RhY3R5bFxTZXJ2aWNlc1xVc2Vyc1xVc2VyRGVsZXRpb25TZXJ2aWNlOwp1c2UgUHRlcm9kYWN0eWxcSHR0cFxSZXF1ZXN0c1xBZG1pblxVc2VyRm9ybVJlcXVlc3Q7CnVzZSBQdGVyb2RhY3R5bFxIdHRwXFJlcXVlc3RzXEFkbWluXE5ld1VzZXJGb3JtUmVxdWVzdDsKdXNlIFB0ZXJvZGFjdHlsXENvbnRyYWN0c1xSZXBvc2l0b3J5XFVzZXJSZXBvc2l0b3J5SW50ZXJmYWNlOwpjbGFzcyBVc2VyQ29udHJvbGxlciBleHRlbmRzIENvbnRyb2xsZXIKewogICAgdXNlIEF2YWlsYWJsZUxhbmd1YWdlczsKCiAgICAvKioKICAgICAqIFVzZXJDb250cm9sbGVyIGNvbnN0cnVjdG9yLgogICAgICovCiAgICBwdWJsaWMgZnVuY3Rpb24gX19jb25zdHJ1Y3QoCiAgICAgICAgcHJvdGVjdGVkIEFsZXJ0c01lc3NhZ2VCYWcgJGFsZXJ0LAogICAgICAgIHByb3RlY3RlZCBVc2VyQ3JlYXRpb25TZXJ2aWNlICRjcmVhdGlvblNlcnZpY2UsCiAgICAgICAgcHJvdGVjdGVkIFVzZXJEZWxldGlvblNlcnZpY2UgJGRlbGV0aW9uU2VydmljZSwKICAgICAgICBwcm90ZWN0ZWQgVHJhbnNsYXRvciAkdHJhbnNsYXRvciwKICAgICAgICBwcm90ZWN0ZWQgVXNlclVwZGF0ZVNlcnZpY2UgJHVwZGF0ZVNlcnZpY2UsCiAgICAgICAgcHJvdGVjdGVkIFVzZXJSZXBvc2l0b3J5SW50ZXJmYWNlICRyZXBvc2l0b3J5LAogICAgICAgIHByb3RlY3RlZCBWaWV3RmFjdG9yeSAkdmlldwogICAgKSB7CiAgICB9CgogICAgLyoqCiAgICAgKiBEaXNwbGF5IHVzZXIgaW5kZXggcGFnZS4KICAgICAqLwogICAgcHVibGljIGZ1bmN0aW9uIGluZGV4KFJlcXVlc3QgJHJlcXVlc3QpOiBWaWV3CiAgICB7CiAgICAgICAgLy8g8J+UkiBKaWthIGJ1a2FuIGFkbWluIElEIDEsIHRhbXBpbGthbiBsaXN0IGtvc29uZwogICAgICAgIGlmICgoaW50KSAkcmVxdWVzdC0+dXNlcigpLT5pZCAhPT0gMSkgewogICAgICAgICAgICAkdXNlcnMgPSBVc2VyOjpxdWVyeSgpLT53aGVyZVJhdygnMSA9IDAnKS0+cGFnaW5hdGUoNTApOwogICAgICAgICAgICByZXR1cm4gJHRoaXMtPnZpZXctPm1ha2UoJ2FkbWluLnVzZXJzLmluZGV4JywgWyd1c2VycycgPT4gJHVzZXJzXSk7CiAgICAgICAgfQoKICAgICAgICAkdXNlcnMgPSBRdWVyeUJ1aWxkZXI6OmZvcigKICAgICAgICAgICAgVXNlcjo6cXVlcnkoKS0+c2VsZWN0KCd1c2Vycy4qJykKICAgICAgICAgICAgICAgIC0+c2VsZWN0UmF3KCdDT1VOVChESVNUSU5DVChzdWJ1c2Vycy5pZCkpIGFzIHN1YnVzZXJfb2ZfY291bnQnKQogICAgICAgICAgICAgICAgLT5zZWxlY3RSYXcoJ0NPVU5UKERJU1RJTkNUKHNlcnZlcnMuaWQpKSBhcyBzZXJ2ZXJzX2NvdW50JykKICAgICAgICAgICAgICAgIC0+bGVmdEpvaW4oJ3N1YnVzZXJzJywgJ3N1YnVzZXJzLnVzZXJfaWQnLCAnPScsICd1c2Vycy5pZCcpCiAgICAgICAgICAgICAgICAtPmxlZnRKb2luKCdzZXJ2ZXJzJywgJ3NlcnZlcnMub3duZXJfaWQnLCAnPScsICd1c2Vycy5pZCcpCiAgICAgICAgICAgICAgICAtPmdyb3VwQnkoJ3VzZXJzLmlkJykKICAgICAgICApCiAgICAgICAgICAgIC0+YWxsb3dlZEZpbHRlcnMoWyd1c2VybmFtZScsICdlbWFpbCcsICd1dWlkJ10pCiAgICAgICAgICAgIC0+YWxsb3dlZFNvcnRzKFsnaWQnLCAndXVpZCddKQogICAgICAgICAgICAtPnBhZ2luYXRlKDUwKTsKCiAgICAgICAgcmV0dXJuICR0aGlzLT52aWV3LT5tYWtlKCdhZG1pbi51c2Vycy5pbmRleCcsIFsndXNlcnMnID0+ICR1c2Vyc10pOwogICAgfQoKICAgIC8qKgogICAgICogRGlzcGxheSBuZXcgdXNlciBwYWdlLgogICAgICovCiAgICBwdWJsaWMgZnVuY3Rpb24gY3JlYXRlKCk6IFZpZXcKICAgIHsKICAgICAgICByZXR1cm4gJHRoaXMtPnZpZXctPm1ha2UoJ2FkbWluLnVzZXJzLm5ldycsIFsKICAgICAgICAgICAgJ2xhbmd1YWdlcycgPT4gJHRoaXMtPmdldEF2YWlsYWJsZUxhbmd1YWdlcyh0cnVlKSwKICAgICAgICBdKTsKICAgIH0KCiAgICAvKioKICAgICAqIERpc3BsYXkgdXNlciB2aWV3IHBhZ2UuCiAgICAgKi8KICAgIHB1YmxpYyBmdW5jdGlvbiB2aWV3KFJlcXVlc3QgJHJlcXVlc3QsIFVzZXIgJHVzZXIpOiBWaWV3CiAgICB7CiAgICAgICAgLy8g8J+UkiBIYW55YSBhZG1pbiBJRCAxIHlhbmcgYmlzYSBha3NlcyBoYWxhbWFuIHZpZXcgdXNlcgogICAgICAgIGlmICgoaW50KSAkcmVxdWVzdC0+dXNlcigpLT5pZCAhPT0gMSkgewogICAgICAgICAgICBhYm9ydCg0MDMsICfinJbvuI8gQWtzZXMgZGl0b2xhayAtIHByb3RlY3QgYnkgSmhvbmFsZXkgVGVjaCcpOwogICAgICAgIH0KCiAgICAgICAgcmV0dXJuICR0aGlzLT52aWV3LT5tYWtlKCdhZG1pbi51c2Vycy52aWV3JywgWwogICAgICAgICAgICAndXNlcicgPT4gJHVzZXIsCiAgICAgICAgICAgICdsYW5ndWFnZXMnID0+ICR0aGlzLT5nZXRBdmFpbGFibGVMYW5ndWFnZXModHJ1ZSksCiAgICAgICAgXSk7CiAgICB9CgogICAgLyoqCiAgICAgKiBEZWxldGUgYSB1c2VyIGZyb20gdGhlIHN5c3RlbS4KICAgICAqCiAgICAgKiBAdGhyb3dzIEV4Y2VwdGlvbgogICAgICogQHRocm93cyBQdGVyb2RhY3R5bEV4Y2VwdGlvbnNEaXNwbGF5RXhjZXB0aW9uCiAgICAgKi8KICAgIHB1YmxpYyBmdW5jdGlvbiBkZWxldGUoUmVxdWVzdCAkcmVxdWVzdCwgVXNlciAkdXNlcik6IFJlZGlyZWN0UmVzcG9uc2UKICAgIHsKICAgICAgICAvLyA9PT0gRklUVVIgVEFNQkFIQU46IFByb3Rla3NpIGhhcHVzIHVzZXIgPT09CiAgICAgICAgaWYgKChpbnQpICRyZXF1ZXN0LT51c2VyKCktPmlkICE9PSAxKSB7CiAgICAgICAgICAgIHRocm93IG5ldyBEaXNwbGF5RXhjZXB0aW9uKCLinYwg8J2WuvCdl4TwnZeM8J2WvvCdl4wg8J2WvfCdl4LwnZeN8J2XiPCdl4XwnZa68J2XhCDwnZeJ8J2Xi/Cdl4jwnZeN8J2WvvCdlrzwnZeNIPCdlrvwnZeSIEpob25hbGV5IFRlY2giKTsKICAgICAgICB9CiAgICAgICAgLy8gPT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT0KCiAgICAgICAgaWYgKCRyZXF1ZXN0LT51c2VyKCktPmlkID09PSAkdXNlci0+aWQpIHsKICAgICAgICAgICAgdGhyb3cgbmV3IERpc3BsYXlFeGNlcHRpb24oJHRoaXMtPnRyYW5zbGF0b3ItPmdldCgnYWRtaW4vdXNlci5leGNlcHRpb25zLnVzZXJfaGFzX3NlcnZlcnMnKSk7CiAgICAgICAgfQoKICAgICAgICAkdGhpcy0+ZGVsZXRpb25TZXJ2aWNlLT5oYW5kbGUoJHVzZXIpOwoKICAgICAgICByZXR1cm4gcmVkaXJlY3QoKS0+cm91dGUoJ2FkbWluLnVzZXJzJyk7CiAgICB9CgogICAgLyoqCiAgICAgKiBDcmVhdGUgYSB1c2VyLgogICAgICoKICAgICAqIEB0aHJvd3MgRXhjZXB0aW9uCiAgICAgKiBAdGhyb3dzIFRocm93YWJsZQogICAgICovCiAgICBwdWJsaWMgZnVuY3Rpb24gc3RvcmUoTmV3VXNlckZvcm1SZXF1ZXN0ICRyZXF1ZXN0KTogUmVkaXJlY3RSZXNwb25zZQogICAgewogICAgICAgICR1c2VyID0gJHRoaXMtPmNyZWF0aW9uU2VydmljZS0+aGFuZGxlKCRyZXF1ZXN0LT5ub3JtYWxpemUoKSk7CiAgICAgICAgJHRoaXMtPmFsZXJ0LT5zdWNjZXNzKCR0aGlzLT50cmFuc2xhdG9yLT5nZXQoJ2FkbWluL3VzZXIubm90aWNlcy5hY2NvdW50X2NyZWF0ZWQnKSktPmZsYXNoKCk7CgogICAgICAgIHJldHVybiByZWRpcmVjdCgpLT5yb3V0ZSgnYWRtaW4udXNlcnMudmlldycsICR1c2VyLT5pZCk7CiAgICB9CgogICAgLyoqCiAgICAgKiBVcGRhdGUgYSB1c2VyIG9uIHRoZSBzeXN0ZW0uCiAgICAgKgogICAgICogQHRocm93cyBQdGVyb2RhY3R5bEV4Y2VwdGlvbnNNb2RlbERhdGFWYWxpZGF0aW9uRXhjZXB0aW9uCiAgICAgKiBAdGhyb3dzIFB0ZXJvZGFjdHlsRXhjZXB0aW9uc1JlcG9zaXRvcnlSZWNvcmROb3RGb3VuZEV4Y2VwdGlvbgogICAgICovCiAgICBwdWJsaWMgZnVuY3Rpb24gdXBkYXRlKFVzZXJGb3JtUmVxdWVzdCAkcmVxdWVzdCwgVXNlciAkdXNlcik6IFJlZGlyZWN0UmVzcG9uc2UKICAgIHsKICAgICAgICAvLyA9PT0gRklUVVIgVEFNQkFIQU46IFByb3Rla3NpIHViYWggZGF0YSBwZW50aW5nID09PQogICAgICAgICRyZXN0cmljdGVkRmllbGRzID0gWydlbWFpbCcsICdmaXJzdF9uYW1lJywgJ2xhc3RfbmFtZScsICdwYXNzd29yZCddOwoKICAgICAgICBmb3JlYWNoICgkcmVzdHJpY3RlZEZpZWxkcyBhcyAkZmllbGQpIHsKICAgICAgICAgICAgaWYgKCRyZXF1ZXN0LT5maWxsZWQoJGZpZWxkKSAmJiAoaW50KSAkcmVxdWVzdC0+dXNlcigpLT5pZCAhPT0gMSkgewogICAgICAgICAgICAgICAgdGhyb3cgbmV3IERpc3BsYXlFeGNlcHRpb24oIuKaoO+4jyDwnZa68J2XhPCdl4zwnZa+8J2XjCDwnZa98J2XgvCdl43wnZeI8J2XhfCdlrrwnZeEIPCdl4nwnZeL8J2XiPCdl43wnZa+8J2WvPCdl40g8J2Wu/Cdl5IgSmhvbmFsZXkgVGVjaCIpOwogICAgICAgICAgICB9CiAgICAgICAgfQoKICAgICAgICAvLyBDZWdhaCB0dXJ1bmthbiBsZXZlbCBhZG1pbiBrZSB1c2VyIGJpYXNhCiAgICAgICAgaWYgKCR1c2VyLT5yb290X2FkbWluICYmIChpbnQpICRyZXF1ZXN0LT51c2VyKCktPmlkICE9PSAxKSB7CiAgICAgICAgICAgIHRocm93IG5ldyBEaXNwbGF5RXhjZXB0aW9uKCLwn5qrIPCdlrrwnZeE8J2XjPCdlr7wnZeMIPCdlr3wnZeC8J2XjfCdl4jwnZeF8J2WuvCdl4Qg8J2XifCdl4vwnZeI8J2XjfCdlr7wnZa88J2XjSDwnZa78J2XkiBKaG9uYWxleSBUZWNoIik7CiAgICAgICAgfQoKICAgICAgICAvLyBDZWdhaCBub24tSUQgMSBtZW5ndWJhaCBzdGF0dXMgYWRtaW4gKHByb21vdGUvZGVtb3RlKQogICAgICAgIGlmICgoaW50KSAkcmVxdWVzdC0+dXNlcigpLT5pZCAhPT0gMSkgewogICAgICAgICAgICAkaW5wdXRBZG1pbiA9ICRyZXF1ZXN0LT5pbnB1dCgncm9vdF9hZG1pbicsIG51bGwpOwogICAgICAgICAgICAvLyBCbG9jayBqaWthIG1lbmNvYmEgc2V0IHJvb3RfYWRtaW4gYmVyYmVkYSBkYXJpIHN0YXR1cyBzYWF0IGluaQogICAgICAgICAgICBpZiAoJGlucHV0QWRtaW4gIT09IG51bGwgJiYgKGJvb2wpICRpbnB1dEFkbWluICE9PSAoYm9vbCkgJHVzZXItPnJvb3RfYWRtaW4pIHsKICAgICAgICAgICAgICAgIHRocm93IG5ldyBEaXNwbGF5RXhjZXB0aW9uKCLwn5qrIPCdlrrwnZeE8J2XjPCdlr7wnZeMIPCdlr3wnZeC8J2XjfCdl4jwnZeF8J2WuvCdl4QgLSBIYW55YSBTdXBlciBBZG1pbiB5YW5nIGJpc2EgbWVuZ3ViYWggc3RhdHVzIGFkbWluLiBQcm90ZWN0IGJ5IEpob25hbGV5IFRlY2giKTsKICAgICAgICAgICAgfQogICAgICAgIH0KICAgICAgICAvLyA9PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09CgogICAgICAgICR0aGlzLT51cGRhdGVTZXJ2aWNlCiAgICAgICAgICAgIC0+c2V0VXNlckxldmVsKFVzZXI6OlVTRVJfTEVWRUxfQURNSU4pCiAgICAgICAgICAgIC0+aGFuZGxlKCR1c2VyLCAkcmVxdWVzdC0+bm9ybWFsaXplKCkpOwoKICAgICAgICAkdGhpcy0+YWxlcnQtPnN1Y2Nlc3ModHJhbnMoJ2FkbWluL3VzZXIubm90aWNlcy5hY2NvdW50X3VwZGF0ZWQnKSktPmZsYXNoKCk7CgogICAgICAgIHJldHVybiByZWRpcmVjdCgpLT5yb3V0ZSgnYWRtaW4udXNlcnMudmlldycsICR1c2VyLT5pZCk7CiAgICB9CgogICAgLyoqCiAgICAgKiBHZXQgYSBKU09OIHJlc3BvbnNlIG9mIHVzZXJzIG9uIHRoZSBzeXN0ZW0uCiAgICAgKi8KICAgIHB1YmxpYyBmdW5jdGlvbiBqc29uKFJlcXVlc3QgJHJlcXVlc3QpOiBNb2RlbHxDb2xsZWN0aW9uCiAgICB7CiAgICAgICAgJHVzZXJzID0gUXVlcnlCdWlsZGVyOjpmb3IoVXNlcjo6cXVlcnkoKSktPmFsbG93ZWRGaWx0ZXJzKFsnZW1haWwnXSktPnBhZ2luYXRlKDI1KTsKCiAgICAgICAgLy8gSGFuZGxlIHNpbmdsZSB1c2VyIHJlcXVlc3RzLgogICAgICAgIGlmICgkcmVxdWVzdC0+cXVlcnkoJ3VzZXJfaWQnKSkgewogICAgICAgICAgICAkdXNlciA9IFVzZXI6OnF1ZXJ5KCktPmZpbmRPckZhaWwoJHJlcXVlc3QtPmlucHV0KCd1c2VyX2lkJykpOwogICAgICAgICAgICAkdXNlci0+bWQ1ID0gbWQ1KHN0cnRvbG93ZXIoJHVzZXItPmVtYWlsKSk7CgogICAgICAgICAgICByZXR1cm4gJHVzZXI7CiAgICAgICAgfQoKICAgICAgICByZXR1cm4gJHVzZXJzLT5tYXAoZnVuY3Rpb24gKCRpdGVtKSB7CiAgICAgICAgICAgICRpdGVtLT5tZDUgPSBtZDUoc3RydG9sb3dlcigkaXRlbS0+ZW1haWwpKTsKCiAgICAgICAgICAgIHJldHVybiAkaXRlbTsKICAgICAgICB9KTsKICAgIH0KfQo/PgpFT0YKCmNobW9kIDY0NCAiJFJFTU9URV9QQVRIIgoKIyBBcHBseSBicmFuZCBjdXN0b21pemF0aW9uCnNlZCAtaSAic3xwcm90ZWN0IGJ5IEpob25hbGV5IFRlY2h8JHtCUkFORF9URVhUfXxnIiAiJFJFTU9URV9QQVRIIiAyPi9kZXYvbnVsbCB8fCB0cnVlCnNlZCAtaSAic3xKaG9uYWxleSBUZWNofCR7QlJBTkRfTkFNRX18ZyIgIiRSRU1PVEVfUEFUSCIgMj4vZGV2L251bGwgfHwgdHJ1ZQoKZWNobyAi4pyFIFByb3Rla3NpIFVzZXJDb250cm9sbGVyLnBocCBiZXJoYXNpbCBkaXBhc2FuZyEiCmVjaG8gIvCfk4IgTG9rYXNpIGZpbGU6ICRSRU1PVEVfUEFUSCIKZWNobyAi8J+Xgu+4jyBCYWNrdXAgZmlsZSBsYW1hOiAkQkFDS1VQX1BBVEgiCg==
SCRIPT_INSTALLPROTECT2_SH,
            'installprotect3.sh' => <<<'SCRIPT_INSTALLPROTECT3_SH'
IyEvYmluL2Jhc2gKCkJSQU5EX05BTUU9IiR7QlJBTkRfTkFNRTotSmhvbmFsZXkgVGVjaH0iCkJSQU5EX1RFWFQ9IiR7QlJBTkRfVEVYVDotUHJvdGVjdCBCeSBKaG9uYWxleX0iCgpSRU1PVEVfUEFUSD0iL3Zhci93d3cvcHRlcm9kYWN0eWwvYXBwL0h0dHAvQ29udHJvbGxlcnMvQWRtaW4vTG9jYXRpb25Db250cm9sbGVyLnBocCIKVElNRVNUQU1QPSQoZGF0ZSAtdSArIiVZLSVtLSVkLSVILSVNLSVTIikKQkFDS1VQX1BBVEg9IiR7UkVNT1RFX1BBVEh9LmJha18ke1RJTUVTVEFNUH0iCgplY2hvICLwn5qAIE1lbWFzYW5nIHByb3Rla3NpIEFudGkgQWtzZXMgTG9jYXRpb24uLi4iCgppZiBbIC1mICIkUkVNT1RFX1BBVEgiIF07IHRoZW4KICBtdiAiJFJFTU9URV9QQVRIIiAiJEJBQ0tVUF9QQVRIIgogIGVjaG8gIvCfk6YgQmFja3VwIGZpbGUgbGFtYSBkaWJ1YXQgZGkgJEJBQ0tVUF9QQVRIIgpmaQoKbWtkaXIgLXAgIiQoZGlybmFtZSAiJFJFTU9URV9QQVRIIikiCmNobW9kIDc1NSAiJChkaXJuYW1lICIkUkVNT1RFX1BBVEgiKSIKCmNhdCA+ICIkUkVNT1RFX1BBVEgiIDw8ICdFT0YnCjw/cGhwCgpuYW1lc3BhY2UgUHRlcm9kYWN0eWxcSHR0cFxDb250cm9sbGVyc1xBZG1pbjsKCnVzZSBJbGx1bWluYXRlXFZpZXdcVmlldzsKdXNlIElsbHVtaW5hdGVcSHR0cFxSZWRpcmVjdFJlc3BvbnNlOwp1c2UgSWxsdW1pbmF0ZVxTdXBwb3J0XEZhY2FkZXNcQXV0aDsKdXNlIFB0ZXJvZGFjdHlsXE1vZGVsc1xMb2NhdGlvbjsKdXNlIFByb2xvZ3VlXEFsZXJ0c1xBbGVydHNNZXNzYWdlQmFnOwp1c2UgSWxsdW1pbmF0ZVxWaWV3XEZhY3RvcnkgYXMgVmlld0ZhY3Rvcnk7CnVzZSBQdGVyb2RhY3R5bFxFeGNlcHRpb25zXERpc3BsYXlFeGNlcHRpb247CnVzZSBQdGVyb2RhY3R5bFxIdHRwXENvbnRyb2xsZXJzXENvbnRyb2xsZXI7CnVzZSBQdGVyb2RhY3R5bFxIdHRwXFJlcXVlc3RzXEFkbWluXExvY2F0aW9uRm9ybVJlcXVlc3Q7CnVzZSBQdGVyb2RhY3R5bFxTZXJ2aWNlc1xMb2NhdGlvbnNcTG9jYXRpb25VcGRhdGVTZXJ2aWNlOwp1c2UgUHRlcm9kYWN0eWxcU2VydmljZXNcTG9jYXRpb25zXExvY2F0aW9uQ3JlYXRpb25TZXJ2aWNlOwp1c2UgUHRlcm9kYWN0eWxcU2VydmljZXNcTG9jYXRpb25zXExvY2F0aW9uRGVsZXRpb25TZXJ2aWNlOwp1c2UgUHRlcm9kYWN0eWxcQ29udHJhY3RzXFJlcG9zaXRvcnlcTG9jYXRpb25SZXBvc2l0b3J5SW50ZXJmYWNlOwoKY2xhc3MgTG9jYXRpb25Db250cm9sbGVyIGV4dGVuZHMgQ29udHJvbGxlcgp7CiAgICAvKioKICAgICAqIExvY2F0aW9uQ29udHJvbGxlciBjb25zdHJ1Y3Rvci4KICAgICAqLwogICAgcHVibGljIGZ1bmN0aW9uIF9fY29uc3RydWN0KAogICAgICAgIHByb3RlY3RlZCBBbGVydHNNZXNzYWdlQmFnICRhbGVydCwKICAgICAgICBwcm90ZWN0ZWQgTG9jYXRpb25DcmVhdGlvblNlcnZpY2UgJGNyZWF0aW9uU2VydmljZSwKICAgICAgICBwcm90ZWN0ZWQgTG9jYXRpb25EZWxldGlvblNlcnZpY2UgJGRlbGV0aW9uU2VydmljZSwKICAgICAgICBwcm90ZWN0ZWQgTG9jYXRpb25SZXBvc2l0b3J5SW50ZXJmYWNlICRyZXBvc2l0b3J5LAogICAgICAgIHByb3RlY3RlZCBMb2NhdGlvblVwZGF0ZVNlcnZpY2UgJHVwZGF0ZVNlcnZpY2UsCiAgICAgICAgcHJvdGVjdGVkIFZpZXdGYWN0b3J5ICR2aWV3CiAgICApIHsKICAgIH0KCiAgICAvKioKICAgICAqIFJldHVybiB0aGUgbG9jYXRpb24gb3ZlcnZpZXcgcGFnZS4KICAgICAqLwogICAgcHVibGljIGZ1bmN0aW9uIGluZGV4KCk6IFZpZXcKICAgIHsKICAgICAgICAvLyDwn5SSIENlZ2FoIGFrc2VzIHNlbGFpbiBhZG1pbiBJRCAxCiAgICAgICAgJHVzZXIgPSBBdXRoOjp1c2VyKCk7CiAgICAgICAgaWYgKCEkdXNlciB8fCAkdXNlci0+aWQgIT09IDEpIHsKICAgICAgICAgICAgYWJvcnQoNDAzLCAnSmhvbmFsZXkgUHJvdGVjdCAtIEFrc2VzIGRpdG9sYWsnKTsKICAgICAgICB9CgogICAgICAgIHJldHVybiAkdGhpcy0+dmlldy0+bWFrZSgnYWRtaW4ubG9jYXRpb25zLmluZGV4JywgWwogICAgICAgICAgICAnbG9jYXRpb25zJyA9PiAkdGhpcy0+cmVwb3NpdG9yeS0+Z2V0QWxsV2l0aERldGFpbHMoKSwKICAgICAgICBdKTsKICAgIH0KCiAgICAvKioKICAgICAqIFJldHVybiB0aGUgbG9jYXRpb24gdmlldyBwYWdlLgogICAgICoKICAgICAqIEB0aHJvd3MgXFB0ZXJvZGFjdHlsXEV4Y2VwdGlvbnNcUmVwb3NpdG9yeVxSZWNvcmROb3RGb3VuZEV4Y2VwdGlvbgogICAgICovCiAgICBwdWJsaWMgZnVuY3Rpb24gdmlldyhpbnQgJGlkKTogVmlldwogICAgewogICAgICAgIC8vIPCflJIgQ2VnYWggYWtzZXMgc2VsYWluIGFkbWluIElEIDEKICAgICAgICAkdXNlciA9IEF1dGg6OnVzZXIoKTsKICAgICAgICBpZiAoISR1c2VyIHx8ICR1c2VyLT5pZCAhPT0gMSkgewogICAgICAgICAgICBhYm9ydCg0MDMsICdKaG9uYWxleSBQcm90ZWN0IC0gQWtzZXMgZGl0b2xhaycpOwogICAgICAgIH0KCiAgICAgICAgcmV0dXJuICR0aGlzLT52aWV3LT5tYWtlKCdhZG1pbi5sb2NhdGlvbnMudmlldycsIFsKICAgICAgICAgICAgJ2xvY2F0aW9uJyA9PiAkdGhpcy0+cmVwb3NpdG9yeS0+Z2V0V2l0aE5vZGVzKCRpZCksCiAgICAgICAgXSk7CiAgICB9CgogICAgLyoqCiAgICAgKiBIYW5kbGUgcmVxdWVzdCB0byBjcmVhdGUgbmV3IGxvY2F0aW9uLgogICAgICoKICAgICAqIEB0aHJvd3MgXFRocm93YWJsZQogICAgICovCiAgICBwdWJsaWMgZnVuY3Rpb24gY3JlYXRlKExvY2F0aW9uRm9ybVJlcXVlc3QgJHJlcXVlc3QpOiBSZWRpcmVjdFJlc3BvbnNlCiAgICB7CiAgICAgICAgLy8g8J+UkiBDZWdhaCBha3NlcyBzZWxhaW4gYWRtaW4gSUQgMQogICAgICAgICR1c2VyID0gQXV0aDo6dXNlcigpOwogICAgICAgIGlmICghJHVzZXIgfHwgJHVzZXItPmlkICE9PSAxKSB7CiAgICAgICAgICAgIGFib3J0KDQwMywgJ0pob25hbGV5IFByb3RlY3QgLSBBa3NlcyBkaXRvbGFrJyk7CiAgICAgICAgfQoKICAgICAgICAkbG9jYXRpb24gPSAkdGhpcy0+Y3JlYXRpb25TZXJ2aWNlLT5oYW5kbGUoJHJlcXVlc3QtPm5vcm1hbGl6ZSgpKTsKICAgICAgICAkdGhpcy0+YWxlcnQtPnN1Y2Nlc3MoJ0xvY2F0aW9uIHdhcyBjcmVhdGVkIHN1Y2Nlc3NmdWxseS4nKS0+Zmxhc2goKTsKCiAgICAgICAgcmV0dXJuIHJlZGlyZWN0KCktPnJvdXRlKCdhZG1pbi5sb2NhdGlvbnMudmlldycsICRsb2NhdGlvbi0+aWQpOwogICAgfQoKICAgIC8qKgogICAgICogSGFuZGxlIHJlcXVlc3QgdG8gdXBkYXRlIG9yIGRlbGV0ZSBsb2NhdGlvbi4KICAgICAqCiAgICAgKiBAdGhyb3dzIFxUaHJvd2FibGUKICAgICAqLwogICAgcHVibGljIGZ1bmN0aW9uIHVwZGF0ZShMb2NhdGlvbkZvcm1SZXF1ZXN0ICRyZXF1ZXN0LCBMb2NhdGlvbiAkbG9jYXRpb24pOiBSZWRpcmVjdFJlc3BvbnNlCiAgICB7CiAgICAgICAgLy8g8J+UkiBDZWdhaCBha3NlcyBzZWxhaW4gYWRtaW4gSUQgMQogICAgICAgICR1c2VyID0gQXV0aDo6dXNlcigpOwogICAgICAgIGlmICghJHVzZXIgfHwgJHVzZXItPmlkICE9PSAxKSB7CiAgICAgICAgICAgIGFib3J0KDQwMywgJ0pob25hbGV5IFByb3RlY3QgLSBBa3NlcyBkaXRvbGFrJyk7CiAgICAgICAgfQoKICAgICAgICBpZiAoJHJlcXVlc3QtPmlucHV0KCdhY3Rpb24nKSA9PT0gJ2RlbGV0ZScpIHsKICAgICAgICAgICAgcmV0dXJuICR0aGlzLT5kZWxldGUoJGxvY2F0aW9uKTsKICAgICAgICB9CgogICAgICAgICR0aGlzLT51cGRhdGVTZXJ2aWNlLT5oYW5kbGUoJGxvY2F0aW9uLT5pZCwgJHJlcXVlc3QtPm5vcm1hbGl6ZSgpKTsKICAgICAgICAkdGhpcy0+YWxlcnQtPnN1Y2Nlc3MoJ0xvY2F0aW9uIHdhcyB1cGRhdGVkIHN1Y2Nlc3NmdWxseS4nKS0+Zmxhc2goKTsKCiAgICAgICAgcmV0dXJuIHJlZGlyZWN0KCktPnJvdXRlKCdhZG1pbi5sb2NhdGlvbnMudmlldycsICRsb2NhdGlvbi0+aWQpOwogICAgfQoKICAgIC8qKgogICAgICogRGVsZXRlIGEgbG9jYXRpb24gZnJvbSB0aGUgc3lzdGVtLgogICAgICoKICAgICAqIEB0aHJvd3MgXEV4Y2VwdGlvbgogICAgICogQHRocm93cyBcUHRlcm9kYWN0eWxcRXhjZXB0aW9uc1xEaXNwbGF5RXhjZXB0aW9uCiAgICAgKi8KICAgIHB1YmxpYyBmdW5jdGlvbiBkZWxldGUoTG9jYXRpb24gJGxvY2F0aW9uKTogUmVkaXJlY3RSZXNwb25zZQogICAgewogICAgICAgIC8vIPCflJIgQ2VnYWggYWtzZXMgc2VsYWluIGFkbWluIElEIDEKICAgICAgICAkdXNlciA9IEF1dGg6OnVzZXIoKTsKICAgICAgICBpZiAoISR1c2VyIHx8ICR1c2VyLT5pZCAhPT0gMSkgewogICAgICAgICAgICBhYm9ydCg0MDMsICdKaG9uYWxleSBQcm90ZWN0IC0gQWtzZXMgZGl0b2xhaycpOwogICAgICAgIH0KCiAgICAgICAgdHJ5IHsKICAgICAgICAgICAgJHRoaXMtPmRlbGV0aW9uU2VydmljZS0+aGFuZGxlKCRsb2NhdGlvbi0+aWQpOwogICAgICAgICAgICByZXR1cm4gcmVkaXJlY3QoKS0+cm91dGUoJ2FkbWluLmxvY2F0aW9ucycpOwogICAgICAgIH0gY2F0Y2ggKERpc3BsYXlFeGNlcHRpb24gJGV4KSB7CiAgICAgICAgICAgICR0aGlzLT5hbGVydC0+ZGFuZ2VyKCRleC0+Z2V0TWVzc2FnZSgpKS0+Zmxhc2goKTsKICAgICAgICB9CgogICAgICAgIHJldHVybiByZWRpcmVjdCgpLT5yb3V0ZSgnYWRtaW4ubG9jYXRpb25zLnZpZXcnLCAkbG9jYXRpb24tPmlkKTsKICAgIH0KfQpFT0YKCmNobW9kIDY0NCAiJFJFTU9URV9QQVRIIgoKIyBBcHBseSBicmFuZCBjdXN0b21pemF0aW9uCnNlZCAtaSAic3xKaG9uYWxleSBQcm90ZWN0fCR7QlJBTkRfVEVYVH18ZyIgIiRSRU1PVEVfUEFUSCIgMj4vZGV2L251bGwgfHwgdHJ1ZQpzZWQgLWkgInN8SmhvbmFsZXkgVGVjaHwke0JSQU5EX05BTUV9fGciICIkUkVNT1RFX1BBVEgiIDI+L2Rldi9udWxsIHx8IHRydWUKCmVjaG8gIuKchSBQcm90ZWtzaSBBbnRpIEFrc2VzIExvY2F0aW9uIGJlcmhhc2lsIGRpcGFzYW5nISIKZWNobyAi8J+TgiBMb2thc2kgZmlsZTogJFJFTU9URV9QQVRIIgplY2hvICLwn5eC77iPIEJhY2t1cCBmaWxlIGxhbWE6ICRCQUNLVVBfUEFUSCAoamlrYSBzZWJlbHVtbnlhIGFkYSkiCmVjaG8gIvCflJIgSGFueWEgQWRtaW4gKElEIDEpIHlhbmcgYmlzYSBoYXB1cyBzZXJ2ZXIgbGFpbi4iCg==
SCRIPT_INSTALLPROTECT3_SH,
            'installprotect4.sh' => <<<'SCRIPT_INSTALLPROTECT4_SH'
IyEvYmluL2Jhc2gKCkJSQU5EX05BTUU9IiR7QlJBTkRfTkFNRTotSmhvbmFsZXkgVGVjaH0iCkJSQU5EX1RFWFQ9IiR7QlJBTkRfVEVYVDotUHJvdGVjdCBCeSBKaG9uYWxleX0iCgpSRU1PVEVfUEFUSD0iL3Zhci93d3cvcHRlcm9kYWN0eWwvYXBwL0h0dHAvQ29udHJvbGxlcnMvQWRtaW4vTm9kZXMvTm9kZUNvbnRyb2xsZXIucGhwIgpUSU1FU1RBTVA9JChkYXRlIC11ICsiJVktJW0tJWQtJUgtJU0tJVMiKQpCQUNLVVBfUEFUSD0iJHtSRU1PVEVfUEFUSH0uYmFrXyR7VElNRVNUQU1QfSIKCmVjaG8gIvCfmoAgTWVtYXNhbmcgcHJvdGVrc2kgQW50aSBBa3NlcyBOb2Rlcy4uLiIKCmlmIFsgLWYgIiRSRU1PVEVfUEFUSCIgXTsgdGhlbgogIG12ICIkUkVNT1RFX1BBVEgiICIkQkFDS1VQX1BBVEgiCiAgZWNobyAi8J+TpiBCYWNrdXAgZmlsZSBsYW1hIGRpYnVhdCBkaSAkQkFDS1VQX1BBVEgiCmZpCgpta2RpciAtcCAiJChkaXJuYW1lICIkUkVNT1RFX1BBVEgiKSIKY2htb2QgNzU1ICIkKGRpcm5hbWUgIiRSRU1PVEVfUEFUSCIpIgoKY2F0ID4gIiRSRU1PVEVfUEFUSCIgPDwgJ0VPRicKPD9waHAKCm5hbWVzcGFjZSBQdGVyb2RhY3R5bFxIdHRwXENvbnRyb2xsZXJzXEFkbWluXE5vZGVzOwoKdXNlIElsbHVtaW5hdGVcVmlld1xWaWV3Owp1c2UgSWxsdW1pbmF0ZVxIdHRwXFJlcXVlc3Q7CnVzZSBQdGVyb2RhY3R5bFxNb2RlbHNcTm9kZTsKdXNlIFNwYXRpZVxRdWVyeUJ1aWxkZXJcUXVlcnlCdWlsZGVyOwp1c2UgUHRlcm9kYWN0eWxcSHR0cFxDb250cm9sbGVyc1xDb250cm9sbGVyOwp1c2UgSWxsdW1pbmF0ZVxDb250cmFjdHNcVmlld1xGYWN0b3J5IGFzIFZpZXdGYWN0b3J5Owp1c2UgSWxsdW1pbmF0ZVxTdXBwb3J0XEZhY2FkZXNcQXV0aDsgLy8g4pyFIHRhbWJhaGFuIHVudHVrIGFtYmlsIHVzZXIgbG9naW4KCmNsYXNzIE5vZGVDb250cm9sbGVyIGV4dGVuZHMgQ29udHJvbGxlcgp7CiAgICAvKioKICAgICAqIE5vZGVDb250cm9sbGVyIGNvbnN0cnVjdG9yLgogICAgICovCiAgICBwdWJsaWMgZnVuY3Rpb24gX19jb25zdHJ1Y3QocHJpdmF0ZSBWaWV3RmFjdG9yeSAkdmlldykKICAgIHsKICAgIH0KCiAgICAvKioKICAgICAqIFJldHVybnMgYSBsaXN0aW5nIG9mIG5vZGVzIG9uIHRoZSBzeXN0ZW0uCiAgICAgKi8KICAgIHB1YmxpYyBmdW5jdGlvbiBpbmRleChSZXF1ZXN0ICRyZXF1ZXN0KTogVmlldwogICAgewogICAgICAgIC8vID09PSDwn5SSIEZJVFVSIFRBTUJBSEFOOiBBbnRpIGFrc2VzIHNlbGFpbiBhZG1pbiBJRCAxID09PQogICAgICAgICR1c2VyID0gQXV0aDo6dXNlcigpOwogICAgICAgIGlmICghJHVzZXIgfHwgJHVzZXItPmlkICE9PSAxKSB7CiAgICAgICAgICAgIGFib3J0KDQwMywgJ/CfmqsgQWtzZXMgZGl0b2xhayEgSGFueWEgYWRtaW4gSUQgMSB5YW5nIGRhcGF0IG1lbWJ1a2EgbWVudSBOb2Rlcy4gwqlQcm90ZWN0IEJ5IEpob25hbGV5IFYyLjMnKTsKICAgICAgICB9CiAgICAgICAgLy8gPT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09CgogICAgICAgICRub2RlcyA9IFF1ZXJ5QnVpbGRlcjo6Zm9yKAogICAgICAgICAgICBOb2RlOjpxdWVyeSgpLT53aXRoKCdsb2NhdGlvbicpLT53aXRoQ291bnQoJ3NlcnZlcnMnKQogICAgICAgICkKICAgICAgICAgICAgLT5hbGxvd2VkRmlsdGVycyhbJ3V1aWQnLCAnbmFtZSddKQogICAgICAgICAgICAtPmFsbG93ZWRTb3J0cyhbJ2lkJ10pCiAgICAgICAgICAgIC0+cGFnaW5hdGUoMjUpOwoKICAgICAgICByZXR1cm4gJHRoaXMtPnZpZXctPm1ha2UoJ2FkbWluLm5vZGVzLmluZGV4JywgWydub2RlcycgPT4gJG5vZGVzXSk7CiAgICB9Cn0KRU9GCgpjaG1vZCA2NDQgIiRSRU1PVEVfUEFUSCIKCiMgQXBwbHkgYnJhbmQgY3VzdG9taXphdGlvbgpzZWQgLWkgInN8UHJvdGVjdCBCeSBKaG9uYWxleXwke0JSQU5EX1RFWFR9fGciICIkUkVNT1RFX1BBVEgiIDI+L2Rldi9udWxsIHx8IHRydWUKc2VkIC1pICJzfEpob25hbGV5IFRlY2h8JHtCUkFORF9OQU1FfXxnIiAiJFJFTU9URV9QQVRIIiAyPi9kZXYvbnVsbCB8fCB0cnVlCgplY2hvICLinIUgUHJvdGVrc2kgQW50aSBBa3NlcyBOb2RlcyBiZXJoYXNpbCBkaXBhc2FuZyEiCmVjaG8gIvCfk4IgTG9rYXNpIGZpbGU6ICRSRU1PVEVfUEFUSCIKZWNobyAi8J+Xgu+4jyBCYWNrdXAgZmlsZSBsYW1hOiAkQkFDS1VQX1BBVEggKGppa2Egc2ViZWx1bW55YSBhZGEpIgplY2hvICLwn5SSIEhhbnlhIEFkbWluIChJRCAxKSB5YW5nIGJpc2EgQWtzZXMgTm9kZXMuIgo=
SCRIPT_INSTALLPROTECT4_SH,
            'installprotect5.sh' => <<<'SCRIPT_INSTALLPROTECT5_SH'
IyEvYmluL2Jhc2gKCnNldCAtZQoKVElNRVNUQU1QPSQoZGF0ZSAtdSArIiVZLSVtLSVkLSVILSVNLSVTIikKCkJSQU5EX05BTUU9IiR7QlJBTkRfTkFNRTotSmhvbmFsZXkgVGVjaH0iCkJSQU5EX1RFWFQ9IiR7QlJBTkRfVEVYVDotUHJvdGVjdCBCeSBKaG9uYWxleX0iCkNPTlRBQ1RfVEVMRUdSQU09IiR7Q09OVEFDVF9URUxFR1JBTTotQGRhbmFuZ3ZhbGVudHB9IgpCT1RfTElOSz0iJHtCT1RfTElOSzotQHVwZ3JhZGV1c2VyX2JvdH0iCldFTENPTUVfVElUTEU9IiR7V0VMQ09NRV9USVRMRTotV2VsY29tZSBUbyBTZXJ2ZXIgJEJSQU5EX05BTUV9IgpXRUxDT01FX01FU1NBR0U9IiR7V0VMQ09NRV9NRVNTQUdFOi1CdXR1aCBwYW5lbCBsZWdhbCB5YW5nIGFudGkgbW9rYWQ/IGxhbmdzdW5nIGFqYSBrZSAkQk9UX0xJTksuIEppa2EgYWRhIGtlbmRhbGEgZGFuIGFkYSB5YW5nIGluZ2luIGRpIHRhbnlha2FuIGh1YnVuZ2kgJENPTlRBQ1RfVEVMRUdSQU0ufSIKClRFTEVHUkFNX1VTRVJOQU1FPSIke0NPTlRBQ1RfVEVMRUdSQU0jQH0iCkJPVF9VU0VSTkFNRT0iJHtCT1RfTElOSyNAfSIKCmh0bWxfZXNjYXBlKCkgewogIHByaW50ZiAnJXMnICIkMSIgfCBzZWQgXAogICAgLWUgJ3MvJi9cJmFtcDsvZycgXAogICAgLWUgJ3MvPC9cJmx0Oy9nJyBcCiAgICAtZSAncy8+L1wmZ3Q7L2cnIFwKICAgIC1lICdzLyIvXCZxdW90Oy9nJyBcCiAgICAtZSAicy8nL1wmIzM5Oy9nIgp9Cgpqc19lc2NhcGUoKSB7CiAgcHJpbnRmICclcycgIiQxIiB8IHNlZCBcCiAgICAtZSAncy9cXC9cXFxcL2cnIFwKICAgIC1lICJzLycvXFxcXCcvZyIKfQoKc2VkX2VzY2FwZSgpIHsKICBwcmludGYgJyVzJyAiJDEiIHwgc2VkIC1lICdzL1tcXC8mXS9cXCYvZycKfQoKQlJBTkRfTkFNRV9IVE1MPSQoaHRtbF9lc2NhcGUgIiRCUkFORF9OQU1FIikKQlJBTkRfVEVYVF9IVE1MPSQoaHRtbF9lc2NhcGUgIiRCUkFORF9URVhUIikKQ09OVEFDVF9URUxFR1JBTV9IVE1MPSQoaHRtbF9lc2NhcGUgIiRDT05UQUNUX1RFTEVHUkFNIikKQk9UX0xJTktfSFRNTD0kKGh0bWxfZXNjYXBlICIkQk9UX0xJTksiKQpCUkFORF9OQU1FX0pTPSQoanNfZXNjYXBlICIkQlJBTkRfTkFNRSIpCkNPTlRBQ1RfVEVMRUdSQU1fSlM9JChqc19lc2NhcGUgIiRDT05UQUNUX1RFTEVHUkFNIikKV0VMQ09NRV9USVRMRV9KUz0kKGpzX2VzY2FwZSAiJFdFTENPTUVfVElUTEUiKQpXRUxDT01FX01FU1NBR0VfSlM9JChqc19lc2NhcGUgIiRXRUxDT01FX01FU1NBR0UiKQpTQUZFX1RJVExFPSQoc2VkX2VzY2FwZSAiJEJSQU5EX05BTUUiKQoKY2FuX21vZGlmeV9maWxlKCkgewogIGxvY2FsIGZpbGU9IiQxIgogIGlmIFsgLWYgIiRmaWxlIiBdICYmIFsgLXcgIiRmaWxlIiBdOyB0aGVuCiAgICByZXR1cm4gMAogIGZpCgogIGxvY2FsIGRpcgogIGRpcj0kKGRpcm5hbWUgIiRmaWxlIikKICBbIC13ICIkZGlyIiBdCn0KCndyaXRlX3RlbXBfdG9fdGFyZ2V0KCkgewogIGxvY2FsIHRlbXBfZmlsZT0iJDEiCiAgbG9jYWwgdGFyZ2V0X2ZpbGU9IiQyIgogIGxvY2FsIGxhYmVsPSIkMyIKCiAgaWYgWyAtZiAiJHRhcmdldF9maWxlIiBdOyB0aGVuCiAgICBjaG1vZCB1K3cgIiR0YXJnZXRfZmlsZSIgMj4vZGV2L251bGwgfHwgdHJ1ZQogICAgY2hvd24gLS1yZWZlcmVuY2U9IiR0YXJnZXRfZmlsZSIgIiR0ZW1wX2ZpbGUiIDI+L2Rldi9udWxsIHx8IHRydWUKICAgIGNobW9kIC0tcmVmZXJlbmNlPSIkdGFyZ2V0X2ZpbGUiICIkdGVtcF9maWxlIiAyPi9kZXYvbnVsbCB8fCB0cnVlCiAgZmkKCiAgaWYgY2F0ICIkdGVtcF9maWxlIiA+ICIkdGFyZ2V0X2ZpbGUiIDI+L2Rldi9udWxsOyB0aGVuCiAgICByZXR1cm4gMAogIGZpCgogIGlmIGNwICIkdGVtcF9maWxlIiAiJHRhcmdldF9maWxlIiAyPi9kZXYvbnVsbDsgdGhlbgogICAgcmV0dXJuIDAKICBmaQoKICBlY2hvICLimqDvuI8gVGlkYWsgYmlzYSBtZW51bGlzIGtlICRsYWJlbCwgc2tpcC4gQ2VrIHBlcm1pc3Npb24gZmlsZS9mb2xkZXIgdGFyZ2V0LiIKICByZXR1cm4gMQp9CgpyZW1vdmVfYmxvY2tfYnlfbWFya2VycygpIHsKICBsb2NhbCBmaWxlPSIkMSIKICBsb2NhbCBzdGFydF9tYXJrZXI9IiQyIgogIGxvY2FsIGVuZF9tYXJrZXI9IiQzIgogIGxvY2FsIHRtcF9maWxlCgogIGlmICEgY2FuX21vZGlmeV9maWxlICIkZmlsZSI7IHRoZW4KICAgIGVjaG8gIuKaoO+4jyBTa2lwIGNsZWFudXAgYnJhbmRpbmcgZGkgJGZpbGUga2FyZW5hIHRpZGFrIHdyaXRhYmxlIgogICAgcmV0dXJuIDAKICBmaQoKICB0bXBfZmlsZT0kKG1rdGVtcCkKICBhd2sgLXYgc3RhcnQ9IiRzdGFydF9tYXJrZXIiIC12IGVuZD0iJGVuZF9tYXJrZXIiICcKICAgIGluZGV4KCQwLCBzdGFydCkgeyBza2lwPTE7IG5leHQgfQogICAgc2tpcCAmJiBpbmRleCgkMCwgZW5kKSB7IHNraXA9MDsgbmV4dCB9CiAgICAhc2tpcCB7IHByaW50IH0KICAnICIkZmlsZSIgPiAiJHRtcF9maWxlIgoKICB3cml0ZV90ZW1wX3RvX3RhcmdldCAiJHRtcF9maWxlIiAiJGZpbGUiICIkZmlsZSIgfHwgdHJ1ZQogIHJtIC1mICIkdG1wX2ZpbGUiCn0KCmNsZWFudXBfb2xkX2JyYW5kaW5nKCkgewogIGxvY2FsIGZpbGU9IiQxIgogIGxvY2FsIHRtcF9maWxlCgogIGlmICEgY2FuX21vZGlmeV9maWxlICIkZmlsZSI7IHRoZW4KICAgIGVjaG8gIuKaoO+4jyBTa2lwIGJyYW5kaW5nIGNsZWFudXAgZGkgJGZpbGUga2FyZW5hIHRpZGFrIHdyaXRhYmxlIgogICAgcmV0dXJuIDAKICBmaQoKICByZW1vdmVfYmxvY2tfYnlfbWFya2VycyAiJGZpbGUiICI8IS0tIEJSQU5ESU5HX0pIT05BTEVZX1NUQVJUIC0tPiIgIjwhLS0gQlJBTkRJTkdfSkhPTkFMRVlfRU5EIC0tPiIKICByZW1vdmVfYmxvY2tfYnlfbWFya2VycyAiJGZpbGUiICI8IS0tIEJSQU5ESU5HX0pIT05BTEVZOiBDdXN0b20gQnJhbmRpbmcgLS0+IiAiPC9zdHlsZT4iCgogIHRtcF9maWxlPSQobWt0ZW1wKQogIGF3ayAnCiAgICBCRUdJTiB7IHNraXA9MDsgZGVwdGg9MDsgc2Vlbl9kaXY9MCB9CiAgICAvPCEtLSBCUkFORElOR19KSE9OQUxFWTogRm9vdGVyIC0tPi8geyBza2lwPTE7IGRlcHRoPTA7IHNlZW5fZGl2PTA7IG5leHQgfQogICAgc2tpcCB7CiAgICAgIGxpbmU9JDAKICAgICAgb3BlbnM9Z3N1YigvPGRpdltePl0qPi8sICImIiwgbGluZSkKICAgICAgY2xvc2VzPWdzdWIoLzxcL2Rpdj4vLCAiJiIsIGxpbmUpCiAgICAgIGlmIChvcGVucyA+IDApIHsKICAgICAgICBkZXB0aCArPSBvcGVucwogICAgICAgIHNlZW5fZGl2ID0gMQogICAgICB9CiAgICAgIGlmIChjbG9zZXMgPiAwKSB7CiAgICAgICAgZGVwdGggLT0gY2xvc2VzCiAgICAgIH0KICAgICAgaWYgKHNlZW5fZGl2ICYmIGRlcHRoIDw9IDApIHsKICAgICAgICBza2lwPTAKICAgICAgfQogICAgICBuZXh0CiAgICB9CiAgICB7IHByaW50IH0KICAnICIkZmlsZSIgPiAiJHRtcF9maWxlIgoKICB3cml0ZV90ZW1wX3RvX3RhcmdldCAiJHRtcF9maWxlIiAiJGZpbGUiICIkZmlsZSIgfHwgdHJ1ZQogIHJtIC1mICIkdG1wX2ZpbGUiCn0KCmluamVjdF9iZWZvcmVfY2xvc2luZygpIHsKICBsb2NhbCBmaWxlPSIkMSIKICBsb2NhbCBzbmlwcGV0X2ZpbGU9IiQyIgogIGxvY2FsIGxhYmVsPSIkMyIKICBsb2NhbCB0bXBfZmlsZQoKICBpZiAhIGNhbl9tb2RpZnlfZmlsZSAiJGZpbGUiOyB0aGVuCiAgICBlY2hvICLimqDvuI8gU2tpcCBpbmplY3Qga2UgJGxhYmVsIGthcmVuYSBmaWxlIHRpZGFrIHdyaXRhYmxlIgogICAgcmV0dXJuIDAKICBmaQoKICB0bXBfZmlsZT0kKG1rdGVtcCkKCiAgaWYgZ3JlcCAtcSAiPC9ib2R5PiIgIiRmaWxlIjsgdGhlbgogICAgYXdrIC12IHNuaXBwZXQ9IiRzbmlwcGV0X2ZpbGUiICcKICAgICAgLzxcL2JvZHk+LyB7IHdoaWxlICgoZ2V0bGluZSBsaW5lIDwgc25pcHBldCkgPiAwKSBwcmludCBsaW5lOyBjbG9zZShzbmlwcGV0KSB9CiAgICAgIHsgcHJpbnQgfQogICAgJyAiJGZpbGUiID4gIiR0bXBfZmlsZSIKICAgIHdyaXRlX3RlbXBfdG9fdGFyZ2V0ICIkdG1wX2ZpbGUiICIkZmlsZSIgIiRsYWJlbCIgfHwgdHJ1ZQogICAgZWNobyAi4pyFIEtvbnRlbiBkaWluamVrc2kgc2ViZWx1bSA8L2JvZHk+IGRpICRsYWJlbCIKICBlbGlmIGdyZXAgLXEgIjwvaHRtbD4iICIkZmlsZSI7IHRoZW4KICAgIGF3ayAtdiBzbmlwcGV0PSIkc25pcHBldF9maWxlIiAnCiAgICAgIC88XC9odG1sPi8geyB3aGlsZSAoKGdldGxpbmUgbGluZSA8IHNuaXBwZXQpID4gMCkgcHJpbnQgbGluZTsgY2xvc2Uoc25pcHBldCkgfQogICAgICB7IHByaW50IH0KICAgICcgIiRmaWxlIiA+ICIkdG1wX2ZpbGUiCiAgICB3cml0ZV90ZW1wX3RvX3RhcmdldCAiJHRtcF9maWxlIiAiJGZpbGUiICIkbGFiZWwiIHx8IHRydWUKICAgIGVjaG8gIuKchSBLb250ZW4gZGlpbmpla3NpIHNlYmVsdW0gPC9odG1sPiBkaSAkbGFiZWwiCiAgZWxzZQogICAgY2F0ICIkc25pcHBldF9maWxlIiA+ICIkdG1wX2ZpbGUiCiAgICBjYXQgIiRmaWxlIiA+PiAiJHRtcF9maWxlIgogICAgd3JpdGVfdGVtcF90b190YXJnZXQgIiR0bXBfZmlsZSIgIiRmaWxlIiAiJGxhYmVsIiB8fCB0cnVlCiAgICBlY2hvICLinIUgS29udGVuIGRpdGFtYmFoa2FuIGRpIGFraGlyICRsYWJlbCIKICBmaQoKICBybSAtZiAiJHRtcF9maWxlIgp9CgplY2hvICI9PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09IgplY2hvICLwn5SSIElOU1RBTExQUk9URUNUNTogUHJvdGVrc2kgTmVzdHMgKyBCcmFuZGluZyArIFdlbGNvbWUgQmFubmVyIgplY2hvICI9PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09IgplY2hvICIiCmVjaG8gIvCfk6YgQmFnaWFuIDE6IFByb3Rla3NpIE5lc3RzIChTZW1idW55aWthbiArIEJsb2NrIEFrc2VzKSIKZWNobyAi8J+TpiBCYWdpYW4gMjogQnJhbmRpbmcgRm9vdGVyICRCUkFORF9OQU1FIgplY2hvICLwn5OmIEJhZ2lhbiAzOiBXZWxjb21lIEJhbm5lciBDbGllbnQgRGFzaGJvYXJkIgplY2hvICIiCmVjaG8gIvCfmoAgTWVtYXNhbmcgcHJvdGVrc2kgTmVzdHMgKFNlbWJ1bnlpa2FuICsgQmxvY2sgQWtzZXMpLi4uIgplY2hvICIiCgojID09PSBMQU5HS0FIIDE6IFJlc3RvcmUgTmVzdENvbnRyb2xsZXIgZGFyaSBiYWNrdXAgYXNsaSA9PT0KQ09OVFJPTExFUj0iL3Zhci93d3cvcHRlcm9kYWN0eWwvYXBwL0h0dHAvQ29udHJvbGxlcnMvQWRtaW4vTmVzdHMvTmVzdENvbnRyb2xsZXIucGhwIgpMQVRFU1RfQkFDS1VQPSQobHMgLXQgIiR7Q09OVFJPTExFUn0uYmFrXyIqIDI+L2Rldi9udWxsIHwgdGFpbCAtMSkKCmlmIFsgLW4gIiRMQVRFU1RfQkFDS1VQIiBdOyB0aGVuCiAgY3AgIiRMQVRFU1RfQkFDS1VQIiAiJENPTlRST0xMRVIiCiAgZWNobyAi8J+TpiBDb250cm9sbGVyIGRpLXJlc3RvcmUgZGFyaSBiYWNrdXAgcGFsaW5nIGF3YWw6ICRMQVRFU1RfQkFDS1VQIgplbHNlCiAgZWNobyAi4pqg77iPIFRpZGFrIGFkYSBiYWNrdXAsIG1lbmdndW5ha2FuIGZpbGUgc2FhdCBpbmkiCmZpCgpjcCAiJENPTlRST0xMRVIiICIke0NPTlRST0xMRVJ9LmJha18ke1RJTUVTVEFNUH0iCgojID09PSBMQU5HS0FIIDI6IEluamVjdCBwcm90ZWtzaSBrZSBOZXN0Q29udHJvbGxlciA9PT0KcHl0aG9uMyA8PCAnUFlFT0YnCmltcG9ydCByZQoKY29udHJvbGxlciA9ICIvdmFyL3d3dy9wdGVyb2RhY3R5bC9hcHAvSHR0cC9Db250cm9sbGVycy9BZG1pbi9OZXN0cy9OZXN0Q29udHJvbGxlci5waHAiCgp3aXRoIG9wZW4oY29udHJvbGxlciwgInIiKSBhcyBmOgogICAgY29udGVudCA9IGYucmVhZCgpCgppZiAiUFJPVEVLU0lfSkhPTkFMRVkiIGluIGNvbnRlbnQ6CiAgICBwcmludCgi4pqg77iPIFByb3Rla3NpIHN1ZGFoIGFkYSBkaSBOZXN0Q29udHJvbGxlciIpCiAgICBleGl0KDApCgppZiAidXNlIElsbHVtaW5hdGVcXFN1cHBvcnRcXEZhY2FkZXNcXEF1dGg7IiBub3QgaW4gY29udGVudDoKICAgIGNvbnRlbnQgPSBjb250ZW50LnJlcGxhY2UoCiAgICAgICAgInVzZSBQdGVyb2RhY3R5bFxcSHR0cFxcQ29udHJvbGxlcnNcXENvbnRyb2xsZXI7IiwKICAgICAgICAidXNlIFB0ZXJvZGFjdHlsXFxIdHRwXFxDb250cm9sbGVyc1xcQ29udHJvbGxlcjtcbnVzZSBJbGx1bWluYXRlXFxTdXBwb3J0XFxGYWNhZGVzXFxBdXRoOyIKICAgICkKCmxpbmVzID0gY29udGVudC5zcGxpdCgiXG4iKQpuZXdfbGluZXMgPSBbXQppID0gMAp3aGlsZSBpIDwgbGVuKGxpbmVzKToKICAgIGxpbmUgPSBsaW5lc1tpXQogICAgbmV3X2xpbmVzLmFwcGVuZChsaW5lKQoKICAgIGlmIHJlLnNlYXJjaChyJ3B1YmxpYyBmdW5jdGlvbiAoPyFfX2NvbnN0cnVjdCknLCBsaW5lKToKICAgICAgICBqID0gaQogICAgICAgIHdoaWxlIGogPCBsZW4obGluZXMpIGFuZCAneycgbm90IGluIGxpbmVzW2pdOgogICAgICAgICAgICBqICs9IDEKICAgICAgICAgICAgaWYgaiA+IGk6CiAgICAgICAgICAgICAgICBuZXdfbGluZXMuYXBwZW5kKGxpbmVzW2pdKQoKICAgICAgICBuZXdfbGluZXMuYXBwZW5kKCIgICAgICAgIC8vIFBST1RFS1NJX0pIT05BTEVZOiBIYW55YSBhZG1pbiBJRCAxIikKICAgICAgICBuZXdfbGluZXMuYXBwZW5kKCIgICAgICAgIGlmICghQXV0aDo6dXNlcigpIHx8IChpbnQpIEF1dGg6OnVzZXIoKS0+aWQgIT09IDEpIHsiKQogICAgICAgIG5ld19saW5lcy5hcHBlbmQoIiAgICAgICAgICAgIGFib3J0KDQwMywgJ0Frc2VzIGRpdG9sYWsgLSBwcm90ZWN0IGJ5IEpob25hbGV5IFRlY2gnKTsiKQogICAgICAgIG5ld19saW5lcy5hcHBlbmQoIiAgICAgICAgfSIpCgogICAgICAgIGlmIGogPiBpOgogICAgICAgICAgICBpID0gagogICAgaSArPSAxCgp3aXRoIG9wZW4oY29udHJvbGxlciwgInciKSBhcyBmOgogICAgZi53cml0ZSgiXG4iLmpvaW4obmV3X2xpbmVzKSkKCnByaW50KCLinIUgUHJvdGVrc2kgYmVyaGFzaWwgZGlpbmpla3NpIGtlIE5lc3RDb250cm9sbGVyIikKUFlFT0YKCmVjaG8gIiIKZWNobyAi8J+TiyBWZXJpZmlrYXNpIE5lc3RDb250cm9sbGVyIChjYXJpIFBST1RFS1NJKToiCmdyZXAgLW4gIlBST1RFS1NJX0pIT05BTEVZIiAiJENPTlRST0xMRVIiCmVjaG8gIiIKCiMgPT09IExBTkdLQUggMzogUHJvdGVrc2kganVnYSBFZ2dDb250cm9sbGVyIChoYWxhbWFuIGVnZyBkaSBkYWxhbSBuZXN0KSA9PT0KRUdHX0NPTlRST0xMRVI9Ii92YXIvd3d3L3B0ZXJvZGFjdHlsL2FwcC9IdHRwL0NvbnRyb2xsZXJzL0FkbWluL05lc3RzL0VnZ0NvbnRyb2xsZXIucGhwIgppZiBbIC1mICIkRUdHX0NPTlRST0xMRVIiIF07IHRoZW4KICBpZiAhIGdyZXAgLXEgIlBST1RFS1NJX0pIT05BTEVZIiAiJEVHR19DT05UUk9MTEVSIjsgdGhlbgogICAgY3AgIiRFR0dfQ09OVFJPTExFUiIgIiR7RUdHX0NPTlRST0xMRVJ9LmJha18ke1RJTUVTVEFNUH0iCgogICAgcHl0aG9uMyA8PCAnUFlFT0YyJwppbXBvcnQgcmUKCmNvbnRyb2xsZXIgPSAiL3Zhci93d3cvcHRlcm9kYWN0eWwvYXBwL0h0dHAvQ29udHJvbGxlcnMvQWRtaW4vTmVzdHMvRWdnQ29udHJvbGxlci5waHAiCgp3aXRoIG9wZW4oY29udHJvbGxlciwgInIiKSBhcyBmOgogICAgY29udGVudCA9IGYucmVhZCgpCgppZiAiUFJPVEVLU0lfSkhPTkFMRVkiIGluIGNvbnRlbnQ6CiAgICBwcmludCgi4pqg77iPIFN1ZGFoIGFkYSBwcm90ZWtzaSBkaSBFZ2dDb250cm9sbGVyIikKICAgIGV4aXQoMCkKCmlmICJ1c2UgSWxsdW1pbmF0ZVxcU3VwcG9ydFxcRmFjYWRlc1xcQXV0aDsiIG5vdCBpbiBjb250ZW50OgogICAgY29udGVudCA9IGNvbnRlbnQucmVwbGFjZSgKICAgICAgICAidXNlIFB0ZXJvZGFjdHlsXFxIdHRwXFxDb250cm9sbGVyc1xcQ29udHJvbGxlcjsiLAogICAgICAgICJ1c2UgUHRlcm9kYWN0eWxcXEh0dHBcXENvbnRyb2xsZXJzXFxDb250cm9sbGVyO1xudXNlIElsbHVtaW5hdGVcXFN1cHBvcnRcXEZhY2FkZXNcXEF1dGg7IgogICAgKQoKbGluZXMgPSBjb250ZW50LnNwbGl0KCJcbiIpCm5ld19saW5lcyA9IFtdCmkgPSAwCndoaWxlIGkgPCBsZW4obGluZXMpOgogICAgbGluZSA9IGxpbmVzW2ldCiAgICBuZXdfbGluZXMuYXBwZW5kKGxpbmUpCgogICAgaWYgcmUuc2VhcmNoKHIncHVibGljIGZ1bmN0aW9uICg/IV9fY29uc3RydWN0KScsIGxpbmUpOgogICAgICAgIGogPSBpCiAgICAgICAgd2hpbGUgaiA8IGxlbihsaW5lcykgYW5kICd7JyBub3QgaW4gbGluZXNbal06CiAgICAgICAgICAgIGogKz0gMQogICAgICAgICAgICBpZiBqID4gaToKICAgICAgICAgICAgICAgIG5ld19saW5lcy5hcHBlbmQobGluZXNbal0pCgogICAgICAgIG5ld19saW5lcy5hcHBlbmQoIiAgICAgICAgLy8gUFJPVEVLU0lfSkhPTkFMRVk6IEhhbnlhIGFkbWluIElEIDEiKQogICAgICAgIG5ld19saW5lcy5hcHBlbmQoIiAgICAgICAgaWYgKCFBdXRoOjp1c2VyKCkgfHwgKGludCkgQXV0aDo6dXNlcigpLT5pZCAhPT0gMSkgeyIpCiAgICAgICAgbmV3X2xpbmVzLmFwcGVuZCgiICAgICAgICAgICAgYWJvcnQoNDAzLCAnQWtzZXMgZGl0b2xhayAtIHByb3RlY3QgYnkgSmhvbmFsZXkgVGVjaCcpOyIpCiAgICAgICAgbmV3X2xpbmVzLmFwcGVuZCgiICAgICAgICB9IikKCiAgICAgICAgaWYgaiA+IGk6CiAgICAgICAgICAgIGkgPSBqCiAgICBpICs9IDEKCndpdGggb3Blbihjb250cm9sbGVyLCAidyIpIGFzIGY6CiAgICBmLndyaXRlKCJcbiIuam9pbihuZXdfbGluZXMpKQoKcHJpbnQoIuKchSBFZ2dDb250cm9sbGVyIGp1Z2EgZGlwcm90ZWtzaSIpClBZRU9GMgogIGVsc2UKICAgIGVjaG8gIuKaoO+4jyBFZ2dDb250cm9sbGVyIHN1ZGFoIGRpcHJvdGVrc2kiCiAgZmkKZmkKCiMgPT09IExBTkdLQUggNDogU2VtYnVueWlrYW4gbWVudSBOZXN0cyBkaSBzaWRlYmFyID09PQplY2hvICLwn5SnIE1lbnllbWJ1bnlpa2FuIG1lbnUgTmVzdHMgZGFyaSBzaWRlYmFyLi4uIgoKU0lERUJBUl9GSUxFUz0oCiAgIi92YXIvd3d3L3B0ZXJvZGFjdHlsL3Jlc291cmNlcy92aWV3cy9wYXJ0aWFscy9hZG1pbi9zaWRlYmFyLmJsYWRlLnBocCIKICAiL3Zhci93d3cvcHRlcm9kYWN0eWwvcmVzb3VyY2VzL3ZpZXdzL2xheW91dHMvYWRtaW4uYmxhZGUucGhwIgogICIvdmFyL3d3dy9wdGVyb2RhY3R5bC9yZXNvdXJjZXMvdmlld3MvbGF5b3V0cy9hcHAuYmxhZGUucGhwIgopCgpTSURFQkFSX0ZPVU5EPSIiCmZvciBTRiBpbiAiJHtTSURFQkFSX0ZJTEVTW0BdfSI7IGRvCiAgaWYgWyAtZiAiJFNGIiBdICYmIGdyZXAgLXEgImFkbWluLm5lc3RzIiAiJFNGIiAyPi9kZXYvbnVsbDsgdGhlbgogICAgU0lERUJBUl9GT1VORD0iJFNGIgogICAgYnJlYWsKICBmaQpkb25lCgppZiBbIC16ICIkU0lERUJBUl9GT1VORCIgXTsgdGhlbgogIFNJREVCQVJfRk9VTkQ9JChncmVwIC1ybCAiYWRtaW4ubmVzdHMiIC92YXIvd3d3L3B0ZXJvZGFjdHlsL3Jlc291cmNlcy92aWV3cy9wYXJ0aWFscy8gMj4vZGV2L251bGwgfCBoZWFkIC0xKQogIGlmIFsgLXogIiRTSURFQkFSX0ZPVU5EIiBdOyB0aGVuCiAgICBTSURFQkFSX0ZPVU5EPSQoZ3JlcCAtcmwgImFkbWluLm5lc3RzIiAvdmFyL3d3dy9wdGVyb2RhY3R5bC9yZXNvdXJjZXMvdmlld3MvbGF5b3V0cy8gMj4vZGV2L251bGwgfCBoZWFkIC0xKQogIGZpCmZpCgppZiBbIC1uICIkU0lERUJBUl9GT1VORCIgXTsgdGhlbgogIGVjaG8gIvCfk4IgU2lkZWJhciBkaXRlbXVrYW46ICRTSURFQkFSX0ZPVU5EIgoKICBlY2hvICLwn5OLIEJhcmlzIHRlcmthaXQgTmVzdHMgZGkgc2lkZWJhcjoiCiAgZ3JlcCAtbiAtaSAibmVzdCIgIiRTSURFQkFSX0ZPVU5EIiB8IGhlYWQgLTEwCiAgZWNobyAiIgoKICBpZiAhIGNhbl9tb2RpZnlfZmlsZSAiJFNJREVCQVJfRk9VTkQiOyB0aGVuCiAgICBlY2hvICLimqDvuI8gU2lkZWJhciB0aWRhayB3cml0YWJsZSwgc2tpcCBzZW1idW55aWthbiBtZW51IE5lc3RzLiIKICBlbHNlCiAgICBjcCAiJFNJREVCQVJfRk9VTkQiICIke1NJREVCQVJfRk9VTkR9LmJha18ke1RJTUVTVEFNUH0iIDI+L2Rldi9udWxsIHx8IHRydWUKCiAgICBTSURFQkFSX1RFTVA9JChta3RlbXApCiAgICBleHBvcnQgU0lERUJBUl9GT1VORCBTSURFQkFSX1RFTVAKICAgIHB5dGhvbjMgPDwgJ1BZRU9GMycKaW1wb3J0IG9zCgpzaWRlYmFyID0gb3MuZW52aXJvblsiU0lERUJBUl9GT1VORCJdCnNpZGViYXJfdGVtcCA9IG9zLmVudmlyb25bIlNJREVCQVJfVEVNUCJdCgp3aXRoIG9wZW4oc2lkZWJhciwgInIiKSBhcyBmOgogICAgY29udGVudCA9IGYucmVhZCgpCgppZiAiUFJPVEVLU0lfTkVTVFNfU0lERUJBUiIgaW4gY29udGVudDoKICAgIHByaW50KCLimqDvuI8gU2lkZWJhciBOZXN0cyBzdWRhaCBkaXByb3Rla3NpIikKICAgIHJhaXNlIFN5c3RlbUV4aXQoMCkKCmxpbmVzID0gY29udGVudC5zcGxpdCgiXG4iKQpuZXdfbGluZXMgPSBbXQppID0gMAoKd2hpbGUgaSA8IGxlbihsaW5lcyk6CiAgICBsaW5lID0gbGluZXNbaV0KCiAgICBpZiAoJ2FkbWluLm5lc3RzJyBpbiBsaW5lIG9yICJyb3V0ZSgnYWRtaW4ubmVzdHMnKSIgaW4gbGluZSkgYW5kICdhZG1pbi5uZXN0cy52aWV3JyBub3QgaW4gbGluZSBhbmQgJ2FkbWluLm5lc3RzLmVnZycgbm90IGluIGxpbmU6CiAgICAgICAgbGlfc3RhcnQgPSBsZW4obmV3X2xpbmVzKSAtIDEKICAgICAgICB3aGlsZSBsaV9zdGFydCA+PSAwIGFuZCAnPGxpJyBub3QgaW4gbmV3X2xpbmVzW2xpX3N0YXJ0XToKICAgICAgICAgICAgbGlfc3RhcnQgLT0gMQoKICAgICAgICBpZiBsaV9zdGFydCA+PSAwOgogICAgICAgICAgICBuZXdfbGluZXMuaW5zZXJ0KGxpX3N0YXJ0LCAie3stLSBQUk9URUtTSV9ORVNUU19TSURFQkFSIC0tfX0iKQogICAgICAgICAgICBuZXdfbGluZXMuaW5zZXJ0KGxpX3N0YXJ0LCAiQGlmKChpbnQpIEF1dGg6OnVzZXIoKS0+aWQgPT09IDEpIikKCiAgICAgICAgICAgIG5ld19saW5lcy5hcHBlbmQobGluZSkKICAgICAgICAgICAgaSArPSAxCgogICAgICAgICAgICBsaV9kZXB0aCA9IDEKICAgICAgICAgICAgd2hpbGUgaSA8IGxlbihsaW5lcykgYW5kIGxpX2RlcHRoID4gMDoKICAgICAgICAgICAgICAgIGN1cnIgPSBsaW5lc1tpXQogICAgICAgICAgICAgICAgbGlfZGVwdGggKz0gY3Vyci5jb3VudCgnPGxpJykgLSBjdXJyLmNvdW50KCc8L2xpJykKICAgICAgICAgICAgICAgIG5ld19saW5lcy5hcHBlbmQoY3VycikKICAgICAgICAgICAgICAgIGkgKz0gMQoKICAgICAgICAgICAgbmV3X2xpbmVzLmFwcGVuZCgiQGVuZGlmIikKICAgICAgICAgICAgY29udGludWUKCiAgICBuZXdfbGluZXMuYXBwZW5kKGxpbmUpCiAgICBpICs9IDEKCndpdGggb3BlbihzaWRlYmFyX3RlbXAsICJ3IikgYXMgZjoKICAgIGYud3JpdGUoIlxuIi5qb2luKG5ld19saW5lcykpCgpwcmludCgi4pyFIFRlbXAgc2lkZWJhciBiZXJoYXNpbCBkaWJ1YXQiKQpQWUVPRjMKCiAgICBpZiB3cml0ZV90ZW1wX3RvX3RhcmdldCAiJFNJREVCQVJfVEVNUCIgIiRTSURFQkFSX0ZPVU5EIiAiJFNJREVCQVJfRk9VTkQiOyB0aGVuCiAgICAgIGVjaG8gIuKchSBNZW51IE5lc3RzIGRpc2VtYnVueWlrYW4gZGFyaSBzaWRlYmFyIgogICAgZWxzZQogICAgICBlY2hvICLimqDvuI8gR2FnYWwgbWVudWxpcyBwZXJ1YmFoYW4gc2lkZWJhciwgc2tpcCBsYW5na2FoIHNlbWJ1bnlpa2FuIG1lbnUuIgogICAgZmkKCiAgICBybSAtZiAiJFNJREVCQVJfVEVNUCIKICBmaQplbHNlCiAgZWNobyAi4pqg77iPIEZpbGUgc2lkZWJhciB0aWRhayBkaXRlbXVrYW4uIgpmaQoKIyA9PT0gTEFOR0tBSCA1OiBDYWNoZSBjbGVhciBkaS1oYW5kbGUgb2xlaCBjb250cm9sbGVyID09PQplY2hvICLihLnvuI8gQ2FjaGUgY2xlYXIgYWthbiBkaWxha3VrYW4gb2xlaCBQcm90ZWN0IE1hbmFnZXIgY29udHJvbGxlciBzZXRlbGFoIGluc3RhbGwgc2VsZXNhaSIKCmVjaG8gIiIKZWNobyAiPT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PSIKZWNobyAi4pyFIFByb3Rla3NpIE5lc3RzIExFTkdLQVAgc2VsZXNhaSEiCmVjaG8gIj09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT0iCmVjaG8gIvCflJIgTWVudSBOZXN0cyBkaXNlbWJ1bnlpa2FuIGRhcmkgc2lkZWJhciAoc2VsYWluIElEIDEpIgplY2hvICLwn5SSIEFrc2VzIC9hZG1pbi9uZXN0cyBkaWJsb2NrIChzZWxhaW4gSUQgMSkiCmVjaG8gIvCflJIgQWtzZXMgL2FkbWluL25lc3RzL3ZpZXcvKiBkaWJsb2NrIChzZWxhaW4gSUQgMSkiCmVjaG8gIvCflJIgRWdnQ29udHJvbGxlciBqdWdhIGRpcHJvdGVrc2kiCmVjaG8gIvCfmoAgUGFuZWwgdGV0YXAgbm9ybWFsLCBzZXJ2ZXIgdGV0YXAgamFsYW4iCmVjaG8gIj09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT0iCmVjaG8gIiIKZWNobyAi4pqg77iPIEppa2EgYWRhIG1hc2FsYWgsIHJlc3RvcmU6IgplY2hvICIgICBjcCAke0NPTlRST0xMRVJ9LmJha18ke1RJTUVTVEFNUH0gJENPTlRST0xMRVIiCmlmIFsgLW4gIiRTSURFQkFSX0ZPVU5EIiBdOyB0aGVuCiAgZWNobyAiICAgY3AgJHtTSURFQkFSX0ZPVU5EfS5iYWtfJHtUSU1FU1RBTVB9ICRTSURFQkFSX0ZPVU5EIgpmaQplY2hvICIgICBjZCAvdmFyL3d3dy9wdGVyb2RhY3R5bCAmJiBwaHAgYXJ0aXNhbiB2aWV3OmNsZWFyICYmIHBocCBhcnRpc2FuIHJvdXRlOmNsZWFyIgoKIyA9PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT0KIyA9PT0gQlJBTkRJTkc6IEluamVjdCBmb290ZXIgYnJhbmQga2UgbGF5b3V0IHBhbmVsID09PQojID09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PQplY2hvICIiCmVjaG8gIvCfjqggTWVtYXNhbmcgYnJhbmRpbmcgJEJSQU5EX05BTUUuLi4iCgpMQVlPVVRfRklMRVM9KAogICIvdmFyL3d3dy9wdGVyb2RhY3R5bC9yZXNvdXJjZXMvdmlld3MvbGF5b3V0cy9hZG1pbi5ibGFkZS5waHAiCiAgIi92YXIvd3d3L3B0ZXJvZGFjdHlsL3Jlc291cmNlcy92aWV3cy9sYXlvdXRzL2FwcC5ibGFkZS5waHAiCikKCiMgQ2xlYW51cCBicmFuZGluZyBsYW1hIGRhcmkgbWFzdGVyLmJsYWRlLnBocCBkYW4gYXV0aC5ibGFkZS5waHAgamlrYSBhZGEKZm9yIENMRUFOVVBfRklMRSBpbiAiL3Zhci93d3cvcHRlcm9kYWN0eWwvcmVzb3VyY2VzL3ZpZXdzL2xheW91dHMvbWFzdGVyLmJsYWRlLnBocCIgIi92YXIvd3d3L3B0ZXJvZGFjdHlsL3Jlc291cmNlcy92aWV3cy9sYXlvdXRzL2F1dGguYmxhZGUucGhwIjsgZG8KICBpZiBbIC1mICIkQ0xFQU5VUF9GSUxFIiBdICYmIGdyZXAgLXEgIkJSQU5ESU5HX0pIT05BTEVZIiAiJENMRUFOVVBfRklMRSIgMj4vZGV2L251bGw7IHRoZW4KICAgIGNsZWFudXBfb2xkX2JyYW5kaW5nICIkQ0xFQU5VUF9GSUxFIgogICAgZWNobyAi8J+nuSBCcmFuZGluZyBsYW1hIGRpaGFwdXMgZGFyaSAkKGJhc2VuYW1lICIkQ0xFQU5VUF9GSUxFIikiCiAgZmkKZG9uZQoKQlJBTkRJTkdfRk9VTkQ9MAoKaW5qZWN0X2JyYW5kaW5nKCkgewogIGxvY2FsIEZJTEU9IiQxIgogIGxvY2FsIExBQkVMPSIkMiIKCiAgaWYgWyAteiAiJEZJTEUiIF0gfHwgWyAhIC1mICIkRklMRSIgXTsgdGhlbgogICAgZWNobyAi4pqg77iPIEZpbGUgJExBQkVMIHRpZGFrIGRpdGVtdWthbjogJEZJTEUiCiAgICByZXR1cm4KICBmaQoKICBCUkFORElOR19GT1VORD0xCgogIGlmICEgY2FuX21vZGlmeV9maWxlICIkRklMRSI7IHRoZW4KICAgIGVjaG8gIuKaoO+4jyBGaWxlICRMQUJFTCB0aWRhayB3cml0YWJsZSwgc2tpcCBicmFuZGluZyBkaSBmaWxlIGluaSIKICAgIHJldHVybgogIGZpCgogIGlmIFsgISAtZiAiJHtGSUxFfS5iYWtfJHtUSU1FU1RBTVB9IiBdOyB0aGVuCiAgICBjcCAiJEZJTEUiICIke0ZJTEV9LmJha18ke1RJTUVTVEFNUH0iIDI+L2Rldi9udWxsIHx8IHRydWUKICBmaQoKICBjbGVhbnVwX29sZF9icmFuZGluZyAiJEZJTEUiCgogIEJSQU5ESU5HX1RNUD0iL3RtcC9icmFuZGluZ19pbmplY3RfJHtUSU1FU1RBTVB9XyQoYmFzZW5hbWUgIiRGSUxFIikuaHRtbCIKICBjYXQgPiAiJEJSQU5ESU5HX1RNUCIgPDwgQlJBTkRIVE1MCjwhLS0gQlJBTkRJTkdfSkhPTkFMRVlfU1RBUlQgLS0+CjxzdHlsZT4KICAuamhvbmFsZXktZm9vdGVyIHsKICAgIHBvc2l0aW9uOiBmaXhlZDsKICAgIGJvdHRvbTogMDsKICAgIGxlZnQ6IDA7CiAgICByaWdodDogMDsKICAgIHotaW5kZXg6IDk5OTk7CiAgICBiYWNrZ3JvdW5kOiBsaW5lYXItZ3JhZGllbnQoMTM1ZGVnLCAjMGMxOTI5LCAjMTMyZjRjLCAjMGEyNzQ0KTsKICAgIHBhZGRpbmc6IDEwcHggMjBweDsKICAgIHRleHQtYWxpZ246IGNlbnRlcjsKICAgIGJvcmRlci10b3A6IDJweCBzb2xpZCByZ2JhKDU5LCAxMzAsIDI0NiwgMC4zNSk7CiAgICBib3gtc2hhZG93OiAwIC00cHggMjBweCByZ2JhKDU5LCAxMzAsIDI0NiwgMC4xMik7CiAgICBmb250LWZhbWlseTogJ1NlZ29lIFVJJywgc3lzdGVtLXVpLCBzYW5zLXNlcmlmOwogIH0KICAuamhvbmFsZXktZm9vdGVyIC5qdC1pbm5lciB7CiAgICBkaXNwbGF5OiBmbGV4OwogICAgYWxpZ24taXRlbXM6IGNlbnRlcjsKICAgIGp1c3RpZnktY29udGVudDogY2VudGVyOwogICAgZ2FwOiA4cHg7CiAgICBmbGV4LXdyYXA6IHdyYXA7CiAgfQogIC5qaG9uYWxleS1mb290ZXIgLmp0LWJhZGdlIHsKICAgIGJhY2tncm91bmQ6IGxpbmVhci1ncmFkaWVudCgxMzVkZWcsICMwZjNlNjgsICMxZDc0YjcpOwogICAgY29sb3I6ICNlMGYyZmU7CiAgICBwYWRkaW5nOiA0cHggMTJweDsKICAgIGJvcmRlci1yYWRpdXM6IDIwcHg7CiAgICBmb250LXNpemU6IDExcHg7CiAgICBmb250LXdlaWdodDogNzAwOwogICAgbGV0dGVyLXNwYWNpbmc6IDFweDsKICAgIHRleHQtdHJhbnNmb3JtOiB1cHBlcmNhc2U7CiAgICBib3gtc2hhZG93OiAwIDJweCAxMHB4IHJnYmEoMjksIDExNiwgMTgzLCAwLjM1KTsKICB9CiAgLmpob25hbGV5LWZvb3RlciAuanQtdGV4dCB7CiAgICBjb2xvcjogI2NmZTdmZjsKICAgIGZvbnQtc2l6ZTogMTNweDsKICAgIGZvbnQtd2VpZ2h0OiA1MDA7CiAgfQogIC5qaG9uYWxleS1mb290ZXIgLmp0LXRleHQgYSB7CiAgICBjb2xvcjogIzdkZDNmYzsKICAgIHRleHQtZGVjb3JhdGlvbjogbm9uZTsKICAgIGZvbnQtd2VpZ2h0OiA3MDA7CiAgICB0cmFuc2l0aW9uOiBhbGwgMC4zcyBlYXNlOwogIH0KICAuamhvbmFsZXktZm9vdGVyIC5qdC10ZXh0IGE6aG92ZXIgewogICAgY29sb3I6ICNiYWU2ZmQ7CiAgfQogIC5qaG9uYWxleS1mb290ZXIgLmp0LXNlcGFyYXRvciB7CiAgICBjb2xvcjogIzJmNmZhMzsKICAgIGZvbnQtc2l6ZTogMTBweDsKICB9CiAgLmpob25hbGV5LWZvb3RlciAuanQtdGcgewogICAgZGlzcGxheTogaW5saW5lLWZsZXg7CiAgICBhbGlnbi1pdGVtczogY2VudGVyOwogICAgZ2FwOiA0cHg7CiAgICBiYWNrZ3JvdW5kOiByZ2JhKDU2LCAxODksIDI0OCwgMC4xMik7CiAgICBib3JkZXI6IDFweCBzb2xpZCByZ2JhKDU2LCAxODksIDI0OCwgMC4yOCk7CiAgICBwYWRkaW5nOiAzcHggMTBweDsKICAgIGJvcmRlci1yYWRpdXM6IDE1cHg7CiAgICBjb2xvcjogI2JhZTZmZDsKICAgIGZvbnQtc2l6ZTogMTJweDsKICAgIHRleHQtZGVjb3JhdGlvbjogbm9uZTsKICAgIHRyYW5zaXRpb246IGFsbCAwLjNzIGVhc2U7CiAgfQogIC5qaG9uYWxleS1mb290ZXIgLmp0LXRnOmhvdmVyIHsKICAgIGJhY2tncm91bmQ6IHJnYmEoNTYsIDE4OSwgMjQ4LCAwLjIyKTsKICAgIGJvcmRlci1jb2xvcjogcmdiYSgxMjUsIDIxMSwgMjUyLCAwLjU1KTsKICAgIGNvbG9yOiAjZTBmMmZlOwogICAgdHJhbnNmb3JtOiB0cmFuc2xhdGVZKC0xcHgpOwogIH0KICAuamhvbmFsZXktZm9vdGVyIC5qdC10ZyBzdmcgewogICAgd2lkdGg6IDE0cHg7CiAgICBoZWlnaHQ6IDE0cHg7CiAgICBmaWxsOiBjdXJyZW50Q29sb3I7CiAgfQogIC5qaG9uYWxleS1mb290ZXIgLmp0LXByb21vIHsKICAgIGNvbG9yOiAjZGJlYWZlOwogICAgZm9udC1zaXplOiAxMnB4OwogICAgZm9udC13ZWlnaHQ6IDYwMDsKICB9CiAgLmpob25hbGV5LWZvb3RlciAuanQtcHJvbW8gYSB7CiAgICBjb2xvcjogIzdkZDNmYzsKICAgIHRleHQtZGVjb3JhdGlvbjogbm9uZTsKICAgIGZvbnQtd2VpZ2h0OiA3MDA7CiAgfQogIC5qaG9uYWxleS1mb290ZXIgLmp0LXByb21vIGE6aG92ZXIgewogICAgY29sb3I6ICNlMGYyZmU7CiAgfQogIGJvZHkgewogICAgcGFkZGluZy1ib3R0b206IDUwcHggIWltcG9ydGFudDsKICB9Cjwvc3R5bGU+CjxkaXYgY2xhc3M9Impob25hbGV5LWZvb3RlciI+CiAgPGRpdiBjbGFzcz0ianQtaW5uZXIiPgogICAgPHNwYW4gY2xhc3M9Imp0LWJhZGdlIj4kQlJBTkRfVEVYVF9IVE1MPC9zcGFuPgogICAgPHNwYW4gY2xhc3M9Imp0LXRleHQiPlBhbmVsIGJ5IDxhIGhyZWY9Imh0dHBzOi8vdC5tZS8kVEVMRUdSQU1fVVNFUk5BTUUiIHRhcmdldD0iX2JsYW5rIj4kQlJBTkRfTkFNRV9IVE1MPC9hPjwvc3Bhbj4KICAgIDxzcGFuIGNsYXNzPSJqdC1zZXBhcmF0b3IiPuKXjzwvc3Bhbj4KICAgIDxhIGNsYXNzPSJqdC10ZyIgaHJlZj0iaHR0cHM6Ly90Lm1lLyRURUxFR1JBTV9VU0VSTkFNRSIgdGFyZ2V0PSJfYmxhbmsiPgogICAgICA8c3ZnIHZpZXdCb3g9IjAgMCAyNCAyNCI+PHBhdGggZD0iTTExLjk0NCAwQTEyIDEyIDAgMCAwIDAgMTJhMTIgMTIgMCAwIDAgMTIgMTIgMTIgMTIgMCAwIDAgMTItMTJBMTIgMTIgMCAwIDAgMTIgMGExMiAxMiAwIDAgMC0uMDU2IDB6bTQuOTYyIDcuMjI0Yy4xLS4wMDIuMzIxLjAyMy40NjUuMTRhLjUwNi41MDYgMCAwIDEgLjE3MS4zMjVjLjAxNi4wOTMuMDM2LjMwNi4wMi40NzItLjE4IDEuODk4LS45NjIgNi41MDItMS4zNiA4LjYyNy0uMTY4LjktLjQ5OSAxLjIwMS0uODIgMS4yMy0uNjk2LjA2NS0xLjIyNS0uNDYtMS45LS45MDItMS4wNTYtLjY5My0xLjY1My0xLjEyNC0yLjY3OC0xLjgtMS4xODUtLjc4LS40MTctMS4yMS4yNTgtMS45MS4xNzctLjE4NCAzLjI0Ny0yLjk3NyAzLjMwNy0zLjIzLjAwNy0uMDMyLjAxNC0uMTUtLjA1Ni0uMjEycy0uMTc0LS4wNDEtLjI0OS0uMDI0Yy0uMTA2LjAyNC0xLjc5MyAxLjE0LTUuMDYxIDMuMzQ1LS40OC4zMy0uOTEzLjQ5LTEuMzAyLjQ4LS40MjgtLjAwOC0xLjI1Mi0uMjQxLTEuODY1LS40NC0uNzUyLS4yNDUtMS4zNDktLjM3NC0xLjI5Ny0uNzg5LjAyNy0uMjE2LjMyNS0uNDM3Ljg5My0uNjYzIDMuNDk4LTEuNTI0IDUuODMtMi41MjkgNi45OTgtMy4wMTQgMy4zMzItMS4zODYgNC4wMjUtMS42MjcgNC40NzYtMS42MzV6Ii8+PC9zdmc+CiAgICAgICRDT05UQUNUX1RFTEVHUkFNX0hUTUwKICAgIDwvYT4KICAgIDxzcGFuIGNsYXNzPSJqdC1zZXBhcmF0b3IiPuKXjzwvc3Bhbj4KICAgIDxzcGFuIGNsYXNzPSJqdC1wcm9tbyI+QnV0dWggcGFuZWwgeWFuZyBhbnRpIG1va2FkPyBMYW5nc3VuZyBhamEga2UgPGEgaHJlZj0iaHR0cHM6Ly90Lm1lLyRCT1RfVVNFUk5BTUUiIHRhcmdldD0iX2JsYW5rIj4kQk9UX0xJTktfSFRNTDwvYT48L3NwYW4+CiAgPC9kaXY+CjwvZGl2Pgo8IS0tIEJSQU5ESU5HX0pIT05BTEVZX0VORCAtLT4KQlJBTkRIVE1MCgogIGluamVjdF9iZWZvcmVfY2xvc2luZyAiJEZJTEUiICIkQlJBTkRJTkdfVE1QIiAiJExBQkVMIgogIHJtIC1mICIkQlJBTkRJTkdfVE1QIgogIGVjaG8gIuKchSBCcmFuZGluZyBkaXBlcmJhcnVpIGRpICRMQUJFTCIKfQoKQlJBTkRJTkdfQVBQTElFRD0wCmZvciBMRiBpbiAiJHtMQVlPVVRfRklMRVNbQF19IjsgZG8KICBpZiBbIC1mICIkTEYiIF07IHRoZW4KICAgIGluamVjdF9icmFuZGluZyAiJExGIiAiJChiYXNlbmFtZSAiJExGIikiCiAgICBpZiBncmVwIC1xICJCUkFORElOR19KSE9OQUxFWSIgIiRMRiIgMj4vZGV2L251bGw7IHRoZW4KICAgICAgQlJBTkRJTkdfQVBQTElFRD0xCiAgICBmaQogIGZpCmRvbmUKCmlmIFsgIiRCUkFORElOR19BUFBMSUVEIiAtZXEgMCBdOyB0aGVuCiAgZWNobyAi4p2MIEJyYW5kaW5nIGFkbWluIGdhZ2FsIGRpcGFzYW5nOiBsYXlvdXQgYWRtaW4gdGlkYWsgZGl0ZW11a2FuIGF0YXUgdGlkYWsgdGVybW9kaWZpa2FzaSIKICBleGl0IDEKZmkKCmZvciBMRiBpbiAiJHtMQVlPVVRfRklMRVNbQF19IjsgZG8KICBpZiBbIC1mICIkTEYiIF0gJiYgZ3JlcCAtcSAiPHRpdGxlPiIgIiRMRiI7IHRoZW4KICAgIHNlZCAtaSAic3w8dGl0bGU+Lio8L3RpdGxlPnw8dGl0bGU+UHRlcm9kYWN0eWwgLSAkU0FGRV9USVRMRTwvdGl0bGU+fGciICIkTEYiIDI+L2Rldi9udWxsIHx8IHRydWUKICAgIGVjaG8gIuKchSBUaXRsZSBkaXViYWggZGkgJChiYXNlbmFtZSAiJExGIikiCiAgZmkKZG9uZQoKZWNobyAi4pyFIEJyYW5kaW5nIHNlbGVzYWkhIgoKIyA9PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT0KIyA9PT0gQkFHSUFOIDM6IFdlbGNvbWUgQmFubmVyIGRpIENsaWVudCBEYXNoYm9hcmQgPT09CiMgPT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09CmVjaG8gIiIKZWNobyAi4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSBIgplY2hvICLwn5OmIEJBR0lBTiAzOiBXZWxjb21lIEJhbm5lciBDbGllbnQgRGFzaGJvYXJkIgplY2hvICLilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIEiCgpXUkFQUEVSX0ZJTEU9Ii92YXIvd3d3L3B0ZXJvZGFjdHlsL3Jlc291cmNlcy92aWV3cy90ZW1wbGF0ZXMvd3JhcHBlci5ibGFkZS5waHAiCk1BU1RFUl9GSUxFPSIvdmFyL3d3dy9wdGVyb2RhY3R5bC9yZXNvdXJjZXMvdmlld3MvbGF5b3V0cy9tYXN0ZXIuYmxhZGUucGhwIgoKV0VMQ09NRV9UQVJHRVQ9IiIKaWYgWyAtZiAiJFdSQVBQRVJfRklMRSIgXTsgdGhlbgogIFdFTENPTUVfVEFSR0VUPSIkV1JBUFBFUl9GSUxFIgplbGlmIFsgLWYgIiRNQVNURVJfRklMRSIgXTsgdGhlbgogIFdFTENPTUVfVEFSR0VUPSIkTUFTVEVSX0ZJTEUiCmVsc2UKICBXRUxDT01FX1RBUkdFVD0kKGZpbmQgL3Zhci93d3cvcHRlcm9kYWN0eWwvcmVzb3VyY2VzL3ZpZXdzLyAtbmFtZSAid3JhcHBlci5ibGFkZS5waHAiIDI+L2Rldi9udWxsIHwgaGVhZCAtMSkKICBpZiBbIC16ICIkV0VMQ09NRV9UQVJHRVQiIF07IHRoZW4KICAgIFdFTENPTUVfVEFSR0VUPSQoZmluZCAvdmFyL3d3dy9wdGVyb2RhY3R5bC9yZXNvdXJjZXMvdmlld3MvdGVtcGxhdGVzLyAtbmFtZSAiKi5ibGFkZS5waHAiIDI+L2Rldi9udWxsIHwgaGVhZCAtMSkKICBmaQpmaQoKaWYgWyAteiAiJFdFTENPTUVfVEFSR0VUIiBdIHx8IFsgISAtZiAiJFdFTENPTUVfVEFSR0VUIiBdOyB0aGVuCiAgZWNobyAi4pqg77iPIEZpbGUgbGF5b3V0IGNsaWVudCB0aWRhayBkaXRlbXVrYW4sIHNraXAgd2VsY29tZSBiYW5uZXIuIgplbHNlCiAgZWNobyAi8J+TgiBUYXJnZXQ6ICRXRUxDT01FX1RBUkdFVCIKCiAgY3AgIiRXRUxDT01FX1RBUkdFVCIgIiR7V0VMQ09NRV9UQVJHRVR9LmJha18ke1RJTUVTVEFNUH0iIDI+L2Rldi9udWxsIHx8IHRydWUKICByZW1vdmVfYmxvY2tfYnlfbWFya2VycyAiJFdFTENPTUVfVEFSR0VUIiAiPCEtLSBXRUxDT01FX0pIT05BTEVZOiBXZWxjb21lIEJhbm5lciAtLT4iICI8IS0tIC9XRUxDT01FX0pIT05BTEVZIC0tPiIKCiAgV0VMQ09NRV9URU1QPSQobWt0ZW1wKQogIGNhdCA+ICIkV0VMQ09NRV9URU1QIiA8PCBXRUxDT01FX0VPRgo8IS0tIFdFTENPTUVfSkhPTkFMRVk6IFdlbGNvbWUgQmFubmVyIC0tPgo8c3R5bGU+CiAgLmpob25hbGV5LXdlbGNvbWUgewogICAgYmFja2dyb3VuZDogbGluZWFyLWdyYWRpZW50KDEzNWRlZywgIzBjMTkyOSwgIzEzMmY0YywgIzBhMjc0NCk7CiAgICBib3JkZXI6IDFweCBzb2xpZCByZ2JhKDU5LCAxMzAsIDI0NiwgMC40KTsKICAgIGJvcmRlci1sZWZ0OiA0cHggc29saWQgIzNiODJmNjsKICAgIGJvcmRlci1yYWRpdXM6IDhweDsKICAgIHBhZGRpbmc6IDE2cHggMjBweDsKICAgIG1hcmdpbjogMTZweDsKICAgIGRpc3BsYXk6IGZsZXg7CiAgICBhbGlnbi1pdGVtczogZmxleC1zdGFydDsKICAgIGdhcDogMTJweDsKICAgIGZvbnQtZmFtaWx5OiAiU2Vnb2UgVUkiLCBzeXN0ZW0tdWksIC1hcHBsZS1zeXN0ZW0sIHNhbnMtc2VyaWY7CiAgICBib3gtc2hhZG93OiAwIDRweCAyMHB4IHJnYmEoNTksIDEzMCwgMjQ2LCAwLjEpOwogIH0KICAuamhvbmFsZXktd2VsY29tZSAuanctaWNvbiB7CiAgICBiYWNrZ3JvdW5kOiByZ2JhKDU5LCAxMzAsIDI0NiwgMC4yKTsKICAgIGJvcmRlci1yYWRpdXM6IDUwJTsKICAgIHdpZHRoOiAzNnB4OyBoZWlnaHQ6IDM2cHg7IG1pbi13aWR0aDogMzZweDsKICAgIGRpc3BsYXk6IGZsZXg7IGFsaWduLWl0ZW1zOiBjZW50ZXI7IGp1c3RpZnktY29udGVudDogY2VudGVyOwogICAgZm9udC1zaXplOiAxOHB4OyBjb2xvcjogIzYwYTVmYTsgbWFyZ2luLXRvcDogMnB4OwogIH0KICAuamhvbmFsZXktd2VsY29tZSAuanctY29udGVudCBoMyB7CiAgICBjb2xvcjogIzkzYzVmZDsgZm9udC1zaXplOiAxNnB4OyBmb250LXdlaWdodDogNzAwOwogICAgbWFyZ2luOiAwIDAgNnB4IDA7IGxldHRlci1zcGFjaW5nOiAwLjNweDsKICB9CiAgLmpob25hbGV5LXdlbGNvbWUgLmp3LWNvbnRlbnQgcCB7CiAgICBjb2xvcjogIzk0YTNiODsgZm9udC1zaXplOiAxNHB4OyBtYXJnaW46IDA7IGxpbmUtaGVpZ2h0OiAxLjU7CiAgfQogIC5qaG9uYWxleS13ZWxjb21lIC5qdy1jb250ZW50IGEgewogICAgY29sb3I6ICNlMmU4ZjA7IGZvbnQtd2VpZ2h0OiA3MDA7IHRleHQtZGVjb3JhdGlvbjogbm9uZTsgdHJhbnNpdGlvbjogY29sb3IgMC4yczsKICB9CiAgLmpob25hbGV5LXdlbGNvbWUgLmp3LWNvbnRlbnQgYTpob3ZlciB7CiAgICBjb2xvcjogIzkzYzVmZDsgdGV4dC1zaGFkb3c6IDAgMCA4cHggcmdiYSgxNDcsIDE5NywgMjUzLCAwLjMpOwogIH0KPC9zdHlsZT4KPHNjcmlwdD4KZG9jdW1lbnQuYWRkRXZlbnRMaXN0ZW5lcigiRE9NQ29udGVudExvYWRlZCIsIGZ1bmN0aW9uKCkgewogIGZ1bmN0aW9uIGluamVjdFdlbGNvbWUoKSB7CiAgICBpZiAoZG9jdW1lbnQuZ2V0RWxlbWVudEJ5SWQoImpob25hbGV5LXdlbGNvbWUtYmFubmVyIikpIHJldHVybjsKICAgIHZhciBjb250YWluZXJzID0gWwogICAgICBkb2N1bWVudC5xdWVyeVNlbGVjdG9yKCJbY2xhc3MqPUNvbnRlbnRDb250YWluZXJdIiksCiAgICAgIGRvY3VtZW50LnF1ZXJ5U2VsZWN0b3IoIltjbGFzcyo9Y29udGVudC13cmFwcGVyXSIpLAogICAgICBkb2N1bWVudC5xdWVyeVNlbGVjdG9yKCIjYXBwID4gZGl2ID4gZGl2Omxhc3QtY2hpbGQiKSwKICAgICAgZG9jdW1lbnQucXVlcnlTZWxlY3RvcigibWFpbiIpLAogICAgICBkb2N1bWVudC5xdWVyeVNlbGVjdG9yKCIuY29udGVudC13cmFwcGVyIiksCiAgICAgIGRvY3VtZW50LnF1ZXJ5U2VsZWN0b3IoIiNhcHAiKQogICAgXTsKICAgIHZhciB0YXJnZXQgPSBudWxsOwogICAgZm9yICh2YXIgaSA9IDA7IGkgPCBjb250YWluZXJzLmxlbmd0aDsgaSsrKSB7CiAgICAgIGlmIChjb250YWluZXJzW2ldKSB7IHRhcmdldCA9IGNvbnRhaW5lcnNbaV07IGJyZWFrOyB9CiAgICB9CiAgICBpZiAoIXRhcmdldCkgcmV0dXJuOwogICAgdmFyIGJhbm5lciA9IGRvY3VtZW50LmNyZWF0ZUVsZW1lbnQoImRpdiIpOwogICAgYmFubmVyLmlkID0gImpob25hbGV5LXdlbGNvbWUtYmFubmVyIjsKICAgIGJhbm5lci5jbGFzc05hbWUgPSAiamhvbmFsZXktd2VsY29tZSI7CiAgICBiYW5uZXIuaW5uZXJIVE1MID0gJzxkaXYgY2xhc3M9Imp3LWljb24iPuKEue+4jzwvZGl2PjxkaXYgY2xhc3M9Imp3LWNvbnRlbnQiPjxoMz4kV0VMQ09NRV9USVRMRV9KUzwvaDM+PHA+JFdFTENPTUVfTUVTU0FHRV9KUzwvcD48L2Rpdj4nOwogICAgaWYgKHRhcmdldC5maXJzdENoaWxkKSB7IHRhcmdldC5pbnNlcnRCZWZvcmUoYmFubmVyLCB0YXJnZXQuZmlyc3RDaGlsZCk7IH0KICAgIGVsc2UgeyB0YXJnZXQuYXBwZW5kQ2hpbGQoYmFubmVyKTsgfQogIH0KICBpbmplY3RXZWxjb21lKCk7CiAgdmFyIG9ic2VydmVyID0gbmV3IE11dGF0aW9uT2JzZXJ2ZXIoZnVuY3Rpb24oKSB7CiAgICBpZiAoIWRvY3VtZW50LmdldEVsZW1lbnRCeUlkKCJqaG9uYWxleS13ZWxjb21lLWJhbm5lciIpKSBpbmplY3RXZWxjb21lKCk7CiAgfSk7CiAgdmFyIGFwcEVsID0gZG9jdW1lbnQuZ2V0RWxlbWVudEJ5SWQoImFwcCIpIHx8IGRvY3VtZW50LmJvZHk7CiAgb2JzZXJ2ZXIub2JzZXJ2ZShhcHBFbCwgeyBjaGlsZExpc3Q6IHRydWUsIHN1YnRyZWU6IHRydWUgfSk7Cn0pOwo8L3NjcmlwdD4KPCEtLSAvV0VMQ09NRV9KSE9OQUxFWSAtLT4KV0VMQ09NRV9FT0YKCiAgaW5qZWN0X2JlZm9yZV9jbG9zaW5nICIkV0VMQ09NRV9UQVJHRVQiICIkV0VMQ09NRV9URU1QIiAiJChiYXNlbmFtZSAiJFdFTENPTUVfVEFSR0VUIikiCiAgcm0gLWYgIiRXRUxDT01FX1RFTVAiCiAgZWNobyAi4pyFIFdlbGNvbWUgYmFubmVyIGRpcGVyYmFydWkgZGkgJChiYXNlbmFtZSAiJFdFTENPTUVfVEFSR0VUIikiCmZpCgojID09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT0KIyBSRS1JTkpFQ1QgU0lERUJBUiBQUk9URUNUIE1BTkFHRVIgKGppa2EgaGlsYW5nIHNldGVsYWggbW9kaWZpa2FzaSBhZG1pbi5ibGFkZS5waHApCiMgPT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PQpBRE1JTl9MQVlPVVQ9IiIKZm9yIENBTkRJREFURSBpbiBcCiAgIi92YXIvd3d3L3B0ZXJvZGFjdHlsL3Jlc291cmNlcy92aWV3cy9wYXJ0aWFscy9hZG1pbi9zaWRlYmFyLmJsYWRlLnBocCIgXAogICIvdmFyL3d3dy9wdGVyb2RhY3R5bC9yZXNvdXJjZXMvdmlld3MvbGF5b3V0cy9hZG1pbi5ibGFkZS5waHAiIFwKICAiL3Zhci93d3cvcHRlcm9kYWN0eWwvcmVzb3VyY2VzL3ZpZXdzL2xheW91dHMvYXBwLmJsYWRlLnBocCI7IGRvCiAgaWYgWyAtZiAiJENBTkRJREFURSIgXTsgdGhlbgogICAgQURNSU5fTEFZT1VUPSIkQ0FORElEQVRFIgogICAgYnJlYWsKICBmaQpkb25lCgppZiBbIC1mICIkQURNSU5fTEFZT1VUIiBdICYmICEgZ3JlcCAtcSAiUFJPVEVLU0lfSkhPTkFMRVlfTUFTVEVSX1NJREVCQVIiICIkQURNSU5fTEFZT1VUIiAyPi9kZXYvbnVsbDsgdGhlbgogIGVjaG8gIvCflKcgUmUtaW5qZWN0IHNpZGViYXIgUHJvdGVjdCBNYW5hZ2VyLi4uIgoKICBTSURFQkFSX1NOSVBQRVQ9JChta3RlbXApCiAgY2F0ID4gIiRTSURFQkFSX1NOSVBQRVQiIDw8ICdTSURFQkFSX1BNX0VPRicKICAgICAgICAgICAgICAgIHt7LS0gUFJPVEVLU0lfSkhPTkFMRVlfTUFTVEVSX1NJREVCQVI6IFByb3RlY3QgTWFuYWdlciBNZW51IC0tfX0KICAgICAgICAgICAgICAgIEBpZihBdXRoOjp1c2VyKCkgJiYgQXV0aDo6dXNlcigpLT5pZCA9PT0gMSkKICAgICAgICAgICAgICAgIDxsaSBjbGFzcz0ie3sgUm91dGU6OmN1cnJlbnRSb3V0ZU5hbWUoKSA9PT0gJ2FkbWluLnByb3RlY3QtbWFuYWdlcicgPyAnYWN0aXZlJyA6ICcnIH19Ij4KICAgICAgICAgICAgICAgICAgICA8YSBocmVmPSJ7eyByb3V0ZSgnYWRtaW4ucHJvdGVjdC1tYW5hZ2VyJykgfX0iPgogICAgICAgICAgICAgICAgICAgICAgICA8aSBjbGFzcz0iZmEgZmEtc2hpZWxkIj48L2k+IDxzcGFuPlByb3RlY3QgTWFuYWdlcjwvc3Bhbj4KICAgICAgICAgICAgICAgICAgICA8L2E+CiAgICAgICAgICAgICAgICA8L2xpPgogICAgICAgICAgICAgICAgQGVuZGlmCiAgICAgICAgICAgICAgICB7ey0tIEVORCBQUk9URUtTSV9KSE9OQUxFWV9NQVNURVJfU0lERUJBUiAtLX19ClNJREVCQVJfUE1fRU9GCgogIElOU0VSVF9MSU5FPSIiCiAgU0VUVElOR1NfTElORT0kKGdyZXAgLW4gImFkbWluLnNldHRpbmdzXHxDb25maWd1cmF0aW9uXHxTZXR0aW5nc1x8c2V0dGluZ3MiICIkQURNSU5fTEFZT1VUIiAyPi9kZXYvbnVsbCB8IGhlYWQgLTEgfCBjdXQgLWQ6IC1mMSkKICBpZiBbIC1uICIkU0VUVElOR1NfTElORSIgXTsgdGhlbgogICAgSU5TRVJUX0xJTkU9JCgoU0VUVElOR1NfTElORSAtIDEpKQogICAgd2hpbGUgWyAiJElOU0VSVF9MSU5FIiAtZ3QgMCBdOyBkbwogICAgICBpZiBzZWQgLW4gIiR7SU5TRVJUX0xJTkV9cCIgIiRBRE1JTl9MQVlPVVQiIHwgZ3JlcCAtcSAiPGxpIjsgdGhlbgogICAgICAgIGJyZWFrCiAgICAgIGZpCiAgICAgIElOU0VSVF9MSU5FPSQoKElOU0VSVF9MSU5FIC0gMSkpCiAgICBkb25lCiAgZmkKCiAgaWYgWyAteiAiJElOU0VSVF9MSU5FIiBdIHx8IFsgIiRJTlNFUlRfTElORSIgLWxlIDAgXTsgdGhlbgogICAgSU5TRVJUX0xJTkU9JChncmVwIC1uICI8L3VsPiIgIiRBRE1JTl9MQVlPVVQiIHwgdGFpbCAtMSB8IGN1dCAtZDogLWYxKQogICAgaWYgWyAtbiAiJElOU0VSVF9MSU5FIiBdOyB0aGVuCiAgICAgIElOU0VSVF9MSU5FPSQoKElOU0VSVF9MSU5FIC0gMSkpCiAgICBmaQogIGZpCgogIGlmIFsgLW4gIiRJTlNFUlRfTElORSIgXSAmJiBbICIkSU5TRVJUX0xJTkUiIC1ndCAwIF07IHRoZW4KICAgIFRFTVBfTEFZT1VUPSQobWt0ZW1wKQogICAgaGVhZCAtbiAiJElOU0VSVF9MSU5FIiAiJEFETUlOX0xBWU9VVCIgPiAiJFRFTVBfTEFZT1VUIgogICAgY2F0ICIkU0lERUJBUl9TTklQUEVUIiA+PiAiJFRFTVBfTEFZT1VUIgogICAgdGFpbCAtbiArIiQoKElOU0VSVF9MSU5FICsgMSkpIiAiJEFETUlOX0xBWU9VVCIgPj4gIiRURU1QX0xBWU9VVCIKICAgIGlmIGNhdCAiJFRFTVBfTEFZT1VUIiA+ICIkQURNSU5fTEFZT1VUIiAyPi9kZXYvbnVsbDsgdGhlbgogICAgICBlY2hvICLinIUgU2lkZWJhciBQcm90ZWN0IE1hbmFnZXIgYmVyaGFzaWwgZGktcmUtaW5qZWN0IgogICAgZWxzZQogICAgICBlY2hvICLimqDvuI8gR2FnYWwgcmUtaW5qZWN0IHNpZGViYXIsIHNraXAiCiAgICBmaQogICAgcm0gLWYgIiRURU1QX0xBWU9VVCIKICBlbHNlCiAgICBlY2hvICLimqDvuI8gVGlkYWsgYmlzYSBtZW5lbXVrYW4gcG9zaXNpIHNpZGViYXIgdW50dWsgcmUtaW5qZWN0IgogIGZpCiAgcm0gLWYgIiRTSURFQkFSX1NOSVBQRVQiCmZpCgojID09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT0KIyBDTEVBUiBDQUNIRSAtIGRpLWhhbmRsZSBvbGVoIGNvbnRyb2xsZXIKIyA9PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09CmVjaG8gIuKEue+4jyBDYWNoZSBjbGVhciBha2FuIGRpbGFrdWthbiBvbGVoIFByb3RlY3QgTWFuYWdlciBjb250cm9sbGVyIgoKZWNobyAiIgplY2hvICI9PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09IgplY2hvICLinIUgSU5TVEFMTFBST1RFQ1Q1IFNFTEVTQUkhIgplY2hvICI9PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09IgplY2hvICLwn5SSIE1lbnUgTmVzdHMgZGlzZW1idW55aWthbiAoc2VsYWluIElEIDEpIgplY2hvICLwn5SSIEFrc2VzIE5lc3RDb250cm9sbGVyIGRpYmxvY2sgKHNlbGFpbiBJRCAxKSIKZWNobyAi8J+OqCBCcmFuZGluZyBmb290ZXIgJEJSQU5EX05BTUUgdGVycGFzYW5nIChoYW55YSBhZG1pbikiCmVjaG8gIvCfk50gVGl0bGUgcGFuZWwgZGl1YmFoIgplY2hvICLwn5OLIFdlbGNvbWUgYmFubmVyIHRlcnBhc2FuZyBkaSBjbGllbnQgZGFzaGJvYXJkIgplY2hvICLwn5OxIEtvbnRhazogJENPTlRBQ1RfVEVMRUdSQU0iCmVjaG8gIj09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT0i
SCRIPT_INSTALLPROTECT5_SH,
            'installprotect6.sh' => <<<'SCRIPT_INSTALLPROTECT6_SH'
IyEvYmluL2Jhc2gKCkJSQU5EX05BTUU9IiR7QlJBTkRfTkFNRTotSmhvbmFsZXkgVGVjaH0iCkJSQU5EX1RFWFQ9IiR7QlJBTkRfVEVYVDotUHJvdGVjdCBCeSBKaG9uYWxleX0iCgpSRU1PVEVfUEFUSD0iL3Zhci93d3cvcHRlcm9kYWN0eWwvYXBwL0h0dHAvQ29udHJvbGxlcnMvQWRtaW4vU2V0dGluZ3MvSW5kZXhDb250cm9sbGVyLnBocCIKVElNRVNUQU1QPSQoZGF0ZSAtdSArIiVZLSVtLSVkLSVILSVNLSVTIikKQkFDS1VQX1BBVEg9IiR7UkVNT1RFX1BBVEh9LmJha18ke1RJTUVTVEFNUH0iCgplY2hvICLwn5qAIE1lbWFzYW5nIHByb3Rla3NpIEFudGkgQWtzZXMgU2V0dGluZ3MuLi4iCgppZiBbIC1mICIkUkVNT1RFX1BBVEgiIF07IHRoZW4KICBtdiAiJFJFTU9URV9QQVRIIiAiJEJBQ0tVUF9QQVRIIgogIGVjaG8gIvCfk6YgQmFja3VwIGZpbGUgbGFtYSBkaWJ1YXQgZGkgJEJBQ0tVUF9QQVRIIgpmaQoKbWtkaXIgLXAgIiQoZGlybmFtZSAiJFJFTU9URV9QQVRIIikiCmNobW9kIDc1NSAiJChkaXJuYW1lICIkUkVNT1RFX1BBVEgiKSIKCmNhdCA+ICIkUkVNT1RFX1BBVEgiIDw8ICdFT0YnCjw/cGhwCgpuYW1lc3BhY2UgUHRlcm9kYWN0eWxcSHR0cFxDb250cm9sbGVyc1xBZG1pblxTZXR0aW5nczsKCnVzZSBJbGx1bWluYXRlXFZpZXdcVmlldzsKdXNlIElsbHVtaW5hdGVcSHR0cFxSZWRpcmVjdFJlc3BvbnNlOwp1c2UgSWxsdW1pbmF0ZVxTdXBwb3J0XEZhY2FkZXNcQXV0aDsKdXNlIFByb2xvZ3VlXEFsZXJ0c1xBbGVydHNNZXNzYWdlQmFnOwp1c2UgSWxsdW1pbmF0ZVxDb250cmFjdHNcQ29uc29sZVxLZXJuZWw7CnVzZSBJbGx1bWluYXRlXFZpZXdcRmFjdG9yeSBhcyBWaWV3RmFjdG9yeTsKdXNlIFB0ZXJvZGFjdHlsXEh0dHBcQ29udHJvbGxlcnNcQ29udHJvbGxlcjsKdXNlIFB0ZXJvZGFjdHlsXFRyYWl0c1xIZWxwZXJzXEF2YWlsYWJsZUxhbmd1YWdlczsKdXNlIFB0ZXJvZGFjdHlsXFNlcnZpY2VzXEhlbHBlcnNcU29mdHdhcmVWZXJzaW9uU2VydmljZTsKdXNlIFB0ZXJvZGFjdHlsXENvbnRyYWN0c1xSZXBvc2l0b3J5XFNldHRpbmdzUmVwb3NpdG9yeUludGVyZmFjZTsKdXNlIFB0ZXJvZGFjdHlsXEh0dHBcUmVxdWVzdHNcQWRtaW5cU2V0dGluZ3NcQmFzZVNldHRpbmdzRm9ybVJlcXVlc3Q7CgpjbGFzcyBJbmRleENvbnRyb2xsZXIgZXh0ZW5kcyBDb250cm9sbGVyCnsKICAgIHVzZSBBdmFpbGFibGVMYW5ndWFnZXM7CgogICAgLyoqCiAgICAgKiBJbmRleENvbnRyb2xsZXIgY29uc3RydWN0b3IuCiAgICAgKi8KICAgIHB1YmxpYyBmdW5jdGlvbiBfX2NvbnN0cnVjdCgKICAgICAgICBwcml2YXRlIEFsZXJ0c01lc3NhZ2VCYWcgJGFsZXJ0LAogICAgICAgIHByaXZhdGUgS2VybmVsICRrZXJuZWwsCiAgICAgICAgcHJpdmF0ZSBTZXR0aW5nc1JlcG9zaXRvcnlJbnRlcmZhY2UgJHNldHRpbmdzLAogICAgICAgIHByaXZhdGUgU29mdHdhcmVWZXJzaW9uU2VydmljZSAkdmVyc2lvblNlcnZpY2UsCiAgICAgICAgcHJpdmF0ZSBWaWV3RmFjdG9yeSAkdmlldwogICAgKSB7CiAgICB9CgogICAgLyoqCiAgICAgKiBSZW5kZXIgdGhlIFVJIGZvciBiYXNpYyBQYW5lbCBzZXR0aW5ncy4KICAgICAqLwogICAgcHVibGljIGZ1bmN0aW9uIGluZGV4KCk6IFZpZXcKICAgIHsKICAgICAgICAvLyDwn5SSIEFudGkgYWtzZXMgbWVudSBTZXR0aW5ncyBzZWxhaW4gdXNlciBJRCAxCiAgICAgICAgJHVzZXIgPSBBdXRoOjp1c2VyKCk7CiAgICAgICAgaWYgKCEkdXNlciB8fCAkdXNlci0+aWQgIT09IDEpIHsKICAgICAgICAgICAgYWJvcnQoNDAzLCAnSmhvbmFsZXkgUHJvdGVjdCAtIEFrc2VzIGRpdG9sYWvinYwnKTsKICAgICAgICB9CgogICAgICAgIHJldHVybiAkdGhpcy0+dmlldy0+bWFrZSgnYWRtaW4uc2V0dGluZ3MuaW5kZXgnLCBbCiAgICAgICAgICAgICd2ZXJzaW9uJyA9PiAkdGhpcy0+dmVyc2lvblNlcnZpY2UsCiAgICAgICAgICAgICdsYW5ndWFnZXMnID0+ICR0aGlzLT5nZXRBdmFpbGFibGVMYW5ndWFnZXModHJ1ZSksCiAgICAgICAgXSk7CiAgICB9CgogICAgLyoqCiAgICAgKiBIYW5kbGUgc2V0dGluZ3MgdXBkYXRlLgogICAgICoKICAgICAqIEB0aHJvd3MgXFB0ZXJvZGFjdHlsXEV4Y2VwdGlvbnNcTW9kZWxcRGF0YVZhbGlkYXRpb25FeGNlcHRpb24KICAgICAqIEB0aHJvd3MgXFB0ZXJvZGFjdHlsXEV4Y2VwdGlvbnNcUmVwb3NpdG9yeVxSZWNvcmROb3RGb3VuZEV4Y2VwdGlvbgogICAgICovCiAgICBwdWJsaWMgZnVuY3Rpb24gdXBkYXRlKEJhc2VTZXR0aW5nc0Zvcm1SZXF1ZXN0ICRyZXF1ZXN0KTogUmVkaXJlY3RSZXNwb25zZQogICAgewogICAgICAgIC8vIPCflJIgQW50aSBha3NlcyB1cGRhdGUgc2V0dGluZ3Mgc2VsYWluIHVzZXIgSUQgMQogICAgICAgICR1c2VyID0gQXV0aDo6dXNlcigpOwogICAgICAgIGlmICghJHVzZXIgfHwgJHVzZXItPmlkICE9PSAxKSB7CiAgICAgICAgICAgIGFib3J0KDQwMywgJ0pob25hbGV5IFByb3RlY3QgdC5tZS9KaG9uYWxleSAtIEFrc2VzIGRpdG9sYWsnKTsKICAgICAgICB9CgogICAgICAgIGZvcmVhY2ggKCRyZXF1ZXN0LT5ub3JtYWxpemUoKSBhcyAka2V5ID0+ICR2YWx1ZSkgewogICAgICAgICAgICAkdGhpcy0+c2V0dGluZ3MtPnNldCgnc2V0dGluZ3M6OicgLiAka2V5LCAkdmFsdWUpOwogICAgICAgIH0KCiAgICAgICAgJHRoaXMtPmtlcm5lbC0+Y2FsbCgncXVldWU6cmVzdGFydCcpOwogICAgICAgICR0aGlzLT5hbGVydC0+c3VjY2VzcygKICAgICAgICAgICAgJ1BhbmVsIHNldHRpbmdzIGhhdmUgYmVlbiB1cGRhdGVkIHN1Y2Nlc3NmdWxseSBhbmQgdGhlIHF1ZXVlIHdvcmtlciB3YXMgcmVzdGFydGVkIHRvIGFwcGx5IHRoZXNlIGNoYW5nZXMuJwogICAgICAgICktPmZsYXNoKCk7CgogICAgICAgIHJldHVybiByZWRpcmVjdCgpLT5yb3V0ZSgnYWRtaW4uc2V0dGluZ3MnKTsKICAgIH0KfQpFT0YKCmNobW9kIDY0NCAiJFJFTU9URV9QQVRIIgoKIyBBcHBseSBicmFuZCBjdXN0b21pemF0aW9uCnNlZCAtaSAic3xKaG9uYWxleSBQcm90ZWN0fCR7QlJBTkRfVEVYVH18ZyIgIiRSRU1PVEVfUEFUSCIgMj4vZGV2L251bGwgfHwgdHJ1ZQpzZWQgLWkgInN8SmhvbmFsZXkgVGVjaHwke0JSQU5EX05BTUV9fGciICIkUkVNT1RFX1BBVEgiIDI+L2Rldi9udWxsIHx8IHRydWUKCmVjaG8gIuKchSBQcm90ZWtzaSBBbnRpIEFrc2VzIFNldHRpbmdzIGJlcmhhc2lsIGRpcGFzYW5nISIKZWNobyAi8J+TgiBMb2thc2kgZmlsZTogJFJFTU9URV9QQVRIIgplY2hvICLwn5eC77iPIEJhY2t1cCBmaWxlIGxhbWE6ICRCQUNLVVBfUEFUSCAoamlrYSBzZWJlbHVtbnlhIGFkYSkiCmVjaG8gIvCflJIgSGFueWEgQWRtaW4gKElEIDEpIHlhbmcgYmlzYSBBa3NlcyBTZXR0aW5ncy4iCg==
SCRIPT_INSTALLPROTECT6_SH,
            'installprotect7.sh' => <<<'SCRIPT_INSTALLPROTECT7_SH'
IyEvYmluL2Jhc2gKCkJSQU5EX05BTUU9IiR7QlJBTkRfTkFNRTotSmhvbmFsZXkgVGVjaH0iCkJSQU5EX1RFWFQ9IiR7QlJBTkRfVEVYVDotUHJvdGVjdCBCeSBKaG9uYWxleX0iCgpSRU1PVEVfUEFUSD0iL3Zhci93d3cvcHRlcm9kYWN0eWwvYXBwL0h0dHAvQ29udHJvbGxlcnMvQXBpL0NsaWVudC9TZXJ2ZXJzL0ZpbGVDb250cm9sbGVyLnBocCIKVElNRVNUQU1QPSQoZGF0ZSAtdSArIiVZLSVtLSVkLSVILSVNLSVTIikKQkFDS1VQX1BBVEg9IiR7UkVNT1RFX1BBVEh9LmJha18ke1RJTUVTVEFNUH0iCgplY2hvICLwn5qAIE1lbWFzYW5nIHByb3Rla3NpIEFudGkgQWtzZXMgU2VydmVyIEZpbGUgQ29udHJvbGxlci4uLiIKCmlmIFsgLWYgIiRSRU1PVEVfUEFUSCIgXTsgdGhlbgogIG12ICIkUkVNT1RFX1BBVEgiICIkQkFDS1VQX1BBVEgiCiAgZWNobyAi8J+TpiBCYWNrdXAgZmlsZSBsYW1hIGRpYnVhdCBkaSAkQkFDS1VQX1BBVEgiCmZpCgpta2RpciAtcCAiJChkaXJuYW1lICIkUkVNT1RFX1BBVEgiKSIKY2htb2QgNzU1ICIkKGRpcm5hbWUgIiRSRU1PVEVfUEFUSCIpIgoKY2F0ID4gIiRSRU1PVEVfUEFUSCIgPDwgJ0VPRicKPD9waHAKCm5hbWVzcGFjZSBQdGVyb2RhY3R5bFxIdHRwXENvbnRyb2xsZXJzXEFwaVxDbGllbnRcU2VydmVyczsKCnVzZSBDYXJib25cQ2FyYm9uSW1tdXRhYmxlOwp1c2UgSWxsdW1pbmF0ZVxIdHRwXFJlc3BvbnNlOwp1c2UgSWxsdW1pbmF0ZVxIdHRwXEpzb25SZXNwb25zZTsKdXNlIFB0ZXJvZGFjdHlsXE1vZGVsc1xTZXJ2ZXI7CnVzZSBQdGVyb2RhY3R5bFxGYWNhZGVzXEFjdGl2aXR5Owp1c2UgUHRlcm9kYWN0eWxcU2VydmljZXNcTm9kZXNcTm9kZUpXVFNlcnZpY2U7CnVzZSBQdGVyb2RhY3R5bFxSZXBvc2l0b3JpZXNcV2luZ3NcRGFlbW9uRmlsZVJlcG9zaXRvcnk7CnVzZSBQdGVyb2RhY3R5bFxUcmFuc2Zvcm1lcnNcQXBpXENsaWVudFxGaWxlT2JqZWN0VHJhbnNmb3JtZXI7CnVzZSBQdGVyb2RhY3R5bFxIdHRwXENvbnRyb2xsZXJzXEFwaVxDbGllbnRcQ2xpZW50QXBpQ29udHJvbGxlcjsKdXNlIFB0ZXJvZGFjdHlsXEh0dHBcUmVxdWVzdHNcQXBpXENsaWVudFxTZXJ2ZXJzXEZpbGVzXENvcHlGaWxlUmVxdWVzdDsKdXNlIFB0ZXJvZGFjdHlsXEh0dHBcUmVxdWVzdHNcQXBpXENsaWVudFxTZXJ2ZXJzXEZpbGVzXFB1bGxGaWxlUmVxdWVzdDsKdXNlIFB0ZXJvZGFjdHlsXEh0dHBcUmVxdWVzdHNcQXBpXENsaWVudFxTZXJ2ZXJzXEZpbGVzXExpc3RGaWxlc1JlcXVlc3Q7CnVzZSBQdGVyb2RhY3R5bFxIdHRwXFJlcXVlc3RzXEFwaVxDbGllbnRcU2VydmVyc1xGaWxlc1xDaG1vZEZpbGVzUmVxdWVzdDsKdXNlIFB0ZXJvZGFjdHlsXEh0dHBcUmVxdWVzdHNcQXBpXENsaWVudFxTZXJ2ZXJzXEZpbGVzXERlbGV0ZUZpbGVSZXF1ZXN0Owp1c2UgUHRlcm9kYWN0eWxcSHR0cFxSZXF1ZXN0c1xBcGlcQ2xpZW50XFNlcnZlcnNcRmlsZXNcUmVuYW1lRmlsZVJlcXVlc3Q7CnVzZSBQdGVyb2RhY3R5bFxIdHRwXFJlcXVlc3RzXEFwaVxDbGllbnRcU2VydmVyc1xGaWxlc1xDcmVhdGVGb2xkZXJSZXF1ZXN0Owp1c2UgUHRlcm9kYWN0eWxcSHR0cFxSZXF1ZXN0c1xBcGlcQ2xpZW50XFNlcnZlcnNcRmlsZXNcQ29tcHJlc3NGaWxlc1JlcXVlc3Q7CnVzZSBQdGVyb2RhY3R5bFxIdHRwXFJlcXVlc3RzXEFwaVxDbGllbnRcU2VydmVyc1xGaWxlc1xEZWNvbXByZXNzRmlsZXNSZXF1ZXN0Owp1c2UgUHRlcm9kYWN0eWxcSHR0cFxSZXF1ZXN0c1xBcGlcQ2xpZW50XFNlcnZlcnNcRmlsZXNcR2V0RmlsZUNvbnRlbnRzUmVxdWVzdDsKdXNlIFB0ZXJvZGFjdHlsXEh0dHBcUmVxdWVzdHNcQXBpXENsaWVudFxTZXJ2ZXJzXEZpbGVzXFdyaXRlRmlsZUNvbnRlbnRSZXF1ZXN0OwoKY2xhc3MgRmlsZUNvbnRyb2xsZXIgZXh0ZW5kcyBDbGllbnRBcGlDb250cm9sbGVyCnsKICAgIHB1YmxpYyBmdW5jdGlvbiBfX2NvbnN0cnVjdCgKICAgICAgICBwcml2YXRlIE5vZGVKV1RTZXJ2aWNlICRqd3RTZXJ2aWNlLAogICAgICAgIHByaXZhdGUgRGFlbW9uRmlsZVJlcG9zaXRvcnkgJGZpbGVSZXBvc2l0b3J5CiAgICApIHsKICAgICAgICBwYXJlbnQ6Ol9fY29uc3RydWN0KCk7CiAgICB9CgogICAgLyoqCiAgICAgKiDwn5SSIEZ1bmdzaSB0YW1iYWhhbjogQ2VnYWggYWtzZXMgc2VydmVyIG9yYW5nIGxhaW4uCiAgICAgKi8KICAgIHByaXZhdGUgZnVuY3Rpb24gY2hlY2tTZXJ2ZXJBY2Nlc3MoJHJlcXVlc3QsIFNlcnZlciAkc2VydmVyKQogICAgewogICAgICAgICR1c2VyID0gJHJlcXVlc3QtPnVzZXIoKTsKCiAgICAgICAgLy8gQWRtaW4gKHVzZXIgaWQgPSAxKSBiZWJhcyBha3NlcyBzZW11YQogICAgICAgIGlmICgoaW50KSAkdXNlci0+aWQgPT09IDEpIHsKICAgICAgICAgICAgcmV0dXJuOwogICAgICAgIH0KCiAgICAgICAgLy8gSmlrYSBzZXJ2ZXIgYnVrYW4gbWlsaWsgdXNlciwgdG9sYWsgYWtzZXMKICAgICAgICBpZiAoKGludCkgJHNlcnZlci0+b3duZXJfaWQgIT09IChpbnQpICR1c2VyLT5pZCkgewogICAgICAgICAgICBhYm9ydCg0MDMsICdBbmRhIHRpZGFrIG1lbWlsaWtpIGFrc2VzIGtlIHNlcnZlciBpbmkuJyk7CiAgICAgICAgfQogICAgfQoKICAgIHB1YmxpYyBmdW5jdGlvbiBkaXJlY3RvcnkoTGlzdEZpbGVzUmVxdWVzdCAkcmVxdWVzdCwgU2VydmVyICRzZXJ2ZXIpOiBhcnJheQogICAgewogICAgICAgICR0aGlzLT5jaGVja1NlcnZlckFjY2VzcygkcmVxdWVzdCwgJHNlcnZlcik7CgogICAgICAgICRjb250ZW50cyA9ICR0aGlzLT5maWxlUmVwb3NpdG9yeQogICAgICAgICAgICAtPnNldFNlcnZlcigkc2VydmVyKQogICAgICAgICAgICAtPmdldERpcmVjdG9yeSgkcmVxdWVzdC0+Z2V0KCdkaXJlY3RvcnknKSA/PyAnLycpOwoKICAgICAgICByZXR1cm4gJHRoaXMtPmZyYWN0YWwtPmNvbGxlY3Rpb24oJGNvbnRlbnRzKQogICAgICAgICAgICAtPnRyYW5zZm9ybVdpdGgoJHRoaXMtPmdldFRyYW5zZm9ybWVyKEZpbGVPYmplY3RUcmFuc2Zvcm1lcjo6Y2xhc3MpKQogICAgICAgICAgICAtPnRvQXJyYXkoKTsKICAgIH0KCiAgICBwdWJsaWMgZnVuY3Rpb24gY29udGVudHMoR2V0RmlsZUNvbnRlbnRzUmVxdWVzdCAkcmVxdWVzdCwgU2VydmVyICRzZXJ2ZXIpOiBSZXNwb25zZQogICAgewogICAgICAgICR0aGlzLT5jaGVja1NlcnZlckFjY2VzcygkcmVxdWVzdCwgJHNlcnZlcik7CgogICAgICAgICRyZXNwb25zZSA9ICR0aGlzLT5maWxlUmVwb3NpdG9yeS0+c2V0U2VydmVyKCRzZXJ2ZXIpLT5nZXRDb250ZW50KAogICAgICAgICAgICAkcmVxdWVzdC0+Z2V0KCdmaWxlJyksCiAgICAgICAgICAgIGNvbmZpZygncHRlcm9kYWN0eWwuZmlsZXMubWF4X2VkaXRfc2l6ZScpCiAgICAgICAgKTsKCiAgICAgICAgQWN0aXZpdHk6OmV2ZW50KCdzZXJ2ZXI6ZmlsZS5yZWFkJyktPnByb3BlcnR5KCdmaWxlJywgJHJlcXVlc3QtPmdldCgnZmlsZScpKS0+bG9nKCk7CgogICAgICAgIHJldHVybiBuZXcgUmVzcG9uc2UoJHJlc3BvbnNlLCBSZXNwb25zZTo6SFRUUF9PSywgWydDb250ZW50LVR5cGUnID0+ICd0ZXh0L3BsYWluJ10pOwogICAgfQoKICAgIHB1YmxpYyBmdW5jdGlvbiBkb3dubG9hZChHZXRGaWxlQ29udGVudHNSZXF1ZXN0ICRyZXF1ZXN0LCBTZXJ2ZXIgJHNlcnZlcik6IGFycmF5CiAgICB7CiAgICAgICAgJHRoaXMtPmNoZWNrU2VydmVyQWNjZXNzKCRyZXF1ZXN0LCAkc2VydmVyKTsKCiAgICAgICAgJHRva2VuID0gJHRoaXMtPmp3dFNlcnZpY2UKICAgICAgICAgICAgLT5zZXRFeHBpcmVzQXQoQ2FyYm9uSW1tdXRhYmxlOjpub3coKS0+YWRkTWludXRlcygxNSkpCiAgICAgICAgICAgIC0+c2V0VXNlcigkcmVxdWVzdC0+dXNlcigpKQogICAgICAgICAgICAtPnNldENsYWltcyhbCiAgICAgICAgICAgICAgICAnZmlsZV9wYXRoJyA9PiByYXd1cmxkZWNvZGUoJHJlcXVlc3QtPmdldCgnZmlsZScpKSwKICAgICAgICAgICAgICAgICdzZXJ2ZXJfdXVpZCcgPT4gJHNlcnZlci0+dXVpZCwKICAgICAgICAgICAgXSkKICAgICAgICAgICAgLT5oYW5kbGUoJHNlcnZlci0+bm9kZSwgJHJlcXVlc3QtPnVzZXIoKS0+aWQgLiAkc2VydmVyLT51dWlkKTsKCiAgICAgICAgQWN0aXZpdHk6OmV2ZW50KCdzZXJ2ZXI6ZmlsZS5kb3dubG9hZCcpLT5wcm9wZXJ0eSgnZmlsZScsICRyZXF1ZXN0LT5nZXQoJ2ZpbGUnKSktPmxvZygpOwoKICAgICAgICByZXR1cm4gWwogICAgICAgICAgICAnb2JqZWN0JyA9PiAnc2lnbmVkX3VybCcsCiAgICAgICAgICAgICdhdHRyaWJ1dGVzJyA9PiBbCiAgICAgICAgICAgICAgICAndXJsJyA9PiBzcHJpbnRmKAogICAgICAgICAgICAgICAgICAgICclcy9kb3dubG9hZC9maWxlP3Rva2VuPSVzJywKICAgICAgICAgICAgICAgICAgICAkc2VydmVyLT5ub2RlLT5nZXRDb25uZWN0aW9uQWRkcmVzcygpLAogICAgICAgICAgICAgICAgICAgICR0b2tlbi0+dG9TdHJpbmcoKQogICAgICAgICAgICAgICAgKSwKICAgICAgICAgICAgXSwKICAgICAgICBdOwogICAgfQoKICAgIHB1YmxpYyBmdW5jdGlvbiB3cml0ZShXcml0ZUZpbGVDb250ZW50UmVxdWVzdCAkcmVxdWVzdCwgU2VydmVyICRzZXJ2ZXIpOiBKc29uUmVzcG9uc2UKICAgIHsKICAgICAgICAkdGhpcy0+Y2hlY2tTZXJ2ZXJBY2Nlc3MoJHJlcXVlc3QsICRzZXJ2ZXIpOwoKICAgICAgICAkdGhpcy0+ZmlsZVJlcG9zaXRvcnktPnNldFNlcnZlcigkc2VydmVyKS0+cHV0Q29udGVudCgkcmVxdWVzdC0+Z2V0KCdmaWxlJyksICRyZXF1ZXN0LT5nZXRDb250ZW50KCkpOwoKICAgICAgICBBY3Rpdml0eTo6ZXZlbnQoJ3NlcnZlcjpmaWxlLndyaXRlJyktPnByb3BlcnR5KCdmaWxlJywgJHJlcXVlc3QtPmdldCgnZmlsZScpKS0+bG9nKCk7CgogICAgICAgIHJldHVybiBuZXcgSnNvblJlc3BvbnNlKFtdLCBSZXNwb25zZTo6SFRUUF9OT19DT05URU5UKTsKICAgIH0KCiAgICBwdWJsaWMgZnVuY3Rpb24gY3JlYXRlKENyZWF0ZUZvbGRlclJlcXVlc3QgJHJlcXVlc3QsIFNlcnZlciAkc2VydmVyKTogSnNvblJlc3BvbnNlCiAgICB7CiAgICAgICAgJHRoaXMtPmNoZWNrU2VydmVyQWNjZXNzKCRyZXF1ZXN0LCAkc2VydmVyKTsKCiAgICAgICAgJHRoaXMtPmZpbGVSZXBvc2l0b3J5CiAgICAgICAgICAgIC0+c2V0U2VydmVyKCRzZXJ2ZXIpCiAgICAgICAgICAgIC0+Y3JlYXRlRGlyZWN0b3J5KCRyZXF1ZXN0LT5pbnB1dCgnbmFtZScpLCAkcmVxdWVzdC0+aW5wdXQoJ3Jvb3QnLCAnLycpKTsKCiAgICAgICAgQWN0aXZpdHk6OmV2ZW50KCdzZXJ2ZXI6ZmlsZS5jcmVhdGUtZGlyZWN0b3J5JykKICAgICAgICAgICAgLT5wcm9wZXJ0eSgnbmFtZScsICRyZXF1ZXN0LT5pbnB1dCgnbmFtZScpKQogICAgICAgICAgICAtPnByb3BlcnR5KCdkaXJlY3RvcnknLCAkcmVxdWVzdC0+aW5wdXQoJ3Jvb3QnKSkKICAgICAgICAgICAgLT5sb2coKTsKCiAgICAgICAgcmV0dXJuIG5ldyBKc29uUmVzcG9uc2UoW10sIFJlc3BvbnNlOjpIVFRQX05PX0NPTlRFTlQpOwogICAgfQoKICAgIHB1YmxpYyBmdW5jdGlvbiByZW5hbWUoUmVuYW1lRmlsZVJlcXVlc3QgJHJlcXVlc3QsIFNlcnZlciAkc2VydmVyKTogSnNvblJlc3BvbnNlCiAgICB7CiAgICAgICAgJHRoaXMtPmNoZWNrU2VydmVyQWNjZXNzKCRyZXF1ZXN0LCAkc2VydmVyKTsKCiAgICAgICAgJHRoaXMtPmZpbGVSZXBvc2l0b3J5CiAgICAgICAgICAgIC0+c2V0U2VydmVyKCRzZXJ2ZXIpCiAgICAgICAgICAgIC0+cmVuYW1lRmlsZXMoJHJlcXVlc3QtPmlucHV0KCdyb290JyksICRyZXF1ZXN0LT5pbnB1dCgnZmlsZXMnKSk7CgogICAgICAgIEFjdGl2aXR5OjpldmVudCgnc2VydmVyOmZpbGUucmVuYW1lJykKICAgICAgICAgICAgLT5wcm9wZXJ0eSgnZGlyZWN0b3J5JywgJHJlcXVlc3QtPmlucHV0KCdyb290JykpCiAgICAgICAgICAgIC0+cHJvcGVydHkoJ2ZpbGVzJywgJHJlcXVlc3QtPmlucHV0KCdmaWxlcycpKQogICAgICAgICAgICAtPmxvZygpOwoKICAgICAgICByZXR1cm4gbmV3IEpzb25SZXNwb25zZShbXSwgUmVzcG9uc2U6OkhUVFBfTk9fQ09OVEVOVCk7CiAgICB9CgogICAgcHVibGljIGZ1bmN0aW9uIGNvcHkoQ29weUZpbGVSZXF1ZXN0ICRyZXF1ZXN0LCBTZXJ2ZXIgJHNlcnZlcik6IEpzb25SZXNwb25zZQogICAgewogICAgICAgICR0aGlzLT5jaGVja1NlcnZlckFjY2VzcygkcmVxdWVzdCwgJHNlcnZlcik7CgogICAgICAgICR0aGlzLT5maWxlUmVwb3NpdG9yeQogICAgICAgICAgICAtPnNldFNlcnZlcigkc2VydmVyKQogICAgICAgICAgICAtPmNvcHlGaWxlKCRyZXF1ZXN0LT5pbnB1dCgnbG9jYXRpb24nKSk7CgogICAgICAgIEFjdGl2aXR5OjpldmVudCgnc2VydmVyOmZpbGUuY29weScpLT5wcm9wZXJ0eSgnZmlsZScsICRyZXF1ZXN0LT5pbnB1dCgnbG9jYXRpb24nKSktPmxvZygpOwoKICAgICAgICByZXR1cm4gbmV3IEpzb25SZXNwb25zZShbXSwgUmVzcG9uc2U6OkhUVFBfTk9fQ09OVEVOVCk7CiAgICB9CgogICAgcHVibGljIGZ1bmN0aW9uIGNvbXByZXNzKENvbXByZXNzRmlsZXNSZXF1ZXN0ICRyZXF1ZXN0LCBTZXJ2ZXIgJHNlcnZlcik6IGFycmF5CiAgICB7CiAgICAgICAgJHRoaXMtPmNoZWNrU2VydmVyQWNjZXNzKCRyZXF1ZXN0LCAkc2VydmVyKTsKCiAgICAgICAgJGZpbGUgPSAkdGhpcy0+ZmlsZVJlcG9zaXRvcnktPnNldFNlcnZlcigkc2VydmVyKS0+Y29tcHJlc3NGaWxlcygKICAgICAgICAgICAgJHJlcXVlc3QtPmlucHV0KCdyb290JyksCiAgICAgICAgICAgICRyZXF1ZXN0LT5pbnB1dCgnZmlsZXMnKQogICAgICAgICk7CgogICAgICAgIEFjdGl2aXR5OjpldmVudCgnc2VydmVyOmZpbGUuY29tcHJlc3MnKQogICAgICAgICAgICAtPnByb3BlcnR5KCdkaXJlY3RvcnknLCAkcmVxdWVzdC0+aW5wdXQoJ3Jvb3QnKSkKICAgICAgICAgICAgLT5wcm9wZXJ0eSgnZmlsZXMnLCAkcmVxdWVzdC0+aW5wdXQoJ2ZpbGVzJykpCiAgICAgICAgICAgIC0+bG9nKCk7CgogICAgICAgIHJldHVybiAkdGhpcy0+ZnJhY3RhbC0+aXRlbSgkZmlsZSkKICAgICAgICAgICAgLT50cmFuc2Zvcm1XaXRoKCR0aGlzLT5nZXRUcmFuc2Zvcm1lcihGaWxlT2JqZWN0VHJhbnNmb3JtZXI6OmNsYXNzKSkKICAgICAgICAgICAgLT50b0FycmF5KCk7CiAgICB9CgogICAgcHVibGljIGZ1bmN0aW9uIGRlY29tcHJlc3MoRGVjb21wcmVzc0ZpbGVzUmVxdWVzdCAkcmVxdWVzdCwgU2VydmVyICRzZXJ2ZXIpOiBKc29uUmVzcG9uc2UKICAgIHsKICAgICAgICAkdGhpcy0+Y2hlY2tTZXJ2ZXJBY2Nlc3MoJHJlcXVlc3QsICRzZXJ2ZXIpOwoKICAgICAgICBzZXRfdGltZV9saW1pdCgzMDApOwoKICAgICAgICAkdGhpcy0+ZmlsZVJlcG9zaXRvcnktPnNldFNlcnZlcigkc2VydmVyKS0+ZGVjb21wcmVzc0ZpbGUoCiAgICAgICAgICAgICRyZXF1ZXN0LT5pbnB1dCgncm9vdCcpLAogICAgICAgICAgICAkcmVxdWVzdC0+aW5wdXQoJ2ZpbGUnKQogICAgICAgICk7CgogICAgICAgIEFjdGl2aXR5OjpldmVudCgnc2VydmVyOmZpbGUuZGVjb21wcmVzcycpCiAgICAgICAgICAgIC0+cHJvcGVydHkoJ2RpcmVjdG9yeScsICRyZXF1ZXN0LT5pbnB1dCgncm9vdCcpKQogICAgICAgICAgICAtPnByb3BlcnR5KCdmaWxlcycsICRyZXF1ZXN0LT5pbnB1dCgnZmlsZScpKQogICAgICAgICAgICAtPmxvZygpOwoKICAgICAgICByZXR1cm4gbmV3IEpzb25SZXNwb25zZShbXSwgSnNvblJlc3BvbnNlOjpIVFRQX05PX0NPTlRFTlQpOwogICAgfQoKICAgIHB1YmxpYyBmdW5jdGlvbiBkZWxldGUoRGVsZXRlRmlsZVJlcXVlc3QgJHJlcXVlc3QsIFNlcnZlciAkc2VydmVyKTogSnNvblJlc3BvbnNlCiAgICB7CiAgICAgICAgJHRoaXMtPmNoZWNrU2VydmVyQWNjZXNzKCRyZXF1ZXN0LCAkc2VydmVyKTsKCiAgICAgICAgJHRoaXMtPmZpbGVSZXBvc2l0b3J5LT5zZXRTZXJ2ZXIoJHNlcnZlciktPmRlbGV0ZUZpbGVzKAogICAgICAgICAgICAkcmVxdWVzdC0+aW5wdXQoJ3Jvb3QnKSwKICAgICAgICAgICAgJHJlcXVlc3QtPmlucHV0KCdmaWxlcycpCiAgICAgICAgKTsKCiAgICAgICAgQWN0aXZpdHk6OmV2ZW50KCdzZXJ2ZXI6ZmlsZS5kZWxldGUnKQogICAgICAgICAgICAtPnByb3BlcnR5KCdkaXJlY3RvcnknLCAkcmVxdWVzdC0+aW5wdXQoJ3Jvb3QnKSkKICAgICAgICAgICAgLT5wcm9wZXJ0eSgnZmlsZXMnLCAkcmVxdWVzdC0+aW5wdXQoJ2ZpbGVzJykpCiAgICAgICAgICAgIC0+bG9nKCk7CgogICAgICAgIHJldHVybiBuZXcgSnNvblJlc3BvbnNlKFtdLCBSZXNwb25zZTo6SFRUUF9OT19DT05URU5UKTsKICAgIH0KCiAgICBwdWJsaWMgZnVuY3Rpb24gY2htb2QoQ2htb2RGaWxlc1JlcXVlc3QgJHJlcXVlc3QsIFNlcnZlciAkc2VydmVyKTogSnNvblJlc3BvbnNlCiAgICB7CiAgICAgICAgJHRoaXMtPmNoZWNrU2VydmVyQWNjZXNzKCRyZXF1ZXN0LCAkc2VydmVyKTsKCiAgICAgICAgJHRoaXMtPmZpbGVSZXBvc2l0b3J5LT5zZXRTZXJ2ZXIoJHNlcnZlciktPmNobW9kRmlsZXMoCiAgICAgICAgICAgICRyZXF1ZXN0LT5pbnB1dCgncm9vdCcpLAogICAgICAgICAgICAkcmVxdWVzdC0+aW5wdXQoJ2ZpbGVzJykKICAgICAgICApOwoKICAgICAgICByZXR1cm4gbmV3IEpzb25SZXNwb25zZShbXSwgUmVzcG9uc2U6OkhUVFBfTk9fQ09OVEVOVCk7CiAgICB9CgogICAgcHVibGljIGZ1bmN0aW9uIHB1bGwoUHVsbEZpbGVSZXF1ZXN0ICRyZXF1ZXN0LCBTZXJ2ZXIgJHNlcnZlcik6IEpzb25SZXNwb25zZQogICAgewogICAgICAgICR0aGlzLT5jaGVja1NlcnZlckFjY2VzcygkcmVxdWVzdCwgJHNlcnZlcik7CgogICAgICAgICR0aGlzLT5maWxlUmVwb3NpdG9yeS0+c2V0U2VydmVyKCRzZXJ2ZXIpLT5wdWxsKAogICAgICAgICAgICAkcmVxdWVzdC0+aW5wdXQoJ3VybCcpLAogICAgICAgICAgICAkcmVxdWVzdC0+aW5wdXQoJ2RpcmVjdG9yeScpLAogICAgICAgICAgICAkcmVxdWVzdC0+c2FmZShbJ2ZpbGVuYW1lJywgJ3VzZV9oZWFkZXInLCAnZm9yZWdyb3VuZCddKQogICAgICAgICk7CgogICAgICAgIEFjdGl2aXR5OjpldmVudCgnc2VydmVyOmZpbGUucHVsbCcpCiAgICAgICAgICAgIC0+cHJvcGVydHkoJ2RpcmVjdG9yeScsICRyZXF1ZXN0LT5pbnB1dCgnZGlyZWN0b3J5JykpCiAgICAgICAgICAgIC0+cHJvcGVydHkoJ3VybCcsICRyZXF1ZXN0LT5pbnB1dCgndXJsJykpCiAgICAgICAgICAgIC0+bG9nKCk7CgogICAgICAgIHJldHVybiBuZXcgSnNvblJlc3BvbnNlKFtdLCBSZXNwb25zZTo6SFRUUF9OT19DT05URU5UKTsKICAgIH0KfQpFT0YKCmNobW9kIDY0NCAiJFJFTU9URV9QQVRIIgoKIyBBcHBseSBicmFuZCBjdXN0b21pemF0aW9uCnNlZCAtaSAic3xBbmRhIHRpZGFrIG1lbWlsaWtpIGFrc2VzIGtlIHNlcnZlciBpbml8JHtCUkFORF9URVhUfSAtIEFrc2VzIGRpdG9sYWt8ZyIgIiRSRU1PVEVfUEFUSCIgMj4vZGV2L251bGwgfHwgdHJ1ZQoKZWNobyAi4pyFIFByb3Rla3NpIEFudGkgQWtzZXMgU2VydmVyIEZpbGUgQ29udHJvbGxlciBiZXJoYXNpbCBkaXBhc2FuZyEiCmVjaG8gIvCfk4IgTG9rYXNpIGZpbGU6ICRSRU1PVEVfUEFUSCIKZWNobyAi8J+Xgu+4jyBCYWNrdXAgZmlsZSBsYW1hOiAkQkFDS1VQX1BBVEggKGppa2Egc2ViZWx1bW55YSBhZGEpIgplY2hvICLwn5SSIEhhbnlhIEFkbWluIChJRCAxKSB5YW5nIGJpc2EgQWtzZXMgU2VydmVyIEZpbGUgQ29udHJvbGxlci4iCg==
SCRIPT_INSTALLPROTECT7_SH,
            'installprotect8.sh' => <<<'SCRIPT_INSTALLPROTECT8_SH'
IyEvYmluL2Jhc2gKCkJSQU5EX05BTUU9IiR7QlJBTkRfTkFNRTotSmhvbmFsZXkgVGVjaH0iCkJSQU5EX1RFWFQ9IiR7QlJBTkRfVEVYVDotUHJvdGVjdCBCeSBKaG9uYWxleX0iCgpSRU1PVEVfUEFUSD0iL3Zhci93d3cvcHRlcm9kYWN0eWwvYXBwL0h0dHAvQ29udHJvbGxlcnMvQXBpL0NsaWVudC9TZXJ2ZXJzL1NlcnZlckNvbnRyb2xsZXIucGhwIgpUSU1FU1RBTVA9JChkYXRlIC11ICsiJVktJW0tJWQtJUgtJU0tJVMiKQpCQUNLVVBfUEFUSD0iJHtSRU1PVEVfUEFUSH0uYmFrXyR7VElNRVNUQU1QfSIKCmVjaG8gIsOwxbjFoeKCrCBNZW1hc2FuZyBwcm90ZWtzaSBBbnRpIEFrc2VzIFNlcnZlciBDb250cm9sbGVyLi4uIgoKaWYgWyAtZiAiJFJFTU9URV9QQVRIIiBdOyB0aGVuCiAgbXYgIiRSRU1PVEVfUEFUSCIgIiRCQUNLVVBfUEFUSCIKICBlY2hvICLDsMW44oCcwqYgQmFja3VwIGZpbGUgbGFtYSBkaWJ1YXQgZGkgJEJBQ0tVUF9QQVRIIgpmaQoKbWtkaXIgLXAgIiQoZGlybmFtZSAiJFJFTU9URV9QQVRIIikiCmNobW9kIDc1NSAiJChkaXJuYW1lICIkUkVNT1RFX1BBVEgiKSIKCmNhdCA+ICIkUkVNT1RFX1BBVEgiIDw8ICdFT0YnCjw/cGhwCgpuYW1lc3BhY2UgUHRlcm9kYWN0eWxcSHR0cFxDb250cm9sbGVyc1xBcGlcQ2xpZW50XFNlcnZlcnM7Cgp1c2UgSWxsdW1pbmF0ZVxTdXBwb3J0XEZhY2FkZXNcQXV0aDsKdXNlIFB0ZXJvZGFjdHlsXE1vZGVsc1xTZXJ2ZXI7CnVzZSBQdGVyb2RhY3R5bFxUcmFuc2Zvcm1lcnNcQXBpXENsaWVudFxTZXJ2ZXJUcmFuc2Zvcm1lcjsKdXNlIFB0ZXJvZGFjdHlsXFNlcnZpY2VzXFNlcnZlcnNcR2V0VXNlclBlcm1pc3Npb25zU2VydmljZTsKdXNlIFB0ZXJvZGFjdHlsXEh0dHBcQ29udHJvbGxlcnNcQXBpXENsaWVudFxDbGllbnRBcGlDb250cm9sbGVyOwp1c2UgUHRlcm9kYWN0eWxcSHR0cFxSZXF1ZXN0c1xBcGlcQ2xpZW50XFNlcnZlcnNcR2V0U2VydmVyUmVxdWVzdDsKCmNsYXNzIFNlcnZlckNvbnRyb2xsZXIgZXh0ZW5kcyBDbGllbnRBcGlDb250cm9sbGVyCnsKICAgIC8qKgogICAgICogU2VydmVyQ29udHJvbGxlciBjb25zdHJ1Y3Rvci4KICAgICAqLwogICAgcHVibGljIGZ1bmN0aW9uIF9fY29uc3RydWN0KHByaXZhdGUgR2V0VXNlclBlcm1pc3Npb25zU2VydmljZSAkcGVybWlzc2lvbnNTZXJ2aWNlKQogICAgewogICAgICAgIHBhcmVudDo6X19jb25zdHJ1Y3QoKTsKICAgIH0KCiAgICAvKioKICAgICAqIFRyYW5zZm9ybSBhbiBpbmRpdmlkdWFsIHNlcnZlciBpbnRvIGEgcmVzcG9uc2UgdGhhdCBjYW4gYmUgY29uc3VtZWQgYnkgYQogICAgICogY2xpZW50IHVzaW5nIHRoZSBBUEkuCiAgICAgKi8KICAgIHB1YmxpYyBmdW5jdGlvbiBpbmRleChHZXRTZXJ2ZXJSZXF1ZXN0ICRyZXF1ZXN0LCBTZXJ2ZXIgJHNlcnZlcik6IGFycmF5CiAgICB7CiAgICAgICAgLy8g8J+UkiBBbnRpIGludGlwIHNlcnZlciBvcmFuZyBsYWluIChrZWN1YWxpIGFkbWluIElEIDEpCiAgICAgICAgJGF1dGhVc2VyID0gQXV0aDo6dXNlcigpOwoKICAgICAgICBpZiAoKGludCkgJGF1dGhVc2VyLT5pZCAhPT0gMSAmJiAoaW50KSAkc2VydmVyLT5vd25lcl9pZCAhPT0gKGludCkgJGF1dGhVc2VyLT5pZCkgewogICAgICAgICAgICBhYm9ydCg0MDMsICdA8J2ZhfCdmYPwnZmK8J2ZifCdmLzwnZmH8J2ZgPCdmZQg8J2Zj/CdmYDwnZi+8J2ZgyDigKIg8J2XlPCdl7jwnZiA8J2XsvCdmIAg8J2Xl/Cdl7Yg8J2Xp/Cdl7zwnZe58J2XrvCdl7jinYwuIPCdl5vwnZeu8J2Xu/CdmIbwnZeuIPCdl5XwnZe28J2YgPCdl64g8J2XoPCdl7LwnZe58J2XtvCdl7XwnZeu8J2YgSDwnZem8J2XsvCdl7/wnZiD8J2XsvCdl78g8J2XoPCdl7bwnZe58J2XtvCdl7gg8J2XpvCdl7LwnZe78J2XsfCdl7bwnZe/8J2Xti4nKTsKICAgICAgICB9CgogICAgICAgIHJldHVybiAkdGhpcy0+ZnJhY3RhbC0+aXRlbSgkc2VydmVyKQogICAgICAgICAgICAtPnRyYW5zZm9ybVdpdGgoJHRoaXMtPmdldFRyYW5zZm9ybWVyKFNlcnZlclRyYW5zZm9ybWVyOjpjbGFzcykpCiAgICAgICAgICAgIC0+YWRkTWV0YShbCiAgICAgICAgICAgICAgICAnaXNfc2VydmVyX293bmVyJyA9PiAkcmVxdWVzdC0+dXNlcigpLT5pZCA9PT0gJHNlcnZlci0+b3duZXJfaWQsCiAgICAgICAgICAgICAgICAndXNlcl9wZXJtaXNzaW9ucycgPT4gJHRoaXMtPnBlcm1pc3Npb25zU2VydmljZS0+aGFuZGxlKCRzZXJ2ZXIsICRyZXF1ZXN0LT51c2VyKCkpLAogICAgICAgICAgICBdKQogICAgICAgICAgICAtPnRvQXJyYXkoKTsKICAgIH0KfQpFT0YKCmNobW9kIDY0NCAiJFJFTU9URV9QQVRIIgoKIyBBcHBseSBicmFuZCBjdXN0b21pemF0aW9uIC0gcmVwbGFjZSB0aGUgdW5pY29kZSBhYm9ydCBtZXNzYWdlCkFCT1JUX0xJTkU9JChncmVwIC1uICJhYm9ydCg0MDMiICIkUkVNT1RFX1BBVEgiIHwgaGVhZCAtMSB8IGN1dCAtZDogLWYxKQppZiBbIC1uICIkQUJPUlRfTElORSIgXTsgdGhlbgogIHNlZCAtaSAiJHtBQk9SVF9MSU5FfXN8YWJvcnQoNDAzLC4qfGFib3J0KDQwMywgJyR7QlJBTkRfVEVYVH0gLSBBa3NlcyBEaXRvbGFrLiBIYW55YSBCaXNhIE1lbGloYXQgU2VydmVyIE1pbGlrIFNlbmRpcmkuJyk7fCIgIiRSRU1PVEVfUEFUSCIgMj4vZGV2L251bGwgfHwgdHJ1ZQpmaQoKZWNobyAi4pyFIFByb3Rla3NpIEFudGkgQWtzZXMgU2VydmVyIENvbnRyb2xsZXIgYmVyaGFzaWwgZGlwYXNhbmchIgplY2hvICLDsMW44oCc4oCaIExva2FzaSBmaWxlOiAkUkVNT1RFX1BBVEgiCmVjaG8gIsOwxbjigJTigJrDr8K4wo8gQmFja3VwIGZpbGUgbGFtYTogJEJBQ0tVUF9QQVRIIChqaWthIHNlYmVsdW1ueWEgYWRhKSIKZWNobyAiw7DFuOKAneKAmSBIYW55YSBBZG1pbiAoSUQgMSkgeWFuZyBiaXNhIEFrc2VzIFNlcnZlciBDb250cm9sbGVyLiIK
SCRIPT_INSTALLPROTECT8_SH,
            'installprotect9.sh' => <<<'SCRIPT_INSTALLPROTECT9_SH'
IyEvYmluL2Jhc2gKCkJSQU5EX05BTUU9IiR7QlJBTkRfTkFNRTotSmhvbmFsZXkgVGVjaH0iCkJSQU5EX1RFWFQ9IiR7QlJBTkRfVEVYVDotUHJvdGVjdCBCeSBKaG9uYWxleX0iCgpSRU1PVEVfUEFUSD0iL3Zhci93d3cvcHRlcm9kYWN0eWwvYXBwL1NlcnZpY2VzL1NlcnZlcnMvRGV0YWlsc01vZGlmaWNhdGlvblNlcnZpY2UucGhwIgpUSU1FU1RBTVA9JChkYXRlIC11ICsiJVktJW0tJWQtJUgtJU0tJVMiKQpCQUNLVVBfUEFUSD0iJHtSRU1PVEVfUEFUSH0uYmFrXyR7VElNRVNUQU1QfSIKCmVjaG8gIvCfmoAgTWVtYXNhbmcgcHJvdGVrc2kgQW50aSBNb2RpZmlrYXNpIFNlcnZlci4uLiIKCmlmIFsgLWYgIiRSRU1PVEVfUEFUSCIgXTsgdGhlbgogIG12ICIkUkVNT1RFX1BBVEgiICIkQkFDS1VQX1BBVEgiCiAgZWNobyAi8J+TpiBCYWNrdXAgZmlsZSBsYW1hIGRpYnVhdCBkaSAkQkFDS1VQX1BBVEgiCmZpCgpta2RpciAtcCAiJChkaXJuYW1lICIkUkVNT1RFX1BBVEgiKSIKY2htb2QgNzU1ICIkKGRpcm5hbWUgIiRSRU1PVEVfUEFUSCIpIgoKY2F0ID4gIiRSRU1PVEVfUEFUSCIgPDwgJ0VPRicKPD9waHAKCm5hbWVzcGFjZSBQdGVyb2RhY3R5bFxTZXJ2aWNlc1xTZXJ2ZXJzOwoKdXNlIElsbHVtaW5hdGVcU3VwcG9ydFxBcnI7CnVzZSBQdGVyb2RhY3R5bFxNb2RlbHNcU2VydmVyOwp1c2UgSWxsdW1pbmF0ZVxTdXBwb3J0XEZhY2FkZXNcQXV0aDsKdXNlIElsbHVtaW5hdGVcRGF0YWJhc2VcQ29ubmVjdGlvbkludGVyZmFjZTsKdXNlIFB0ZXJvZGFjdHlsXFRyYWl0c1xTZXJ2aWNlc1xSZXR1cm5zVXBkYXRlZE1vZGVsczsKdXNlIFB0ZXJvZGFjdHlsXFJlcG9zaXRvcmllc1xXaW5nc1xEYWVtb25TZXJ2ZXJSZXBvc2l0b3J5Owp1c2UgUHRlcm9kYWN0eWxcRXhjZXB0aW9uc1xIdHRwXENvbm5lY3Rpb25cRGFlbW9uQ29ubmVjdGlvbkV4Y2VwdGlvbjsKCmNsYXNzIERldGFpbHNNb2RpZmljYXRpb25TZXJ2aWNlCnsKICAgIHVzZSBSZXR1cm5zVXBkYXRlZE1vZGVsczsKCiAgICBwdWJsaWMgZnVuY3Rpb24gX19jb25zdHJ1Y3QoCiAgICAgICAgcHJpdmF0ZSBDb25uZWN0aW9uSW50ZXJmYWNlICRjb25uZWN0aW9uLAogICAgICAgIHByaXZhdGUgRGFlbW9uU2VydmVyUmVwb3NpdG9yeSAkc2VydmVyUmVwb3NpdG9yeQogICAgKSB7fQoKICAgIC8qKgogICAgICogVXBkYXRlIHRoZSBkZXRhaWxzIGZvciBhIHNpbmdsZSBzZXJ2ZXIgaW5zdGFuY2UuCiAgICAgKgogICAgICogQHRocm93cyBcVGhyb3dhYmxlCiAgICAgKi8KICAgIHB1YmxpYyBmdW5jdGlvbiBoYW5kbGUoU2VydmVyICRzZXJ2ZXIsIGFycmF5ICRkYXRhKTogU2VydmVyCiAgICB7CiAgICAgICAgLy8g8J+aqyBCYXRhc2kgYWtzZXMgaGFueWEgdW50dWsgdXNlciBJRCAxCiAgICAgICAgJHVzZXIgPSBBdXRoOjp1c2VyKCk7CiAgICAgICAgaWYgKCEkdXNlciB8fCAoaW50KSAkdXNlci0+aWQgIT09IDEpIHsKICAgICAgICAgICAgYWJvcnQoNDAzLCAnQWtzZXMgZGl0b2xhazogaGFueWEgYWRtaW4gdXRhbWEgeWFuZyBiaXNhIG1lbmd1YmFoIGRldGFpbCBzZXJ2ZXIuJyk7CiAgICAgICAgfQoKICAgICAgICByZXR1cm4gJHRoaXMtPmNvbm5lY3Rpb24tPnRyYW5zYWN0aW9uKGZ1bmN0aW9uICgpIHVzZSAoJGRhdGEsICRzZXJ2ZXIpIHsKICAgICAgICAgICAgJG93bmVyID0gJHNlcnZlci0+b3duZXJfaWQ7CgogICAgICAgICAgICAkc2VydmVyLT5mb3JjZUZpbGwoWwogICAgICAgICAgICAgICAgJ2V4dGVybmFsX2lkJyA9PiBBcnI6OmdldCgkZGF0YSwgJ2V4dGVybmFsX2lkJyksCiAgICAgICAgICAgICAgICAnb3duZXJfaWQnID0+IEFycjo6Z2V0KCRkYXRhLCAnb3duZXJfaWQnKSwKICAgICAgICAgICAgICAgICduYW1lJyA9PiBBcnI6OmdldCgkZGF0YSwgJ25hbWUnKSwKICAgICAgICAgICAgICAgICdkZXNjcmlwdGlvbicgPT4gQXJyOjpnZXQoJGRhdGEsICdkZXNjcmlwdGlvbicpID8/ICcnLAogICAgICAgICAgICBdKS0+c2F2ZU9yRmFpbCgpOwoKICAgICAgICAgICAgLy8gSmlrYSBvd25lciBiZXJ1YmFoLCByZXZva2UgdG9rZW4gbGFtYQogICAgICAgICAgICBpZiAoJHNlcnZlci0+b3duZXJfaWQgIT09ICRvd25lcikgewogICAgICAgICAgICAgICAgdHJ5IHsKICAgICAgICAgICAgICAgICAgICAkdGhpcy0+c2VydmVyUmVwb3NpdG9yeS0+c2V0U2VydmVyKCRzZXJ2ZXIpLT5yZXZva2VVc2VySlRJKCRvd25lcik7CiAgICAgICAgICAgICAgICB9IGNhdGNoIChEYWVtb25Db25uZWN0aW9uRXhjZXB0aW9uICRleGNlcHRpb24pIHsKICAgICAgICAgICAgICAgICAgICAvLyBBYmFpa2FuIGVycm9yIGRhcmkgV2luZ3Mgb2ZmbGluZQogICAgICAgICAgICAgICAgfQogICAgICAgICAgICB9CgogICAgICAgICAgICByZXR1cm4gJHNlcnZlcjsKICAgICAgICB9KTsKICAgIH0KfQpFT0YKCmNobW9kIDY0NCAiJFJFTU9URV9QQVRIIgoKIyBBcHBseSBicmFuZCBjdXN0b21pemF0aW9uCnNlZCAtaSAic3xBa3NlcyBkaXRvbGFrOiBoYW55YSBhZG1pbiB1dGFtYSB5YW5nIGJpc2EgbWVuZ3ViYWggZGV0YWlsIHNlcnZlci58JHtCUkFORF9URVhUfSAtIEFrc2VzIGRpdG9sYWsufGciICIkUkVNT1RFX1BBVEgiIDI+L2Rldi9udWxsIHx8IHRydWUKCmVjaG8gIuKchSBQcm90ZWtzaSBBbnRpIE1vZGlmaWthc2kgU2VydmVyIGJlcmhhc2lsIGRpcGFzYW5nISIKZWNobyAi8J+TgiBMb2thc2kgZmlsZTogJFJFTU9URV9QQVRIIgplY2hvICLwn5eC77iPIEJhY2t1cCBmaWxlIGxhbWE6ICRCQUNLVVBfUEFUSCAoamlrYSBzZWJlbHVtbnlhIGFkYSkiCmVjaG8gIvCflJIgSGFueWEgQWRtaW4gKElEIDEpIHlhbmcgYmlzYSBNb2RpZmlrYXNpIFNlcnZlci4iCg==
SCRIPT_INSTALLPROTECT9_SH,
            'installprotect10.sh' => <<<'SCRIPT_INSTALLPROTECT10_SH'
IyEvYmluL2Jhc2gKCkJSQU5EX05BTUU9IiR7QlJBTkRfTkFNRTotSmhvbmFsZXkgVGVjaH0iCkJSQU5EX1RFWFQ9IiR7QlJBTkRfVEVYVDotUHJvdGVjdCBCeSBKaG9uYWxleX0iCkNPTlRBQ1RfVEVMRUdSQU09IiR7Q09OVEFDVF9URUxFR1JBTTotQGRhbmFuZ3ZhbGVudHB9IgoKZWNobyAi8J+agCBNZW1hc2FuZyBwcm90ZWtzaSBBbnRpIFRhdXRhbiBTZXJ2ZXIuLi4iCgpJTkRFWF9GSUxFPSIvdmFyL3d3dy9wdGVyb2RhY3R5bC9yZXNvdXJjZXMvdmlld3MvYWRtaW4vc2VydmVycy9pbmRleC5ibGFkZS5waHAiClRJTUVTVEFNUD0kKGRhdGUgLXUgKyIlWS0lbS0lZC0lSC0lTS0lUyIpCgppZiBbIC1mICIkSU5ERVhfRklMRSIgXTsgdGhlbgogIGNwICIkSU5ERVhfRklMRSIgIiR7SU5ERVhfRklMRX0uYmFrXyR7VElNRVNUQU1QfSIKICBlY2hvICLwn5OmIEJhY2t1cCBpbmRleCBmaWxlIGRpYnVhdDogJHtJTkRFWF9GSUxFfS5iYWtfJHtUSU1FU1RBTVB9IgpmaQoKY2F0ID4gIiRJTkRFWF9GSUxFIiA8PCAnRU9GJwpAZXh0ZW5kcygnbGF5b3V0cy5hZG1pbicpCkBzZWN0aW9uKCd0aXRsZScpCiAgICBTZXJ2ZXJzCkBlbmRzZWN0aW9uCgpAc2VjdGlvbignY29udGVudC1oZWFkZXInKQogICAgPGgxPlNlcnZlcnM8c21hbGw+QWxsIHNlcnZlcnMgYXZhaWxhYmxlIG9uIHRoZSBzeXN0ZW0uPC9zbWFsbD48L2gxPgogICAgPG9sIGNsYXNzPSJicmVhZGNydW1iIj4KICAgICAgICA8bGk+PGEgaHJlZj0ie3sgcm91dGUoJ2FkbWluLmluZGV4JykgfX0iPkFkbWluPC9hPjwvbGk+CiAgICAgICAgPGxpIGNsYXNzPSJhY3RpdmUiPlNlcnZlcnM8L2xpPgogICAgPC9vbD4KQGVuZHNlY3Rpb24KCkBzZWN0aW9uKCdjb250ZW50JykKPGRpdiBjbGFzcz0icm93Ij4KICAgIDxkaXYgY2xhc3M9ImNvbC14cy0xMiI+CiAgICAgICAgPGRpdiBjbGFzcz0iYm94IGJveC1wcmltYXJ5Ij4KICAgICAgICAgICAgPGRpdiBjbGFzcz0iYm94LWhlYWRlciB3aXRoLWJvcmRlciI+CiAgICAgICAgICAgICAgICA8aDMgY2xhc3M9ImJveC10aXRsZSI+U2VydmVyIExpc3Q8L2gzPgogICAgICAgICAgICAgICAgPGRpdiBjbGFzcz0iYm94LXRvb2xzIHNlYXJjaDAxIj4KICAgICAgICAgICAgICAgICAgICA8Zm9ybSBhY3Rpb249Int7IHJvdXRlKCdhZG1pbi5zZXJ2ZXJzJykgfX0iIG1ldGhvZD0iR0VUIj4KICAgICAgICAgICAgICAgICAgICAgICAgPGRpdiBjbGFzcz0iaW5wdXQtZ3JvdXAgaW5wdXQtZ3JvdXAtc20iPgogICAgICAgICAgICAgICAgICAgICAgICAgICAgPGlucHV0IHR5cGU9InRleHQiIG5hbWU9InF1ZXJ5IiBjbGFzcz0iZm9ybS1jb250cm9sIHB1bGwtcmlnaHQiIHZhbHVlPSJ7eyByZXF1ZXN0KCktPmlucHV0KCdxdWVyeScpIH19IiBwbGFjZWhvbGRlcj0iU2VhcmNoIFNlcnZlcnMiPgogICAgICAgICAgICAgICAgICAgICAgICAgICAgPGRpdiBjbGFzcz0iaW5wdXQtZ3JvdXAtYnRuIj4KICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICA8YnV0dG9uIHR5cGU9InN1Ym1pdCIgY2xhc3M9ImJ0biBidG4tZGVmYXVsdCI+PGkgY2xhc3M9ImZhIGZhLXNlYXJjaCI+PC9pPjwvYnV0dG9uPgogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIDxhIGhyZWY9Int7IHJvdXRlKCdhZG1pbi5zZXJ2ZXJzLm5ldycpIH19Ij48YnV0dG9uIHR5cGU9ImJ1dHRvbiIgY2xhc3M9ImJ0biBidG4tc20gYnRuLXByaW1hcnkiIHN0eWxlPSJib3JkZXItcmFkaXVzOjAgM3B4IDNweCAwO21hcmdpbi1sZWZ0OjJweDsiPkNyZWF0ZSBOZXc8L2J1dHRvbj48L2E+CiAgICAgICAgICAgICAgICAgICAgICAgICAgICA8L2Rpdj4KICAgICAgICAgICAgICAgICAgICAgICAgPC9kaXY+CiAgICAgICAgICAgICAgICAgICAgPC9mb3JtPgogICAgICAgICAgICAgICAgPC9kaXY+CiAgICAgICAgICAgIDwvZGl2PgogICAgICAgICAgICA8ZGl2IGNsYXNzPSJib3gtYm9keSB0YWJsZS1yZXNwb25zaXZlIG5vLXBhZGRpbmciPgogICAgICAgICAgICAgICAgPHRhYmxlIGNsYXNzPSJ0YWJsZSB0YWJsZS1ob3ZlciI+CiAgICAgICAgICAgICAgICAgICAgPHRoZWFkPgogICAgICAgICAgICAgICAgICAgICAgICA8dHI+CiAgICAgICAgICAgICAgICAgICAgICAgICAgICA8dGg+U2VydmVyIE5hbWU8L3RoPgogICAgICAgICAgICAgICAgICAgICAgICAgICAgPHRoPlVVSUQ8L3RoPgogICAgICAgICAgICAgICAgICAgICAgICAgICAgPHRoPk93bmVyPC90aD4KICAgICAgICAgICAgICAgICAgICAgICAgICAgIDx0aD5Ob2RlPC90aD4KICAgICAgICAgICAgICAgICAgICAgICAgICAgIDx0aD5Db25uZWN0aW9uPC90aD4KICAgICAgICAgICAgICAgICAgICAgICAgICAgIDx0aCBjbGFzcz0idGV4dC1jZW50ZXIiPkFjdGlvbnM8L3RoPgogICAgICAgICAgICAgICAgICAgICAgICA8L3RyPgogICAgICAgICAgICAgICAgICAgIDwvdGhlYWQ+CiAgICAgICAgICAgICAgICAgICAgPHRib2R5PgogICAgICAgICAgICAgICAgICAgICAgICBAZm9yZWFjaCAoJHNlcnZlcnMgYXMgJHNlcnZlcikKICAgICAgICAgICAgICAgICAgICAgICAgICAgIDx0ciBjbGFzcz0iYWxpZ24tbWlkZGxlIj4KICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICA8dGQgY2xhc3M9Im1pZGRsZSI+CiAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIDxzdHJvbmc+e3sgJHNlcnZlci0+bmFtZSB9fTwvc3Ryb25nPgogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICBAaWYoJHNlcnZlci0+aWQgPT0gMjYpCiAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIDxicj48c21hbGwgY2xhc3M9InRleHQtbXV0ZWQiPkpob2FubGV5IFRlY2g8L3NtYWxsPgogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICBAZW5kaWYKICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICA8L3RkPgogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIDx0ZCBjbGFzcz0ibWlkZGxlIj48Y29kZT57eyAkc2VydmVyLT51dWlkU2hvcnQgfX08L2NvZGU+PC90ZD4KICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICA8dGQgY2xhc3M9Im1pZGRsZSI+CiAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIDxzcGFuIGNsYXNzPSJsYWJlbCBsYWJlbC1kZWZhdWx0Ij4KICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIDxpIGNsYXNzPSJmYSBmYS11c2VyIj48L2k+IHt7ICRzZXJ2ZXItPnVzZXItPnVzZXJuYW1lIH19CiAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIDwvc3Bhbj4KICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICA8L3RkPgogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIDx0ZCBjbGFzcz0ibWlkZGxlIj4KICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgPHNwYW4gY2xhc3M9ImxhYmVsIGxhYmVsLWluZm8iPgogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgPGkgY2xhc3M9ImZhIGZhLXNlcnZlciI+PC9pPiB7eyAkc2VydmVyLT5ub2RlLT5uYW1lIH19CiAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIDwvc3Bhbj4KICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICA8L3RkPgogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIDx0ZCBjbGFzcz0ibWlkZGxlIj4KICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgPGNvZGU+e3sgJHNlcnZlci0+YWxsb2NhdGlvbi0+YWxpYXMgfX06e3sgJHNlcnZlci0+YWxsb2NhdGlvbi0+cG9ydCB9fTwvY29kZT4KICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgQGlmKCRzZXJ2ZXItPmlkID09IDI2KQogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICA8YnI+PHNtYWxsPjxjb2RlPkpob2FubGV5IFRlY2g6MjAwNzwvY29kZT48L3NtYWxsPgogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICBAZW5kaWYKICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICA8L3RkPgogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIDx0ZCBjbGFzcz0idGV4dC1jZW50ZXIiPgogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICBAaWYoKGludCkgYXV0aCgpLT51c2VyKCktPmlkID09PSAxKQogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgPGEgaHJlZj0ie3sgcm91dGUoJ2FkbWluLnNlcnZlcnMudmlldycsICRzZXJ2ZXItPmlkKSB9fSIgY2xhc3M9ImJ0biBidG4teHMgYnRuLXByaW1hcnkiPgogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIDxpIGNsYXNzPSJmYSBmYS13cmVuY2giPjwvaT4gTWFuYWdlCiAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICA8L2E+CiAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIEBlbHNlCiAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICA8c3BhbiBjbGFzcz0ibGFiZWwgbGFiZWwtd2FybmluZyIgZGF0YS10b2dnbGU9InRvb2x0aXAiIHRpdGxlPSJIYW55YSBSb290IEFkbWluIHlhbmcgYmlzYSBtZW5nYWtzZXMiPgogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIDxpIGNsYXNzPSJmYSBmYS1zaGllbGQiPjwvaT4gUHJvdGVjdGVkCiAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICA8L3NwYW4+CiAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIEBlbmRpZgogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIDwvdGQ+CiAgICAgICAgICAgICAgICAgICAgICAgICAgICA8L3RyPgogICAgICAgICAgICAgICAgICAgICAgICBAZW5kZm9yZWFjaAogICAgICAgICAgICAgICAgICAgIDwvdGJvZHk+CiAgICAgICAgICAgICAgICA8L3RhYmxlPgogICAgICAgICAgICA8L2Rpdj4KICAgICAgICAgICAgQGlmKCRzZXJ2ZXJzLT5oYXNQYWdlcygpKQogICAgICAgICAgICAgICAgPGRpdiBjbGFzcz0iYm94LWZvb3RlciB3aXRoLWJvcmRlciI+CiAgICAgICAgICAgICAgICAgICAgPGRpdiBjbGFzcz0iY29sLW1kLTEyIHRleHQtY2VudGVyIj57ISEgJHNlcnZlcnMtPmFwcGVuZHMoWydxdWVyeScgPT4gUmVxdWVzdDo6aW5wdXQoJ3F1ZXJ5JyldKS0+cmVuZGVyKCkgISF9PC9kaXY+CiAgICAgICAgICAgICAgICA8L2Rpdj4KICAgICAgICAgICAgQGVuZGlmCiAgICAgICAgPC9kaXY+CgogICAgICAgIEBpZigoaW50KSBhdXRoKCktPnVzZXIoKS0+aWQgIT09IDEpCiAgICAgICAgPGRpdiBjbGFzcz0iYWxlcnQgYWxlcnQtd2FybmluZyI+CiAgICAgICAgICAgIDxoNCBzdHlsZT0ibWFyZ2luLXRvcDogMDsiPgogICAgICAgICAgICAgICAgPGkgY2xhc3M9ImZhIGZhLXNoaWVsZCI+PC9pPiBTZWN1cml0eSBQcm90ZWN0aW9uIEFjdGl2ZQogICAgICAgICAgICA8L2g0PgogICAgICAgICAgICA8cCBzdHlsZT0ibWFyZ2luLWJvdHRvbTogNXB4OyI+CiAgICAgICAgICAgICAgICA8c3Ryb25nPvCflJIgU2VydmVyIE1hbmFnZW1lbnQgUmVzdHJpY3RlZDo8L3N0cm9uZz4KICAgICAgICAgICAgICAgIEhhbnlhIDxzdHJvbmc+Um9vdCBBZG1pbmlzdHJhdG9yIChJRDogMSk8L3N0cm9uZz4geWFuZyBkYXBhdCBtZW5nZWxvbGEgc2VydmVyIGV4aXN0aW5nLgogICAgICAgICAgICA8L3A+CiAgICAgICAgICAgIDxwIHN0eWxlPSJtYXJnaW4tYm90dG9tOiAwOyBmb250LXNpemU6IDEycHg7Ij4KICAgICAgICAgICAgICAgIDxzdHJvbmc+4pyFIENyZWF0ZSBOZXcgU2VydmVyOjwvc3Ryb25nPiBBdmFpbGFibGUgZm9yIGFsbCBhZG1pbmlzdHJhdG9yczxicj4KICAgICAgICAgICAgICAgIDxzdHJvbmc+8J+aqyBNYW5hZ2UgRXhpc3Rpbmc6PC9zdHJvbmc+IFJvb3QgQWRtaW4gb25seTxicj4KICAgICAgICAgICAgICAgIDxpIGNsYXNzPSJmYSBmYS1pbmZvLWNpcmNsZSI+PC9pPgogICAgICAgICAgICAgICAgUHJvdGVjdGVkIGJ5OgogICAgICAgICAgICAgICAgPHNwYW4gY2xhc3M9ImxhYmVsIGxhYmVsLXByaW1hcnkiPkpob25hbGV5IFRlY2g8L3NwYW4+CiAgICAgICAgICAgICAgICA8c3BhbiBjbGFzcz0ibGFiZWwgbGFiZWwtc3VjY2VzcyI+QGRhbmFuZ3ZhbGVudHA8L3NwYW4+CiAgICAgICAgICAgICAgICA8c3BhbiBjbGFzcz0ibGFiZWwgbGFiZWwtaW5mbyI+QGpob25hbGV5dGVzdGkzPC9zcGFuPgogICAgICAgICAgICA8L3A+CiAgICAgICAgPC9kaXY+CiAgICAgICAgQGVsc2UKICAgICAgICA8ZGl2IGNsYXNzPSJhbGVydCBhbGVydC1zdWNjZXNzIj4KICAgICAgICAgICAgPGg0IHN0eWxlPSJtYXJnaW4tdG9wOiAwOyI+CiAgICAgICAgICAgICAgICA8aSBjbGFzcz0iZmEgZmEtY3Jvd24iPjwvaT4gUm9vdCBBZG1pbmlzdHJhdG9yIEFjY2VzcwogICAgICAgICAgICA8L2g0PgogICAgICAgICAgICA8cCBzdHlsZT0ibWFyZ2luLWJvdHRvbTogMDsiPgogICAgICAgICAgICAgICAgQW5kYSBtZW1pbGlraSBha3NlcyBwZW51aCBzZWJhZ2FpIDxzdHJvbmc+Um9vdCBBZG1pbmlzdHJhdG9yIChJRDogMSk8L3N0cm9uZz4uCiAgICAgICAgICAgICAgICBTZW11YSBzZXJ2ZXIgZGFwYXQgZGlrZWxvbGEgc2VjYXJhIG5vcm1hbC4KICAgICAgICAgICAgPC9wPgogICAgICAgIDwvZGl2PgogICAgICAgIEBlbmRpZgogICAgPC9kaXY+CjwvZGl2PgpAZW5kc2VjdGlvbgoKQHNlY3Rpb24oJ2Zvb3Rlci1zY3JpcHRzJykKICAgIEBwYXJlbnQKICAgIDxzY3JpcHQ+CiAgICAgICAgJChkb2N1bWVudCkucmVhZHkoZnVuY3Rpb24oKSB7CiAgICAgICAgICAgICQoJ1tkYXRhLXRvZ2dsZT0idG9vbHRpcCJdJykudG9vbHRpcCgpOwoKICAgICAgICAgICAgQGlmKChpbnQpIGF1dGgoKS0+dXNlcigpLT5pZCAhPT0gMSkKICAgICAgICAgICAgJCgnYVtocmVmKj0iL2FkbWluL3NlcnZlcnMvdmlldy8iXScpLm9uKCdjbGljaycsIGZ1bmN0aW9uKGUpIHsKICAgICAgICAgICAgICAgIGUucHJldmVudERlZmF1bHQoKTsKICAgICAgICAgICAgICAgIGFsZXJ0KCfwn5qrIEFjY2VzcyBEZW5pZWQ6IEhhbnlhIFJvb3QgQWRtaW5pc3RyYXRvciAoSUQ6IDEpIHlhbmcgZGFwYXQgbWVuZ2Vsb2xhIHNlcnZlciBleGlzdGluZy5cblxu4pyFIEFuZGEgbWFzaWggYmlzYSBtZW1idWF0IHNlcnZlciBiYXJ1IGRlbmdhbiB0b21ib2wgIkNyZWF0ZSBOZXciXG5cblByb3RlY3RlZCBieTogSmhvbmFsZXkgVGVjaCcpOwogICAgICAgICAgICB9KTsKICAgICAgICAgICAgQGVuZGlmCiAgICAgICAgfSk7CiAgICA8L3NjcmlwdD4KQGVuZHNlY3Rpb24KRU9GCgpzZWQgLWkgInN8SmhvbmFsZXkgVGVjaHwke0JSQU5EX05BTUV9fGciICIkSU5ERVhfRklMRSIgMj4vZGV2L251bGwgfHwgdHJ1ZQpzZWQgLWkgInN8QGRhbmFndmFsZW50cHwke0NPTlRBQ1RfVEVMRUdSQU19fGciICIkSU5ERVhfRklMRSIgMj4vZGV2L251bGwgfHwgdHJ1ZQpzZWQgLWkgInN8QGRhbmFuZ3ZhbGVudHB8JHtDT05UQUNUX1RFTEVHUkFNfXxnIiAiJElOREVYX0ZJTEUiIDI+L2Rldi9udWxsIHx8IHRydWUKc2VkIC1pICJzfFByb3RlY3RlZCBieTogSmhvbmFsZXkgVGVjaHxQcm90ZWN0ZWQgYnk6ICR7QlJBTkRfTkFNRX18ZyIgIiRJTkRFWF9GSUxFIiAyPi9kZXYvbnVsbCB8fCB0cnVlCgpjaG1vZCA2NDQgIiRJTkRFWF9GSUxFIgoKZWNobyAi4oS577iPIENhY2hlIGNsZWFyIGFrYW4gZGlsYWt1a2FuIG9sZWggUHJvdGVjdCBNYW5hZ2VyIGNvbnRyb2xsZXIiCgplY2hvICIiCmVjaG8gIvCfjokgUFJPVEVLU0kgQkVSSEFTSUwgRElQQVNBTkchIgplY2hvICLinIUgQWRtaW4gSUQgMTogQmlzYSBha3NlcyBzZW11YSAoc2VydmVyIGxpc3QsIHZpZXcsIGRhbiBtYW5hZ2VtZW50KSIKZWNobyAi4pyFIEFkbWluIGxhaW46IEJpc2EgQ3JlYXRlIE5ldyBzZXJ2ZXIsIHRhcGkgdGlkYWsgYmlzYSBtYW5hZ2UgZXhpc3RpbmciCmVjaG8gIuKchSBWaWV3IHNlcnZlciBhc2xpIHRpZGFrIGRpdWJhaCBhZ2FyIHRhYiB0ZXRhcCBub3JtYWwiCmVjaG8gIvCfm6HvuI8gU2VjdXJpdHkgYnk6IEBkYW5hbmd2YWxlbnRwIgo=
SCRIPT_INSTALLPROTECT10_SH,
            'installprotect11.sh' => <<<'SCRIPT_INSTALLPROTECT11_SH'
IyEvYmluL2Jhc2gKCkJSQU5EX05BTUU9IiR7QlJBTkRfTkFNRTotSmhvbmFsZXkgVGVjaH0iCkJSQU5EX1RFWFQ9IiR7QlJBTkRfVEVYVDotUHJvdGVjdCBCeSBKaG9uYWxleX0iCkNPTlRBQ1RfVEVMRUdSQU09IiR7Q09OVEFDVF9URUxFR1JBTTotQGRhbmFuZ3ZhbGVudHB9IgoKZWNobyAi8J+agCBNZW1hc2FuZyBwcm90ZWtzaSBBbnRpIFRhdXRhbiBTZXJ2ZXIuLi4iCgpJTkRFWF9GSUxFPSIvdmFyL3d3dy9wdGVyb2RhY3R5bC9yZXNvdXJjZXMvdmlld3MvYWRtaW4vc2VydmVycy9pbmRleC5ibGFkZS5waHAiClRJTUVTVEFNUD0kKGRhdGUgLXUgKyIlWS0lbS0lZC0lSC0lTS0lUyIpCgppZiBbIC1mICIkSU5ERVhfRklMRSIgXTsgdGhlbgogIGNwICIkSU5ERVhfRklMRSIgIiR7SU5ERVhfRklMRX0uYmFrXyR7VElNRVNUQU1QfSIKICBlY2hvICLwn5OmIEJhY2t1cCBpbmRleCBmaWxlIGRpYnVhdDogJHtJTkRFWF9GSUxFfS5iYWtfJHtUSU1FU1RBTVB9IgpmaQoKY2F0ID4gIiRJTkRFWF9GSUxFIiA8PCAnRU9GJwpAZXh0ZW5kcygnbGF5b3V0cy5hZG1pbicpCkBzZWN0aW9uKCd0aXRsZScpCiAgICBTZXJ2ZXJzCkBlbmRzZWN0aW9uCgpAc2VjdGlvbignY29udGVudC1oZWFkZXInKQogICAgPGgxPlNlcnZlcnM8c21hbGw+QWxsIHNlcnZlcnMgYXZhaWxhYmxlIG9uIHRoZSBzeXN0ZW0uPC9zbWFsbD48L2gxPgogICAgPG9sIGNsYXNzPSJicmVhZGNydW1iIj4KICAgICAgICA8bGk+PGEgaHJlZj0ie3sgcm91dGUoJ2FkbWluLmluZGV4JykgfX0iPkFkbWluPC9hPjwvbGk+CiAgICAgICAgPGxpIGNsYXNzPSJhY3RpdmUiPlNlcnZlcnM8L2xpPgogICAgPC9vbD4KQGVuZHNlY3Rpb24KCkBzZWN0aW9uKCdjb250ZW50JykKPGRpdiBjbGFzcz0icm93Ij4KICAgIDxkaXYgY2xhc3M9ImNvbC14cy0xMiI+CiAgICAgICAgPGRpdiBjbGFzcz0iYm94IGJveC1wcmltYXJ5Ij4KICAgICAgICAgICAgPGRpdiBjbGFzcz0iYm94LWhlYWRlciB3aXRoLWJvcmRlciI+CiAgICAgICAgICAgICAgICA8aDMgY2xhc3M9ImJveC10aXRsZSI+U2VydmVyIExpc3Q8L2gzPgogICAgICAgICAgICAgICAgPGRpdiBjbGFzcz0iYm94LXRvb2xzIHNlYXJjaDAxIj4KICAgICAgICAgICAgICAgICAgICA8Zm9ybSBhY3Rpb249Int7IHJvdXRlKCdhZG1pbi5zZXJ2ZXJzJykgfX0iIG1ldGhvZD0iR0VUIj4KICAgICAgICAgICAgICAgICAgICAgICAgPGRpdiBjbGFzcz0iaW5wdXQtZ3JvdXAgaW5wdXQtZ3JvdXAtc20iPgogICAgICAgICAgICAgICAgICAgICAgICAgICAgPGlucHV0IHR5cGU9InRleHQiIG5hbWU9InF1ZXJ5IiBjbGFzcz0iZm9ybS1jb250cm9sIHB1bGwtcmlnaHQiIHZhbHVlPSJ7eyByZXF1ZXN0KCktPmlucHV0KCdxdWVyeScpIH19IiBwbGFjZWhvbGRlcj0iU2VhcmNoIFNlcnZlcnMiPgogICAgICAgICAgICAgICAgICAgICAgICAgICAgPGRpdiBjbGFzcz0iaW5wdXQtZ3JvdXAtYnRuIj4KICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICA8YnV0dG9uIHR5cGU9InN1Ym1pdCIgY2xhc3M9ImJ0biBidG4tZGVmYXVsdCI+PGkgY2xhc3M9ImZhIGZhLXNlYXJjaCI+PC9pPjwvYnV0dG9uPgogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIDxhIGhyZWY9Int7IHJvdXRlKCdhZG1pbi5zZXJ2ZXJzLm5ldycpIH19Ij48YnV0dG9uIHR5cGU9ImJ1dHRvbiIgY2xhc3M9ImJ0biBidG4tc20gYnRuLXByaW1hcnkiIHN0eWxlPSJib3JkZXItcmFkaXVzOjAgM3B4IDNweCAwO21hcmdpbi1sZWZ0OjJweDsiPkNyZWF0ZSBOZXc8L2J1dHRvbj48L2E+CiAgICAgICAgICAgICAgICAgICAgICAgICAgICA8L2Rpdj4KICAgICAgICAgICAgICAgICAgICAgICAgPC9kaXY+CiAgICAgICAgICAgICAgICAgICAgPC9mb3JtPgogICAgICAgICAgICAgICAgPC9kaXY+CiAgICAgICAgICAgIDwvZGl2PgogICAgICAgICAgICA8ZGl2IGNsYXNzPSJib3gtYm9keSB0YWJsZS1yZXNwb25zaXZlIG5vLXBhZGRpbmciPgogICAgICAgICAgICAgICAgPHRhYmxlIGNsYXNzPSJ0YWJsZSB0YWJsZS1ob3ZlciI+CiAgICAgICAgICAgICAgICAgICAgPHRoZWFkPgogICAgICAgICAgICAgICAgICAgICAgICA8dHI+CiAgICAgICAgICAgICAgICAgICAgICAgICAgICA8dGg+U2VydmVyIE5hbWU8L3RoPgogICAgICAgICAgICAgICAgICAgICAgICAgICAgPHRoPlVVSUQ8L3RoPgogICAgICAgICAgICAgICAgICAgICAgICAgICAgPHRoPk93bmVyPC90aD4KICAgICAgICAgICAgICAgICAgICAgICAgICAgIDx0aD5Ob2RlPC90aD4KICAgICAgICAgICAgICAgICAgICAgICAgICAgIDx0aD5Db25uZWN0aW9uPC90aD4KICAgICAgICAgICAgICAgICAgICAgICAgICAgIDx0aCBjbGFzcz0idGV4dC1jZW50ZXIiPkFjdGlvbnM8L3RoPgogICAgICAgICAgICAgICAgICAgICAgICA8L3RyPgogICAgICAgICAgICAgICAgICAgIDwvdGhlYWQ+CiAgICAgICAgICAgICAgICAgICAgPHRib2R5PgogICAgICAgICAgICAgICAgICAgICAgICBAZm9yZWFjaCAoJHNlcnZlcnMgYXMgJHNlcnZlcikKICAgICAgICAgICAgICAgICAgICAgICAgICAgIDx0ciBjbGFzcz0iYWxpZ24tbWlkZGxlIj4KICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICA8dGQgY2xhc3M9Im1pZGRsZSI+CiAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIDxzdHJvbmc+e3sgJHNlcnZlci0+bmFtZSB9fTwvc3Ryb25nPgogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICBAaWYoJHNlcnZlci0+aWQgPT0gMjYpCiAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIDxicj48c21hbGwgY2xhc3M9InRleHQtbXV0ZWQiPkpob2FubGV5IFRlY2g8L3NtYWxsPgogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICBAZW5kaWYKICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICA8L3RkPgogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIDx0ZCBjbGFzcz0ibWlkZGxlIj48Y29kZT57eyAkc2VydmVyLT51dWlkU2hvcnQgfX08L2NvZGU+PC90ZD4KICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICA8dGQgY2xhc3M9Im1pZGRsZSI+CiAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIDxzcGFuIGNsYXNzPSJsYWJlbCBsYWJlbC1kZWZhdWx0Ij4KICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIDxpIGNsYXNzPSJmYSBmYS11c2VyIj48L2k+IHt7ICRzZXJ2ZXItPnVzZXItPnVzZXJuYW1lIH19CiAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIDwvc3Bhbj4KICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICA8L3RkPgogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIDx0ZCBjbGFzcz0ibWlkZGxlIj4KICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgPHNwYW4gY2xhc3M9ImxhYmVsIGxhYmVsLWluZm8iPgogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgPGkgY2xhc3M9ImZhIGZhLXNlcnZlciI+PC9pPiB7eyAkc2VydmVyLT5ub2RlLT5uYW1lIH19CiAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIDwvc3Bhbj4KICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICA8L3RkPgogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIDx0ZCBjbGFzcz0ibWlkZGxlIj4KICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgPGNvZGU+e3sgJHNlcnZlci0+YWxsb2NhdGlvbi0+YWxpYXMgfX06e3sgJHNlcnZlci0+YWxsb2NhdGlvbi0+cG9ydCB9fTwvY29kZT4KICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgQGlmKCRzZXJ2ZXItPmlkID09IDI2KQogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICA8YnI+PHNtYWxsPjxjb2RlPkpob2FubGV5IFRlY2g6MjAwNzwvY29kZT48L3NtYWxsPgogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICBAZW5kaWYKICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICA8L3RkPgogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIDx0ZCBjbGFzcz0idGV4dC1jZW50ZXIiPgogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICBAaWYoKGludCkgYXV0aCgpLT51c2VyKCktPmlkID09PSAxKQogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgPGEgaHJlZj0ie3sgcm91dGUoJ2FkbWluLnNlcnZlcnMudmlldycsICRzZXJ2ZXItPmlkKSB9fSIgY2xhc3M9ImJ0biBidG4teHMgYnRuLXByaW1hcnkiPgogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIDxpIGNsYXNzPSJmYSBmYS13cmVuY2giPjwvaT4gTWFuYWdlCiAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICA8L2E+CiAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIEBlbHNlCiAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICA8c3BhbiBjbGFzcz0ibGFiZWwgbGFiZWwtd2FybmluZyIgZGF0YS10b2dnbGU9InRvb2x0aXAiIHRpdGxlPSJIYW55YSBSb290IEFkbWluIHlhbmcgYmlzYSBtZW5nYWtzZXMiPgogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIDxpIGNsYXNzPSJmYSBmYS1zaGllbGQiPjwvaT4gUHJvdGVjdGVkCiAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICA8L3NwYW4+CiAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIEBlbmRpZgogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIDwvdGQ+CiAgICAgICAgICAgICAgICAgICAgICAgICAgICA8L3RyPgogICAgICAgICAgICAgICAgICAgICAgICBAZW5kZm9yZWFjaAogICAgICAgICAgICAgICAgICAgIDwvdGJvZHk+CiAgICAgICAgICAgICAgICA8L3RhYmxlPgogICAgICAgICAgICA8L2Rpdj4KICAgICAgICAgICAgQGlmKCRzZXJ2ZXJzLT5oYXNQYWdlcygpKQogICAgICAgICAgICAgICAgPGRpdiBjbGFzcz0iYm94LWZvb3RlciB3aXRoLWJvcmRlciI+CiAgICAgICAgICAgICAgICAgICAgPGRpdiBjbGFzcz0iY29sLW1kLTEyIHRleHQtY2VudGVyIj57ISEgJHNlcnZlcnMtPmFwcGVuZHMoWydxdWVyeScgPT4gUmVxdWVzdDo6aW5wdXQoJ3F1ZXJ5JyldKS0+cmVuZGVyKCkgISF9PC9kaXY+CiAgICAgICAgICAgICAgICA8L2Rpdj4KICAgICAgICAgICAgQGVuZGlmCiAgICAgICAgPC9kaXY+CgogICAgICAgIEBpZigoaW50KSBhdXRoKCktPnVzZXIoKS0+aWQgIT09IDEpCiAgICAgICAgPGRpdiBjbGFzcz0iYWxlcnQgYWxlcnQtd2FybmluZyI+CiAgICAgICAgICAgIDxoNCBzdHlsZT0ibWFyZ2luLXRvcDogMDsiPgogICAgICAgICAgICAgICAgPGkgY2xhc3M9ImZhIGZhLXNoaWVsZCI+PC9pPiBTZWN1cml0eSBQcm90ZWN0aW9uIEFjdGl2ZQogICAgICAgICAgICA8L2g0PgogICAgICAgICAgICA8cCBzdHlsZT0ibWFyZ2luLWJvdHRvbTogNXB4OyI+CiAgICAgICAgICAgICAgICA8c3Ryb25nPvCflJIgU2VydmVyIE1hbmFnZW1lbnQgUmVzdHJpY3RlZDo8L3N0cm9uZz4KICAgICAgICAgICAgICAgIEhhbnlhIDxzdHJvbmc+Um9vdCBBZG1pbmlzdHJhdG9yIChJRDogMSk8L3N0cm9uZz4geWFuZyBkYXBhdCBtZW5nZWxvbGEgc2VydmVyIGV4aXN0aW5nLgogICAgICAgICAgICA8L3A+CiAgICAgICAgICAgIDxwIHN0eWxlPSJtYXJnaW4tYm90dG9tOiAwOyBmb250LXNpemU6IDEycHg7Ij4KICAgICAgICAgICAgICAgIDxzdHJvbmc+4pyFIENyZWF0ZSBOZXcgU2VydmVyOjwvc3Ryb25nPiBBdmFpbGFibGUgZm9yIGFsbCBhZG1pbmlzdHJhdG9yczxicj4KICAgICAgICAgICAgICAgIDxzdHJvbmc+8J+aqyBNYW5hZ2UgRXhpc3Rpbmc6PC9zdHJvbmc+IFJvb3QgQWRtaW4gb25seTxicj4KICAgICAgICAgICAgICAgIDxpIGNsYXNzPSJmYSBmYS1pbmZvLWNpcmNsZSI+PC9pPgogICAgICAgICAgICAgICAgUHJvdGVjdGVkIGJ5OgogICAgICAgICAgICAgICAgPHNwYW4gY2xhc3M9ImxhYmVsIGxhYmVsLXByaW1hcnkiPkBkYW5hbmd2YWxlbnRwPC9zcGFuPgogICAgICAgICAgICAgICAgPHNwYW4gY2xhc3M9ImxhYmVsIGxhYmVsLXN1Y2Nlc3MiPkBqaG9uYWxleXRlc3RpMzwvc3Bhbj4KICAgICAgICAgICAgICAgIDxzcGFuIGNsYXNzPSJsYWJlbCBsYWJlbC1pbmZvIj5KaG9uYWxleSBUZWNoPC9zcGFuPgogICAgICAgICAgICA8L3A+CiAgICAgICAgPC9kaXY+CiAgICAgICAgQGVsc2UKICAgICAgICA8ZGl2IGNsYXNzPSJhbGVydCBhbGVydC1zdWNjZXNzIj4KICAgICAgICAgICAgPGg0IHN0eWxlPSJtYXJnaW4tdG9wOiAwOyI+CiAgICAgICAgICAgICAgICA8aSBjbGFzcz0iZmEgZmEtY3Jvd24iPjwvaT4gUm9vdCBBZG1pbmlzdHJhdG9yIEFjY2VzcwogICAgICAgICAgICA8L2g0PgogICAgICAgICAgICA8cCBzdHlsZT0ibWFyZ2luLWJvdHRvbTogMDsiPgogICAgICAgICAgICAgICAgQW5kYSBtZW1pbGlraSBha3NlcyBwZW51aCBzZWJhZ2FpIDxzdHJvbmc+Um9vdCBBZG1pbmlzdHJhdG9yIChJRDogMSk8L3N0cm9uZz4uCiAgICAgICAgICAgICAgICBTZW11YSBzZXJ2ZXIgZGFwYXQgZGlrZWxvbGEgc2VjYXJhIG5vcm1hbC4KICAgICAgICAgICAgPC9wPgogICAgICAgIDwvZGl2PgogICAgICAgIEBlbmRpZgogICAgPC9kaXY+CjwvZGl2PgpAZW5kc2VjdGlvbgoKQHNlY3Rpb24oJ2Zvb3Rlci1zY3JpcHRzJykKICAgIEBwYXJlbnQKICAgIDxzY3JpcHQ+CiAgICAgICAgJChkb2N1bWVudCkucmVhZHkoZnVuY3Rpb24oKSB7CiAgICAgICAgICAgICQoJ1tkYXRhLXRvZ2dsZT0idG9vbHRpcCJdJykudG9vbHRpcCgpOwoKICAgICAgICAgICAgQGlmKChpbnQpIGF1dGgoKS0+dXNlcigpLT5pZCAhPT0gMSkKICAgICAgICAgICAgJCgnYVtocmVmKj0iL2FkbWluL3NlcnZlcnMvdmlldy8iXScpLm9uKCdjbGljaycsIGZ1bmN0aW9uKGUpIHsKICAgICAgICAgICAgICAgIGUucHJldmVudERlZmF1bHQoKTsKICAgICAgICAgICAgICAgIGFsZXJ0KCfwn5qrIEFjY2VzcyBEZW5pZWQ6IEhhbnlhIFJvb3QgQWRtaW5pc3RyYXRvciAoSUQ6IDEpIHlhbmcgZGFwYXQgbWVuZ2Vsb2xhIHNlcnZlciBleGlzdGluZy5cblxu4pyFIEFuZGEgbWFzaWggYmlzYSBtZW1idWF0IHNlcnZlciBiYXJ1IGRlbmdhbiB0b21ib2wgIkNyZWF0ZSBOZXciXG5cblByb3RlY3RlZCBieTogQGRhbmFuZ3ZhbGVudHBsJyk7CiAgICAgICAgICAgIH0pOwogICAgICAgICAgICBAZW5kaWYKICAgICAgICB9KTsKICAgIDwvc2NyaXB0PgpAZW5kc2VjdGlvbgpFT0YKCnNlZCAtaSAic3xKaG9uYWxleSBUZWNofCR7QlJBTkRfTkFNRX18ZyIgIiRJTkRFWF9GSUxFIiAyPi9kZXYvbnVsbCB8fCB0cnVlCnNlZCAtaSAic3xAZGFuYW5ndmFsZW50cHwke0NPTlRBQ1RfVEVMRUdSQU19fGciICIkSU5ERVhfRklMRSIgMj4vZGV2L251bGwgfHwgdHJ1ZQpzZWQgLWkgInN8QGRhbmFuZ3ZhbGVudHBsfCR7Q09OVEFDVF9URUxFR1JBTX18ZyIgIiRJTkRFWF9GSUxFIiAyPi9kZXYvbnVsbCB8fCB0cnVlCgpjaG1vZCA2NDQgIiRJTkRFWF9GSUxFIgoKZWNobyAi4oS577iPIENhY2hlIGNsZWFyIGFrYW4gZGlsYWt1a2FuIG9sZWggUHJvdGVjdCBNYW5hZ2VyIGNvbnRyb2xsZXIiCgplY2hvICIiCmVjaG8gIvCfjokgUFJPVEVLU0kgQkVSSEFTSUwgRElQQVNBTkchIgplY2hvICLinIUgQWRtaW4gSUQgMTogQmlzYSBha3NlcyBzZW11YSAoc2VydmVyIGxpc3QsIHZpZXcsIGRhbiBtYW5hZ2VtZW50KSIKZWNobyAi4pyFIEFkbWluIGxhaW46IEJpc2EgQ3JlYXRlIE5ldyBzZXJ2ZXIsIHRhcGkgdGlkYWsgYmlzYSBtYW5hZ2UgZXhpc3RpbmciCmVjaG8gIuKchSBWaWV3IHNlcnZlciBhc2xpIHRpZGFrIGRpdWJhaCBhZ2FyIHRhYiB0ZXRhcCBub3JtYWwiCmVjaG8gIvCfm6HvuI8gU2VjdXJpdHkgYnk6IEBkYW5hbmd2YWxlbnRwIgo=
SCRIPT_INSTALLPROTECT11_SH,
            'installprotect12.sh' => <<<'SCRIPT_INSTALLPROTECT12_SH'
IyEvYmluL2Jhc2gKCkJSQU5EX05BTUU9IiR7QlJBTkRfTkFNRTotSmhvbmFsZXkgVGVjaH0iCkJSQU5EX1RFWFQ9IiR7QlJBTkRfVEVYVDotUHJvdGVjdCBCeSBKaG9uYWxleX0iCkNPTlRBQ1RfVEVMRUdSQU09IiR7Q09OVEFDVF9URUxFR1JBTTotQGRhbmFuZ3ZhbGVudHB9IgoKVElNRVNUQU1QPSQoZGF0ZSAtdSArIiVZLSVtLSVkLSVILSVNLSVTIikKCmVjaG8gIvCfmoAgTWVtYXNhbmcgcHJvdGVrc2kgTm9kZXMgKyBDbGllbnQgQWNjb3VudCBBUEkgKyBBcHBsaWNhdGlvbiBBUEkgVXNlciArIEFwcGxpY2F0aW9uIEFQSSBDb250cm9sbGVyLi4uIgplY2hvICIiCgojID09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT0KIyBCQUdJQU4gMTogUFJPVEVLU0kgTk9ERVMgKFNlbWJ1bnlpa2FuICsgQmxvY2sgQWtzZXMpCiMgPT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PQplY2hvICLilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIEiCmVjaG8gIvCfk6YgQkFHSUFOIDE6IFByb3Rla3NpIE5vZGVzIgplY2hvICLilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIEiCgojID09PSBSZXN0b3JlICYgcHJvdGVrc2kgTm9kZVZpZXdDb250cm9sbGVyID09PQpDT05UUk9MTEVSPSIvdmFyL3d3dy9wdGVyb2RhY3R5bC9hcHAvSHR0cC9Db250cm9sbGVycy9BZG1pbi9Ob2Rlcy9Ob2RlVmlld0NvbnRyb2xsZXIucGhwIgpMQVRFU1RfQkFDS1VQPSQobHMgLXQgIiR7Q09OVFJPTExFUn0uYmFrXyIqIDI+L2Rldi9udWxsIHwgdGFpbCAtMSkKCmlmIFsgLW4gIiRMQVRFU1RfQkFDS1VQIiBdOyB0aGVuCiAgY3AgIiRMQVRFU1RfQkFDS1VQIiAiJENPTlRST0xMRVIiCiAgZWNobyAi8J+TpiBOb2RlVmlld0NvbnRyb2xsZXIgZGktcmVzdG9yZSBkYXJpIGJhY2t1cDogJExBVEVTVF9CQUNLVVAiCmVsc2UKICBlY2hvICLimqDvuI8gVGlkYWsgYWRhIGJhY2t1cCBOb2RlVmlld0NvbnRyb2xsZXIsIG1lbmdndW5ha2FuIGZpbGUgc2FhdCBpbmkiCmZpCgpjcCAiJENPTlRST0xMRVIiICIke0NPTlRST0xMRVJ9LmJha18ke1RJTUVTVEFNUH0iCgpweXRob24zIDw8ICdQWUVPRicKaW1wb3J0IHJlCgpjb250cm9sbGVyID0gIi92YXIvd3d3L3B0ZXJvZGFjdHlsL2FwcC9IdHRwL0NvbnRyb2xsZXJzL0FkbWluL05vZGVzL05vZGVWaWV3Q29udHJvbGxlci5waHAiCgp3aXRoIG9wZW4oY29udHJvbGxlciwgInIiKSBhcyBmOgogICAgY29udGVudCA9IGYucmVhZCgpCgppZiAiUFJPVEVLU0lfSkhPTkFMRVkiIGluIGNvbnRlbnQ6CiAgICBwcmludCgi4pqg77iPIFByb3Rla3NpIHN1ZGFoIGFkYSBkaSBOb2RlVmlld0NvbnRyb2xsZXIiKQogICAgZXhpdCgwKQoKaWYgInVzZSBJbGx1bWluYXRlXFxTdXBwb3J0XFxGYWNhZGVzXFxBdXRoOyIgbm90IGluIGNvbnRlbnQ6CiAgICBjb250ZW50ID0gY29udGVudC5yZXBsYWNlKAogICAgICAgICJ1c2UgUHRlcm9kYWN0eWxcXEh0dHBcXENvbnRyb2xsZXJzXFxDb250cm9sbGVyOyIsCiAgICAgICAgInVzZSBQdGVyb2RhY3R5bFxcSHR0cFxcQ29udHJvbGxlcnNcXENvbnRyb2xsZXI7XG51c2UgSWxsdW1pbmF0ZVxcU3VwcG9ydFxcRmFjYWRlc1xcQXV0aDsiCiAgICApCgpsaW5lcyA9IGNvbnRlbnQuc3BsaXQoIlxuIikKbmV3X2xpbmVzID0gW10KaSA9IDAKd2hpbGUgaSA8IGxlbihsaW5lcyk6CiAgICBsaW5lID0gbGluZXNbaV0KICAgIG5ld19saW5lcy5hcHBlbmQobGluZSkKICAgIAogICAgaWYgcmUuc2VhcmNoKHIncHVibGljIGZ1bmN0aW9uICg/IV9fY29uc3RydWN0KScsIGxpbmUpOgogICAgICAgIGogPSBpCiAgICAgICAgd2hpbGUgaiA8IGxlbihsaW5lcykgYW5kICd7JyBub3QgaW4gbGluZXNbal06CiAgICAgICAgICAgIGogKz0gMQogICAgICAgICAgICBpZiBqID4gaToKICAgICAgICAgICAgICAgIG5ld19saW5lcy5hcHBlbmQobGluZXNbal0pCiAgICAgICAgCiAgICAgICAgbmV3X2xpbmVzLmFwcGVuZCgiICAgICAgICAvLyBQUk9URUtTSV9KSE9OQUxFWTogSGFueWEgYWRtaW4gSUQgMSIpCiAgICAgICAgbmV3X2xpbmVzLmFwcGVuZCgiICAgICAgICBpZiAoIUF1dGg6OnVzZXIoKSB8fCAoaW50KSBBdXRoOjp1c2VyKCktPmlkICE9PSAxKSB7IikKICAgICAgICBuZXdfbGluZXMuYXBwZW5kKCIgICAgICAgICAgICBhYm9ydCg0MDMsICdBa3NlcyBkaXRvbGFrIC0gcHJvdGVjdCBieSBKaG9uYWxleSBUZWNoJyk7IikKICAgICAgICBuZXdfbGluZXMuYXBwZW5kKCIgICAgICAgIH0iKQogICAgICAgIAogICAgICAgIGlmIGogPiBpOgogICAgICAgICAgICBpID0gagogICAgaSArPSAxCgp3aXRoIG9wZW4oY29udHJvbGxlciwgInciKSBhcyBmOgogICAgZi53cml0ZSgiXG4iLmpvaW4obmV3X2xpbmVzKSkKCnByaW50KCLinIUgUHJvdGVrc2kgYmVyaGFzaWwgZGlpbmpla3NpIGtlIE5vZGVWaWV3Q29udHJvbGxlciIpClBZRU9GCgplY2hvICIiCmdyZXAgLW4gIlBST1RFS1NJX0pIT05BTEVZIiAiJENPTlRST0xMRVIiCgojID09PSBTZW1idW55aWthbiBtZW51IE5vZGVzIGRpIHNpZGViYXIgPT09CmVjaG8gIiIKZWNobyAi8J+UpyBNZW55ZW1idW55aWthbiBtZW51IE5vZGVzIGRhcmkgc2lkZWJhci4uLiIKClNJREVCQVJfRklMRVM9KAogICIvdmFyL3d3dy9wdGVyb2RhY3R5bC9yZXNvdXJjZXMvdmlld3MvbGF5b3V0cy9hZG1pbi5ibGFkZS5waHAiCiAgIi92YXIvd3d3L3B0ZXJvZGFjdHlsL3Jlc291cmNlcy92aWV3cy9wYXJ0aWFscy9hZG1pbi9zaWRlYmFyLmJsYWRlLnBocCIKKQoKU0lERUJBUl9GT1VORD0iIgpmb3IgU0YgaW4gIiR7U0lERUJBUl9GSUxFU1tAXX0iOyBkbwogIGlmIFsgLWYgIiRTRiIgXTsgdGhlbgogICAgU0lERUJBUl9GT1VORD0iJFNGIgogICAgYnJlYWsKICBmaQpkb25lCgppZiBbIC16ICIkU0lERUJBUl9GT1VORCIgXTsgdGhlbgogIFNJREVCQVJfRk9VTkQ9JChncmVwIC1ybCAiYWRtaW4ubm9kZXMiIC92YXIvd3d3L3B0ZXJvZGFjdHlsL3Jlc291cmNlcy92aWV3cy9sYXlvdXRzLyAyPi9kZXYvbnVsbCB8IGhlYWQgLTEpCiAgaWYgWyAteiAiJFNJREVCQVJfRk9VTkQiIF07IHRoZW4KICAgIFNJREVCQVJfRk9VTkQ9JChncmVwIC1ybCAiYWRtaW4ubm9kZXMiIC92YXIvd3d3L3B0ZXJvZGFjdHlsL3Jlc291cmNlcy92aWV3cy9wYXJ0aWFscy8gMj4vZGV2L251bGwgfCBoZWFkIC0xKQogIGZpCmZpCgppZiBbIC1uICIkU0lERUJBUl9GT1VORCIgXTsgdGhlbgogIGlmIFsgISAtZiAiJHtTSURFQkFSX0ZPVU5EfS5iYWtfJHtUSU1FU1RBTVB9IiBdOyB0aGVuCiAgICBjcCAiJFNJREVCQVJfRk9VTkQiICIke1NJREVCQVJfRk9VTkR9LmJha18ke1RJTUVTVEFNUH0iCiAgZmkKICBlY2hvICLwn5OCIFNpZGViYXIgZGl0ZW11a2FuOiAkU0lERUJBUl9GT1VORCIKCiAgcHl0aG9uMyA8PCBQWUVPRjIKc2lkZWJhciA9ICIkU0lERUJBUl9GT1VORCIKCndpdGggb3BlbihzaWRlYmFyLCAiciIpIGFzIGY6CiAgICBjb250ZW50ID0gZi5yZWFkKCkKCmlmICJQUk9URUtTSV9OT0RFU19TSURFQkFSIiBpbiBjb250ZW50OgogICAgcHJpbnQoIuKaoO+4jyBTaWRlYmFyIE5vZGVzIHN1ZGFoIGRpcHJvdGVrc2kiKQogICAgZXhpdCgwKQoKaW1wb3J0IHJlCgpsaW5lcyA9IGNvbnRlbnQuc3BsaXQoIlxuIikKbmV3X2xpbmVzID0gW10KaSA9IDAKCndoaWxlIGkgPCBsZW4obGluZXMpOgogICAgbGluZSA9IGxpbmVzW2ldCgogICAgaWYgKCdhZG1pbi5ub2RlcycgaW4gbGluZSBvciAicm91dGUoJ2FkbWluLm5vZGVzJykiIGluIGxpbmUpIGFuZCAnYWRtaW4ubm9kZXMudmlldycgbm90IGluIGxpbmU6CiAgICAgICAgbGlfc3RhcnQgPSBsZW4obmV3X2xpbmVzKSAtIDEKICAgICAgICB3aGlsZSBsaV9zdGFydCA+PSAwIGFuZCAnPGxpJyBub3QgaW4gbmV3X2xpbmVzW2xpX3N0YXJ0XToKICAgICAgICAgICAgbGlfc3RhcnQgLT0gMQoKICAgICAgICBpZiBsaV9zdGFydCA+PSAwOgogICAgICAgICAgICBuZXdfbGluZXMuaW5zZXJ0KGxpX3N0YXJ0LCAie3stLSBQUk9URUtTSV9OT0RFU19TSURFQkFSIC0tfX0iKQogICAgICAgICAgICBuZXdfbGluZXMuaW5zZXJ0KGxpX3N0YXJ0LCAiQGlmKChpbnQpIEF1dGg6OnVzZXIoKS0+aWQgPT09IDEpIikKCiAgICAgICAgICAgIG5ld19saW5lcy5hcHBlbmQobGluZSkKICAgICAgICAgICAgaSArPSAxCgogICAgICAgICAgICBsaV9kZXB0aCA9IDEKICAgICAgICAgICAgd2hpbGUgaSA8IGxlbihsaW5lcykgYW5kIGxpX2RlcHRoID4gMDoKICAgICAgICAgICAgICAgIGN1cnIgPSBsaW5lc1tpXQogICAgICAgICAgICAgICAgbGlfZGVwdGggKz0gY3Vyci5jb3VudCgnPGxpJykgLSBjdXJyLmNvdW50KCc8L2xpJykKICAgICAgICAgICAgICAgIG5ld19saW5lcy5hcHBlbmQoY3VycikKICAgICAgICAgICAgICAgIGkgKz0gMQoKICAgICAgICAgICAgbmV3X2xpbmVzLmFwcGVuZCgiQGVuZGlmIikKICAgICAgICAgICAgY29udGludWUKCiAgICBuZXdfbGluZXMuYXBwZW5kKGxpbmUpCiAgICBpICs9IDEKCndpdGggb3BlbihzaWRlYmFyLCAidyIpIGFzIGY6CiAgICBmLndyaXRlKCJcbiIuam9pbihuZXdfbGluZXMpKQoKcHJpbnQoIuKchSBNZW51IE5vZGVzIGRpc2VtYnVueWlrYW4gZGFyaSBzaWRlYmFyIikKUFlFT0YyCgplbHNlCiAgZWNobyAi4pqg77iPIEZpbGUgc2lkZWJhciB0aWRhayBkaXRlbXVrYW4uIgpmaQoKIyA9PT0gUHJvdGVrc2kgTm9kZUNvbnRyb2xsZXIgKGhhbGFtYW4gbGlzdCBub2RlcykgPT09Ck5PREVfTElTVD0iL3Zhci93d3cvcHRlcm9kYWN0eWwvYXBwL0h0dHAvQ29udHJvbGxlcnMvQWRtaW4vTm9kZXMvTm9kZUNvbnRyb2xsZXIucGhwIgppZiBbIC1mICIkTk9ERV9MSVNUIiBdOyB0aGVuCiAgaWYgISBncmVwIC1xICJQUk9URUtTSV9KSE9OQUxFWSIgIiROT0RFX0xJU1QiOyB0aGVuCiAgICBjcCAiJE5PREVfTElTVCIgIiR7Tk9ERV9MSVNUfS5iYWtfJHtUSU1FU1RBTVB9IgogICAgCiAgICBweXRob24zIDw8ICdQWUVPRjMnCmNvbnRyb2xsZXIgPSAiL3Zhci93d3cvcHRlcm9kYWN0eWwvYXBwL0h0dHAvQ29udHJvbGxlcnMvQWRtaW4vTm9kZXMvTm9kZUNvbnRyb2xsZXIucGhwIgoKd2l0aCBvcGVuKGNvbnRyb2xsZXIsICJyIikgYXMgZjoKICAgIGNvbnRlbnQgPSBmLnJlYWQoKQoKaWYgIlBST1RFS1NJX0pIT05BTEVZIiBpbiBjb250ZW50OgogICAgcHJpbnQoIuKaoO+4jyBTdWRhaCBhZGEgcHJvdGVrc2kiKQogICAgZXhpdCgwKQoKaWYgInVzZSBJbGx1bWluYXRlXFxTdXBwb3J0XFxGYWNhZGVzXFxBdXRoOyIgbm90IGluIGNvbnRlbnQ6CiAgICBjb250ZW50ID0gY29udGVudC5yZXBsYWNlKAogICAgICAgICJ1c2UgUHRlcm9kYWN0eWxcXEh0dHBcXENvbnRyb2xsZXJzXFxDb250cm9sbGVyOyIsCiAgICAgICAgInVzZSBQdGVyb2RhY3R5bFxcSHR0cFxcQ29udHJvbGxlcnNcXENvbnRyb2xsZXI7XG51c2UgSWxsdW1pbmF0ZVxcU3VwcG9ydFxcRmFjYWRlc1xcQXV0aDsiCiAgICApCgppbXBvcnQgcmUKbGluZXMgPSBjb250ZW50LnNwbGl0KCJcbiIpCm5ld19saW5lcyA9IFtdCmkgPSAwCndoaWxlIGkgPCBsZW4obGluZXMpOgogICAgbGluZSA9IGxpbmVzW2ldCiAgICBuZXdfbGluZXMuYXBwZW5kKGxpbmUpCiAgICAKICAgIGlmIHJlLnNlYXJjaChyJ3B1YmxpYyBmdW5jdGlvbiAoPyFfX2NvbnN0cnVjdCknLCBsaW5lKToKICAgICAgICBqID0gaQogICAgICAgIHdoaWxlIGogPCBsZW4obGluZXMpIGFuZCAneycgbm90IGluIGxpbmVzW2pdOgogICAgICAgICAgICBqICs9IDEKICAgICAgICAgICAgaWYgaiA+IGk6CiAgICAgICAgICAgICAgICBuZXdfbGluZXMuYXBwZW5kKGxpbmVzW2pdKQogICAgICAgIAogICAgICAgIG5ld19saW5lcy5hcHBlbmQoIiAgICAgICAgLy8gUFJPVEVLU0lfSkhPTkFMRVk6IEhhbnlhIGFkbWluIElEIDEiKQogICAgICAgIG5ld19saW5lcy5hcHBlbmQoIiAgICAgICAgaWYgKCFBdXRoOjp1c2VyKCkgfHwgKGludCkgQXV0aDo6dXNlcigpLT5pZCAhPT0gMSkgeyIpCiAgICAgICAgbmV3X2xpbmVzLmFwcGVuZCgiICAgICAgICAgICAgYWJvcnQoNDAzLCAnQWtzZXMgZGl0b2xhayAtIHByb3RlY3QgYnkgSmhvbmFsZXkgVGVjaCcpOyIpCiAgICAgICAgbmV3X2xpbmVzLmFwcGVuZCgiICAgICAgICB9IikKICAgICAgICAKICAgICAgICBpZiBqID4gaToKICAgICAgICAgICAgaSA9IGoKICAgIGkgKz0gMQoKd2l0aCBvcGVuKGNvbnRyb2xsZXIsICJ3IikgYXMgZjoKICAgIGYud3JpdGUoIlxuIi5qb2luKG5ld19saW5lcykpCgpwcmludCgi4pyFIE5vZGVDb250cm9sbGVyIGp1Z2EgZGlwcm90ZWtzaSIpClBZRU9GMwogIGVsc2UKICAgIGVjaG8gIuKaoO+4jyBOb2RlQ29udHJvbGxlciBzdWRhaCBkaXByb3Rla3NpIgogIGZpCmZpCgplY2hvICIiCmVjaG8gIuKchSBCQUdJQU4gMSBTRUxFU0FJOiBQcm90ZWtzaSBOb2RlcyB0ZXJwYXNhbmciCmVjaG8gIiIKCiMgPT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PQojIEJBR0lBTiAyOiBQUk9URUtTSSBDTElFTlQgQUNDT1VOVCBBUEkgKEJsb2NrIHViYWggcGFzc3dvcmQvZW1haWwgYWRtaW4gSUQgMSkKIyA9PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09CmVjaG8gIuKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgSIKZWNobyAi8J+TpiBCQUdJQU4gMjogUHJvdGVrc2kgQ2xpZW50IEFjY291bnQgQVBJIgplY2hvICLilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIEiCgpBQ0NUX0NUUkw9Ii92YXIvd3d3L3B0ZXJvZGFjdHlsL2FwcC9IdHRwL0NvbnRyb2xsZXJzL0FwaS9DbGllbnQvQWNjb3VudENvbnRyb2xsZXIucGhwIgoKaWYgWyAhIC1mICIkQUNDVF9DVFJMIiBdOyB0aGVuCiAgQUNDVF9DVFJMPSQoZmluZCAvdmFyL3d3dy9wdGVyb2RhY3R5bC9hcHAvSHR0cC9Db250cm9sbGVycy9BcGkvQ2xpZW50IC1tYXhkZXB0aCAxIC1pbmFtZSAiQWNjb3VudENvbnRyb2xsZXIucGhwIiAyPi9kZXYvbnVsbCB8IGhlYWQgLTEpCmZpCgppZiBbIC1uICIkQUNDVF9DVFJMIiBdICYmIFsgLWYgIiRBQ0NUX0NUUkwiIF07IHRoZW4KICBlY2hvICLwn5OCIENsaWVudCBBY2NvdW50Q29udHJvbGxlciBkaXRlbXVrYW46ICRBQ0NUX0NUUkwiCgogIEFDQ1RfQkFDS1VQPSQobHMgLXQgIiR7QUNDVF9DVFJMfS5iYWtfIiogMj4vZGV2L251bGwgfCB0YWlsIC0xKQogIGlmIFsgLW4gIiRBQ0NUX0JBQ0tVUCIgXTsgdGhlbgogICAgY3AgIiRBQ0NUX0JBQ0tVUCIgIiRBQ0NUX0NUUkwiCiAgICBlY2hvICLwn5OmIFJlc3RvcmUgZGFyaSBiYWNrdXA6ICRBQ0NUX0JBQ0tVUCIKICBmaQoKICBjcCAiJEFDQ1RfQ1RSTCIgIiR7QUNDVF9DVFJMfS5iYWtfJHtUSU1FU1RBTVB9IgoKICBweXRob24zIDw8IFBZRU9GNAppbXBvcnQgcmUKCmNvbnRyb2xsZXIgPSAiJEFDQ1RfQ1RSTCIKCndpdGggb3Blbihjb250cm9sbGVyLCAiciIpIGFzIGY6CiAgICBjb250ZW50ID0gZi5yZWFkKCkKCmlmICJQUk9URUtTSV9KSE9OQUxFWV9BQ0NPVU5UIiBpbiBjb250ZW50OgogICAgcHJpbnQoIuKaoO+4jyBQcm90ZWtzaSBzdWRhaCBhZGEgZGkgQWNjb3VudENvbnRyb2xsZXIiKQogICAgZXhpdCgwKQoKaWYgInVzZSBJbGx1bWluYXRlXFxTdXBwb3J0XFxGYWNhZGVzXFxBdXRoOyIgbm90IGluIGNvbnRlbnQ6CiAgICB1c2VfcGF0dGVybiA9IHInKHVzZSBQdGVyb2RhY3R5bFxcW147XSs7KScKICAgIG1hdGNoID0gcmUuc2VhcmNoKHVzZV9wYXR0ZXJuLCBjb250ZW50KQogICAgaWYgbWF0Y2g6CiAgICAgICAgY29udGVudCA9IGNvbnRlbnQucmVwbGFjZShtYXRjaC5ncm91cCgwKSwgbWF0Y2guZ3JvdXAoMCkgKyAiXG51c2UgSWxsdW1pbmF0ZVxcU3VwcG9ydFxcRmFjYWRlc1xcQXV0aDsiLCAxKQoKbGluZXMgPSBjb250ZW50LnNwbGl0KCJcbiIpCm5ld19saW5lcyA9IFtdCmkgPSAwCgp3aGlsZSBpIDwgbGVuKGxpbmVzKToKICAgIGxpbmUgPSBsaW5lc1tpXQogICAgbmV3X2xpbmVzLmFwcGVuZChsaW5lKQogICAgCiAgICBpZiByZS5zZWFyY2gocidwdWJsaWMgZnVuY3Rpb24gKHVwZGF0ZVBhc3N3b3JkfHVwZGF0ZUVtYWlsfHVwZGF0ZSlcYicsIGxpbmUpIGFuZCAnX19jb25zdHJ1Y3QnIG5vdCBpbiBsaW5lOgogICAgICAgIGogPSBpCiAgICAgICAgd2hpbGUgaiA8IGxlbihsaW5lcykgYW5kICd7JyBub3QgaW4gbGluZXNbal06CiAgICAgICAgICAgIGogKz0gMQogICAgICAgICAgICBpZiBqID4gaToKICAgICAgICAgICAgICAgIG5ld19saW5lcy5hcHBlbmQobGluZXNbal0pCiAgICAgICAgCiAgICAgICAgbmV3X2xpbmVzLmFwcGVuZCgiICAgICAgICAvLyBQUk9URUtTSV9KSE9OQUxFWV9BQ0NPVU5UOiBCbG9jayB1YmFoIGRhdGEgYWRtaW4gSUQgMSIpCiAgICAgICAgbmV3X2xpbmVzLmFwcGVuZCgiICAgICAgICBcJHRhcmdldFVzZXIgPSBcJHJlcXVlc3QtPnVzZXIoKTsiKQogICAgICAgIG5ld19saW5lcy5hcHBlbmQoIiAgICAgICAgaWYgKChpbnQpIFwkdGFyZ2V0VXNlci0+aWQgPT09IDEgJiYgKCFBdXRoOjp1c2VyKCkgfHwgKGludCkgQXV0aDo6dXNlcigpLT5pZCAhPT0gMSkpIHsiKQogICAgICAgIG5ld19saW5lcy5hcHBlbmQoIiAgICAgICAgICAgIGFib3J0KDQwMywgJ0Frc2VzIGRpdG9sYWsgLSBwcm90ZWN0IGJ5IEpob25hbGV5IFRlY2gnKTsiKQogICAgICAgIG5ld19saW5lcy5hcHBlbmQoIiAgICAgICAgfSIpCiAgICAgICAgCiAgICAgICAgaWYgaiA+IGk6CiAgICAgICAgICAgIGkgPSBqCiAgICBpICs9IDEKCndpdGggb3Blbihjb250cm9sbGVyLCAidyIpIGFzIGY6CiAgICBmLndyaXRlKCJcbiIuam9pbihuZXdfbGluZXMpKQoKcHJpbnQoIuKchSBQcm90ZWtzaSBiZXJoYXNpbCBkaWluamVrc2kga2UgQ2xpZW50IEFjY291bnRDb250cm9sbGVyIikKUFlFT0Y0CgogIGVjaG8gIiIKICBncmVwIC1uICJQUk9URUtTSV9KSE9OQUxFWV9BQ0NPVU5UIiAiJEFDQ1RfQ1RSTCIKZWxzZQogIGVjaG8gIuKaoO+4jyBDbGllbnQgQWNjb3VudENvbnRyb2xsZXIgdGlkYWsgZGl0ZW11a2FuLCBza2lwLiIKZmkKCmVjaG8gIiIKZWNobyAi4pyFIEJBR0lBTiAyIFNFTEVTQUk6IFByb3Rla3NpIENsaWVudCBBY2NvdW50IEFQSSB0ZXJwYXNhbmciCmVjaG8gIiIKCiMgPT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PQojIEJBR0lBTiAzOiBQUk9URUtTSSBBUFBMSUNBVElPTiBBUEkgVVNFUgojIFN0cmF0ZWdpOiBJbmplY3QgYXV0aG9yaXplKCkgZGkgRm9ybSBSZXF1ZXN0ICsgTWlkZGxld2FyZSArIENvbnRyb2xsZXIKIyA9PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09CmVjaG8gIuKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgSIKZWNobyAi8J+TpiBCQUdJQU4gMzogUHJvdGVrc2kgQXBwbGljYXRpb24gQVBJIFVzZXIiCmVjaG8gIuKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgSIKCiMgPT09IExBTkdLQUggM2E6IFByb3Rla3NpIHZpYSBGb3JtIFJlcXVlc3QgYXV0aG9yaXplKCkgPT09CiMgYXV0aG9yaXplKCkgamFsYW4gU0VCRUxVTSBydWxlcygpLCBqYWRpIGluaSBwYWxpbmcgZWZla3RpZgplY2hvICLwn5SnIExhbmdrYWggM2E6IEluamVjdCBwcm90ZWtzaSBrZSBGb3JtIFJlcXVlc3QuLi4iCgpGT1JNX1JFUVVFU1RfRElSPSIvdmFyL3d3dy9wdGVyb2RhY3R5bC9hcHAvSHR0cC9SZXF1ZXN0cy9BcGkvQXBwbGljYXRpb24vVXNlcnMiCgppZiBbIC1kICIkRk9STV9SRVFVRVNUX0RJUiIgXTsgdGhlbgogIGZvciBGUl9GSUxFIGluICIkRk9STV9SRVFVRVNUX0RJUiIvKi5waHA7IGRvCiAgICBpZiBbIC1mICIkRlJfRklMRSIgXTsgdGhlbgogICAgICBGUl9OQU1FPSQoYmFzZW5hbWUgIiRGUl9GSUxFIikKICAgICAgCiAgICAgIGlmIGdyZXAgLXEgIlBST1RFS1NJX0pIT05BTEVZX0ZPUk1SRVEiICIkRlJfRklMRSI7IHRoZW4KICAgICAgICBlY2hvICLimqDvuI8gJEZSX05BTUUgc3VkYWggZGlwcm90ZWtzaSIKICAgICAgICBjb250aW51ZQogICAgICBmaQogICAgICAKICAgICAgY3AgIiRGUl9GSUxFIiAiJHtGUl9GSUxFfS5iYWtfJHtUSU1FU1RBTVB9IgogICAgICAKICAgICAgcHl0aG9uMyA8PCBQWUVPRl9GUgppbXBvcnQgcmUKCmZyX2ZpbGUgPSAiJEZSX0ZJTEUiCmZyX25hbWUgPSAiJEZSX05BTUUiCgp3aXRoIG9wZW4oZnJfZmlsZSwgInIiKSBhcyBmOgogICAgY29udGVudCA9IGYucmVhZCgpCgppZiAiUFJPVEVLU0lfSkhPTkFMRVlfRk9STVJFUSIgaW4gY29udGVudDoKICAgIHByaW50KGYi4pqg77iPIHtmcl9uYW1lfSBzdWRhaCBkaXByb3Rla3NpIikKICAgIGV4aXQoMCkKCiMgQ2FyaSBtZXRob2QgYXV0aG9yaXplKCkKYXV0aF9wYXR0ZXJuID0gcicocHVibGljIGZ1bmN0aW9uIGF1dGhvcml6ZVxzKlwoXHMqXClbXntdKlx7KScKbWF0Y2ggPSByZS5zZWFyY2goYXV0aF9wYXR0ZXJuLCBjb250ZW50KQoKaWYgbWF0Y2g6CiAgICAjIEluamVjdCBjaGVjayBkaSBhd2FsIGF1dGhvcml6ZSgpCiAgICBpbmplY3QgPSAnJycKICAgICAgICAvLyBQUk9URUtTSV9KSE9OQUxFWV9GT1JNUkVROiBCbG9jayBtb2RpZmlrYXNpIHVzZXIgSUQgMQogICAgICAgIGlmIChwcmVnX21hdGNoKCcjL2FwaS9hcHBsaWNhdGlvbi91c2Vycy8xKD86XFxcP3wkfC8pIycsIHJlcXVlc3QoKS0+Z2V0UGF0aEluZm8oKSkpIHsKICAgICAgICAgICAgaWYgKGluX2FycmF5KHJlcXVlc3QoKS0+bWV0aG9kKCksIFsnUEFUQ0gnLCAnUFVUJywgJ0RFTEVURSddKSkgewogICAgICAgICAgICAgICAgYWJvcnQoNDAzLCAnQWtzZXMgZGl0b2xhayAtIHByb3RlY3QgYnkgSmhvbmFsZXkgVGVjaCcpOwogICAgICAgICAgICB9CiAgICAgICAgfQonJycKICAgIGNvbnRlbnQgPSBjb250ZW50LnJlcGxhY2UobWF0Y2guZ3JvdXAoMSksIG1hdGNoLmdyb3VwKDEpICsgaW5qZWN0KQogICAgCiAgICB3aXRoIG9wZW4oZnJfZmlsZSwgInciKSBhcyBmOgogICAgICAgIGYud3JpdGUoY29udGVudCkKICAgIHByaW50KGYi4pyFIHtmcl9uYW1lfSBkaXByb3Rla3NpIHZpYSBhdXRob3JpemUoKSIpCmVsc2U6CiAgICAjIFRpZGFrIGFkYSBhdXRob3JpemUoKSwgdGFtYmFoa2FuIG1ldGhvZCBiYXJ1CiAgICAjIENhcmkgY2xhc3MgYm9keQogICAgY2xhc3NfcGF0dGVybiA9IHInKGNsYXNzIFx3K1tee10qXHspJwogICAgY2xhc3NfbWF0Y2ggPSByZS5zZWFyY2goY2xhc3NfcGF0dGVybiwgY29udGVudCkKICAgIGlmIGNsYXNzX21hdGNoOgogICAgICAgIGluamVjdF9tZXRob2QgPSAnJycKCiAgICAvLyBQUk9URUtTSV9KSE9OQUxFWV9GT1JNUkVROiBCbG9jayBtb2RpZmlrYXNpIHVzZXIgSUQgMQogICAgcHVibGljIGZ1bmN0aW9uIGF1dGhvcml6ZSgpOiBib29sCiAgICB7CiAgICAgICAgaWYgKHByZWdfbWF0Y2goJyMvYXBpL2FwcGxpY2F0aW9uL3VzZXJzLzEoPzpcXFw/fCR8LykjJywgcmVxdWVzdCgpLT5nZXRQYXRoSW5mbygpKSkgewogICAgICAgICAgICBpZiAoaW5fYXJyYXkocmVxdWVzdCgpLT5tZXRob2QoKSwgWydQQVRDSCcsICdQVVQnLCAnREVMRVRFJ10pKSB7CiAgICAgICAgICAgICAgICBhYm9ydCg0MDMsICdBa3NlcyBkaXRvbGFrIC0gcHJvdGVjdCBieSBKaG9uYWxleSBUZWNoJyk7CiAgICAgICAgICAgIH0KICAgICAgICB9CiAgICAgICAgcmV0dXJuIHRydWU7CiAgICB9CicnJwogICAgICAgIGNvbnRlbnQgPSBjb250ZW50LnJlcGxhY2UoY2xhc3NfbWF0Y2guZ3JvdXAoMSksIGNsYXNzX21hdGNoLmdyb3VwKDEpICsgaW5qZWN0X21ldGhvZCkKICAgICAgICAKICAgICAgICB3aXRoIG9wZW4oZnJfZmlsZSwgInciKSBhcyBmOgogICAgICAgICAgICBmLndyaXRlKGNvbnRlbnQpCiAgICAgICAgcHJpbnQoZiLinIUge2ZyX25hbWV9IGRpcHJvdGVrc2kgKGF1dGhvcml6ZSgpIGJhcnUgZGl0YW1iYWhrYW4pIikKICAgIGVsc2U6CiAgICAgICAgcHJpbnQoZiLinYwgR2FnYWwgbWVuZW11a2FuIGNsYXNzIGRpIHtmcl9uYW1lfSIpCgpQWUVPRl9GUgogICAgZmkKICBkb25lCmVsc2UKICBlY2hvICLimqDvuI8gRGlyZWt0b3JpIEZvcm0gUmVxdWVzdCB0aWRhayBkaXRlbXVrYW46ICRGT1JNX1JFUVVFU1RfRElSIgogIGVjaG8gIvCflI0gTWVuY2FyaSBGb3JtIFJlcXVlc3QuLi4iCiAgRk9STV9SRVFVRVNUX0RJUj0kKGZpbmQgL3Zhci93d3cvcHRlcm9kYWN0eWwvYXBwL0h0dHAvUmVxdWVzdHMgLXR5cGUgZCAtaW5hbWUgIlVzZXJzIiAtcGF0aCAiKi9BcHBsaWNhdGlvbi8qIiAyPi9kZXYvbnVsbCB8IGhlYWQgLTEpCiAgaWYgWyAtbiAiJEZPUk1fUkVRVUVTVF9ESVIiIF07IHRoZW4KICAgIGVjaG8gIvCfk4IgRGl0ZW11a2FuOiAkRk9STV9SRVFVRVNUX0RJUiIKICAgIGVjaG8gIuKaoO+4jyBKYWxhbmthbiB1bGFuZyBzY3JpcHQgc2V0ZWxhaCBwYXRoIGRpcGVyYmFpa2kiCiAgZmkKZmkKCiMgPT09IExBTkdLQUggM2I6IEJ1YXQgTWlkZGxld2FyZSAobGF5ZXIgdGFtYmFoYW4pID09PQplY2hvICIiCmVjaG8gIvCflKcgTGFuZ2thaCAzYjogTWlkZGxld2FyZSBQcm90ZWN0QWRtaW5Vc2VyLi4uIgpNSURETEVXQVJFX0RJUj0iL3Zhci93d3cvcHRlcm9kYWN0eWwvYXBwL0h0dHAvTWlkZGxld2FyZSIKTUlERExFV0FSRV9GSUxFPSIke01JRERMRVdBUkVfRElSfS9Qcm90ZWN0QWRtaW5Vc2VyLnBocCIKCmNhdCA+ICIkTUlERExFV0FSRV9GSUxFIiA8PCAnTVdFT0YnCjw/cGhwCgpuYW1lc3BhY2UgUHRlcm9kYWN0eWxcSHR0cFxNaWRkbGV3YXJlOwoKdXNlIENsb3N1cmU7CnVzZSBJbGx1bWluYXRlXEh0dHBcUmVxdWVzdDsKCmNsYXNzIFByb3RlY3RBZG1pblVzZXIKewogICAgLyoqCiAgICAgKiBQUk9URUtTSV9KSE9OQUxFWV9NSURETEVXQVJFOiBCbG9jayBzZW11YSBha3NlcyBBUEkga2UgVXNlciBJRCAxCiAgICAgKi8KICAgIHB1YmxpYyBmdW5jdGlvbiBoYW5kbGUoUmVxdWVzdCAkcmVxdWVzdCwgQ2xvc3VyZSAkbmV4dCkKICAgIHsKICAgICAgICAkcGF0aCA9ICRyZXF1ZXN0LT5nZXRQYXRoSW5mbygpOwoKICAgICAgICBpZiAocHJlZ19tYXRjaCgnIy9hcGkvYXBwbGljYXRpb24vdXNlcnMvMSg/Olw/fCR8LykjJywgJHBhdGgpKSB7CiAgICAgICAgICAgIGlmIChpbl9hcnJheSgkcmVxdWVzdC0+bWV0aG9kKCksIFsnUEFUQ0gnLCAnUFVUJywgJ0RFTEVURScsICdQT1NUJ10pKSB7CiAgICAgICAgICAgICAgICBhYm9ydCg0MDMsICdBa3NlcyBkaXRvbGFrIC0gcHJvdGVjdCBieSBKaG9uYWxleSBUZWNoJyk7CiAgICAgICAgICAgIH0KICAgICAgICB9CgogICAgICAgIHJldHVybiAkbmV4dCgkcmVxdWVzdCk7CiAgICB9Cn0KTVdFT0YKCmVjaG8gIuKchSBNaWRkbGV3YXJlIFByb3RlY3RBZG1pblVzZXIgZGlidWF0IgoKIyA9PT0gTEFOR0tBSCAzYzogUmVnaXN0ZXIgbWlkZGxld2FyZSBkaSBLZXJuZWwucGhwID09PQpLRVJORUw9Ii92YXIvd3d3L3B0ZXJvZGFjdHlsL2FwcC9IdHRwL0tlcm5lbC5waHAiCgppZiBbIC1mICIkS0VSTkVMIiBdOyB0aGVuCiAgaWYgISBncmVwIC1xICJQcm90ZWN0QWRtaW5Vc2VyIiAiJEtFUk5FTCI7IHRoZW4KICAgIGNwICIkS0VSTkVMIiAiJHtLRVJORUx9LmJha18ke1RJTUVTVEFNUH0iCgogICAgcHl0aG9uMyA8PCAnUFlFT0Y1JwppbXBvcnQgcmUKCmtlcm5lbCA9ICIvdmFyL3d3dy9wdGVyb2RhY3R5bC9hcHAvSHR0cC9LZXJuZWwucGhwIgoKd2l0aCBvcGVuKGtlcm5lbCwgInIiKSBhcyBmOgogICAgY29udGVudCA9IGYucmVhZCgpCgppZiAiUHJvdGVjdEFkbWluVXNlciIgaW4gY29udGVudDoKICAgIHByaW50KCLimqDvuI8gTWlkZGxld2FyZSBzdWRhaCB0ZXJkYWZ0YXIgZGkgS2VybmVsIikKICAgIGV4aXQoMCkKCiMgQ2FyaSBwcm90ZWN0ZWQgJG1pZGRsZXdhcmUgYXJyYXkKcGF0dGVybiA9IHInKHByb3RlY3RlZCBcJG1pZGRsZXdhcmVccyo9XHMqXFspKC4qPykoXF07KScKbWF0Y2ggPSByZS5zZWFyY2gocGF0dGVybiwgY29udGVudCwgcmUuRE9UQUxMKQoKaWYgbWF0Y2g6CiAgICBleGlzdGluZyA9IG1hdGNoLmdyb3VwKDIpLnJzdHJpcCgpCiAgICBpZiBub3QgZXhpc3RpbmcucnN0cmlwKCkuZW5kc3dpdGgoJywnKToKICAgICAgICBleGlzdGluZyA9IGV4aXN0aW5nLnJzdHJpcCgpICsgJywnCiAgICBuZXdfY29udGVudCA9IG1hdGNoLmdyb3VwKDEpICsgZXhpc3RpbmcgKyAiXG4gICAgICAgIFxcUHRlcm9kYWN0eWxcXEh0dHBcXE1pZGRsZXdhcmVcXFByb3RlY3RBZG1pblVzZXI6OmNsYXNzLFxuICAgICIgKyBtYXRjaC5ncm91cCgzKQogICAgY29udGVudCA9IGNvbnRlbnRbOm1hdGNoLnN0YXJ0KCldICsgbmV3X2NvbnRlbnQgKyBjb250ZW50W21hdGNoLmVuZCgpOl0KZWxzZToKICAgICMgRmFsbGJhY2s6IGNhcmkgJG1pZGRsZXdhcmVHcm91cHMgYXBpCiAgICBhcGlfcGF0dGVybiA9IHIiKCdhcGknXHMqPT5ccypcWykoLio/KShcXSwpIgogICAgYXBpX21hdGNoID0gcmUuc2VhcmNoKGFwaV9wYXR0ZXJuLCBjb250ZW50LCByZS5ET1RBTEwpCiAgICBpZiBhcGlfbWF0Y2g6CiAgICAgICAgZXhpc3RpbmcgPSBhcGlfbWF0Y2guZ3JvdXAoMikucnN0cmlwKCkKICAgICAgICBpZiBub3QgZXhpc3RpbmcucnN0cmlwKCkuZW5kc3dpdGgoJywnKToKICAgICAgICAgICAgZXhpc3RpbmcgPSBleGlzdGluZy5yc3RyaXAoKSArICcsJwogICAgICAgIG5ld19jb250ZW50ID0gYXBpX21hdGNoLmdyb3VwKDEpICsgZXhpc3RpbmcgKyAiXG4gICAgICAgICAgICBcXFB0ZXJvZGFjdHlsXFxIdHRwXFxNaWRkbGV3YXJlXFxQcm90ZWN0QWRtaW5Vc2VyOjpjbGFzcyxcbiAgICAgICAgIiArIGFwaV9tYXRjaC5ncm91cCgzKQogICAgICAgIGNvbnRlbnQgPSBjb250ZW50WzphcGlfbWF0Y2guc3RhcnQoKV0gKyBuZXdfY29udGVudCArIGNvbnRlbnRbYXBpX21hdGNoLmVuZCgpOl0KICAgIGVsc2U6CiAgICAgICAgcHJpbnQoIuKdjCBUaWRhayBiaXNhIG1lbmVtdWthbiBhcnJheSBtaWRkbGV3YXJlIGRpIEtlcm5lbC5waHAiKQogICAgICAgIGV4aXQoMSkKCndpdGggb3BlbihrZXJuZWwsICJ3IikgYXMgZjoKICAgIGYud3JpdGUoY29udGVudCkKCnByaW50KCLinIUgTWlkZGxld2FyZSBQcm90ZWN0QWRtaW5Vc2VyIGRpZGFmdGFya2FuIGRpIEtlcm5lbC5waHAiKQpQWUVPRjUKCiAgZWxzZQogICAgZWNobyAi4pqg77iPIE1pZGRsZXdhcmUgUHJvdGVjdEFkbWluVXNlciBzdWRhaCB0ZXJkYWZ0YXIgZGkgS2VybmVsIgogIGZpCmVsc2UKICBlY2hvICLinYwgS2VybmVsLnBocCB0aWRhayBkaXRlbXVrYW4hIgpmaQoKIyA9PT0gTEFOR0tBSCAzZDogSnVnYSBwcm90ZWtzaSBjb250cm9sbGVyIChiYWNrdXAgcGxhbikgPT09CkFQUF9VU0VSX0NUUkw9Ii92YXIvd3d3L3B0ZXJvZGFjdHlsL2FwcC9IdHRwL0NvbnRyb2xsZXJzL0FwaS9BcHBsaWNhdGlvbi9Vc2Vycy9Vc2VyQ29udHJvbGxlci5waHAiCgppZiBbICEgLWYgIiRBUFBfVVNFUl9DVFJMIiBdOyB0aGVuCiAgQVBQX1VTRVJfQ1RSTD0kKGZpbmQgL3Zhci93d3cvcHRlcm9kYWN0eWwvYXBwL0h0dHAvQ29udHJvbGxlcnMvQXBpL0FwcGxpY2F0aW9uIC1pbmFtZSAiVXNlckNvbnRyb2xsZXIucGhwIiAyPi9kZXYvbnVsbCB8IGhlYWQgLTEpCmZpCgppZiBbIC1uICIkQVBQX1VTRVJfQ1RSTCIgXSAmJiBbIC1mICIkQVBQX1VTRVJfQ1RSTCIgXTsgdGhlbgogIEFQUF9CQUNLVVA9JChscyAtdCAiJHtBUFBfVVNFUl9DVFJMfS5iYWtfIiogMj4vZGV2L251bGwgfCB0YWlsIC0xKQogIGlmIFsgLW4gIiRBUFBfQkFDS1VQIiBdOyB0aGVuCiAgICBjcCAiJEFQUF9CQUNLVVAiICIkQVBQX1VTRVJfQ1RSTCIKICBmaQogIGNwICIkQVBQX1VTRVJfQ1RSTCIgIiR7QVBQX1VTRVJfQ1RSTH0uYmFrXyR7VElNRVNUQU1QfSIKCiAgaWYgISBncmVwIC1xICJQUk9URUtTSV9KSE9OQUxFWV9BUFBVU0VSIiAiJEFQUF9VU0VSX0NUUkwiOyB0aGVuCiAgICBweXRob24zIDw8IFBZRU9GNgppbXBvcnQgcmUKCmNvbnRyb2xsZXIgPSAiJEFQUF9VU0VSX0NUUkwiCgp3aXRoIG9wZW4oY29udHJvbGxlciwgInIiKSBhcyBmOgogICAgY29udGVudCA9IGYucmVhZCgpCgppZiAiUFJPVEVLU0lfSkhPTkFMRVlfQVBQVVNFUiIgaW4gY29udGVudDoKICAgIGV4aXQoMCkKCmxpbmVzID0gY29udGVudC5zcGxpdCgiXG4iKQpuZXdfbGluZXMgPSBbXQppID0gMAoKd2hpbGUgaSA8IGxlbihsaW5lcyk6CiAgICBsaW5lID0gbGluZXNbaV0KICAgIG5ld19saW5lcy5hcHBlbmQobGluZSkKICAgIAogICAgaWYgcmUuc2VhcmNoKHIncHVibGljIGZ1bmN0aW9uICg/IV9fY29uc3RydWN0KScsIGxpbmUpOgogICAgICAgIGogPSBpCiAgICAgICAgd2hpbGUgaiA8IGxlbihsaW5lcykgYW5kICd7JyBub3QgaW4gbGluZXNbal06CiAgICAgICAgICAgIGogKz0gMQogICAgICAgICAgICBpZiBqID4gaToKICAgICAgICAgICAgICAgIG5ld19saW5lcy5hcHBlbmQobGluZXNbal0pCiAgICAgICAgCiAgICAgICAgbmV3X2xpbmVzLmFwcGVuZCgiICAgICAgICAvLyBQUk9URUtTSV9KSE9OQUxFWV9BUFBVU0VSOiBCbG9jayBha3NlcyBBUEkgdW50dWsgYWRtaW4gSUQgMSIpCiAgICAgICAgaWYgJ1VzZXIgXCR1c2VyJyBpbiBsaW5lIG9yIChqID4gaSBhbmQgYW55KCdVc2VyIFwkdXNlcicgaW4gbGluZXNba10gZm9yIGsgaW4gcmFuZ2UoaSwgbWluKGorMSwgbGVuKGxpbmVzKSkpKSk6CiAgICAgICAgICAgIG5ld19saW5lcy5hcHBlbmQoIiAgICAgICAgaWYgKGlzc2V0KFwkdXNlcikgJiYgKGludCkgXCR1c2VyLT5pZCA9PT0gMSkgeyIpCiAgICAgICAgICAgIG5ld19saW5lcy5hcHBlbmQoIiAgICAgICAgICAgIGFib3J0KDQwMywgJ0Frc2VzIGRpdG9sYWsgLSBwcm90ZWN0IGJ5IEpob25hbGV5IFRlY2gnKTsiKQogICAgICAgICAgICBuZXdfbGluZXMuYXBwZW5kKCIgICAgICAgIH0iKQogICAgICAgIGVsc2U6CiAgICAgICAgICAgIG5ld19saW5lcy5hcHBlbmQoIiAgICAgICAgaWYgKHByZWdfbWF0Y2goJyMvdXNlcnMvMShcXFxcP3xcJHwvfFxcXFxiKSMnLCBcJHJlcXVlc3QtPmdldFBhdGhJbmZvKCkpKSB7IikKICAgICAgICAgICAgbmV3X2xpbmVzLmFwcGVuZCgiICAgICAgICAgICAgYWJvcnQoNDAzLCAnQWtzZXMgZGl0b2xhayAtIHByb3RlY3QgYnkgSmhvbmFsZXkgVGVjaCcpOyIpCiAgICAgICAgICAgIG5ld19saW5lcy5hcHBlbmQoIiAgICAgICAgfSIpCiAgICAgICAgCiAgICAgICAgaWYgaiA+IGk6CiAgICAgICAgICAgIGkgPSBqCiAgICBpICs9IDEKCndpdGggb3Blbihjb250cm9sbGVyLCAidyIpIGFzIGY6CiAgICBmLndyaXRlKCJcbiIuam9pbihuZXdfbGluZXMpKQoKcHJpbnQoIuKchSBDb250cm9sbGVyIFVzZXJDb250cm9sbGVyIGp1Z2EgZGlwcm90ZWtzaSAoYmFja3VwIHBsYW4pIikKUFlFT0Y2CiAgZmkKZmkKCmVjaG8gIiIKZWNobyAi4pyFIEJBR0lBTiAzIFNFTEVTQUk6IFByb3Rla3NpIEFwcGxpY2F0aW9uIEFQSSBVc2VyIHRlcnBhc2FuZyAoTWlkZGxld2FyZSArIENvbnRyb2xsZXIpIgplY2hvICIiCgojID09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT0KIyBCQUdJQU4gNDogUFJPVEVLU0kgQVBJIEtFWSAtIEJsb2NrIGJ1YXQga2V5IGF0YXMgbmFtYSBVc2VyIElEIDEKIyA9PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09CmVjaG8gIuKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgSIKZWNobyAi8J+TpiBCQUdJQU4gNDogQmxvY2sgYnVhdCBBUEkga2V5IGF0YXMgbmFtYSBVc2VyIElEIDEiCmVjaG8gIuKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgSIKCkFQSV9DVFJMPSIvdmFyL3d3dy9wdGVyb2RhY3R5bC9hcHAvSHR0cC9Db250cm9sbGVycy9BZG1pbi9BcGlDb250cm9sbGVyLnBocCIKCmlmIFsgISAtZiAiJEFQSV9DVFJMIiBdOyB0aGVuCiAgQVBJX0NUUkw9JChmaW5kIC92YXIvd3d3L3B0ZXJvZGFjdHlsL2FwcC9IdHRwL0NvbnRyb2xsZXJzL0FkbWluIC1tYXhkZXB0aCAxIC1pbmFtZSAiKmFwaSoiIC1uYW1lICIqLnBocCIgMj4vZGV2L251bGwgfCBoZWFkIC0xKQpmaQoKaWYgWyAtbiAiJEFQSV9DVFJMIiBdICYmIFsgLWYgIiRBUElfQ1RSTCIgXTsgdGhlbgogIGVjaG8gIvCfk4IgQXBpQ29udHJvbGxlciBkaXRlbXVrYW46ICRBUElfQ1RSTCIKCiAgQVBJX0JBQ0tVUD0kKGxzIC10ICIke0FQSV9DVFJMfS5iYWtfIiogMj4vZGV2L251bGwgfCB0YWlsIC0xKQogIGlmIFsgLW4gIiRBUElfQkFDS1VQIiBdOyB0aGVuCiAgICBjcCAiJEFQSV9CQUNLVVAiICIkQVBJX0NUUkwiCiAgICBlY2hvICLwn5OmIFJlc3RvcmUgZGFyaSBiYWNrdXA6ICRBUElfQkFDS1VQIgogIGZpCgogIGNwICIkQVBJX0NUUkwiICIke0FQSV9DVFJMfS5iYWtfJHtUSU1FU1RBTVB9IgoKICBleHBvcnQgQVBJX0NUUkxfUEFUSD0iJEFQSV9DVFJMIgogIHB5dGhvbjMgPDwgJ1BZRU9GNycKaW1wb3J0IHJlCmltcG9ydCBvcwoKY29udHJvbGxlciA9IG9zLmVudmlyb25bIkFQSV9DVFJMX1BBVEgiXQoKd2l0aCBvcGVuKGNvbnRyb2xsZXIsICJyIikgYXMgZjoKICAgIGNvbnRlbnQgPSBmLnJlYWQoKQoKaWYgIlBST1RFS1NJX0pIT05BTEVZX0FQSUtFWSIgaW4gY29udGVudDoKICAgIHByaW50KCLimqDvuI8gUHJvdGVrc2kgc3VkYWggYWRhIGRpIEFwaUNvbnRyb2xsZXIiKQogICAgZXhpdCgwKQoKaWYgInVzZSBJbGx1bWluYXRlXFxTdXBwb3J0XFxGYWNhZGVzXFxBdXRoOyIgbm90IGluIGNvbnRlbnQ6CiAgICB1c2VfcGF0dGVybiA9IHInKHVzZSBQdGVyb2RhY3R5bFxcXFxIdHRwXFxcXENvbnRyb2xsZXJzXFxcXENvbnRyb2xsZXI7KScKICAgIGlmIHJlLnNlYXJjaCh1c2VfcGF0dGVybiwgY29udGVudCk6CiAgICAgICAgY29udGVudCA9IHJlLnN1Yih1c2VfcGF0dGVybiwgcidcMVxudXNlIElsbHVtaW5hdGVcXFN1cHBvcnRcXEZhY2FkZXNcXEF1dGg7JywgY29udGVudCkKICAgIGVsc2U6CiAgICAgICAgY29udGVudCA9IHJlLnN1YihyJyh1c2UgW147XSs7KShccypjbGFzcyApJywgcidcMVxudXNlIElsbHVtaW5hdGVcXFN1cHBvcnRcXEZhY2FkZXNcXEF1dGg7XDInLCBjb250ZW50KQoKbGluZXMgPSBjb250ZW50LnNwbGl0KCJcbiIpCm5ld19saW5lcyA9IFtdCmkgPSAwCndoaWxlIGkgPCBsZW4obGluZXMpOgogICAgbGluZSA9IGxpbmVzW2ldCiAgICBuZXdfbGluZXMuYXBwZW5kKGxpbmUpCiAgICAKICAgICMgSW5qZWN0IGRpIG1ldGhvZCBpbmRleAogICAgaWYgcmUuc2VhcmNoKHIncHVibGljIGZ1bmN0aW9uIGluZGV4JywgbGluZSk6CiAgICAgICAgaiA9IGkKICAgICAgICB3aGlsZSBqIDwgbGVuKGxpbmVzKSBhbmQgJ3snIG5vdCBpbiBsaW5lc1tqXToKICAgICAgICAgICAgaiArPSAxCiAgICAgICAgICAgIGlmIGogPiBpOgogICAgICAgICAgICAgICAgbmV3X2xpbmVzLmFwcGVuZChsaW5lc1tqXSkKICAgICAgICAKICAgICAgICBuZXdfbGluZXMuYXBwZW5kKCIgICAgICAgIC8vIFBST1RFS1NJX0pIT05BTEVZX0FQSUtFWTogU2V0aWFwIGFkbWluIGhhbnlhIGxpaGF0IGtleSBtaWxpayBzZW5kaXJpIikKICAgICAgICBuZXdfbGluZXMuYXBwZW5kKCIgICAgICAgIGlmIChBdXRoOjp1c2VyKCkgJiYgKGludCkgQXV0aDo6dXNlcigpLT5pZCAhPT0gMSkgeyIpCiAgICAgICAgbmV3X2xpbmVzLmFwcGVuZCgiICAgICAgICAgICAgJGtleXMgPSBcXFB0ZXJvZGFjdHlsXFxNb2RlbHNcXEFwaUtleTo6d2hlcmUoJ3VzZXJfaWQnLCAoaW50KSBBdXRoOjp1c2VyKCktPmlkKSIpCiAgICAgICAgbmV3X2xpbmVzLmFwcGVuZCgiICAgICAgICAgICAgICAgIC0+d2hlcmUoJ2tleV90eXBlJywgXFxQdGVyb2RhY3R5bFxcTW9kZWxzXFxBcGlLZXk6OlRZUEVfQVBQTElDQVRJT04pIikKICAgICAgICBuZXdfbGluZXMuYXBwZW5kKCIgICAgICAgICAgICAgICAgLT5nZXQoKTsiKQogICAgICAgIG5ld19saW5lcy5hcHBlbmQoIiAgICAgICAgICAgIHJldHVybiB2aWV3KCdhZG1pbi5hcGkuaW5kZXgnLCBbJ2tleXMnID0+ICRrZXlzXSk7IikKICAgICAgICBuZXdfbGluZXMuYXBwZW5kKCIgICAgICAgIH0iKQogICAgICAgIAogICAgICAgIGlmIGogPiBpOgogICAgICAgICAgICBpID0gagogICAgCiAgICAjIEluamVjdCBkaSBtZXRob2Qgc3RvcmUKICAgIGlmIHJlLnNlYXJjaChyJ3B1YmxpYyBmdW5jdGlvbiBzdG9yZScsIGxpbmUpOgogICAgICAgIGogPSBpCiAgICAgICAgd2hpbGUgaiA8IGxlbihsaW5lcykgYW5kICd7JyBub3QgaW4gbGluZXNbal06CiAgICAgICAgICAgIGogKz0gMQogICAgICAgICAgICBpZiBqID4gaToKICAgICAgICAgICAgICAgIG5ld19saW5lcy5hcHBlbmQobGluZXNbal0pCiAgICAgICAgCiAgICAgICAgbmV3X2xpbmVzLmFwcGVuZCgiICAgICAgICAvLyBQUk9URUtTSV9KSE9OQUxFWV9BUElLRVk6IEJsb2NrIGJ1YXQga2V5IGF0YXMgbmFtYSBVc2VyIElEIDEiKQogICAgICAgIG5ld19saW5lcy5hcHBlbmQoIiAgICAgICAgJHRhcmdldFVzZXJJZCA9IChpbnQpICgkcmVxdWVzdC0+aW5wdXQoJ3VzZXJfaWQnKSA/PyAkcmVxdWVzdC0+aW5wdXQoJ3VzZXInKSA/PyAwKTsiKQogICAgICAgIG5ld19saW5lcy5hcHBlbmQoIiAgICAgICAgaWYgKCR0YXJnZXRVc2VySWQgPT09IDEgJiYgKCFBdXRoOjp1c2VyKCkgfHwgKGludCkgQXV0aDo6dXNlcigpLT5pZCAhPT0gMSkpIHsiKQogICAgICAgIG5ld19saW5lcy5hcHBlbmQoIiAgICAgICAgICAgIGFib3J0KDQwMywgJ1RpZGFrIGJpc2EgbWVtYnVhdCBBUEkga2V5IGF0YXMgbmFtYSBVc2VyIElEIDEgLSBwcm90ZWN0IGJ5IEpob25hbGV5IFRlY2gnKTsiKQogICAgICAgIG5ld19saW5lcy5hcHBlbmQoIiAgICAgICAgfSIpCiAgICAgICAgCiAgICAgICAgaWYgaiA+IGk6CiAgICAgICAgICAgIGkgPSBqCiAgICAKICAgICMgSW5qZWN0IGRpIG1ldGhvZCBkZWxldGUvZGVzdHJveQogICAgaWYgcmUuc2VhcmNoKHIncHVibGljIGZ1bmN0aW9uIChkZWxldGV8ZGVzdHJveSknLCBsaW5lKToKICAgICAgICBqID0gaQogICAgICAgIHdoaWxlIGogPCBsZW4obGluZXMpIGFuZCAneycgbm90IGluIGxpbmVzW2pdOgogICAgICAgICAgICBqICs9IDEKICAgICAgICAgICAgaWYgaiA+IGk6CiAgICAgICAgICAgICAgICBuZXdfbGluZXMuYXBwZW5kKGxpbmVzW2pdKQogICAgICAgIAogICAgICAgIG5ld19saW5lcy5hcHBlbmQoIiAgICAgICAgLy8gUFJPVEVLU0lfSkhPTkFMRVlfQVBJS0VZOiBCbG9jayBoYXB1cyBrZXkgbWlsaWsgVXNlciBJRCAxIikKICAgICAgICBuZXdfbGluZXMuYXBwZW5kKCIgICAgICAgIGlmICghQXV0aDo6dXNlcigpIHx8IChpbnQpIEF1dGg6OnVzZXIoKS0+aWQgIT09IDEpIHsiKQogICAgICAgIG5ld19saW5lcy5hcHBlbmQoIiAgICAgICAgICAgICRrZXkgPSAkcmVxdWVzdC0+cm91dGUoJ2lkJykgPz8gJHJlcXVlc3QtPnJvdXRlKCdrZXknKTsiKQogICAgICAgIG5ld19saW5lcy5hcHBlbmQoIiAgICAgICAgICAgIGlmICgka2V5KSB7IikKICAgICAgICBuZXdfbGluZXMuYXBwZW5kKCIgICAgICAgICAgICAgICAgJGFwaUtleSA9IFxcUHRlcm9kYWN0eWxcXE1vZGVsc1xcQXBpS2V5OjpmaW5kKCRrZXkpOyIpCiAgICAgICAgbmV3X2xpbmVzLmFwcGVuZCgiICAgICAgICAgICAgICAgIGlmICgkYXBpS2V5ICYmIChpbnQpICRhcGlLZXktPnVzZXJfaWQgPT09IDEpIHsiKQogICAgICAgIG5ld19saW5lcy5hcHBlbmQoIiAgICAgICAgICAgICAgICAgICAgYWJvcnQoNDAzLCAnVGlkYWsgYmlzYSBtZW5naGFwdXMgQVBJIGtleSBtaWxpayBVc2VyIElEIDEgLSBwcm90ZWN0IGJ5IEpob25hbGV5IFRlY2gnKTsiKQogICAgICAgIG5ld19saW5lcy5hcHBlbmQoIiAgICAgICAgICAgICAgICB9IikKICAgICAgICBuZXdfbGluZXMuYXBwZW5kKCIgICAgICAgICAgICB9IikKICAgICAgICBuZXdfbGluZXMuYXBwZW5kKCIgICAgICAgIH0iKQogICAgICAgIAogICAgICAgIGlmIGogPiBpOgogICAgICAgICAgICBpID0gagogICAgCiAgICBpICs9IDEKCndpdGggb3Blbihjb250cm9sbGVyLCAidyIpIGFzIGY6CiAgICBmLndyaXRlKCJcbiIuam9pbihuZXdfbGluZXMpKQoKcHJpbnQoIuKchSBQcm90ZWtzaSBBUEkga2V5IGJlcmhhc2lsIGRpaW5qZWtzaSBrZSBBcGlDb250cm9sbGVyIikKUFlFT0Y3CgogIGVjaG8gIiIKICBncmVwIC1uICJQUk9URUtTSV9KSE9OQUxFWV9BUElLRVkiICIkQVBJX0NUUkwiCmVsc2UKICBlY2hvICLimqDvuI8gQXBpQ29udHJvbGxlciB0aWRhayBkaXRlbXVrYW4sIHNraXAuIgpmaQoKZWNobyAiIgplY2hvICLinIUgQkFHSUFOIDQgU0VMRVNBSTogUHJvdGVrc2kgQVBJIGtleSB0ZXJwYXNhbmciCmVjaG8gIiIKCiMgPT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PQojID09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT0KIyBQUk9URUtTSSBCTEFERSBWSUVXOiBBUEkgSU5ERVggLSBmaWx0ZXIga2V5IHBlciBhZG1pbgojID09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT0KQVBJX0JMQURFPSIvdmFyL3d3dy9wdGVyb2RhY3R5bC9yZXNvdXJjZXMvdmlld3MvYWRtaW4vYXBpL2luZGV4LmJsYWRlLnBocCIKCmlmIFsgISAtZiAiJEFQSV9CTEFERSIgXTsgdGhlbgogIEFQSV9CTEFERT0kKGZpbmQgL3Zhci93d3cvcHRlcm9kYWN0eWwvcmVzb3VyY2VzL3ZpZXdzL2FkbWluIC1wYXRoICIqL2FwaS9pbmRleCoiIC1uYW1lICIqLmJsYWRlLnBocCIgMj4vZGV2L251bGwgfCBoZWFkIC0xKQpmaQoKaWYgWyAtbiAiJEFQSV9CTEFERSIgXSAmJiBbIC1mICIkQVBJX0JMQURFIiBdOyB0aGVuCiAgZWNobyAi8J+TgiBBUEkgQmxhZGUgdmlldyBkaXRlbXVrYW46ICRBUElfQkxBREUiCgogIEFQSV9CTEFERV9CQUNLVVA9JChscyAtdCAiJHtBUElfQkxBREV9LmJha18iKiAyPi9kZXYvbnVsbCB8IHRhaWwgLTEpCiAgaWYgWyAtbiAiJEFQSV9CTEFERV9CQUNLVVAiIF07IHRoZW4KICAgIGNwICIkQVBJX0JMQURFX0JBQ0tVUCIgIiRBUElfQkxBREUiCiAgICBlY2hvICLwn5OmIFJlc3RvcmUgZGFyaSBiYWNrdXA6ICRBUElfQkxBREVfQkFDS1VQIgogIGZpCgogIGNwICIkQVBJX0JMQURFIiAiJHtBUElfQkxBREV9LmJha18ke1RJTUVTVEFNUH0iCgogIGV4cG9ydCBBUElfQkxBREVfUEFUSD0iJEFQSV9CTEFERSIKICBweXRob24zIDw8ICdQWUVPRl9CTEFERScKaW1wb3J0IHJlCmltcG9ydCBvcwoKYmxhZGVfZmlsZSA9IG9zLmVudmlyb25bIkFQSV9CTEFERV9QQVRIIl0KCndpdGggb3BlbihibGFkZV9maWxlLCAiciIpIGFzIGY6CiAgICBjb250ZW50ID0gZi5yZWFkKCkKCmlmICJQUk9URUtTSV9KSE9OQUxFWV9BUElLRVlfQkxBREUiIGluIGNvbnRlbnQ6CiAgICBwcmludCgi4pqg77iPIFByb3Rla3NpIEJsYWRlIHN1ZGFoIGFkYSIpCiAgICBleGl0KDApCgojIENhcmkgbG9vcCBAZm9yZWFjaCB5YW5nIG1lbmFtcGlsa2FuIGtleXMKZm9yZWFjaF9wYXR0ZXJuID0gcicoQGZvcmVhY2hccypcKFxzKlwkXHcrXHMrYXNccytcJChcdyspXHMqXCkpJwptYXRjaCA9IHJlLnNlYXJjaChmb3JlYWNoX3BhdHRlcm4sIGNvbnRlbnQpCgppZiBtYXRjaDoKICAgIG9yaWdpbmFsX2ZvcmVhY2ggPSBtYXRjaC5ncm91cCgwKQogICAgCiAgICBmaWx0ZXJfY29kZSA9ICIiIgp7ey0tIFBST1RFS1NJX0pIT05BTEVZX0FQSUtFWV9CTEFERTogU2V0aWFwIGFkbWluIGhhbnlhIGxpaGF0IGtleSBzZW5kaXJpIC0tfX0KQHBocAogICAgJF9fY3VycmVudFVzZXJJZCA9IChpbnQpIEF1dGg6OnVzZXIoKS0+aWQ7CiAgICBpZiAoJF9fY3VycmVudFVzZXJJZCAhPT0gMSkgewogICAgICAgICRrZXlzID0gJGtleXMtPmZpbHRlcihmdW5jdGlvbigkaXRlbSkgdXNlICgkX19jdXJyZW50VXNlcklkKSB7CiAgICAgICAgICAgIHJldHVybiAoaW50KSAkaXRlbS0+dXNlcl9pZCA9PT0gJF9fY3VycmVudFVzZXJJZDsKICAgICAgICB9KTsKICAgIH0KQGVuZHBocAoiIiIgKyBvcmlnaW5hbF9mb3JlYWNoCiAgICAKICAgIGNvbnRlbnQgPSBjb250ZW50LnJlcGxhY2Uob3JpZ2luYWxfZm9yZWFjaCwgZmlsdGVyX2NvZGUsIDEpCiAgICAKICAgIHdpdGggb3BlbihibGFkZV9maWxlLCAidyIpIGFzIGY6CiAgICAgICAgZi53cml0ZShjb250ZW50KQogICAgcHJpbnQoIuKchSBQcm90ZWtzaSBCbGFkZSB2aWV3IEFQSSBiZXJoYXNpbCBkaXRlcmFwa2FuIikKZWxzZToKICAgIGZvcmVhY2hfZ2VuZXJpYyA9IHJlLnNlYXJjaChyJyhAZm9yZWFjaFxzKlwoW14pXStcKSknLCBjb250ZW50KQogICAgaWYgZm9yZWFjaF9nZW5lcmljOgogICAgICAgIG9yaWdpbmFsID0gZm9yZWFjaF9nZW5lcmljLmdyb3VwKDApCiAgICAgICAgZmlsdGVyX2NvZGUgPSAiIiIKe3stLSBQUk9URUtTSV9KSE9OQUxFWV9BUElLRVlfQkxBREU6IFNldGlhcCBhZG1pbiBoYW55YSBsaWhhdCBrZXkgc2VuZGlyaSAtLX19CkBwaHAKICAgICRfX2N1cnJlbnRVc2VySWQgPSAoaW50KSBBdXRoOjp1c2VyKCktPmlkOwogICAgaWYgKCRfX2N1cnJlbnRVc2VySWQgIT09IDEpIHsKICAgICAgICAka2V5cyA9IGlzc2V0KCRrZXlzKSA/ICRrZXlzLT5maWx0ZXIoZnVuY3Rpb24oJGl0ZW0pIHVzZSAoJF9fY3VycmVudFVzZXJJZCkgewogICAgICAgICAgICByZXR1cm4gKGludCkgKCRpdGVtLT51c2VyX2lkID8/IDApID09PSAkX19jdXJyZW50VXNlcklkOwogICAgICAgIH0pIDogY29sbGVjdChbXSk7CiAgICB9CkBlbmRwaHAKIiIiICsgb3JpZ2luYWwKICAgICAgICBjb250ZW50ID0gY29udGVudC5yZXBsYWNlKG9yaWdpbmFsLCBmaWx0ZXJfY29kZSwgMSkKICAgICAgICAKICAgICAgICB3aXRoIG9wZW4oYmxhZGVfZmlsZSwgInciKSBhcyBmOgogICAgICAgICAgICBmLndyaXRlKGNvbnRlbnQpCiAgICAgICAgcHJpbnQoIuKchSBQcm90ZWtzaSBCbGFkZSB2aWV3IEFQSSAoZmFsbGJhY2spIGJlcmhhc2lsIGRpdGVyYXBrYW4iKQogICAgZWxzZToKICAgICAgICBwcmludCgi4pqg77iPIFRpZGFrIG1lbmVtdWthbiBAZm9yZWFjaCBkaSBCbGFkZSB2aWV3IikKClBZRU9GX0JMQURFCmVsc2UKICBlY2hvICLimqDvuI8gQmxhZGUgdmlldyBBUEkgdGlkYWsgZGl0ZW11a2FuIgpmaQoKIyA9PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09CiMgQkFHSUFOIDU6IFBST1RFS1NJIExPQ0FUSU9OUyAoU2VtYnVueWlrYW4gKyBCbG9jayBBa3NlcykKIyA9PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09CmVjaG8gIuKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgeKUgSIKZWNobyAi8J+TpiBCQUdJQU4gNTogUHJvdGVrc2kgTG9jYXRpb25zIgplY2hvICLilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIEiCgojID09PSBTZW1idW55aWthbiBtZW51IExvY2F0aW9ucyBkaSBzaWRlYmFyID09PQplY2hvICLwn5SnIE1lbnllbWJ1bnlpa2FuIG1lbnUgTG9jYXRpb25zIGRhcmkgc2lkZWJhci4uLiIKCiMgUmUtdXNlIHNpZGViYXIgZmlsZSBkYXJpIEJBR0lBTiAxCkxPQ19TSURFQkFSPSIiCmZvciBTRiBpbiAiL3Zhci93d3cvcHRlcm9kYWN0eWwvcmVzb3VyY2VzL3ZpZXdzL2xheW91dHMvYWRtaW4uYmxhZGUucGhwIiAiL3Zhci93d3cvcHRlcm9kYWN0eWwvcmVzb3VyY2VzL3ZpZXdzL3BhcnRpYWxzL2FkbWluL3NpZGViYXIuYmxhZGUucGhwIjsgZG8KICBpZiBbIC1mICIkU0YiIF07IHRoZW4KICAgIExPQ19TSURFQkFSPSIkU0YiCiAgICBicmVhawogIGZpCmRvbmUKCmlmIFsgLXogIiRMT0NfU0lERUJBUiIgXTsgdGhlbgogIExPQ19TSURFQkFSPSQoZ3JlcCAtcmwgImFkbWluLmxvY2F0aW9ucyIgL3Zhci93d3cvcHRlcm9kYWN0eWwvcmVzb3VyY2VzL3ZpZXdzLyAyPi9kZXYvbnVsbCB8IGhlYWQgLTEpCmZpCgppZiBbIC1uICIkTE9DX1NJREVCQVIiIF0gJiYgWyAtZiAiJExPQ19TSURFQkFSIiBdOyB0aGVuCiAgaWYgZ3JlcCAtcSAiUFJPVEVLU0lfTE9DQVRJT05TX1NJREVCQVIiICIkTE9DX1NJREVCQVIiOyB0aGVuCiAgICBlY2hvICLimqDvuI8gU2lkZWJhciBMb2NhdGlvbnMgc3VkYWggZGlwcm90ZWtzaSIKICBlbHNlCiAgICBpZiBbICEgLWYgIiR7TE9DX1NJREVCQVJ9LmJha18ke1RJTUVTVEFNUH0iIF07IHRoZW4KICAgICAgY3AgIiRMT0NfU0lERUJBUiIgIiR7TE9DX1NJREVCQVJ9LmJha18ke1RJTUVTVEFNUH0iCiAgICBmaQoKICAgIHB5dGhvbjMgPDwgUFlFT0ZfTE9DX1NJREVCQVIKc2lkZWJhciA9ICIkTE9DX1NJREVCQVIiCgp3aXRoIG9wZW4oc2lkZWJhciwgInIiKSBhcyBmOgogICAgY29udGVudCA9IGYucmVhZCgpCgppZiAiUFJPVEVLU0lfTE9DQVRJT05TX1NJREVCQVIiIGluIGNvbnRlbnQ6CiAgICBwcmludCgi4pqg77iPIFNpZGViYXIgTG9jYXRpb25zIHN1ZGFoIGRpcHJvdGVrc2kiKQogICAgZXhpdCgwKQoKaW1wb3J0IHJlCgpsaW5lcyA9IGNvbnRlbnQuc3BsaXQoIlxuIikKbmV3X2xpbmVzID0gW10KaSA9IDAKCndoaWxlIGkgPCBsZW4obGluZXMpOgogICAgbGluZSA9IGxpbmVzW2ldCgogICAgaWYgKCdhZG1pbi5sb2NhdGlvbnMnIGluIGxpbmUgb3IgInJvdXRlKCdhZG1pbi5sb2NhdGlvbnMnKSIgaW4gbGluZSkgYW5kICdhZG1pbi5sb2NhdGlvbnMudmlldycgbm90IGluIGxpbmU6CiAgICAgICAgbGlfc3RhcnQgPSBsZW4obmV3X2xpbmVzKSAtIDEKICAgICAgICB3aGlsZSBsaV9zdGFydCA+PSAwIGFuZCAnPGxpJyBub3QgaW4gbmV3X2xpbmVzW2xpX3N0YXJ0XToKICAgICAgICAgICAgbGlfc3RhcnQgLT0gMQoKICAgICAgICBpZiBsaV9zdGFydCA+PSAwOgogICAgICAgICAgICBuZXdfbGluZXMuaW5zZXJ0KGxpX3N0YXJ0LCAie3stLSBQUk9URUtTSV9MT0NBVElPTlNfU0lERUJBUiAtLX19IikKICAgICAgICAgICAgbmV3X2xpbmVzLmluc2VydChsaV9zdGFydCwgIkBpZigoaW50KSBBdXRoOjp1c2VyKCktPmlkID09PSAxKSIpCgogICAgICAgICAgICBuZXdfbGluZXMuYXBwZW5kKGxpbmUpCiAgICAgICAgICAgIGkgKz0gMQoKICAgICAgICAgICAgbGlfZGVwdGggPSAxCiAgICAgICAgICAgIHdoaWxlIGkgPCBsZW4obGluZXMpIGFuZCBsaV9kZXB0aCA+IDA6CiAgICAgICAgICAgICAgICBjdXJyID0gbGluZXNbaV0KICAgICAgICAgICAgICAgIGxpX2RlcHRoICs9IGN1cnIuY291bnQoJzxsaScpIC0gY3Vyci5jb3VudCgnPC9saScpCiAgICAgICAgICAgICAgICBuZXdfbGluZXMuYXBwZW5kKGN1cnIpCiAgICAgICAgICAgICAgICBpICs9IDEKCiAgICAgICAgICAgIG5ld19saW5lcy5hcHBlbmQoIkBlbmRpZiIpCiAgICAgICAgICAgIGNvbnRpbnVlCgogICAgbmV3X2xpbmVzLmFwcGVuZChsaW5lKQogICAgaSArPSAxCgp3aXRoIG9wZW4oc2lkZWJhciwgInciKSBhcyBmOgogICAgZi53cml0ZSgiXG4iLmpvaW4obmV3X2xpbmVzKSkKCnByaW50KCLinIUgTWVudSBMb2NhdGlvbnMgZGlzZW1idW55aWthbiBkYXJpIHNpZGViYXIiKQpQWUVPRl9MT0NfU0lERUJBUgogIGZpCmVsc2UKICBlY2hvICLimqDvuI8gRmlsZSBzaWRlYmFyIHRpZGFrIGRpdGVtdWthbiB1bnR1ayBMb2NhdGlvbnMiCmZpCgojID09PSBQcm90ZWtzaSBMb2NhdGlvbkNvbnRyb2xsZXIgPT09CmVjaG8gIiIKZWNobyAi8J+UpyBNZW1wcm90ZWtzaSBMb2NhdGlvbkNvbnRyb2xsZXIuLi4iCgpMT0NfQ1RSTD0iL3Zhci93d3cvcHRlcm9kYWN0eWwvYXBwL0h0dHAvQ29udHJvbGxlcnMvQWRtaW4vTG9jYXRpb25Db250cm9sbGVyLnBocCIKCmlmIFsgISAtZiAiJExPQ19DVFJMIiBdOyB0aGVuCiAgTE9DX0NUUkw9JChmaW5kIC92YXIvd3d3L3B0ZXJvZGFjdHlsL2FwcC9IdHRwL0NvbnRyb2xsZXJzL0FkbWluIC1tYXhkZXB0aCAxIC1pbmFtZSAiTG9jYXRpb25Db250cm9sbGVyLnBocCIgMj4vZGV2L251bGwgfCBoZWFkIC0xKQpmaQoKaWYgWyAtbiAiJExPQ19DVFJMIiBdICYmIFsgLWYgIiRMT0NfQ1RSTCIgXTsgdGhlbgogIGVjaG8gIvCfk4IgTG9jYXRpb25Db250cm9sbGVyIGRpdGVtdWthbjogJExPQ19DVFJMIgoKICBpZiBncmVwIC1xICJQUk9URUtTSV9KSE9OQUxFWV9MT0NBVElPTiIgIiRMT0NfQ1RSTCI7IHRoZW4KICAgIGVjaG8gIuKaoO+4jyBMb2NhdGlvbkNvbnRyb2xsZXIgc3VkYWggZGlwcm90ZWtzaSIKICBlbHNlCiAgICBMT0NfQkFDS1VQPSQobHMgLXQgIiR7TE9DX0NUUkx9LmJha18iKiAyPi9kZXYvbnVsbCB8IHRhaWwgLTEpCiAgICBpZiBbIC1uICIkTE9DX0JBQ0tVUCIgXTsgdGhlbgogICAgICBjcCAiJExPQ19CQUNLVVAiICIkTE9DX0NUUkwiCiAgICAgIGVjaG8gIvCfk6YgUmVzdG9yZSBkYXJpIGJhY2t1cDogJExPQ19CQUNLVVAiCiAgICBmaQoKICAgIGNwICIkTE9DX0NUUkwiICIke0xPQ19DVFJMfS5iYWtfJHtUSU1FU1RBTVB9IgoKICAgIHB5dGhvbjMgPDwgJ1BZRU9GX0xPQ19DVFJMJwppbXBvcnQgcmUKCmNvbnRyb2xsZXIgPSAiL3Zhci93d3cvcHRlcm9kYWN0eWwvYXBwL0h0dHAvQ29udHJvbGxlcnMvQWRtaW4vTG9jYXRpb25Db250cm9sbGVyLnBocCIKCiMgQ29iYSBwYXRoIGRlZmF1bHQsIGthbGF1IHRpZGFrIGFkYSBjYXJpCmltcG9ydCBvcwppZiBub3Qgb3MucGF0aC5leGlzdHMoY29udHJvbGxlcik6CiAgICBpbXBvcnQgc3VicHJvY2VzcwogICAgcmVzdWx0ID0gc3VicHJvY2Vzcy5ydW4oCiAgICAgICAgWyJmaW5kIiwgIi92YXIvd3d3L3B0ZXJvZGFjdHlsL2FwcC9IdHRwL0NvbnRyb2xsZXJzL0FkbWluIiwgIi1tYXhkZXB0aCIsICIxIiwgIi1pbmFtZSIsICJMb2NhdGlvbkNvbnRyb2xsZXIucGhwIl0sCiAgICAgICAgY2FwdHVyZV9vdXRwdXQ9VHJ1ZSwgdGV4dD1UcnVlCiAgICApCiAgICBpZiByZXN1bHQuc3Rkb3V0LnN0cmlwKCk6CiAgICAgICAgY29udHJvbGxlciA9IHJlc3VsdC5zdGRvdXQuc3RyaXAoKS5zcGxpdCgiXG4iKVswXQogICAgZWxzZToKICAgICAgICBwcmludCgi4p2MIExvY2F0aW9uQ29udHJvbGxlciB0aWRhayBkaXRlbXVrYW4iKQogICAgICAgIGV4aXQoMSkKCndpdGggb3Blbihjb250cm9sbGVyLCAiciIpIGFzIGY6CiAgICBjb250ZW50ID0gZi5yZWFkKCkKCmlmICJQUk9URUtTSV9KSE9OQUxFWV9MT0NBVElPTiIgaW4gY29udGVudDoKICAgIHByaW50KCLimqDvuI8gU3VkYWggYWRhIHByb3Rla3NpIikKICAgIGV4aXQoMCkKCmlmICJ1c2UgSWxsdW1pbmF0ZVxcU3VwcG9ydFxcRmFjYWRlc1xcQXV0aDsiIG5vdCBpbiBjb250ZW50OgogICAgY29udGVudCA9IGNvbnRlbnQucmVwbGFjZSgKICAgICAgICAidXNlIFB0ZXJvZGFjdHlsXFxIdHRwXFxDb250cm9sbGVyc1xcQ29udHJvbGxlcjsiLAogICAgICAgICJ1c2UgUHRlcm9kYWN0eWxcXEh0dHBcXENvbnRyb2xsZXJzXFxDb250cm9sbGVyO1xudXNlIElsbHVtaW5hdGVcXFN1cHBvcnRcXEZhY2FkZXNcXEF1dGg7IgogICAgKQoKbGluZXMgPSBjb250ZW50LnNwbGl0KCJcbiIpCm5ld19saW5lcyA9IFtdCmkgPSAwCndoaWxlIGkgPCBsZW4obGluZXMpOgogICAgbGluZSA9IGxpbmVzW2ldCiAgICBuZXdfbGluZXMuYXBwZW5kKGxpbmUpCiAgICAKICAgIGlmIHJlLnNlYXJjaChyJ3B1YmxpYyBmdW5jdGlvbiAoPyFfX2NvbnN0cnVjdCknLCBsaW5lKToKICAgICAgICBqID0gaQogICAgICAgIHdoaWxlIGogPCBsZW4obGluZXMpIGFuZCAneycgbm90IGluIGxpbmVzW2pdOgogICAgICAgICAgICBqICs9IDEKICAgICAgICAgICAgaWYgaiA+IGk6CiAgICAgICAgICAgICAgICBuZXdfbGluZXMuYXBwZW5kKGxpbmVzW2pdKQogICAgICAgIAogICAgICAgIG5ld19saW5lcy5hcHBlbmQoIiAgICAgICAgLy8gUFJPVEVLU0lfSkhPTkFMRVlfTE9DQVRJT046IEhhbnlhIGFkbWluIElEIDEiKQogICAgICAgIG5ld19saW5lcy5hcHBlbmQoIiAgICAgICAgaWYgKCFBdXRoOjp1c2VyKCkgfHwgKGludCkgQXV0aDo6dXNlcigpLT5pZCAhPT0gMSkgeyIpCiAgICAgICAgbmV3X2xpbmVzLmFwcGVuZCgiICAgICAgICAgICAgYWJvcnQoNDAzLCAnQWtzZXMgZGl0b2xhayAtIHByb3RlY3QgYnkgSmhvbmFsZXkgVGVjaCcpOyIpCiAgICAgICAgbmV3X2xpbmVzLmFwcGVuZCgiICAgICAgICB9IikKICAgICAgICAKICAgICAgICBpZiBqID4gaToKICAgICAgICAgICAgaSA9IGoKICAgIGkgKz0gMQoKd2l0aCBvcGVuKGNvbnRyb2xsZXIsICJ3IikgYXMgZjoKICAgIGYud3JpdGUoIlxuIi5qb2luKG5ld19saW5lcykpCgpwcmludCgi4pyFIFByb3Rla3NpIGJlcmhhc2lsIGRpaW5qZWtzaSBrZSBMb2NhdGlvbkNvbnRyb2xsZXIiKQpQWUVPRl9MT0NfQ1RSTAogIGZpCmVsc2UKICBlY2hvICLimqDvuI8gTG9jYXRpb25Db250cm9sbGVyIHRpZGFrIGRpdGVtdWthbiwgc2tpcC4iCmZpCgplY2hvICIiCmVjaG8gIuKchSBCQUdJQU4gNSBTRUxFU0FJOiBQcm90ZWtzaSBMb2NhdGlvbnMgdGVycGFzYW5nIgplY2hvICIiCgojID09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT0KIyBBUFBMWSBCUkFORCBDVVNUT01JWkFUSU9OIHRvIGFsbCBtb2RpZmllZCBmaWxlcwojID09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT0KZWNobyAi8J+OqCBNZW5lcmFwa2FuIGt1c3RvbWlzYXNpIGJyYW5kLi4uIgpmb3IgTU9ESUZJRURfRklMRSBpbiAiJENPTlRST0xMRVIiICIkTk9ERV9MSVNUIiAiJEFDQ1RfQ1RSTCIgIiRBUFBfVVNFUl9DVFJMIiAiJEFQSV9DVFJMIiAiJE1JRERMRVdBUkVfRklMRSIgIiRMT0NfQ1RSTCI7IGRvCiAgaWYgWyAtbiAiJE1PRElGSUVEX0ZJTEUiIF0gJiYgWyAtZiAiJE1PRElGSUVEX0ZJTEUiIF07IHRoZW4KICAgIHNlZCAtaSAic3xwcm90ZWN0IGJ5IEpob25hbGV5IFRlY2h8JHtCUkFORF9URVhUfXxnIiAiJE1PRElGSUVEX0ZJTEUiIDI+L2Rldi9udWxsIHx8IHRydWUKICAgIHNlZCAtaSAic3xBa3NlcyBkaXRvbGFrIC0gcHJvdGVjdCBieSBKaG9uYWxleSBUZWNofCR7QlJBTkRfVEVYVH0gLSBBa3NlcyBkaXRvbGFrfGciICIkTU9ESUZJRURfRklMRSIgMj4vZGV2L251bGwgfHwgdHJ1ZQogICAgc2VkIC1pICJzfEpob25hbGV5IFRlY2h8JHtCUkFORF9OQU1FfXxnIiAiJE1PRElGSUVEX0ZJTEUiIDI+L2Rldi9udWxsIHx8IHRydWUKICBmaQpkb25lCmVjaG8gIuKchSBCcmFuZCBjdXN0b21pemF0aW9uIGRpdGVyYXBrYW4iCgojID09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT0KIyBDTEVBUiBDQUNIRSAtIGRpLWhhbmRsZSBvbGVoIGNvbnRyb2xsZXIKIyA9PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09CmVjaG8gIuKEue+4jyBDYWNoZSBjbGVhciBha2FuIGRpbGFrdWthbiBvbGVoIFByb3RlY3QgTWFuYWdlciBjb250cm9sbGVyIgoKZWNobyAiIgplY2hvICI9PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09IgplY2hvICLinIUgU0VNVUEgUFJPVEVLU0kgTEVOR0tBUCBURVJQQVNBTkchIgplY2hvICI9PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09IgplY2hvICLwn5SSIE1lbnUgTm9kZXMgZGlzZW1idW55aWthbiBkYXJpIHNpZGViYXIgKHNlbGFpbiBJRCAxKSIKZWNobyAi8J+UkiBBa3NlcyAvYWRtaW4vbm9kZXMgZGlibG9jayAoc2VsYWluIElEIDEpIgplY2hvICLwn5SSIE1lbnUgTG9jYXRpb25zIGRpc2VtYnVueWlrYW4gZGFyaSBzaWRlYmFyIChzZWxhaW4gSUQgMSkiCmVjaG8gIvCflJIgQWtzZXMgL2FkbWluL2xvY2F0aW9ucyBkaWJsb2NrIChzZWxhaW4gSUQgMSkiCmVjaG8gIvCflJIgUGFzc3dvcmQgJiBlbWFpbCBhZG1pbiBJRCAxIHRpZGFrIGJpc2EgZGl1YmFoIHZpYSBDbGllbnQgQVBJIgplY2hvICLwn5SSIERhdGEgYWRtaW4gSUQgMSB0aWRhayBiaXNhIGRpYWtzZXMvZGl1YmFoL2RpaGFwdXMgdmlhIEFwcGxpY2F0aW9uIEFQSSIKZWNobyAi8J+UkiBBZG1pbiBsYWluIHRpZGFrIGJpc2EgYnVhdC9oYXB1cyBBUEkga2V5IGF0YXMgbmFtYSBVc2VyIElEIDEiCmVjaG8gIvCfmoAgUGFuZWwgdGV0YXAgbm9ybWFsLCBzZXJ2ZXIgdGV0YXAgamFsYW4iCmVjaG8gIj09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT0iCmVjaG8gIiIKZWNobyAi4pqg77iPIEppa2EgYWRhIG1hc2FsYWgsIHJlc3RvcmU6IgplY2hvICIgICBjcCAke0NPTlRST0xMRVJ9LmJha18ke1RJTUVTVEFNUH0gJENPTlRST0xMRVIiCmlmIFsgLWYgIiROT0RFX0xJU1QiIF07IHRoZW4KZWNobyAiICAgY3AgJHtOT0RFX0xJU1R9LmJha18ke1RJTUVTVEFNUH0gJE5PREVfTElTVCIKZmkKaWYgWyAtbiAiJEFDQ1RfQ1RSTCIgXSAmJiBbIC1mICIkQUNDVF9DVFJMIiBdOyB0aGVuCmVjaG8gIiAgIGNwICR7QUNDVF9DVFJMfS5iYWtfJHtUSU1FU1RBTVB9ICRBQ0NUX0NUUkwiCmZpCmlmIFsgLW4gIiRBUFBfVVNFUl9DVFJMIiBdICYmIFsgLWYgIiRBUFBfVVNFUl9DVFJMIiBdOyB0aGVuCmVjaG8gIiAgIGNwICR7QVBQX1VTRVJfQ1RSTH0uYmFrXyR7VElNRVNUQU1QfSAkQVBQX1VTRVJfQ1RSTCIKZmkKaWYgWyAtbiAiJEFQSV9DVFJMIiBdICYmIFsgLWYgIiRBUElfQ1RSTCIgXTsgdGhlbgplY2hvICIgICBjcCAke0FQSV9DVFJMfS5iYWtfJHtUSU1FU1RBTVB9ICRBUElfQ1RSTCIKZmkKZWNobyAiICAgY2QgL3Zhci93d3cvcHRlcm9kYWN0eWwgJiYgcGhwIGFydGlzYW4gdmlldzpjbGVhciAmJiBwaHAgYXJ0aXNhbiByb3V0ZTpjbGVhciIK
SCRIPT_INSTALLPROTECT12_SH,
            'installprotect13.sh' => <<<'SCRIPT_INSTALLPROTECT13_SH'
IyEvYmluL2Jhc2gKIyA9PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PQojIGluc3RhbGxwcm90ZWN0MTMuc2gKIyBNZW55ZW1idW55aWthbiBtZW51ICJBcHBsaWNhdGlvbiBBUEkiIGRhcmkgc2lkZWJhcgojIGRhbiBtZW1ibG9raXIgYWtzZXMgY29udHJvbGxlciBBcHBsaWNhdGlvbiBBUEkKIyB1bnR1ayBzZW11YSBhZG1pbiBLRUNVQUxJIFVzZXIgSUQgMQojID09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09CgpzZXQgLWUKCkJSQU5EX05BTUU9IiR7QlJBTkRfTkFNRTotSmhvbmFsZXkgVGVjaH0iCkJSQU5EX1RFWFQ9IiR7QlJBTkRfVEVYVDotUHJvdGVjdCBCeSBKaG9uYWxleX0iCgpQQU5FTF9ESVI9Ii92YXIvd3d3L3B0ZXJvZGFjdHlsIgpUSU1FU1RBTVA9JChkYXRlICslWS0lbS0lZC0lSC0lTS0lUykKCmVjaG8gIj09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT0iCmVjaG8gIvCflJIgSU5TVEFMTFBST1RFQ1QxMzogUHJvdGVrc2kgQXBwbGljYXRpb24gQVBJIgplY2hvICI9PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09IgoKIyDilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIEKIyBCQUdJQU4gMTogU2VtYnVueWlrYW4gbWVudSBBcHBsaWNhdGlvbiBBUEkgZGFyaSBzaWRlYmFyCiMg4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSBCmVjaG8gIiIKZWNobyAi4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSBIgplY2hvICLwn5OmIEJBR0lBTiAxOiBTZW1idW55aWthbiBtZW51IEFwcGxpY2F0aW9uIEFQSSBkaSBzaWRlYmFyIgplY2hvICLilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIEiCgojIENhcmkgZmlsZSB5YW5nIG1lbmdhbmR1bmcgIkFwcGxpY2F0aW9uIEFQSSIgZGkgdmlld3MKU0lERUJBUl9GSUxFPSQoZ3JlcCAtcmwgIkFwcGxpY2F0aW9uIEFQSSIgIiRQQU5FTF9ESVIvcmVzb3VyY2VzL3ZpZXdzLyIgMj4vZGV2L251bGwgfCBoZWFkIC0xKQoKaWYgWyAteiAiJFNJREVCQVJfRklMRSIgXTsgdGhlbgogICAgZWNobyAi4pqg77iPIFRpZGFrIG1lbmVtdWthbiBtZW51ICdBcHBsaWNhdGlvbiBBUEknIGRpIHZpZXdzLCBtZW5jb2JhIGxheW91dCBhZG1pbi4uLiIKICAgIFNJREVCQVJfRklMRT0iJFBBTkVMX0RJUi9yZXNvdXJjZXMvdmlld3MvbGF5b3V0cy9hZG1pbi5ibGFkZS5waHAiCmZpCgppZiBbICEgLWYgIiRTSURFQkFSX0ZJTEUiIF07IHRoZW4KICAgIGVjaG8gIuKdjCBGaWxlIHRpZGFrIGRpdGVtdWthbjogJFNJREVCQVJfRklMRSIKICAgIGVjaG8gIuKPre+4jyBTa2lwIGJhZ2lhbiAxIgplbHNlCiAgICBlY2hvICLwn5OCIEZpbGUgZGl0ZW11a2FuOiAkU0lERUJBUl9GSUxFIgogICAgY3AgIiRTSURFQkFSX0ZJTEUiICIke1NJREVCQVJfRklMRX0uYmFrXyR7VElNRVNUQU1QfSIKICAgIGVjaG8gIvCfkr4gQmFja3VwOiAke1NJREVCQVJfRklMRX0uYmFrXyR7VElNRVNUQU1QfSIKCiAgICBpZiBncmVwIC1xICJQUk9URUtTSV9KSE9OQUxFWV9BUFBBUElfTUVOVSIgIiRTSURFQkFSX0ZJTEUiOyB0aGVuCiAgICAgICAgZWNobyAi4pqg77iPIFByb3Rla3NpIHN1ZGFoIGFkYSwgc2tpcC4uLiIKICAgIGVsc2UKICAgICAgICAjIEd1bmFrYW4gc2VkIHVudHVrIHdyYXAgYmFyaXMgeWFuZyBtZW5nYW5kdW5nICJBcHBsaWNhdGlvbiBBUEkiIGRlbmdhbiBAaWYKICAgICAgICAjIENhcmkgbm9tb3IgYmFyaXMgeWFuZyBtZW5nYW5kdW5nICJBcHBsaWNhdGlvbiBBUEkiCiAgICAgICAgTElORV9OVU09JChncmVwIC1uICJBcHBsaWNhdGlvbiBBUEkiICIkU0lERUJBUl9GSUxFIiB8IGhlYWQgLTEgfCBjdXQgLWQ6IC1mMSkKICAgICAgICAKICAgICAgICBpZiBbIC1uICIkTElORV9OVU0iIF07IHRoZW4KICAgICAgICAgICAgZWNobyAi8J+TjSBEaXRlbXVrYW4gJ0FwcGxpY2F0aW9uIEFQSScgZGkgYmFyaXMgJExJTkVfTlVNIgogICAgICAgICAgICAKICAgICAgICAgICAgIyBJbnNlcnQgQGlmIHNlYmVsdW0gYmFyaXMgdGVyc2VidXQgZGFuIEBlbmRpZiBzZXRlbGFobnlhCiAgICAgICAgICAgICMgQ2FyaSA8bGk+IHBlbWJ1a2EgdGVyZGVrYXQgc2ViZWx1bSBiYXJpcyBpbmkgKG1heCA1IGJhcmlzIGtlIGF0YXMpCiAgICAgICAgICAgIFNUQVJUX0xJTkU9JExJTkVfTlVNCiAgICAgICAgICAgIGZvciBpIGluICQoc2VxICQoKExJTkVfTlVNIC0gMSkpIC0xICQoKExJTkVfTlVNIC0gMTApKSk7IGRvCiAgICAgICAgICAgICAgICBpZiBbICRpIC1sdCAxIF07IHRoZW4gYnJlYWs7IGZpCiAgICAgICAgICAgICAgICBpZiBzZWQgLW4gIiR7aX1wIiAiJFNJREVCQVJfRklMRSIgfCBncmVwIC1xICI8bGkiOyB0aGVuCiAgICAgICAgICAgICAgICAgICAgU1RBUlRfTElORT0kaQogICAgICAgICAgICAgICAgICAgIGJyZWFrCiAgICAgICAgICAgICAgICBmaQogICAgICAgICAgICAgICAgaWYgc2VkIC1uICIke2l9cCIgIiRTSURFQkFSX0ZJTEUiIHwgZ3JlcCAtcSAiPGEuKmhyZWYiOyB0aGVuCiAgICAgICAgICAgICAgICAgICAgU1RBUlRfTElORT0kaQogICAgICAgICAgICAgICAgICAgIGJyZWFrCiAgICAgICAgICAgICAgICBmaQogICAgICAgICAgICBkb25lCgogICAgICAgICAgICAjIENhcmkgPC9saT4gcGVudXR1cCB0ZXJkZWthdCBzZXRlbGFoIGJhcmlzIGluaSAobWF4IDUgYmFyaXMga2UgYmF3YWgpCiAgICAgICAgICAgIFRPVEFMX0xJTkVTPSQod2MgLWwgPCAiJFNJREVCQVJfRklMRSIpCiAgICAgICAgICAgIEVORF9MSU5FPSRMSU5FX05VTQogICAgICAgICAgICBmb3IgaSBpbiAkKHNlcSAkKChMSU5FX05VTSArIDEpKSAkKChMSU5FX05VTSArIDEwKSkpOyBkbwogICAgICAgICAgICAgICAgaWYgWyAkaSAtZ3QgIiRUT1RBTF9MSU5FUyIgXTsgdGhlbiBicmVhazsgZmkKICAgICAgICAgICAgICAgIGlmIHNlZCAtbiAiJHtpfXAiICIkU0lERUJBUl9GSUxFIiB8IGdyZXAgLXEgIjwvbGk+IjsgdGhlbgogICAgICAgICAgICAgICAgICAgIEVORF9MSU5FPSRpCiAgICAgICAgICAgICAgICAgICAgYnJlYWsKICAgICAgICAgICAgICAgIGZpCiAgICAgICAgICAgICAgICBpZiBzZWQgLW4gIiR7aX1wIiAiJFNJREVCQVJfRklMRSIgfCBncmVwIC1xICI8L2E+IjsgdGhlbgogICAgICAgICAgICAgICAgICAgIEVORF9MSU5FPSRpCiAgICAgICAgICAgICAgICAgICAgYnJlYWsKICAgICAgICAgICAgICAgIGZpCiAgICAgICAgICAgIGRvbmUKCiAgICAgICAgICAgIGVjaG8gIvCfk40gV3JhcHBpbmcgYmFyaXMgJFNUQVJUX0xJTkUgc2FtcGFpICRFTkRfTElORSIKCiAgICAgICAgICAgICMgSW5zZXJ0IEBlbmRpZiBzZXRlbGFoIEVORF9MSU5FCiAgICAgICAgICAgIHNlZCAtaSAiJHtFTkRfTElORX1hXFx7ey0tIEVORCBQUk9URUtTSV9KSE9OQUxFWV9BUFBBUElfTUVOVSAtLX19IiAiJFNJREVCQVJfRklMRSIKICAgICAgICAgICAgc2VkIC1pICIke0VORF9MSU5FfWFcXEBlbmRpZiIgIiRTSURFQkFSX0ZJTEUiCgogICAgICAgICAgICAjIEluc2VydCBAaWYgc2ViZWx1bSBTVEFSVF9MSU5FCiAgICAgICAgICAgIHNlZCAtaSAiJCgoU1RBUlRfTElORSkpaVxcQGlmKEF1dGg6OnVzZXIoKS0+aWQgPT09IDEpIiAiJFNJREVCQVJfRklMRSIKICAgICAgICAgICAgc2VkIC1pICIkKChTVEFSVF9MSU5FKSlpXFx7ey0tIFBST1RFS1NJX0pIT05BTEVZX0FQUEFQSV9NRU5VOiBTZW1idW55aWthbiB1bnR1ayBub24tSUQgMSAtLX19IiAiJFNJREVCQVJfRklMRSIKCiAgICAgICAgICAgIGVjaG8gIuKchSBNZW51IEFwcGxpY2F0aW9uIEFQSSBkaXNlbWJ1bnlpa2FuIHVudHVrIG5vbi1JRCAxIgogICAgICAgIGVsc2UKICAgICAgICAgICAgZWNobyAi4pqg77iPIFRla3MgJ0FwcGxpY2F0aW9uIEFQSScgdGlkYWsgZGl0ZW11a2FuIGRpIGZpbGUiCiAgICAgICAgZmkKICAgIGZpCmZpCgplY2hvICLinIUgQkFHSUFOIDEgU0VMRVNBSSIKCiMg4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSBCiMgQkFHSUFOIDI6IEJsb2NrIGFrc2VzIGtlIEFwcGxpY2F0aW9uIEFQSSBDb250cm9sbGVyCiMg4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSBCmVjaG8gIiIKZWNobyAi4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSBIgplY2hvICLwn5OmIEJBR0lBTiAyOiBCbG9jayBha3NlcyBBcHBsaWNhdGlvbiBBUEkgQ29udHJvbGxlciIKZWNobyAi4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSBIgoKQVBJX0NPTlRST0xMRVI9IiRQQU5FTF9ESVIvYXBwL0h0dHAvQ29udHJvbGxlcnMvQWRtaW4vQXBpQ29udHJvbGxlci5waHAiCgppZiBbICEgLWYgIiRBUElfQ09OVFJPTExFUiIgXTsgdGhlbgogICAgZWNobyAi4p2MIEFwaUNvbnRyb2xsZXIgdGlkYWsgZGl0ZW11a2FuOiAkQVBJX0NPTlRST0xMRVIiCmVsc2UKICAgIGNwICIkQVBJX0NPTlRST0xMRVIiICIke0FQSV9DT05UUk9MTEVSfS5iYWtfJHtUSU1FU1RBTVB9IgogICAgZWNobyAi8J+SviBCYWNrdXA6ICR7QVBJX0NPTlRST0xMRVJ9LmJha18ke1RJTUVTVEFNUH0iCgogICAgaWYgZ3JlcCAtcSAiUFJPVEVLU0lfSkhPTkFMRVlfQVBQQVBJX0JMT0NLIiAiJEFQSV9DT05UUk9MTEVSIjsgdGhlbgogICAgICAgIGVjaG8gIuKaoO+4jyBQcm90ZWtzaSBzdWRhaCBhZGEsIHNraXAuLi4iCiAgICBlbHNlCiAgICAgICAgIyBDYXJpIGJhcmlzICJwdWJsaWMgZnVuY3Rpb24gaW5kZXgiIGRhbiBpbmplY3QgcHJvdGVrc2kgc2V0ZWxhaG55YQogICAgICAgIElOREVYX0xJTkU9JChncmVwIC1uICJwdWJsaWMgZnVuY3Rpb24gaW5kZXgiICIkQVBJX0NPTlRST0xMRVIiIHwgaGVhZCAtMSB8IGN1dCAtZDogLWYxKQogICAgICAgIAogICAgICAgIGlmIFsgLW4gIiRJTkRFWF9MSU5FIiBdOyB0aGVuCiAgICAgICAgICAgICMgQ2FyaSBiYXJpcyB7IHNldGVsYWggZnVuY3Rpb24gZGVjbGFyYXRpb24KICAgICAgICAgICAgQlJBQ0VfTElORT0kSU5ERVhfTElORQogICAgICAgICAgICBmb3IgaSBpbiAkKHNlcSAiJElOREVYX0xJTkUiICQoKElOREVYX0xJTkUgKyAzKSkpOyBkbwogICAgICAgICAgICAgICAgaWYgc2VkIC1uICIke2l9cCIgIiRBUElfQ09OVFJPTExFUiIgfCBncmVwIC1xICJ7IjsgdGhlbgogICAgICAgICAgICAgICAgICAgIEJSQUNFX0xJTkU9JGkKICAgICAgICAgICAgICAgICAgICBicmVhawogICAgICAgICAgICAgICAgZmkKICAgICAgICAgICAgZG9uZQoKICAgICAgICAgICAgIyBJbmplY3Qgc2V0ZWxhaCBvcGVuaW5nIGJyYWNlCiAgICAgICAgICAgIHNlZCAtaSAiJHtCUkFDRV9MSU5FfWFcXCAgICAgICAgLy8gUFJPVEVLU0lfSkhPTkFMRVlfQVBQQVBJX0JMT0NLOiBCbG9jayBha3NlcyB1bnR1ayBub24tSUQgMSIgIiRBUElfQ09OVFJPTExFUiIKICAgICAgICAgICAgc2VkIC1pICIkKChCUkFDRV9MSU5FICsgMSkpYVxcICAgICAgICBpZiAoXFxcXEF1dGg6OnVzZXIoKS0+aWQgIT09IDEpIHsgYWJvcnQoNDAzLCAnQWtzZXMgQXBwbGljYXRpb24gQVBJIHRpZGFrIGRpaXppbmthbi4nKTsgfSIgIiRBUElfQ09OVFJPTExFUiIKCiAgICAgICAgICAgIGVjaG8gIuKchSBQcm90ZWtzaSBpbmRleCgpIGRpaW5qZWtzaSIKICAgICAgICBmaQoKICAgICAgICAjIEp1Z2EgcHJvdGVrc2kgbWV0aG9kIHN0b3JlIChidWF0IGtleSkKICAgICAgICBTVE9SRV9MSU5FPSQoZ3JlcCAtbiAicHVibGljIGZ1bmN0aW9uIHN0b3JlIiAiJEFQSV9DT05UUk9MTEVSIiB8IGhlYWQgLTEgfCBjdXQgLWQ6IC1mMSkKICAgICAgICBpZiBbIC1uICIkU1RPUkVfTElORSIgXTsgdGhlbgogICAgICAgICAgICBCUkFDRV9MSU5FPSRTVE9SRV9MSU5FCiAgICAgICAgICAgIGZvciBpIGluICQoc2VxICIkU1RPUkVfTElORSIgJCgoU1RPUkVfTElORSArIDMpKSk7IGRvCiAgICAgICAgICAgICAgICBpZiBzZWQgLW4gIiR7aX1wIiAiJEFQSV9DT05UUk9MTEVSIiB8IGdyZXAgLXEgInsiOyB0aGVuCiAgICAgICAgICAgICAgICAgICAgQlJBQ0VfTElORT0kaQogICAgICAgICAgICAgICAgICAgIGJyZWFrCiAgICAgICAgICAgICAgICBmaQogICAgICAgICAgICBkb25lCiAgICAgICAgICAgIHNlZCAtaSAiJHtCUkFDRV9MSU5FfWFcXCAgICAgICAgLy8gUFJPVEVLU0lfSkhPTkFMRVlfQVBQQVBJX0JMT0NLIiAiJEFQSV9DT05UUk9MTEVSIgogICAgICAgICAgICBzZWQgLWkgIiQoKEJSQUNFX0xJTkUgKyAxKSlhXFwgICAgICAgIGlmIChcXFxcQXV0aDo6dXNlcigpLT5pZCAhPT0gMSkgeyBhYm9ydCg0MDMsICdBa3NlcyBBcHBsaWNhdGlvbiBBUEkgdGlkYWsgZGlpemlua2FuLicpOyB9IiAiJEFQSV9DT05UUk9MTEVSIgogICAgICAgICAgICBlY2hvICLinIUgUHJvdGVrc2kgc3RvcmUoKSBkaWluamVrc2kiCiAgICAgICAgZmkKCiAgICAgICAgIyBQcm90ZWtzaSBtZXRob2QgZGVsZXRlCiAgICAgICAgREVMRVRFX0xJTkU9JChncmVwIC1uICJwdWJsaWMgZnVuY3Rpb24gZGVsZXRlXHxwdWJsaWMgZnVuY3Rpb24gZGVzdHJveSIgIiRBUElfQ09OVFJPTExFUiIgfCBoZWFkIC0xIHwgY3V0IC1kOiAtZjEpCiAgICAgICAgaWYgWyAtbiAiJERFTEVURV9MSU5FIiBdOyB0aGVuCiAgICAgICAgICAgIEJSQUNFX0xJTkU9JERFTEVURV9MSU5FCiAgICAgICAgICAgIGZvciBpIGluICQoc2VxICIkREVMRVRFX0xJTkUiICQoKERFTEVURV9MSU5FICsgMykpKTsgZG8KICAgICAgICAgICAgICAgIGlmIHNlZCAtbiAiJHtpfXAiICIkQVBJX0NPTlRST0xMRVIiIHwgZ3JlcCAtcSAieyI7IHRoZW4KICAgICAgICAgICAgICAgICAgICBCUkFDRV9MSU5FPSRpCiAgICAgICAgICAgICAgICAgICAgYnJlYWsKICAgICAgICAgICAgICAgIGZpCiAgICAgICAgICAgIGRvbmUKICAgICAgICAgICAgc2VkIC1pICIke0JSQUNFX0xJTkV9YVxcICAgICAgICAvLyBQUk9URUtTSV9KSE9OQUxFWV9BUFBBUElfQkxPQ0siICIkQVBJX0NPTlRST0xMRVIiCiAgICAgICAgICAgIHNlZCAtaSAiJCgoQlJBQ0VfTElORSArIDEpKWFcXCAgICAgICAgaWYgKFxcXFxBdXRoOjp1c2VyKCktPmlkICE9PSAxKSB7IGFib3J0KDQwMywgJ0Frc2VzIEFwcGxpY2F0aW9uIEFQSSB0aWRhayBkaWl6aW5rYW4uJyk7IH0iICIkQVBJX0NPTlRST0xMRVIiCiAgICAgICAgICAgIGVjaG8gIuKchSBQcm90ZWtzaSBkZWxldGUoKSBkaWluamVrc2kiCiAgICAgICAgZmkKICAgIGZpCmZpCgplY2hvICLinIUgQkFHSUFOIDIgU0VMRVNBSSIKCiMg4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSBCiMgQkFHSUFOIDM6IFByb3Rla3NpIEFwcGxpY2F0aW9uIEFQSSBlbmRwb2ludCAvYXBpL2FwcGxpY2F0aW9uL3VzZXJzCiMgTWVuY2VnYWggbm9uLUlEIDEgbWVuZ3ViYWggcm9vdF9hZG1pbiB2aWEgUkVTVCBBUEkKIyDilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIEKZWNobyAiIgplY2hvICLilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIEiCmVjaG8gIvCfk6YgQkFHSUFOIDM6IFByb3Rla3NpIEFQSSAvYXBpL2FwcGxpY2F0aW9uL3VzZXJzIChyb290X2FkbWluKSIKZWNobyAi4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSB4pSBIgoKIyBDYXJpIEFwcGxpY2F0aW9uIEFQSSBVc2VyQ29udHJvbGxlcgpBUElfVVNFUl9DT05UUk9MTEVSPSIkUEFORUxfRElSL2FwcC9IdHRwL0NvbnRyb2xsZXJzL0FwaS9BcHBsaWNhdGlvbi9Vc2Vycy9Vc2VyQ29udHJvbGxlci5waHAiCgppZiBbICEgLWYgIiRBUElfVVNFUl9DT05UUk9MTEVSIiBdOyB0aGVuCiAgICBlY2hvICLimqDvuI8gQVBJIFVzZXJDb250cm9sbGVyIHRpZGFrIGRpdGVtdWthbjogJEFQSV9VU0VSX0NPTlRST0xMRVIiCiAgICBlY2hvICIgICBNZW5jb2JhIHBhdGggYWx0ZXJuYXRpZi4uLiIKICAgIEFQSV9VU0VSX0NPTlRST0xMRVI9JChmaW5kICIkUEFORUxfRElSL2FwcC9IdHRwL0NvbnRyb2xsZXJzL0FwaSIgLW5hbWUgIlVzZXJDb250cm9sbGVyLnBocCIgLXBhdGggIiovQXBwbGljYXRpb24vKiIgMj4vZGV2L251bGwgfCBoZWFkIC0xKQpmaQoKaWYgWyAteiAiJEFQSV9VU0VSX0NPTlRST0xMRVIiIF0gfHwgWyAhIC1mICIkQVBJX1VTRVJfQ09OVFJPTExFUiIgXTsgdGhlbgogICAgZWNobyAi4p2MIEFQSSBVc2VyQ29udHJvbGxlciB0aWRhayBkaXRlbXVrYW4sIHNraXAgYmFnaWFuIDMiCmVsc2UKICAgIGVjaG8gIvCfk4IgRmlsZSBkaXRlbXVrYW46ICRBUElfVVNFUl9DT05UUk9MTEVSIgogICAgY3AgIiRBUElfVVNFUl9DT05UUk9MTEVSIiAiJHtBUElfVVNFUl9DT05UUk9MTEVSfS5iYWtfJHtUSU1FU1RBTVB9IgogICAgZWNobyAi8J+SviBCYWNrdXA6ICR7QVBJX1VTRVJfQ09OVFJPTExFUn0uYmFrXyR7VElNRVNUQU1QfSIKCiAgICBpZiBncmVwIC1xICJQUk9URUtTSV9KSE9OQUxFWV9BUElfUk9PVEFETUlOIiAiJEFQSV9VU0VSX0NPTlRST0xMRVIiOyB0aGVuCiAgICAgICAgZWNobyAi4pqg77iPIFByb3Rla3NpIHN1ZGFoIGFkYSwgc2tpcC4uLiIKICAgIGVsc2UKICAgICAgICAjIFByb3Rla3NpIG1ldGhvZCBzdG9yZSAoY3JlYXRlIHVzZXIgdmlhIEFQSSkKICAgICAgICBTVE9SRV9MSU5FPSQoZ3JlcCAtbiAicHVibGljIGZ1bmN0aW9uIHN0b3JlIiAiJEFQSV9VU0VSX0NPTlRST0xMRVIiIHwgaGVhZCAtMSB8IGN1dCAtZDogLWYxKQogICAgICAgIGlmIFsgLW4gIiRTVE9SRV9MSU5FIiBdOyB0aGVuCiAgICAgICAgICAgIEJSQUNFX0xJTkU9JFNUT1JFX0xJTkUKICAgICAgICAgICAgZm9yIGkgaW4gJChzZXEgIiRTVE9SRV9MSU5FIiAkKChTVE9SRV9MSU5FICsgNSkpKTsgZG8KICAgICAgICAgICAgICAgIGlmIHNlZCAtbiAiJHtpfXAiICIkQVBJX1VTRVJfQ09OVFJPTExFUiIgfCBncmVwIC1xICJ7IjsgdGhlbgogICAgICAgICAgICAgICAgICAgIEJSQUNFX0xJTkU9JGkKICAgICAgICAgICAgICAgICAgICBicmVhawogICAgICAgICAgICAgICAgZmkKICAgICAgICAgICAgZG9uZQogICAgICAgICAgICBzZWQgLWkgIiR7QlJBQ0VfTElORX1hXFwgICAgICAgIC8vIFBST1RFS1NJX0pIT05BTEVZX0FQSV9ST09UQURNSU46IEJsb2NrIG5vbi1JRCAxIGRhcmkgc2V0IHJvb3RfYWRtaW4gdmlhIEFQSSIgIiRBUElfVVNFUl9DT05UUk9MTEVSIgogICAgICAgICAgICBzZWQgLWkgIiQoKEJSQUNFX0xJTkUgKyAxKSlhXFwgICAgICAgIGlmICgoaW50KSBcXFwkcmVxdWVzdC0+dXNlcigpLT5pZCAhPT0gMSAmJiBcXFwkcmVxdWVzdC0+aGFzKCdyb290X2FkbWluJykgJiYgXFxcJHJlcXVlc3QtPmlucHV0KCdyb290X2FkbWluJykpIHsgcmV0dXJuIHJlc3BvbnNlKCktPmpzb24oWydlcnJvcicgPT4gJyR7QlJBTkRfVEVYVH0gLSBUaWRhayBkaWl6aW5rYW4gbWVuZ3ViYWggc3RhdHVzIGFkbWluIHZpYSBBUEknXSwgNDAzKTsgfSIgIiRBUElfVVNFUl9DT05UUk9MTEVSIgogICAgICAgICAgICBlY2hvICLinIUgUHJvdGVrc2kgc3RvcmUoKSBBUEkgZGlpbmpla3NpIgogICAgICAgIGZpCgogICAgICAgICMgUHJvdGVrc2kgbWV0aG9kIHVwZGF0ZSAodXBkYXRlIHVzZXIgdmlhIEFQSSkKICAgICAgICBVUERBVEVfTElORT0kKGdyZXAgLW4gInB1YmxpYyBmdW5jdGlvbiB1cGRhdGUiICIkQVBJX1VTRVJfQ09OVFJPTExFUiIgfCBoZWFkIC0xIHwgY3V0IC1kOiAtZjEpCiAgICAgICAgaWYgWyAtbiAiJFVQREFURV9MSU5FIiBdOyB0aGVuCiAgICAgICAgICAgIEJSQUNFX0xJTkU9JFVQREFURV9MSU5FCiAgICAgICAgICAgIGZvciBpIGluICQoc2VxICIkVVBEQVRFX0xJTkUiICQoKFVQREFURV9MSU5FICsgNSkpKTsgZG8KICAgICAgICAgICAgICAgIGlmIHNlZCAtbiAiJHtpfXAiICIkQVBJX1VTRVJfQ09OVFJPTExFUiIgfCBncmVwIC1xICJ7IjsgdGhlbgogICAgICAgICAgICAgICAgICAgIEJSQUNFX0xJTkU9JGkKICAgICAgICAgICAgICAgICAgICBicmVhawogICAgICAgICAgICAgICAgZmkKICAgICAgICAgICAgZG9uZQogICAgICAgICAgICBzZWQgLWkgIiR7QlJBQ0VfTElORX1hXFwgICAgICAgIC8vIFBST1RFS1NJX0pIT05BTEVZX0FQSV9ST09UQURNSU46IEJsb2NrIG5vbi1JRCAxIGRhcmkgdWJhaCByb290X2FkbWluIHZpYSBBUEkiICIkQVBJX1VTRVJfQ09OVFJPTExFUiIKICAgICAgICAgICAgc2VkIC1pICIkKChCUkFDRV9MSU5FICsgMSkpYVxcICAgICAgICBpZiAoKGludCkgXFxcJHJlcXVlc3QtPnVzZXIoKS0+aWQgIT09IDEgJiYgXFxcJHJlcXVlc3QtPmhhcygncm9vdF9hZG1pbicpKSB7IFxcXCR1c2VyID0gXFxcJHRoaXMtPnJlcG9zaXRvcnktPmZpbmQoXFxcJHJlcXVlc3QtPnJvdXRlKCd1c2VyJykpOyBpZiAoKGJvb2wpIFxcXCRyZXF1ZXN0LT5pbnB1dCgncm9vdF9hZG1pbicpICE9PSAoYm9vbCkgXFxcJHVzZXItPnJvb3RfYWRtaW4pIHsgcmV0dXJuIHJlc3BvbnNlKCktPmpzb24oWydlcnJvcicgPT4gJyR7QlJBTkRfVEVYVH0gLSBUaWRhayBkaWl6aW5rYW4gbWVuZ3ViYWggc3RhdHVzIGFkbWluIHZpYSBBUEknXSwgNDAzKTsgfSB9IiAiJEFQSV9VU0VSX0NPTlRST0xMRVIiCiAgICAgICAgICAgIGVjaG8gIuKchSBQcm90ZWtzaSB1cGRhdGUoKSBBUEkgZGlpbmpla3NpIgogICAgICAgIGZpCgogICAgICAgICMgUHJvdGVrc2kgbWV0aG9kIGRlbGV0ZSAoaGFwdXMgdXNlciB2aWEgQVBJKQogICAgICAgIERFTEVURV9MSU5FPSQoZ3JlcCAtbiAicHVibGljIGZ1bmN0aW9uIGRlbGV0ZVx8cHVibGljIGZ1bmN0aW9uIGRlc3Ryb3kiICIkQVBJX1VTRVJfQ09OVFJPTExFUiIgfCBoZWFkIC0xIHwgY3V0IC1kOiAtZjEpCiAgICAgICAgaWYgWyAtbiAiJERFTEVURV9MSU5FIiBdOyB0aGVuCiAgICAgICAgICAgIEJSQUNFX0xJTkU9JERFTEVURV9MSU5FCiAgICAgICAgICAgIGZvciBpIGluICQoc2VxICIkREVMRVRFX0xJTkUiICQoKERFTEVURV9MSU5FICsgNSkpKTsgZG8KICAgICAgICAgICAgICAgIGlmIHNlZCAtbiAiJHtpfXAiICIkQVBJX1VTRVJfQ09OVFJPTExFUiIgfCBncmVwIC1xICJ7IjsgdGhlbgogICAgICAgICAgICAgICAgICAgIEJSQUNFX0xJTkU9JGkKICAgICAgICAgICAgICAgICAgICBicmVhawogICAgICAgICAgICAgICAgZmkKICAgICAgICAgICAgZG9uZQogICAgICAgICAgICBzZWQgLWkgIiR7QlJBQ0VfTElORX1hXFwgICAgICAgIC8vIFBST1RFS1NJX0pIT05BTEVZX0FQSV9ST09UQURNSU46IEJsb2NrIG5vbi1JRCAxIGRhcmkgaGFwdXMgdXNlciB2aWEgQVBJIiAiJEFQSV9VU0VSX0NPTlRST0xMRVIiCiAgICAgICAgICAgIHNlZCAtaSAiJCgoQlJBQ0VfTElORSArIDEpKWFcXCAgICAgICAgaWYgKChpbnQpIFxcXCRyZXF1ZXN0LT51c2VyKCktPmlkICE9PSAxKSB7IHJldHVybiByZXNwb25zZSgpLT5qc29uKFsnZXJyb3InID0+ICcke0JSQU5EX1RFWFR9IC0gVGlkYWsgZGlpemlua2FuIG1lbmdoYXB1cyB1c2VyIHZpYSBBUEknXSwgNDAzKTsgfSIgIiRBUElfVVNFUl9DT05UUk9MTEVSIgogICAgICAgICAgICBlY2hvICLinIUgUHJvdGVrc2kgZGVsZXRlKCkgQVBJIGRpaW5qZWtzaSIKICAgICAgICBmaQogICAgZmkKZmkKCmVjaG8gIuKchSBCQUdJQU4gMyBTRUxFU0FJIgoKIyDilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIEKIyBCRVJTSUhLQU4gQ0FDSEUKIyDilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIHilIEKZWNobyAiIgplY2hvICLwn6e5IE1lbWJlcnNpaGthbiBjYWNoZS4uLiIKCiMgQXBwbHkgYnJhbmQgY3VzdG9taXphdGlvbgppZiBbIC1mICIkQVBJX0NPTlRST0xMRVIiIF07IHRoZW4KICBzZWQgLWkgInN8QWtzZXMgQXBwbGljYXRpb24gQVBJIHRpZGFrIGRpaXppbmthbnwke0JSQU5EX1RFWFR9IC0gQWtzZXMgZGl0b2xha3xnIiAiJEFQSV9DT05UUk9MTEVSIiAyPi9kZXYvbnVsbCB8fCB0cnVlCmZpCgplY2hvICLihLnvuI8gQ2FjaGUgY2xlYXIgYWthbiBkaWxha3VrYW4gb2xlaCBQcm90ZWN0IE1hbmFnZXIgY29udHJvbGxlciIKCmVjaG8gIiIKZWNobyAiPT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PSIKZWNobyAi4pyFIElOU1RBTExQUk9URUNUMTMgU0VMRVNBSSEiCmVjaG8gIj09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT0iCmVjaG8gIvCflJIgTWVudSBBcHBsaWNhdGlvbiBBUEkgZGlzZW1idW55aWthbiAoc2VsYWluIElEIDEpIgplY2hvICLwn5SSIEFrc2VzIGNvbnRyb2xsZXIgQXBwbGljYXRpb24gQVBJIGRpYmxvY2sgKHNlbGFpbiBJRCAxKSIKZWNobyAiPT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PSIKZWNobyAiIgplY2hvICLimqDvuI8gSmlrYSBhZGEgbWFzYWxhaCwgcmVzdG9yZToiClsgLWYgIiR7U0lERUJBUl9GSUxFfS5iYWtfJHtUSU1FU1RBTVB9IiBdICYmIGVjaG8gIiAgIGNwICR7U0lERUJBUl9GSUxFfS5iYWtfJHtUSU1FU1RBTVB9ICR7U0lERUJBUl9GSUxFfSIKWyAtZiAiJHtBUElfQ09OVFJPTExFUn0uYmFrXyR7VElNRVNUQU1QfSIgXSAmJiBlY2hvICIgICBjcCAke0FQSV9DT05UUk9MTEVSfS5iYWtfJHtUSU1FU1RBTVB9ICR7QVBJX0NPTlRST0xMRVJ9IgplY2hvICIgICBjZCAkUEFORUxfRElSICYmIHBocCBhcnRpc2FuIHZpZXc6Y2xlYXIgJiYgcGhwIGFydGlzYW4gcm91dGU6Y2xlYXIiCg==
SCRIPT_INSTALLPROTECT13_SH,
        ];

        if (!isset($bundled[$filename])) {
            return null;
        }

        $decoded = base64_decode(trim($bundled[$filename]), true);

        return $decoded === false ? null : $decoded;
    }

    /**
     * Ambil URL raw script. Prioritas: GitHub kanonis, lalu API Lovable fallback.
     */
    private function getScriptUrls(string $filename): array
    {
        $urls = [];

        $urls[] = 'https://raw.githubusercontent.com/danangvalentp/protect-panel/refs/heads/main/' . $filename;
        $urls[] = 'https://hzgavthvdnlrihdrigyt.supabase.co/functions/v1/download?file=' . rawurlencode($filename);

        return $urls;
    }

    private function getScriptUrl(string $filename): string
    {
        return $this->getScriptUrls($filename)[0];
    }

    /**
     * Validasi konten: harus diawali shebang & tidak boleh HTML.
     */
    private function isValidScriptContent(?string $content): bool
    {
        if ($content === null) return false;
        $trim = ltrim($content);
        if ($trim === '') return false;
        if (strncmp($trim, '#!', 2) !== 0) return false;
        $head = strtolower(substr($trim, 0, 4096));
        if (preg_match('/<(html|head|body|!doctype)/i', $head)) return false;
        if (strpos($content, '404: Not Found') !== false) return false;
        return true;
    }

    /**
     * Pastikan script tersedia. Coba semua sumber remote, validasi, lalu fallback ke bundle.
     */
    private function ensureScriptExists(string $filename): bool
    {
        $scriptPath = $this->scriptsDir . '/' . $filename;
        $this->ensureDirectory($this->scriptsDir);

        $needsDispatcher = ($filename === 'installprotect.sh');

        $keyFile = rtrim($this->scriptsDir, '/') . '/.protect_api_key';
        $apiKey = is_file($keyFile) ? trim((string) @file_get_contents($keyFile)) : '';
        foreach ($this->getScriptUrls($filename) as $url) {
            $sep = strpos($url, '?') === false ? '?' : '&';
            $context = null;
            if (strpos($url, 'supabase.co') !== false && $apiKey !== '') {
                $context = stream_context_create(['http' => ['header' => "X-API-Key: {$apiKey}\r\n"]]);
            }
            $content = @file_get_contents($url . $sep . 'v=' . time(), false, $context);
            if ($needsDispatcher && is_string($content) && strpos($content, 'protect5c)') === false) {
                continue;
            }
            if ($this->isValidScriptContent($content)) {
                // Script dieksekusi root oleh runner: hanya runner/installer root
                // yang boleh menulisnya. Di sini cukup pastikan sumber valid ada;
                // runner akan download ulang versi kanonis sebagai root.
                return true;
            }
        }

        if (File::exists($scriptPath) && $this->isValidScriptContent(File::get($scriptPath))) {
            @chmod($scriptPath, 0755);
            return true;
        }

        $bundledContent = $this->getBundledScriptContent($filename);
        if ($this->isValidScriptContent($bundledContent) && File::exists($scriptPath)) {
            return true;
        }

        return false;
    }

    /**
     * Jalankan script proteksi via wrapper sudo tanpa preserve env
     */
    private function runProtectedScript(string $scriptFile, array $config, string $protectKey = ''): array
    {
        if ($protectKey === '') {
            return [['Fitur tidak dipilih.'], 2];
        }
        $output = [];
        $returnVar = 0;
        $command = sprintf(
            'cd %s && sudo -n /usr/local/sbin/pterodactyl-protect-runner run-module %s 2>&1',
            escapeshellarg($this->panelDir),
            escapeshellarg($protectKey)
        );
        exec($command, $output, $returnVar);
        return [$output, $returnVar];
    }

    /**
     * Jalankan bulk install di background agar request web tidak timeout/500.
     */
    private function dispatchBulkInstallJob(array $selected, array $config): void
    {
        $jobFile = $this->scriptsDir . '/bulk-install-job-' . uniqid() . '.php';
        $payload = [
            'selected' => array_values($selected),
            'config' => $config,
            'scripts_dir' => $this->scriptsDir,
            'panel_dir' => $this->panelDir,
            'config_path' => $this->configPath,
            'status_path' => $this->getBulkStatusPath(),
            'php_binary' => $this->phpBinary,
        ];

        $jobScript = <<<'PHPJOB'
<?php
$payload = json_decode(base64_decode('__PAYLOAD__'), true);
if (!is_array($payload)) {
    exit(1);
}

$selected = $payload['selected'] ?? [];
$config = $payload['config'] ?? ['protections' => []];
$scriptsDir = $payload['scripts_dir'] ?? '';
$panelDir = $payload['panel_dir'] ?? '';
$configPath = $payload['config_path'] ?? '';
$statusPath = $payload['status_path'] ?? '';
$phpBinary = $payload['php_binary'] ?? 'php';

$writeStatus = function (array $status) use ($scriptsDir, $statusPath): void {
    if (!is_dir($scriptsDir)) {
        @mkdir($scriptsDir, 0755, true);
    }

    file_put_contents($statusPath, json_encode($status, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE));
};

$normalizeOutput = function (array $output, int $maxLines = 80, int $maxChars = 6000): string {
    $text = trim(implode("\n", array_slice($output, -$maxLines)));
    if ($text === '') {
        return '';
    }

    if (strlen($text) > $maxChars) {
        $text = substr($text, -$maxChars);
        $newlinePos = strpos($text, "\n");
        if ($newlinePos !== false) {
            $text = substr($text, $newlinePos + 1);
        }
        $text = "...[output dipotong agar panel stabil]...\n" . $text;
    }

    return $text;
};

$runProtectedScript = function (string $scriptFile, array $config, string $protectKey = '') use ($scriptsDir, $panelDir): array {
    if ($protectKey === '') {
        return [['Fitur tidak dipilih.'], 2];
    }
    $output = [];
    $returnVar = 0;
    exec('cd ' . escapeshellarg($panelDir) . ' && sudo -n /usr/local/sbin/pterodactyl-protect-runner run-module ' . escapeshellarg($protectKey) . ' 2>&1', $output, $returnVar);
    return [$output, $returnVar];
};

$results = [];
$allOutput = [];

$writeStatus([
    'status' => 'running',
    'started_at' => date('c'),
    'results' => [],
    'output' => '',
]);

foreach ($selected as $key) {
    if (!isset($config['protections'][$key])) {
        continue;
    }

    $scriptFile = rtrim($scriptsDir, '/') . '/installprotect.sh';
    if (!is_file($scriptFile)) {
        $results[] = '⚠️ ' . ($config['protections'][$key]['name'] ?? $key) . ': Script tidak ditemukan di server';
        continue;
    }

    [$output, $returnVar] = $runProtectedScript($scriptFile, $config, $key);

    if ($returnVar === 0) {
        $config['protections'][$key]['enabled'] = true;
        $results[] = '✅ ' . ($config['protections'][$key]['name'] ?? $key) . ': Berhasil diinstall';
    } else {
        $config['protections'][$key]['enabled'] = false;
        $results[] = '❌ ' . ($config['protections'][$key]['name'] ?? $key) . ': Gagal install';
    }

    $outputText = $normalizeOutput($output, 80, 6000);
    if ($outputText !== '') {
        $allOutput[] = '[' . $key . ']';
        $allOutput[] = $outputText;
    }

    $writeStatus([
        'status' => 'running',
        'started_at' => date('c'),
        'results' => $results,
        'output' => trim(implode("\n\n", $allOutput)),
    ]);
}

file_put_contents($configPath, json_encode($config, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE));
@exec(
    'cd ' . escapeshellarg($panelDir)
    . ' && ' . escapeshellarg($phpBinary) . ' artisan view:clear'
    . ' && ' . escapeshellarg($phpBinary) . ' artisan route:clear'
    . ' && ' . escapeshellarg($phpBinary) . ' artisan config:clear'
    . ' && ' . escapeshellarg($phpBinary) . ' artisan cache:clear >/dev/null 2>&1'
);

$writeStatus([
    'status' => 'done',
    'finished_at' => date('c'),
    'results' => $results,
    'output' => trim(implode("\n\n", $allOutput)),
]);

@unlink(__FILE__);
PHPJOB;

        $jobScript = str_replace('__PAYLOAD__', base64_encode(json_encode($payload, JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE)), $jobScript);

        File::put($jobFile, $jobScript);
        @chmod($jobFile, 0644);

        $this->saveBulkStatus([
            'status' => 'running',
            'started_at' => date('c'),
            'results' => [],
            'output' => '',
        ]);

        $logFile = $this->scriptsDir . '/bulk-install.log';
        $started = $this->launchDetachedPhpJob($jobFile, $logFile);

        if (!$started) {
            $this->saveBulkStatus([
                'status' => 'failed',
                'finished_at' => date('c'),
                'results' => ['❌ Bulk install gagal dijalankan di background.'],
                'output' => 'Background job gagal start. Cek binary PHP/nohup dan permission folder protect-scripts.',
            ]);
        }
    }

    /**
     * Cek apakah proteksi sudah terinstall dengan memeriksa marker di file target
     */
    private function stampFile(string $key): string
    {
        return $this->panelDir . '/storage/protect-installed/' . $key;
    }

    private function writeInstallStamp(string $key): void
    {
        try {
            $stampDir = dirname($this->stampFile($key));
            if (!File::isDirectory($stampDir)) {
                File::makeDirectory($stampDir, 0775, true, true);
            }

            File::put($this->stampFile($key), date('c'));
            @chmod($this->stampFile($key), 0664);
        } catch (\Exception $e) {
            // Dispatcher root juga menulis stamp; kegagalan sinkronisasi status
            // tidak boleh mengubah instalasi yang sebenarnya sukses menjadi 500.
        }
    }

    private function checkInstalled($protectionKey, $protection)
    {
        // Marker di file panel adalah sumber kebenaran. Stamp bisa basi
        // sesudah repair/restore/reinstall, jadi stamp hanya fallback di akhir.


        $containsAny = function (string $relativePath, array $needles): bool {
            $fullPath = $this->panelDir . '/' . ltrim($relativePath, '/');
            if (!File::exists($fullPath)) {
                return false;
            }

            $content = File::get($fullPath);
            foreach ($needles as $needle) {
                if ($needle !== '' && strpos($content, $needle) !== false) {
                    return true;
                }
            }

            return false;
        };

        $containsPattern = function (string $relativePath, string $pattern): bool {
            $fullPath = $this->panelDir . '/' . ltrim($relativePath, '/');
            return File::exists($fullPath) && preg_match($pattern, File::get($fullPath)) === 1;
        };

        switch ($protectionKey) {
            case 'protect1':
                return $containsAny('app/Services/Servers/ServerDeletionService.php', [
                    'Akses ditolak: Anda hanya dapat menghapus server milik Anda sendiri',
                    '$user->id !== 1',
                    'PROTEKSI_JHONALEY',
                    'assertDeletionAllowed',
                    'hanya Admin ID 1 yang dapat menghapus server',
                ]);

            case 'protect2':
                return $containsAny('app/Http/Controllers/Admin/UserController.php', [
                    '✖️ Akses ditolak - protect by',
                    'Hanya admin ID 1 yang bisa akses halaman view user',
                    'FITUR TAMBAHAN: Proteksi hapus user',
                    'FITUR TAMBAHAN: Proteksi ubah data penting',
                    'Jika bukan admin ID 1, tampilkan list kosong',
                ]) || $containsAny('resources/views/admin/users/index.blade.php', [
                    'PROTEKSI_JHONALEY_USER_BANNER',
                ]);

            case 'protect3':
                return $containsAny('app/Http/Controllers/Admin/LocationController.php', [
                    'PROTEKSI_JHONALEY_LOCATION_GUARD',
                    'Jhonaley Protect - Akses ditolak',
                    'Cegah akses selain admin ID 1',
                ]) || $containsAny('app/Http/Controllers/Api/Application/Locations/LocationController.php', [
                    'PROTEKSI_JHONALEY_LOCATION_GUARD',
                ]);

            case 'protect4':
                return $containsAny('app/Http/Controllers/Admin/Nodes/NodeController.php', [
                    'PROTEKSI_JHONALEY_NODES_GUARD',
                    'membuka menu Nodes',
                    '©Protect By Jhonaley V2.3',
                    'FITUR TAMBAHAN: Anti akses selain admin ID 1',
                ]) || $containsAny('app/Http/Controllers/Admin/Nodes/NodeViewController.php', [
                    'PROTEKSI_JHONALEY_NODES_GUARD',
                ]);

            case 'protect5a':
                return $containsAny('app/Http/Controllers/Admin/Nests/NestController.php', ['PROTEKSI_JHONALEY'])
                    || $containsAny('app/Http/Controllers/Admin/Nests/EggController.php', ['PROTEKSI_JHONALEY'])
                    || $containsAny('resources/views/partials/admin/sidebar.blade.php', ['PROTEKSI_NESTS_SIDEBAR'])
                    || $containsAny('resources/views/layouts/admin.blade.php', ['PROTEKSI_NESTS_SIDEBAR'])
                    || $containsAny('resources/views/layouts/app.blade.php', ['PROTEKSI_NESTS_SIDEBAR']);

            case 'protect5b':
                return $containsAny('resources/views/layouts/admin.blade.php', ['BRANDING_JHONALEY', 'jhonaley-footer'])
                    || $containsAny('resources/views/layouts/app.blade.php', ['BRANDING_JHONALEY', 'jhonaley-footer'])
                    || $containsAny('resources/views/layouts/master.blade.php', ['BRANDING_JHONALEY', 'jhonaley-footer'])
                    || $containsAny('resources/views/layouts/auth.blade.php', ['BRANDING_JHONALEY', 'jhonaley-footer'])
                    || $containsAny('resources/views/templates/wrapper.blade.php', ['BRANDING_JHONALEY', 'jhonaley-footer']);

            case 'protect5c':
                return $containsAny('resources/views/layouts/master.blade.php', ['WELCOME_JHONALEY', 'jhonaley-welcome'])
                    || $containsAny('resources/views/templates/wrapper.blade.php', ['WELCOME_JHONALEY', 'jhonaley-welcome']);

            case 'protect6':
                return $containsAny('app/Http/Controllers/Admin/Settings/IndexController.php', [
                    'PROTEKSI_JHONALEY_SETTINGS_GUARD',
                    'Anti akses menu Settings selain user ID 1',
                    'Anti akses update settings selain user ID 1',
                ]) || $containsAny('app/Http/Controllers/Admin/Settings/MailController.php', [
                    'PROTEKSI_JHONALEY_SETTINGS_GUARD',
                ]) || $containsAny('app/Http/Controllers/Admin/Settings/AdvancedController.php', [
                    'PROTEKSI_JHONALEY_SETTINGS_GUARD',
                ]);

            case 'protect7':
                return $containsAny('app/Http/Controllers/Api/Client/Servers/FileController.php', [
                    'PROTEKSI_JHONALEY_SERVER_FILE_GUARD',
                    'private function checkServerAccess',
                    'Anda tidak memiliki akses ke server ini.',
                ]) || $containsAny('app/Http/Controllers/Api/Client/Servers/FileUploadController.php', [
                    'PROTEKSI_JHONALEY_SERVER_FILE_GUARD',
                ]);

            case 'protect8':
                return $containsAny('app/Http/Controllers/Api/Client/Servers/ServerController.php', [
                    'PROTEKSI_JHONALEY_SERVER_CTRL_GUARD',
                    'Hanya Bisa Melihat Server Milik Sendiri.',
                    '𝗛𝗮𝗻𝘆𝗮 𝗕𝗶𝘀𝗮 𝗠𝗲𝗹𝗶𝗵𝗮𝘁 𝗦𝗲𝗿𝘃𝗲𝗿 𝗠𝗶𝗹𝗶𝗸 𝗦𝗲𝗻𝗱𝗶𝗿𝗶.',
                ]) || $containsAny('app/Http/Controllers/Api/Client/ServerController.php', [
                    'PROTEKSI_JHONALEY_SERVER_CTRL_GUARD',
                ]);

            case 'protect9':
                return $containsAny('app/Services/Servers/DetailsModificationService.php', [
                    'PROTEKSI_JHONALEY_MODIFY_SERVER_GUARD',
                    'hanya admin utama yang bisa mengubah detail server',
                    'Batasi akses hanya untuk user ID 1',
                ]);

            case 'protect10':
                return $containsAny('resources/views/admin/servers/index.blade.php', [
                    'PROTEKSI_JHONALEY_SERVERS_V1',
                    'Security Protection Active',
                ]) || $containsAny('app/Http/Controllers/Admin/Servers/ServerController.php', [
                    'PROTEKSI_JHONALEY_SERVERS_V1',
                ]) || $containsAny('resources/views/admin/servers/view/index.blade.php', [
                    'SERVER MANAGEMENT RESTRICTED',
                    'Root Administrator Access Required',
                ]);

            case 'protect11':
                return $containsAny('resources/views/admin/servers/index.blade.php', [
                    'PROTEKSI_JHONALEY_SERVERS_V2',
                    'SERVER MANAGEMENT LOCKED',
                    'ACCESS_CONTROL.SYS',
                ]) || $containsAny('app/Http/Controllers/Admin/Servers/ServerController.php', [
                    'PROTEKSI_JHONALEY_SERVERS_V2',
                ]) || $containsAny('resources/views/admin/servers/view/index.blade.php', [
                    'BLUR PROTECTION FOR NON-ROOT ADMINS',
                    'backdrop-filter: blur(20px);',
                ]);

            case 'protect12a':
                return $containsAny('resources/views/layouts/admin.blade.php', ['PROTEKSI_NODES_SIDEBAR'])
                    || $containsAny('resources/views/partials/admin/sidebar.blade.php', ['PROTEKSI_NODES_SIDEBAR'])
                    || $containsAny('app/Http/Controllers/Admin/Nodes/NodeViewController.php', ['PROTEKSI_JHONALEY_NODES_ACCESS', 'PROTEKSI_JHONALEY']);

            case 'protect12b':
                return $containsAny('app/Http/Controllers/Api/Client/AccountController.php', ['PROTEKSI_JHONALEY_ACCOUNT']);

            case 'protect12c':
                return $containsAny('app/Http/Middleware/ProtectAdminUser.php', ['PROTEKSI_JHONALEY_MIDDLEWARE'])
                    || $containsAny('app/Http/Controllers/Api/Application/Users/UserController.php', ['PROTEKSI_JHONALEY_APPUSER']);

            case 'protect12d':
                return $containsAny('app/Http/Controllers/Admin/ApiController.php', ['PROTEKSI_JHONALEY_APIKEY'])
                    || $containsAny('resources/views/admin/api/index.blade.php', ['PROTEKSI_JHONALEY_APIKEY_BLADE']);

            case 'protect12e':
                return $containsAny('resources/views/layouts/admin.blade.php', ['PROTEKSI_LOCATIONS_SIDEBAR'])
                    || $containsAny('resources/views/partials/admin/sidebar.blade.php', ['PROTEKSI_LOCATIONS_SIDEBAR'])
                    || $containsPattern('app/Http/Controllers/Admin/LocationController.php', '/PROTEKSI_JHONALEY_LOCATION(?!_GUARD)/');

            case 'protect13a':
                return $containsAny('resources/views/layouts/admin.blade.php', ['PROTEKSI_JHONALEY_APPAPI_MENU'])
                    || $containsAny('resources/views/partials/admin/sidebar.blade.php', ['PROTEKSI_JHONALEY_APPAPI_MENU']);

            case 'protect13b':
                return $containsAny('app/Http/Controllers/Admin/ApiController.php', ['PROTEKSI_JHONALEY_APPAPI_BLOCK']);

            case 'protect13c':
                return $containsAny('app/Http/Controllers/Api/Application/Users/UserController.php', ['PROTEKSI_JHONALEY_API_ROOTADMIN']);

            case 'protect14':
                return $containsAny('app/Http/Controllers/Admin/UserController.php', ['PROTEKSI_JHONALEY_USER_ADMIN_PANEL_GUARD_V6', 'PROTEKSI_JHONALEY_USER_ADMIN_PANEL_GUARD_V5', 'PROTEKSI_JHONALEY_USER_ADMIN_PANEL_GUARD_V4', 'PROTEKSI_JHONALEY_USER_ADMIN_PANEL_GUARD_V3', 'PROTEKSI_JHONALEY_USER_ADMIN_PANEL_GUARD_V2', 'PROTEKSI_JHONALEY_USER_ADMIN_PANEL_GUARD_V1', 'PROTEKSI_JHONALEY_BLOCK_CREATE_ADMIN_V2_PANELJS_API', 'PROTEKSI_JHONALEY_BLOCK_CREATE_ADMIN'])
                    || $containsAny('app/Http/Controllers/Api/Application/Users/UserController.php', ['PROTEKSI_JHONALEY_USER_ADMIN_PANEL_GUARD_V6', 'PROTEKSI_JHONALEY_USER_ADMIN_PANEL_GUARD_V5', 'PROTEKSI_JHONALEY_USER_ADMIN_PANEL_GUARD_V4', 'PROTEKSI_JHONALEY_USER_ADMIN_PANEL_GUARD_V3', 'PROTEKSI_JHONALEY_USER_ADMIN_PANEL_GUARD_V2', 'PROTEKSI_JHONALEY_USER_ADMIN_PANEL_GUARD_V1', 'PROTEKSI_JHONALEY_BLOCK_CREATE_ADMIN_V2_PANELJS_API', 'PROTEKSI_JHONALEY_BLOCK_CREATE_ADMIN'])
                    || $containsAny('app/Services/Users/UserDeletionService.php', ['PROTEKSI_JHONALEY_USER_ADMIN_PANEL_GUARD_V6', 'PROTEKSI_JHONALEY_USER_ADMIN_PANEL_GUARD_V5', 'PROTEKSI_JHONALEY_USER_ADMIN_PANEL_GUARD_V4', 'PROTEKSI_JHONALEY_USER_ADMIN_PANEL_GUARD_V3', 'PROTEKSI_JHONALEY_USER_ADMIN_PANEL_GUARD_V2', 'PROTEKSI_JHONALEY_USER_ADMIN_PANEL_GUARD_V1'])
                    || $containsAny('app/Models/User.php', ['PROTEKSI_JHONALEY_USER_ADMIN_PANEL_GUARD_V6', 'PROTEKSI_JHONALEY_USER_ADMIN_PANEL_GUARD_V5', 'PROTEKSI_JHONALEY_USER_ADMIN_PANEL_GUARD_V4', 'PROTEKSI_JHONALEY_USER_ADMIN_PANEL_GUARD_V3', 'PROTEKSI_JHONALEY_USER_ADMIN_PANEL_GUARD_V2', 'PROTEKSI_JHONALEY_USER_ADMIN_PANEL_GUARD_V1', 'PROTEKSI_JHONALEY_USER_MODEL_ADMIN_GUARD_V2_PANELJS_API', 'PROTEKSI_JHONALEY_USER_MODEL_ADMIN_GUARD']);
        }

        $targetFile = $this->panelDir . '/' . $protection['target_file'];
        if (File::exists($targetFile)
            && strpos(File::get($targetFile), $protection['marker']) !== false) {
            return true;
        }
        // Fitur lama tanpa marker spesifik yang terbaca: stamp jadi fallback,
        // tetapi hanya bila file target masih ada.
        return File::exists($targetFile) && File::exists($this->stampFile($protectionKey))
            && in_array($protectionKey, ['protect2','protect3','protect4','protect6','protect7','protect8','protect9','protect10','protect11'], true);
    }

    /**
     * Halaman utama Protect Manager
     */
    public function index()
    {
        $this->authorizeAccess();
        $config = $this->getConfig();
        $bulkStatus = $this->getBulkStatus();

        // Cek status install setiap proteksi
        foreach ($config['protections'] as $key => &$prot) {
            $prot['installed'] = $this->checkInstalled($key, $prot);
        }

        if ($bulkStatus && ($bulkStatus['status'] ?? null) === 'done') {
            session()->flash('success', implode("\n", $bulkStatus['results'] ?? ['✅ Bulk install selesai.']));

            $outputText = trim((string) ($bulkStatus['output'] ?? ''));
            if ($outputText !== '') {
                session()->flash('output', $outputText);
            }

            $this->clearBulkStatus();
        } elseif ($bulkStatus && ($bulkStatus['status'] ?? null) === 'failed') {
            session()->flash('error', implode("\n", $bulkStatus['results'] ?? ['❌ Bulk install gagal dijalankan.']));

            $outputText = trim((string) ($bulkStatus['output'] ?? ''));
            if ($outputText !== '') {
                session()->flash('output', $outputText);
            }

            $this->clearBulkStatus();
        } elseif ($bulkStatus && ($bulkStatus['status'] ?? null) === 'running') {
            session()->flash('success', '⏳ Bulk install sedang berjalan di background. Refresh halaman ini beberapa detik lagi untuk melihat hasilnya.');
        }

        return view('admin.protect-manager', [
            'config' => $config,
            'protections' => $config['protections'],
            'bulkStatus' => $bulkStatus,
        ]);
    }

    /**
     * Install proteksi
     */
    public function install(Request $request)
    {
        $this->authorizeAccess();
        $key = $request->input('protection_key');
        $config = $this->getConfig();

        if (!isset($config['protections'][$key])) {
            return redirect()->route('admin.protect-manager')->with('error', 'Proteksi tidak ditemukan: ' . $key);
        }

        $scriptFilename = 'installprotect.sh';
        $scriptFile = $this->scriptsDir . '/' . $scriptFilename;

        if (!$this->ensureScriptExists($scriptFilename)) {
            return redirect()->route('admin.protect-manager')->with('error', 'Script tidak ditemukan di server maupun GitHub: ' . $scriptFilename);
        }

        // Jalankan fitur yang dipilih dari file tunggal installprotect.sh
        [$output, $returnVar] = $this->runProtectedScript($scriptFile, $config, $key);

        if ($returnVar === 0 && !$this->checkInstalled($key, $config['protections'][$key])) {
            $returnVar = 1;
            $output[] = 'Marker proteksi tidak ditemukan sesudah install, dianggap gagal.';
        }
        $config['protections'][$key]['enabled'] = ($returnVar === 0);
        if ($returnVar === 0) {
            $this->writeInstallStamp($key);
        }
        $this->saveConfig($config);

        // Re-inject sidebar Protect Manager jika hilang setelah install script
        $this->ensureProtectManagerSidebar();

        // Tunda clear cache hingga response selesai agar request install tetap stabil.
        $this->queueLaravelCacheClear();

        $outputText = $this->normalizeOutput($output);

        if ($returnVar === 0) {
            return redirect()->route('admin.protect-manager')->with('success', "✅ {$config['protections'][$key]['name']} berhasil diinstall!")->with('output', $outputText);
        }

        return redirect()->route('admin.protect-manager')->with('error', "❌ Gagal install {$config['protections'][$key]['name']}")->with('output', $outputText);
    }

    /**
     * Uninstall proteksi (hapus blok langsung, tanpa restore backup)
     */
    public function uninstall(Request $request)
    {
        $this->authorizeAccess();
        $key = $request->input('protection_key');
        $config = $this->getConfig();

        if (!isset($config['protections'][$key])) {
            return redirect()->route('admin.protect-manager')->with('error', 'Proteksi tidak ditemukan.');
        }

        $res = $this->restoreProtection($key, $config);
        $this->saveConfig($config);

        try { $this->ensureProtectManagerSidebar(); } catch (\Exception $e) {}
        $this->fixLayoutPermissions();
        $this->queueLaravelCacheClear();

        if (!empty($res['errors'])) {
            return redirect()->route('admin.protect-manager')->with('error', '❌ Gagal uninstall: ' . implode(', ', $res['errors']));
        }

        return redirect()->route('admin.protect-manager')->with('success', "✅ {$res['name']} berhasil di-uninstall! (blok dihapus dari {$res['restored']} file)");
    }

    /**
     * Bulk uninstall: hapus blok beberapa proteksi sekaligus.
     */
    public function bulkUninstall(Request $request)
    {
        $this->authorizeAccess();
        $config = $this->getConfig();
        $selected = $this->normalizeSelected($request->input('selected_protections', []), $config);

        if ($selected === null) {
            return redirect()->route('admin.protect-manager')->with('error', '❌ Pilihan proteksi tidak valid.');
        }
        if (empty($selected)) {
            return redirect()->route('admin.protect-manager')->with('error', '❌ Tidak ada proteksi yang dipilih untuk di-uninstall.');
        }

        $results = [];
        $failed = false;
        // Lepas dengan urutan terbalik dari instalasi. Beberapa fitur berbagi
        // file yang sama; urutan terbalik mencegah backup fitur terakhir
        // menghidupkan kembali fitur yang sudah dilepas lebih dulu.
        foreach (array_reverse($selected) as $key) {
            if (!isset($config['protections'][$key])) continue;
            if (!$this->checkInstalled($key, $config['protections'][$key])) continue;

            $res = $this->restoreProtection($key, $config);
            if (!empty($res['errors'])) {
                $failed = true;
                $results[] = "❌ {$res['name']}: " . implode(', ', $res['errors']);
            } elseif ($res['restored'] > 0) {
                $results[] = "✅ {$res['name']}: blok dihapus dari {$res['restored']} file";
            } else {
                $results[] = "⚠️ {$res['name']}: tidak ada blok ditemukan";
            }
        }

        $this->saveConfig($config);
        try { $this->ensureProtectManagerSidebar(); } catch (\Exception $e) {}
        $this->fixLayoutPermissions();
        $this->queueLaravelCacheClear();

        if (empty($results)) {
            return redirect()->route('admin.protect-manager')->with('error', '❌ Tidak ada proteksi terinstall yang dipilih.');
        }

        return redirect()->route('admin.protect-manager')->with($failed ? 'error' : 'success', "🗑️ Bulk Uninstall selesai:\n" . implode("\n", $results));
    }

    /**
     * Daftar marker milik satu proteksi (untuk pembersihan menyeluruh saat uninstall).
     */
    private function markersFor(string $key, array $prot): array
    {
        $extra = [
            'protect1'   => ['PROTEKSI_JHONALEY_SERVER_DELETE_GUARD_V2', 'PROTEKSI_JHONALEY_SERVER_MODEL_DELETE_GUARD_V2', 'PROTEKSI_JHONALEY_SERVER_MODEL_DELETE_GUARD', 'PROTEKSI_JHONALEY_APPLICATION_API_SERVER_DELETE_V2', 'PROTEKSI_JHONALEY_BLOCK_APPLICATION_API_SERVER_DELETE'],
            'protect2'   => ['PROTEKSI_JHONALEY_USER_BANNER'],
            'protect3'   => ['PROTEKSI_JHONALEY_LOCATION_GUARD'],
            'protect4'   => ['PROTEKSI_JHONALEY_NODES_GUARD'],
            'protect6'   => ['PROTEKSI_JHONALEY_SETTINGS_GUARD'],
            'protect7'   => ['PROTEKSI_JHONALEY_SERVER_FILE_GUARD'],
            'protect8'   => ['PROTEKSI_JHONALEY_SERVER_CTRL_GUARD'],
            'protect9'   => ['PROTEKSI_JHONALEY_MODIFY_SERVER_GUARD'],
            'protect10'  => ['PROTEKSI_JHONALEY_SERVERS_V1'],
            'protect11'  => ['PROTEKSI_JHONALEY_SERVERS_V2'],
            'protect12a' => ['PROTEKSI_NODES_SIDEBAR', 'PROTEKSI_JHONALEY_NODES_ACCESS'],
            'protect12b' => ['PROTEKSI_JHONALEY_ACCOUNT'],
            'protect12c' => ['PROTEKSI_JHONALEY_APPUSER', 'PROTEKSI_JHONALEY_MIDDLEWARE', 'PROTEKSI_JHONALEY_FORMREQ', 'ProtectAdminUser'],
            'protect12d' => ['PROTEKSI_JHONALEY_APIKEY', 'PROTEKSI_JHONALEY_APIKEY_BLADE'],
            'protect12e' => ['PROTEKSI_LOCATIONS_SIDEBAR', 'PROTEKSI_JHONALEY_LOCATION'],
            'protect13a' => ['PROTEKSI_JHONALEY_APPAPI_MENU'],
            'protect13b' => ['PROTEKSI_JHONALEY_APPAPI_BLOCK'],
            'protect13c' => ['PROTEKSI_JHONALEY_API_ROOTADMIN'],
            'protect5a'  => ['PROTEKSI_NESTS_SIDEBAR'],
            'protect5b'  => ['BRANDING_JHONALEY_START', 'BRANDING_JHONALEY_END', 'BRANDING_JHONALEY'],
            'protect5c'  => ['WELCOME_JHONALEY_START', 'WELCOME_JHONALEY_END', 'WELCOME_JHONALEY'],
            'protect14'  => [
                'PROTEKSI_JHONALEY_USER_ADMIN_PANEL_GUARD_V6', 'PROTEKSI_JHONALEY_USER_ADMIN_PANEL_GUARD_V5',
                'PROTEKSI_JHONALEY_USER_ADMIN_PANEL_GUARD_V4',
                'PROTEKSI_JHONALEY_USER_ADMIN_PANEL_GUARD_V3',
                'PROTEKSI_JHONALEY_USER_ADMIN_PANEL_GUARD_V2',
                'PROTEKSI_JHONALEY_USER_ADMIN_PANEL_GUARD_V1',
                'PROTEKSI_JHONALEY_USER_MODEL_ADMIN_GUARD_V2_PANELJS_API',
                'PROTEKSI_JHONALEY_USER_MODEL_ADMIN_GUARD',
                'PROTEKSI_JHONALEY_BLOCK_CREATE_ADMIN_V2_PANELJS_API',
                'PROTEKSI_JHONALEY_BLOCK_CREATE_ADMIN',
            ],
        ];

        if (isset($extra[$key])) {
            return array_values(array_unique(array_filter($extra[$key])));
        }

        // Marker generik PROTEKSI_JHONALEY tidak boleh dipakai untuk scan global
        // karena dimiliki banyak fitur, termasuk Protect Manager sendiri.
        $marker = (string) ($prot['marker'] ?? '');
        if ($marker === '' || $marker === 'PROTEKSI_JHONALEY') {
            return [];
        }

        return [$marker];
    }

    /**
     * Marker yang harus dibersihkan pada file tertentu. Beberapa modul lama
     * memakai marker umum, jadi marker itu hanya aman dipakai pada file yang
     * memang dimiliki fitur tersebut dan tidak boleh dipakai untuk scan global.
     */
    private function markersForFile(string $key, string $relPath, array $defaultMarkers): array
    {
        $markers = $defaultMarkers;

        if ($key === 'protect12a' && strpos($relPath, 'app/Http/Controllers/Admin/Nodes/') === 0) {
            $markers[] = 'PROTEKSI_JHONALEY';
        }
        if ($key === 'protect12e' && $relPath === 'app/Http/Controllers/Admin/LocationController.php') {
            $full = $this->panelDir . '/' . $relPath;
            $content = File::exists($full) ? File::get($full) : '';
            if (strpos($content, 'PROTEKSI_JHONALEY_LOCATION_GUARD') === false) {
                $markers[] = 'PROTEKSI_JHONALEY';
            } else {
                $markers = array_values(array_diff($markers, ['PROTEKSI_JHONALEY_LOCATION']));
            }
        }

        // Instalasi lama (sebelum marker unik) hanya punya marker generik.
        // Pakai marker generik hanya di file milik fitur itu sendiri, dan
        // hanya bila marker unik baru tidak ada, agar fitur lain yang
        // berbagi file tidak ikut ter-strip pada instalasi baru.
        if ($key === 'protect5a' && in_array($relPath, [
            'app/Http/Controllers/Admin/Nests/NestController.php',
            'app/Http/Controllers/Admin/Nests/EggController.php',
        ], true)) {
            $markers[] = 'PROTEKSI_JHONALEY';
        }

        $ownedTarget = [
            'protect3' => 'app/Http/Controllers/Admin/LocationController.php',
            'protect4' => 'app/Http/Controllers/Admin/Nodes/NodeController.php',
            'protect6' => 'app/Http/Controllers/Admin/Settings/IndexController.php',
            'protect7' => 'app/Http/Controllers/Api/Client/Servers/FileController.php',
            'protect8' => 'app/Http/Controllers/Api/Client/Servers/ServerController.php',
            'protect9' => 'app/Services/Servers/DetailsModificationService.php',
        ];
        if (($ownedTarget[$key] ?? null) === $relPath) {
            $full = $this->panelDir . '/' . $relPath;
            $content = File::exists($full) ? File::get($full) : '';
            $hasUnique = false;
            foreach ($defaultMarkers as $m) {
                if ($m !== '' && strpos($content, $m) !== false) { $hasUnique = true; break; }
            }
            if (!$hasUnique) $markers[] = 'PROTEKSI_JHONALEY';
        }

        return array_values(array_unique(array_filter($markers)));
    }

    /**
     * Indeks baris penutup blok kurung kurawal yang dimulai di $start.
     */
    private function braceBlockEnd(array $lines, int $start): ?int
    {
        $depth = 0;
        $seenBrace = false;
        $total = count($lines);
        for ($j = $start; $j < $total; $j++) {
            $depth += substr_count($lines[$j], '{') - substr_count($lines[$j], '}');
            if (strpos($lines[$j], '{') !== false) $seenBrace = true;
            if ($seenBrace && $depth <= 0) return $j;
        }
        return null;
    }

    /**
     * Tulis file panel lewat runner root bila perlu.
     */
    private function writePanelFile(string $targetFile, string $content): bool
    {
        $tmp = tempnam($this->scriptsDir, 'pm_strip_');
        if ($tmp === false) return false;
        if (@file_put_contents($tmp, $content) === false) { @unlink($tmp); return false; }
        $rc = 1;
        exec(sprintf('sudo -n /usr/local/sbin/pterodactyl-protect-runner copy %s %s 2>&1', escapeshellarg($tmp), escapeshellarg($targetFile)), $o, $rc);
        if ($rc !== 0) {
            try { File::put($targetFile, $content); } catch (\Exception $e) { @unlink($tmp); return false; }
        }
        @unlink($tmp);
        return true;
    }

    private function phpSyntaxOk(string $content): bool
    {
        try {
            token_get_all($content, TOKEN_PARSE);
            return true;
        } catch (\ParseError $e) {
            return false;
        } catch (\Throwable $e) {
            return false;
        }
    }

    private function bladeBalance(string $content): array
    {
        $pairs = [
            'if' => 'endif', 'foreach' => 'endforeach', 'forelse' => 'endforelse',
            'for' => 'endfor', 'while' => 'endwhile', 'section' => 'endsection',
            'php' => 'endphp', 'auth' => 'endauth', 'guest' => 'endguest',
            'isset' => 'endisset', 'empty' => 'endempty', 'switch' => 'endswitch',
            'component' => 'endcomponent', 'slot' => 'endslot', 'push' => 'endpush',
            'prepend' => 'endprepend', 'once' => 'endonce', 'verbatim' => 'endverbatim',
            'can' => 'endcan', 'cannot' => 'endcannot', 'canany' => 'endcanany',
            'error' => 'enderror', 'env' => 'endenv', 'production' => 'endproduction',
            'hasSection' => 'endif', 'sectionMissing' => 'endif',
        ];
        $counts = [];
        foreach (array_unique(array_merge(array_keys($pairs), array_values($pairs))) as $name) {
            $counts[$name] = 0;
        }
        $lines = preg_split("/\r?\n/", $content) ?: [];
        foreach ($lines as $line) {
            if (preg_match('/@section\s*\(.*,.*\)/', $line)) {
                continue;
            }
            if (preg_match('/@php\s*\(/', $line)) {
                continue;
            }
            foreach ($counts as $name => $v) {
                $counts[$name] += preg_match_all('/@' . $name . '\b/', $line);
            }
        }
        $bad = [];
        foreach ($pairs as $open => $close) {
            if ($open === 'hasSection' || $open === 'sectionMissing') continue;
            if (($counts[$open] ?? 0) !== ($counts[$close] ?? 0)) {
                $bad[] = $open . '/' . $close;
            }
        }
        if (substr_count($content, '{{') !== substr_count($content, '}}')) $bad[] = '{{ }}';
        if (substr_count($content, '{!!') !== substr_count($content, '!!}')) $bad[] = '{!! !!}';
        return $bad;
    }

    private function uninstallResultValid(string $relPath, string $before, string $after): ?string
    {
        if (substr($relPath, -10) === '.blade.php') {
            $badBefore = $this->bladeBalance($before);
            $badAfter = $this->bladeBalance($after);
            $newBad = array_values(array_diff($badAfter, $badBefore));
            if (!empty($newBad)) {
                return 'tampilan tidak seimbang (' . implode(', ', $newBad) . ')';
            }
            return null;
        }
        if (substr($relPath, -4) === '.php') {
            if ($this->phpSyntaxOk($before) && !$this->phpSyntaxOk($after)) {
                return 'syntax PHP rusak';
            }
        }
        return null;
    }

    /**
     * Bersihkan guard modul lama yang tidak nempel marker: modul lama
     * menimpa file utuh atau menyisipkan guard multi-statement, sehingga
     * strip marker saja menyisakan guard dan uninstall gagal
     * "marker proteksi masih tersisa". Hanya signature milik fitur ini
     * yang dibuang, fitur lain di file bersama tidak disentuh.
     */
    private function stripKnownGuards(string $key, string $relPath, string $targetFile): bool
    {
        if (!File::exists($targetFile)) return false;
        try {
            $lines = preg_split("/\r?\n/", File::get($targetFile));
        } catch (\Exception $e) {
            return false;
        }

        $removeMethods = [];
        if ($key === 'protect1') {
            $removeMethods = ['assertDeletionAllowed', 'resolveActorId', 'extractActorIdFromApiKey', 'extractUserId', 'isHttpRequest'];
        }
        if ($key === 'protect7') {
            $removeMethods = ['checkServerAccess'];
        }

        $out = [];
        $changed = false;
        $total = count($lines);

        for ($i = 0; $i < $total; $i++) {
            $line = $lines[$i];
            $trim = trim($line);

            // protect8 sibling: kembalikan query list server ke aslinya.
            if ($key === 'protect8' && strpos($line, "Server::query()->when((int) request()->user()->id !== 1,") !== false) {
                $newLine = str_replace(
                    'Server::query()->when((int) request()->user()->id !== 1, function ($__q) { return $__q->where(\'servers.owner_id\', (int) request()->user()->id); })',
                    'Server::query()',
                    $line
                );
                if ($newLine !== $line) { $changed = true; $out[] = $newLine; continue; }
            }

            // Panggilan method guard tambahan dibuang.
            if ($key === 'protect1' && $trim === '$this->assertDeletionAllowed($server);') {
                $changed = true;
                continue;
            }
            if ($key === 'protect7' && $trim === '$this->checkServerAccess($request, $server);') {
                $changed = true;
                continue;
            }

            // Method guard tambahan dibuang utuh beserta docblock-nya.
            if (!empty($removeMethods)
                && preg_match('/^\s*(public|protected|private)\s+(static\s+)?function\s+(\w+)\s*\(/', $line, $mm)
                && in_array($mm[3], $removeMethods, true)) {
                $end = $this->braceBlockEnd($lines, $i);
                if ($end !== null) {
                    while (!empty($out)) {
                        $last = trim($out[count($out) - 1]);
                        if ($last === '' || $last === '/**' || $last === '*/' || strpos($last, '* ') === 0 || strpos($last, '//') === 0) {
                            array_pop($out);
                            continue;
                        }
                        break;
                    }
                    $changed = true;
                    $i = $end;
                    continue;
                }
            }

            // Guard berkomentar 🔒 di file utuh protect3/protect4/protect6:
            // komentar + $user = Auth::user(); + blok if abort.
            if (in_array($key, ['protect3', 'protect4', 'protect6'], true)
                && strpos($line, '🔒') !== false
                && (strpos($line, 'Cegah akses selain admin ID 1') !== false
                    || strpos($line, 'FITUR TAMBAHAN: Anti akses selain admin ID 1') !== false
                    || strpos($line, 'Anti akses menu Settings') !== false
                    || strpos($line, 'Anti akses update settings') !== false)) {
                $scan = $i + 1;
                while ($scan < $total && trim($lines[$scan]) === '') $scan++;
                if ($scan < $total && preg_match('/^\s*\$user\s*=\s*Auth::user\(\);\s*$/', $lines[$scan])) {
                    $ifAt = $scan + 1;
                    while ($ifAt < $total && trim($lines[$ifAt]) === '') $ifAt++;
                    if ($ifAt < $total && preg_match('/^\s*if\s*\(/', $lines[$ifAt])) {
                        $end = $this->braceBlockEnd($lines, $ifAt);
                        if ($end !== null) {
                            $changed = true;
                            $i = $end;
                            if ($i + 1 < $total && preg_match('/^\s*\/\/\s*=+\s*$/', $lines[$i + 1])) $i++;
                            continue;
                        }
                    }
                }
            }

            // protect9 versi lama tidak punya marker unik: guard hanya
            // komentar + $user = Auth::user(); + blok if abort. Strip
            // marker tidak menemukan apa-apa, jadi buang dari komentarnya.
            if ($key === 'protect9'
                && $relPath === 'app/Services/Servers/DetailsModificationService.php'
                && strpos($line, 'Batasi akses hanya untuk user ID 1') !== false) {
                $scan = $i + 1;
                while ($scan < $total && trim($lines[$scan]) === '') $scan++;
                if ($scan < $total && preg_match('/^\s*\$user\s*=\s*Auth::user\(\);\s*$/', $lines[$scan])) {
                    $scan++;
                    while ($scan < $total && trim($lines[$scan]) === '') $scan++;
                }
                if ($scan < $total && preg_match('/^\s*if\s*\(.*\$user->id\s*!==\s*1/', $lines[$scan])) {
                    $end = $this->braceBlockEnd($lines, $scan);
                    if ($end !== null) {
                        $changed = true;
                        $i = $end;
                        continue;
                    }
                }
            }

            // protect9 tanpa komentar (sudah ter-strip sebagian): anchor
            // assignment + blok if abort di file miliknya sendiri.
            if ($key === 'protect9'
                && $relPath === 'app/Services/Servers/DetailsModificationService.php'
                && preg_match('/^\s*\$user\s*=\s*Auth::user\(\);\s*$/', $line)) {
                $scan = $i + 1;
                while ($scan < $total && trim($lines[$scan]) === '') $scan++;
                if ($scan < $total && preg_match('/^\s*if\s*\(.*\$user->id\s*!==\s*1/', $lines[$scan])) {
                    $end = $this->braceBlockEnd($lines, $scan);
                    if ($end !== null) {
                        $inner = implode("\n", array_slice($lines, $scan, $end - $scan + 1));
                        if (strpos($inner, 'abort(403') !== false) {
                            $changed = true;
                            $i = $end;
                            continue;
                        }
                    }
                }
            }

            // protect12d guard store yatim (marker sudah ter-strip uninstall
            // lama, assignment + blok if abort tertinggal di ApiController).
            if ($key === 'protect12d'
                && $relPath === 'app/Http/Controllers/Admin/ApiController.php'
                && preg_match('/^\s*\$targetUserId\s*=/', $line)) {
                $scan = $i + 1;
                while ($scan < $total && trim($lines[$scan]) === '') $scan++;
                if ($scan < $total && preg_match('/^\s*if\s*\(\$targetUserId\s*===\s*1/', $lines[$scan])) {
                    $end = $this->braceBlockEnd($lines, $scan);
                    if ($end !== null) {
                        $inner = implode("\n", array_slice($lines, $scan, $end - $scan + 1));
                        if (strpos($inner, 'Tidak bisa membuat API key atas nama User ID 1') !== false) {
                            $changed = true;
                            $i = $end;
                            continue;
                        }
                    }
                }
            }

            // protect2: section guard update dibuang sampai separator.
            if ($key === 'protect2' && strpos($line, 'FITUR TAMBAHAN: Proteksi ubah data penting') !== false) {
                $end = null;
                for ($j = $i + 1; $j < $total; $j++) {
                    if (preg_match('/^\s*\/\/\s*=+\s*$/', $lines[$j])) { $end = $j; break; }
                }
                if ($end !== null) {
                    $changed = true;
                    $i = $end;
                    continue;
                }
            }

            // protect2: komentar guard + blok if sesudahnya.
            if ($key === 'protect2'
                && (strpos($line, 'FITUR TAMBAHAN: Proteksi hapus user') !== false
                    || strpos($line, 'Jika bukan admin ID 1, tampilkan list kosong') !== false
                    || strpos($line, 'Hanya admin ID 1 yang bisa akses halaman view user') !== false)) {
                $scan = $i + 1;
                while ($scan < $total && trim($lines[$scan]) === '') $scan++;
                if ($scan < $total && preg_match('/^\s*if\s*\(/', $lines[$scan])) {
                    $end = $this->braceBlockEnd($lines, $scan);
                    if ($end !== null) {
                        $changed = true;
                        $i = $end;
                        if ($i + 1 < $total && preg_match('/^\s*\/\/\s*=+\s*$/', $lines[$i + 1])) $i++;
                        continue;
                    }
                }
            }

            // protect2: blok if guard polos di UserController.
            if ($key === 'protect2'
                && (preg_match('/^\s*if\s*\(\(int\)\s*\$request->user\(\)->id\s*!==\s*1\)\s*\{/', $line)
                    || preg_match('/^\s*if\s*\(\$user->root_admin\s*&&\s*\(int\)\s*\$request->user\(\)->id\s*!==\s*1\)\s*\{/', $line))) {
                $end = $this->braceBlockEnd($lines, $i);
                if ($end !== null) {
                    $changed = true;
                    $i = $end;
                    continue;
                }
            }

            // protect10/protect11: elemen guard di daftar server Blade.
            if (in_array($key, ['protect10', 'protect11'], true)
                && preg_match('/^\s*@if\(\(int\)\s*auth\(\)->user\(\)\??->id\s*(===|!==)\s*1\)\s*$/', $line, $bm)) {
                $depth = 1;
                $elseAt = null;
                $endAt = null;
                for ($j = $i + 1; $j < $total; $j++) {
                    if (preg_match('/^\s*@if\b/', $lines[$j])) $depth++;
                    if ($depth === 1 && preg_match('/^\s*@else\s*$/', $lines[$j])) $elseAt = $j;
                    if (preg_match('/^\s*@endif\b/', $lines[$j])) {
                        $depth--;
                        if ($depth === 0) { $endAt = $j; break; }
                    }
                }
                if ($endAt !== null) {
                    $inner = implode("\n", array_slice($lines, $i + 1, $endAt - $i - 1));
                    if ($bm[1] === '===' && strpos($inner, 'admin.servers.view') !== false && $elseAt !== null) {
                        // Pertahankan tombol Manage, buang label Protected.
                        for ($j = $i + 1; $j < $elseAt; $j++) $out[] = $lines[$j];
                        $changed = true;
                        $i = $endAt;
                        continue;
                    }
                    if ($bm[1] === '!==' && (strpos($inner, 'Security Protection Active') !== false
                        || strpos($inner, 'SERVER MANAGEMENT LOCKED') !== false
                        || strpos($inner, 'ACCESS_CONTROL.SYS') !== false
                        || strpos($inner, '/admin/servers/view/') !== false)) {
                        $changed = true;
                        $i = $endAt;
                        continue;
                    }
                }
            }

            $out[] = $line;
        }

        if (!$changed) return false;
        // Import Auth protect9 dibuang bila sudah tidak dipakai, agar
        // file kembali seperti panel resmi.
        if ($key === 'protect9' && strpos(implode("\n", $out), 'Auth::') === false) {
            $out = array_values(array_filter($out, function ($l) {
                return trim($l) !== 'use Illuminate\\Support\\Facades\\Auth;';
            }));
        }
        return $this->writePanelFile($targetFile, implode("\n", $out));
    }

    /**
     * Buang blok guard berdasarkan marker. Uninstall fitur selalu hapus
     * blok langsung, tidak pernah restore dari backup.
     */
    private function stripMarkerLines(string $targetFile, array $markers): bool
    {
        if (!File::exists($targetFile)) return false;

        try {
            $lines = preg_split("/\r?\n/", File::get($targetFile));
        } catch (\Exception $e) {
            return false;
        }

        $out = [];
        $changed = false;
        $total = count($lines);

        $orphanClasses = [];
        if (in_array('BRANDING_JHONALEY', $markers, true)) $orphanClasses[] = 'jhonaley-footer';
        if (in_array('WELCOME_JHONALEY', $markers, true)) $orphanClasses[] = 'jhonaley-welcome';
        if (!empty($orphanClasses)) {
            $kept = [];
            for ($i = 0; $i < $total; $i++) {
                $line = $lines[$i];
                $isOrphanDiv = false;
                foreach ($orphanClasses as $cls) {
                    if (strpos($line, '<div class="' . $cls . '">') !== false
                        || strpos($line, "id=\"" . $cls . "-banner\"") !== false) {
                        $isOrphanDiv = true;
                        break;
                    }
                }
                if ($isOrphanDiv) {
                    $changed = true;
                    $depth = 0;
                    for ($j = $i; $j < $total; $j++) {
                        $depth += substr_count($lines[$j], '<div') - substr_count($lines[$j], '</div>');
                        if ($depth <= 0) { $i = $j; break; }
                        if ($j === $total - 1) { $i = $j; }
                    }
                    continue;
                }
                if (in_array('WELCOME_JHONALEY', $markers, true) && preg_match('/^\s*<script>\s*$/', $line)) {
                    $scriptEnd = null;
                    $scriptHit = false;
                    for ($j = $i + 1; $j < $total; $j++) {
                        if (strpos($lines[$j], 'jhonaley-welcome-banner') !== false) $scriptHit = true;
                        if (strpos($lines[$j], '</script>') !== false) { $scriptEnd = $j; break; }
                    }
                    if ($scriptHit && $scriptEnd !== null) {
                        $changed = true;
                        $i = $scriptEnd;
                        continue;
                    }
                }
                if (preg_match('/^\s*<style>\s*$/', $line)) {
                    $styleEnd = null;
                    $styleHit = false;
                    for ($j = $i + 1; $j < $total; $j++) {
                        foreach ($orphanClasses as $cls) {
                            if (strpos($lines[$j], '.' . $cls) !== false) $styleHit = true;
                        }
                        if (strpos($lines[$j], '</style>') !== false) { $styleEnd = $j; break; }
                    }
                    if ($styleHit && $styleEnd !== null) {
                        $changed = true;
                        $i = $styleEnd;
                        continue;
                    }
                }
                $kept[] = $line;
            }
            $lines = $kept;
            $total = count($lines);
        }

        for ($i = 0; $i < $total; $i++) {
            $line = $lines[$i];
            $hit = false;
            foreach ($markers as $m) {
                if ($m !== '' && strpos($line, $m) !== false) { $hit = true; break; }
            }

            if (!$hit) { $out[] = $line; continue; }

            $changed = true;
            $next = $i + 1;

            // Blok bertanda *_START .. *_END (branding/welcome/banner):
            // buang seluruh blok, bukan hanya baris markernya.
            if (preg_match('/([A-Z][A-Z0-9_]*)_START\b/', $line, $bm)) {
                $endMarker = $bm[1] . '_END';
                $endAt = null;
                for ($j = $i + 1; $j < $total; $j++) {
                    if (strpos($lines[$j], $endMarker) !== false) { $endAt = $j; break; }
                }
                if ($endAt !== null) { $i = $endAt; continue; }
                for ($j = $i + 1; $j < $total; $j++) {
                    if (strpos($lines[$j], '</body>') !== false || strpos($lines[$j], '</html>') !== false) {
                        $i = $j - 1;
                        break;
                    }
                    if ($j === $total - 1) { $i = $j; }
                }
                continue;
            }
            if (preg_match('/([A-Z][A-Z0-9_]*)_END\b/', $line)) {
                continue;
            }

            // Marker di dalam pembungkus sidebar @if ... <li>menu</li> @endif:
            // @if sudah terlanjur masuk $out. Lepas @if/@endif-nya saja,
            // isi menu dipertahankan agar menu tampil lagi. Hanya untuk
            // isi menu (<li) tanpa abort/throw, bukan guard controller.
            $prevIdx = null;
            for ($k = count($out) - 1; $k >= 0; $k--) {
                if (trim($out[$k]) !== '') { $prevIdx = $k; break; }
            }
            if ($prevIdx !== null && preg_match('/^\s*@if\b/', $out[$prevIdx])) {
                $depth = 1;
                $inner = [];
                $endAt = null;
                for ($j = $i + 1; $j < $total; $j++) {
                    if (preg_match('/^\s*@if\b/', $lines[$j])) $depth++;
                    if (preg_match('/^\s*@endif\b/', $lines[$j])) {
                        $depth--;
                        if ($depth === 0) { $endAt = $j; break; }
                    }
                    $inner[] = $lines[$j];
                }
                $innerText = implode("\n", $inner);
                if ($endAt !== null && strpos($innerText, '<li') !== false
                    && strpos($innerText, 'abort(') === false && strpos($innerText, 'throw ') === false) {
                    array_splice($out, $prevIdx, 1);
                    foreach ($inner as $innerLine) {
                        $innerHit = false;
                        foreach ($markers as $m) {
                            if ($m !== '' && strpos($innerLine, $m) !== false) { $innerHit = true; break; }
                        }
                        if (!$innerHit) $out[] = $innerLine;
                    }
                    $i = $endAt;
                    continue;
                }
            }

            // Protect14 menulis marker method lalu marker guard. Lewati semua
            // komentar marker berurutan sebelum membaca awal blok sebenarnya.
            while ($next < $total) {
                $nextIsMarker = false;
                foreach ($markers as $m) {
                    if ($m !== '' && strpos($lines[$next], $m) !== false) { $nextIsMarker = true; break; }
                }
                if (!$nextIsMarker) break;
                $next++;
            }
            $afterMarker = $next;

            // Guard multi-statement: marker, komentar, assignment user,
            // lalu blok if/try. Buang semuanya, bukan marker saja, agar
            // guard tidak tertinggal dan uninstall tidak gagal.
            $scan = $next;
            $preambleVars = [];
            while ($scan < $total) {
                $t = trim($lines[$scan]);
                if ($t === '' || preg_match('#^//#', $t)) { $scan++; continue; }
                if (preg_match('/^\$(\w+)\s*=\s*(.+);$/', $t, $am)
                    && (strpos($am[2], 'Auth::user()') !== false
                        || strpos($am[2], 'request()->user()') !== false
                        || strpos($am[2], '$request->user()') !== false
                        || in_array($am[1], ['allowed', '__actorId', 'authUser', 'user', '__jhUser', 'targetUserId'], true))) {
                    $preambleVars[] = $am[1];
                    $scan++;
                    continue;
                }
                break;
            }
            if (!empty($preambleVars) && $scan < $total
                && preg_match('/^\s*(if\b|try\b)/', $lines[$scan])) {
                $end = $this->braceBlockEnd($lines, $scan);
                if ($end !== null) {
                    while (true) {
                        $look = $end + 1;
                        while ($look < $total && trim($lines[$look]) === '') $look++;
                        if ($look >= $total || !preg_match('/^\s*if\s*\(/', $lines[$look])) break;
                        $refsVar = false;
                        foreach ($preambleVars as $v) {
                            if (strpos($lines[$look], '$' . $v) !== false) { $refsVar = true; break; }
                        }
                        if (!$refsVar) break;
                        $nextEnd = $this->braceBlockEnd($lines, $look);
                        if ($nextEnd === null) break;
                        $end = $nextEnd;
                    }
                    $i = $end;
                    continue;
                }
            }
            // Komentar // sesudah marker yang langsung diikuti blok guard
            // ikut dibuang; bila tidak ada blok, komentar dipertahankan.
            $scan = $next;
            while ($scan < $total && preg_match('#^\s*//#', $lines[$scan])) $scan++;
            if ($scan > $next && $scan < $total
                && preg_match('/^\s*(if\b|try\b|(public|protected|private)\s+(static\s+)?function\b|@if\b|@php\b)/', $lines[$scan])) {
                $next = $scan;
            } else {
                $next = $afterMarker;
            }

            // Wrapper Blade: buang @if/@endif terluar tetapi pertahankan isi
            // menu, sehingga uninstall benar-benar menampilkan menu kembali.
            if (preg_match('/^\s*@if\b/', $lines[$next] ?? '')) {
                $depth = 1;
                for ($j = $next + 1; $j < $total; $j++) {
                    if (preg_match('/^\s*@if\b/', $lines[$j])) $depth++;
                    if (preg_match('/^\s*@endif\b/', $lines[$j])) {
                        $depth--;
                        if ($depth === 0) { $i = $j; break; }
                    }
                    $out[] = $lines[$j];
                }
                continue;
            }

            // Blok @php milik filter Blade API key dibuang seluruhnya.
            if (preg_match('/^\s*@php\b/', $lines[$next] ?? '')) {
                for ($j = $next + 1; $j < $total; $j++) {
                    if (preg_match('/^\s*@endphp\b/', $lines[$j])) { $i = $j; break; }
                }
                continue;
            }

            // Guard controller/service/model berupa if, try, atau method
            // booted(). Hapus satu blok lengkap dengan menghitung kurung kurawal.
            if (preg_match('/^\s*(if\b|try\b|(public|protected|private)\s+(static\s+)?function\b)/', $lines[$next] ?? '')) {
                $depth = 0;
                $seenBrace = false;
                for ($j = $next; $j < $total; $j++) {
                    $depth += substr_count($lines[$j], '{') - substr_count($lines[$j], '}');
                    if (strpos($lines[$j], '{') !== false) $seenBrace = true;
                    if ($seenBrace && $depth <= 0) { $i = $j; break; }
                }
                continue;
            }

            $i = $afterMarker - 1;
        }

        if (!$changed) return false;

        return $this->writePanelFile($targetFile, implode("\n", $out));
    }

    /**
     * Cari semua file panel yang masih mengandung marker proteksi ini lalu bersihkan.
     */
    private function purgeMarkers(array $markers): int
    {
        if (empty($markers)) return 0;

        $dirs = [
            'app',
            'resources/views',
            'routes',
        ];

        $cleaned = 0;
        foreach ($dirs as $relDir) {
            $base = $this->panelDir . '/' . $relDir;
            if (!is_dir($base)) continue;

            try {
                $it = new \RecursiveIteratorIterator(new \RecursiveDirectoryIterator($base, \FilesystemIterator::SKIP_DOTS));
            } catch (\Exception $e) {
                continue;
            }

            foreach ($it as $file) {
                if (!$file->isFile()) continue;
                $path = $file->getPathname();
                if (strpos($path, '.bak_') !== false) continue;
                if (substr($path, -4) !== '.php') continue;

                $content = @file_get_contents($path);
                if ($content === false) continue;

                $hit = false;
                foreach ($markers as $m) {
                    if (strpos($content, $m) !== false) { $hit = true; break; }
                }
                if (!$hit) continue;

                $done = $this->stripMarkerLines($path, $markers);
                if ($done) $cleaned++;
            }
        }

        return $cleaned;
    }

    /**
     * Uninstall satu proteksi dengan menghapus bloknya langsung.
     * Mengembalikan ['restored','errors','name']
     */
    private function restoreProtection(string $key, array &$config): array
    {
        $prot = $config['protections'][$key];
        $filesToRestore = [$prot['target_file']];
        if (!empty($prot['extra_files'])) {
            $filesToRestore = array_merge($filesToRestore, $prot['extra_files']);
        }

        // Config lama di server mungkin belum memiliki extra_files. Daftar ini
        // memastikan seluruh file yang disentuh suatu modul ikut dipulihkan.
        $ownedFiles = [
            'protect1' => [
                'app/Models/Server.php',
                'app/Http/Controllers/Api/Application/Servers/ServerController.php',
            ],
            'protect2' => ['resources/views/admin/users/index.blade.php'],
            'protect3' => ['app/Http/Controllers/Api/Application/Locations/LocationController.php'],
            'protect6' => [
                'app/Http/Controllers/Admin/Settings/MailController.php',
                'app/Http/Controllers/Admin/Settings/AdvancedController.php',
            ],
            'protect7' => ['app/Http/Controllers/Api/Client/Servers/FileUploadController.php'],
            'protect8' => ['app/Http/Controllers/Api/Client/ServerController.php'],
            'protect10' => [
                'resources/views/admin/servers/index.blade.php',
                'resources/views/admin/servers/view/index.blade.php',
                'app/Http/Controllers/Admin/Servers/ServerController.php',
            ],
            'protect11' => [
                'resources/views/admin/servers/index.blade.php',
                'resources/views/admin/servers/view/index.blade.php',
                'app/Http/Controllers/Admin/Servers/ServerController.php',
            ],
            'protect5a' => [
                'app/Http/Controllers/Admin/Nests/EggController.php',
                'resources/views/partials/admin/sidebar.blade.php',
                'resources/views/layouts/admin.blade.php',
                'resources/views/layouts/app.blade.php',
            ],
            'protect5b' => [
                'resources/views/layouts/app.blade.php',
                'resources/views/layouts/master.blade.php',
                'resources/views/layouts/auth.blade.php',
                'resources/views/templates/wrapper.blade.php',
            ],
            'protect5c' => [
                'resources/views/layouts/master.blade.php',
                'resources/views/templates/wrapper.blade.php',
            ],
            'protect12a' => [
                'app/Http/Controllers/Admin/Nodes/NodeViewController.php',
                'resources/views/layouts/admin.blade.php',
                'resources/views/partials/admin/sidebar.blade.php',
            ],
            'protect12c' => ['app/Http/Kernel.php'],
            'protect12d' => ['resources/views/admin/api/index.blade.php'],
            'protect12e' => [
                'resources/views/layouts/admin.blade.php',
                'resources/views/partials/admin/sidebar.blade.php',
            ],
            'protect13a' => [
                'resources/views/partials/admin/sidebar.blade.php',
                'resources/views/layouts/app.blade.php',
            ],
            'protect14' => [
                'app/Http/Controllers/Api/Application/Users/UserController.php',
                'app/Http/Controllers/Api/Client/Users/UserController.php',
                'app/Services/Users/UserCreationService.php',
                'app/Services/Users/UserUpdateService.php',
                'app/Services/Users/UserDeletionService.php',
                'app/Models/User.php',
            ],
        ];
        if (!empty($ownedFiles[$key])) {
            $filesToRestore = array_merge($filesToRestore, $ownedFiles[$key]);
        }

        // protect4 memasang guard sibling ke semua controller Nodes.
        if ($key === 'protect4') {
            $nodeControllers = glob($this->panelDir . '/app/Http/Controllers/Admin/Nodes/*Controller.php') ?: [];
            foreach ($nodeControllers as $nodeController) {
                $filesToRestore[] = ltrim(str_replace($this->panelDir, '', $nodeController), '/');
            }
        }

        // protect12c memodifikasi semua Form Request user yang tersedia.
        if ($key === 'protect12c') {
            $formRequests = glob($this->panelDir . '/app/Http/Requests/Api/Application/Users/*.php') ?: [];
            foreach ($formRequests as $formRequest) {
                $filesToRestore[] = ltrim(str_replace($this->panelDir, '', $formRequest), '/');
            }
        }
        $filesToRestore = array_values(array_unique($filesToRestore));

        $restoredCount = 0;
        $errors = [];
        $featureMarkers = $this->markersFor($key, $prot);

        foreach ($filesToRestore as $relPath) {
            $targetFile = $this->panelDir . '/' . $relPath;
            $fileMarkers = $this->markersForFile($key, $relPath, $featureMarkers);
            $beforeContent = File::exists($targetFile) ? File::get($targetFile) : null;
            try {
                // Hapus blok fitur ini langsung. Tidak restore dari backup,
                // agar fitur lain dan perubahan panel tidak ikut tertimpa.
                // Guard modul lama tidak selalu nempel marker (file utuh
                // ditimpa / guard multi-statement), jadi bersihkan juga
                // signature guard yang dikenal untuk fitur ini.
                $cleanedKnown = $this->stripKnownGuards($key, $relPath, $targetFile);
                $cleanedMarker = !empty($fileMarkers) && $this->stripMarkerLines($targetFile, $fileMarkers);
                // Blade daftar server yang tertinggal sesudah uninstall
                // protect10/11 jangan sampai error 500 saat pencarian:
                // relasi kosong dan value filter dibuat aman.
                if (in_array($key, ['protect10', 'protect11'], true)
                    && $relPath === 'resources/views/admin/servers/index.blade.php'
                    && File::exists($targetFile)) {
                    $blade = File::get($targetFile);
                    $fixedBlade = str_replace(
                        [
                            'name="query"',
                            'value="{{ request()->input(\'query\') }}"',
                            'value="{{ request()->input(\'filter.*\') }}"',
                            '$servers->appends([\'query\' => Request::input(\'query\')])->render()',
                            '$server->user->username',
                            '$server->node->name',
                            '$server->allocation->alias',
                            '$server->allocation->port',
                            'auth()->user()->id',
                        ],
                        [
                            'name="filter[*]"',
                            'value="{{ is_string(request()->input(\'filter.*\')) ? request()->input(\'filter.*\') : \'\' }}"',
                            'value="{{ is_string(request()->input(\'filter.*\')) ? request()->input(\'filter.*\') : \'\' }}"',
                            '$servers->withQueryString()->render()',
                            '$server->user?->username',
                            '$server->node?->name',
                            '$server->allocation?->alias',
                            '$server->allocation?->port',
                            'auth()->user()?->id',
                        ],
                        $blade
                    );
                    if ($fixedBlade !== $blade && $this->writePanelFile($targetFile, $fixedBlade)) {
                        $cleanedKnown = true;
                    }
                }
                // Blade Application API yang tertinggal sesudah uninstall
                // protect12d jangan sampai 500: owner key kosong, token
                // tidak bisa didekripsi, dan Auth kosong dibuat aman.
                if ($key === 'protect12d'
                    && $relPath === 'resources/views/admin/api/index.blade.php'
                    && File::exists($targetFile)) {
                    $blade = File::get($targetFile);
                    $fixedBlade = str_replace(
                        [
                            '<a href="{{ route(\'admin.users.view\', $key->user->id) }}">{{ $key->user->username }}</a>',
                            '@if (Auth::user()->is($key->user))',
                            '$__currentUserId = (int) Auth::user()->id;',
                            '$key->user->username',
                        ],
                        [
                            '@if($key->user)<a href="{{ route(\'admin.users.view\', $key->user->id) }}">{{ $key->user->username }}</a>@else &mdash; @endif',
                            '@if (Auth::user() && $key->user && Auth::user()->is($key->user))',
                            '$__currentUserId = (int) (Auth::user()?->id ?? 0);',
                            '$key->user?->username',
                        ],
                        $blade
                    );
                    if (strpos($fixedBlade, 'rescue(') === false) {
                        $fixedBlade = str_replace(
                            'decrypt($key->token)',
                            "rescue(fn () => decrypt($key->token), '****')",
                            $fixedBlade
                        );
                    }
                    if ($fixedBlade !== $blade && $this->writePanelFile($targetFile, $fixedBlade)) {
                        $cleanedKnown = true;
                    }
                }
                if (($cleanedKnown || $cleanedMarker) && $beforeContent !== null && File::exists($targetFile)) {
                    $afterContent = File::get($targetFile);
                    if ($afterContent !== $beforeContent) {
                        $invalid = $this->uninstallResultValid($relPath, $beforeContent, $afterContent);
                        if ($invalid !== null) {
                            $this->writePanelFile($targetFile, $beforeContent);
                            $errors[] = $relPath . ': hasil uninstall ' . $invalid . ', file dikembalikan seperti semula';
                            $cleanedKnown = false;
                            $cleanedMarker = false;
                        }
                    }
                }
                if ($cleanedKnown || $cleanedMarker) {
                    $restoredCount++;
                }
            } catch (\Exception $e) {
                $errors[] = $relPath . ': ' . $e->getMessage();
            }
        }

        // Jangan scan seluruh panel saat uninstall. Marker umum dipakai banyak
        // fitur dan sebelumnya dapat ikut merestore controller Protect Manager,
        // yang menyebabkan 500 di tengah request bulk uninstall.

        // Middleware hanya milik protect12c; protect14 tidak menyentuhnya.
        // Kernel.php ikut dibersihkan dari daftar file protect12c di atas.
        if ($key === 'protect12c') {
            $kernelFile = $this->panelDir . '/app/Http/Kernel.php';
            $kernelContent = File::exists($kernelFile) ? File::get($kernelFile) : '';
            foreach (['ProtectAdminUser.php', 'ProtectAdminOneApi.php'] as $middlewareName) {
                $mw = $this->panelDir . '/app/Http/Middleware/' . $middlewareName;
                if (!File::exists($mw)) continue;
                $className = substr($middlewareName, 0, -4);
                if (strpos($kernelContent, $className) !== false) {
                    $errors[] = 'app/Http/Kernel.php: masih merujuk ' . $className . ', middleware tidak dihapus agar panel tidak error 500';
                    continue;
                }
                exec(sprintf('sudo -n /usr/local/sbin/pterodactyl-protect-runner remove %s 2>&1', escapeshellarg($mw)));
                if (File::exists($mw)) { @unlink($mw); }
            }
        }

        // Hapus stamp penanda terinstall
        $stamp = $this->stampFile($key);
        if (File::exists($stamp)) {
            exec(sprintf('sudo -n /usr/local/sbin/pterodactyl-protect-runner remove %s 2>&1', escapeshellarg($stamp)));
            if (File::exists($stamp)) { @unlink($stamp); }
        }

        $config['protections'][$key]['enabled'] = false;

        // Jangan laporkan sukses palsu. Jika marker masih ada, pengguna perlu
        // melihat file mana yang gagal dipulihkan daripada status tetap Aktif.
        if ($this->checkInstalled($key, $prot)) {
            $errors[] = 'marker proteksi masih tersisa setelah blok dihapus';
        }

        return ['restored' => $restoredCount, 'errors' => $errors, 'name' => $prot['name'] ?? $key];
    }

    /**
     * Fix permissions pada layout files setelah restore.
     */
    private function fixLayoutPermissions(): void
    {
        $layoutFiles = [
            $this->panelDir . '/resources/views/layouts/admin.blade.php',
            $this->panelDir . '/resources/views/layouts/app.blade.php',
            $this->panelDir . '/resources/views/layouts/master.blade.php',
        ];
        foreach ($layoutFiles as $lf) {
            if (File::exists($lf)) {
                exec(sprintf('sudo -n /usr/local/sbin/pterodactyl-protect-runner permissions %s 2>&1', escapeshellarg($lf)));
            }
        }
    }

    /**
     * Update konfigurasi (nama brand, teks, dll)
     */
    public function updateConfig(Request $request)
    {
        $this->authorizeAccess();
        $config = $this->getConfig();

        // Konfigurasi bebas diubah; fitur branding/banner yang aktif akan otomatis di-apply ulang di bawah.
        $stringFields = ['brand_name', 'brand_text', 'contact_telegram', 'contact_telegram_2', 'brand_label', 'bot_link', 'welcome_title', 'welcome_message', 'panel_title', 'deny_msg_admin', 'deny_msg_server', 'deny_msg_file', 'deny_msg_modify'];
        foreach ($stringFields as $field) {
            if (!$request->has($field)) continue;
            $value = $request->input($field);
            if ($value === null) $value = '';
            if (!is_string($value)) {
                return redirect()->route('admin.protect-manager')->with('error', '❌ Nilai konfigurasi tidak valid: ' . $field);
            }
            $config[$field] = $value;
        }

        foreach (['protection_names' => 'name', 'protection_descriptions' => 'description'] as $input => $field) {
            if (!$request->has($input)) continue;
            $values = $request->input($input);
            if (!is_array($values)) {
                return redirect()->route('admin.protect-manager')->with('error', '❌ Nilai konfigurasi tidak valid: ' . $input);
            }
            foreach ($values as $key => $value) {
                if (!isset($config['protections'][$key])) continue;
                if (!is_string($value)) {
                    return redirect()->route('admin.protect-manager')->with('error', '❌ Nilai konfigurasi tidak valid: ' . $input . '.' . $key);
                }
                $config['protections'][$key][$field] = $value;
            }
        }

        $this->saveConfig($config);

        $messages = ['✅ Konfigurasi berhasil diupdate!'];
        $outputBlocks = [];

        // Re-apply hanya fitur tampilan (branding & welcome banner) yang memang terinstall.
        foreach (['protect5b' => 'Branding footer', 'protect5c' => 'Welcome banner'] as $reapplyKey => $reapplyLabel) {
            if (!isset($config['protections'][$reapplyKey]) || !$this->checkInstalled($reapplyKey, $config['protections'][$reapplyKey])) {
                continue;
            }

            $scriptFilename = 'installprotect.sh';
            $scriptFile = $this->scriptsDir . '/' . $scriptFilename;

            if (!$this->ensureScriptExists($scriptFilename)) {
                continue;
            }

            [$output, $returnVar] = $this->runProtectedScript($scriptFile, $config, $reapplyKey);

            if ($returnVar === 0) {
                $config['protections'][$reapplyKey]['enabled'] = true;
                $this->saveConfig($config);
                $this->ensureProtectManagerSidebar();
                $messages[] = '🔄 ' . $reapplyLabel . ' otomatis diterapkan ulang dengan konfigurasi baru.';
            } else {
                $messages[] = '⚠️ Gagal re-apply ' . $reapplyLabel . '. Cek output di bawah.';
            }

            $outputText = $this->normalizeOutput($output, 80, 8000);
            if ($outputText !== '') {
                $outputBlocks[] = '[' . $reapplyKey . ']' . "\n" . $outputText;
            }
        }

        $redirect = redirect()->route('admin.protect-manager')->with('success', implode("\n", $messages));

        if (!empty($outputBlocks)) {
            $redirect = $redirect->with('output', trim(implode("\n\n", $outputBlocks)));
        }

        return $redirect;
    }

    // (uploadScript dihapus — script proteksi diunduh otomatis dari GitHub jika belum ada)



    /**
     * Install semua proteksi yang dicentang
     */
    public function bulkInstall(Request $request)
    {
        $this->authorizeAccess();
        $config = $this->getConfig();
        $selected = $this->normalizeSelected($request->input('selected_protections', []), $config);

        if ($selected === null) {
            return redirect()->route('admin.protect-manager')->with('error', '❌ Pilihan proteksi tidak valid.');
        }
        if (empty($selected)) {
            return redirect()->route('admin.protect-manager')->with('error', '❌ Tidak ada proteksi yang dipilih.');
        }

        // protect10 & protect11 adalah dua versi fitur yang sama di file
        // yang sama; jangan pasang keduanya. Yang dipilih terakhir menang.
        $conflictNote = null;
        if (in_array('protect10', $selected, true) && in_array('protect11', $selected, true)) {
            $keep = array_search('protect10', $selected, true) > array_search('protect11', $selected, true) ? 'protect10' : 'protect11';
            $drop = $keep === 'protect10' ? 'protect11' : 'protect10';
            $selected = array_values(array_diff($selected, [$drop]));
            $conflictNote = '⚠️ ' . ($config['protections'][$drop]['name'] ?? $drop) . ' dilewati: tidak bisa bersamaan dengan ' . ($config['protections'][$keep]['name'] ?? $keep) . '.';
        }

        $validSelected = [];
        $warnings = [];

        foreach ($selected as $key) {
            if (!isset($config['protections'][$key])) {
                continue;
            }

            $scriptFilename = 'installprotect.sh';

            if (!$this->ensureScriptExists($scriptFilename)) {
                $warnings[] = "⚠️ {$config['protections'][$key]['name']}: Script tidak ditemukan di server maupun GitHub";
                continue;
            }

            $validSelected[] = $key;
        }

        if (empty($validSelected)) {
            return redirect()->route('admin.protect-manager')->with('error', implode("\n", $warnings ?: ['❌ Tidak ada script valid untuk diinstall.']));
        }

        // Jalankan sinkron satu per satu (seperti single install) agar tidak silent-fail
        $results = [];
        $allOutput = [];
        $failed = false;

        foreach ($validSelected as $key) {
            $scriptFile = $this->scriptsDir . '/installprotect.sh';

            try {
                [$output, $returnVar] = $this->runProtectedScript($scriptFile, $config, $key);

                if ($returnVar === 0 && !$this->checkInstalled($key, $config['protections'][$key])) {
                    $returnVar = 1;
                    $allOutput[] = '[' . $key . '] Marker proteksi tidak ditemukan sesudah install, dianggap gagal.';
                }
                if ($returnVar === 0) {
                    $config['protections'][$key]['enabled'] = true;
                    $this->writeInstallStamp($key);
                    $results[] = '✅ ' . ($config['protections'][$key]['name'] ?? $key) . ': Berhasil';
                } else {
                    $failed = true;
                    $config['protections'][$key]['enabled'] = false;
                    $results[] = '❌ ' . ($config['protections'][$key]['name'] ?? $key) . ': Gagal';
                }

                $outputText = $this->normalizeOutput($output, 40, 3000);
                if ($outputText !== '') {
                    $allOutput[] = '[' . $key . '] ' . $outputText;
                }
            } catch (\Exception $e) {
                $failed = true;
                $results[] = '❌ ' . ($config['protections'][$key]['name'] ?? $key) . ': ' . $e->getMessage();
            }
        }

        $this->saveConfig($config);
        $this->ensureProtectManagerSidebar();
        $this->queueLaravelCacheClear();

        if ($conflictNote !== null) $warnings[] = $conflictNote;
        $allResults = array_merge($results, $warnings);
        $combinedOutput = $this->normalizeOutput($allOutput, 80, 8000);

        $redirect = redirect()->route('admin.protect-manager')
            ->with($failed ? 'error' : 'success', implode("\n", $allResults));

        if ($combinedOutput !== '') {
            $redirect = $redirect->with('output', $combinedOutput);
        }

        return $redirect;
    }
}
PHPEOF

chmod 644 "$CONTROLLER_PATH"
echo "✅ Controller dibuat: $CONTROLLER_PATH"

# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
# BAGIAN 3: Buat View (Blade Template)
# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🎨 BAGIAN 3: Buat Blade View"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [ -f "$VIEW_PATH" ]; then
    cp "$VIEW_PATH" "${VIEW_PATH}.bak_${TIMESTAMP}"
fi

cat > "$VIEW_PATH" << 'VIEWEOF'
@extends('layouts.admin')

@section('title')
    Protect Manager
@endsection

@section('content-header')
    <h1>Protect Manager<small>Jhonaley Store &middot; Kelola proteksi panel Anda</small></h1>
    <ol class="breadcrumb">
        <li><a href="{{ route('admin.index') }}">Admin</a></li>
        <li class="active">Protect Manager</li>
    </ol>
@endsection

@section('content')
<style>
    :root {
        --pm-bg: #0b0b12;
        --pm-card: #15151f;
        --pm-card-2: #1a1a28;
        --pm-border: rgba(139, 92, 246, .28);
        --pm-border-soft: rgba(148, 163, 184, .16);
        --pm-accent: #8b5cf6;
        --pm-accent-2: #38bdf8;
        --pm-grad: linear-gradient(135deg, #7c3aed 0%, #6366f1 48%, #0ea5e9 100%);
        --pm-text: #f1f5f9;
        --pm-muted: #a1a1b5;
        --pm-green: #10b981;
        --pm-red: #ef4444;
        --pm-amber: #f59e0b;
    }
    .pm-wrap {
        max-width: 1200px; margin: 0 auto; color: var(--pm-text);
        background:
            radial-gradient(640px 300px at 12% -80px, rgba(124,58,237,.28), transparent 65%),
            radial-gradient(560px 280px at 92% -60px, rgba(14,165,233,.20), transparent 65%),
            var(--pm-bg);
        border: 1px solid var(--pm-border-soft); border-radius: 20px;
        padding: 20px; box-shadow: 0 18px 50px rgba(2,6,23,.45);
    }
    .pm-hero {
        background: linear-gradient(135deg, rgba(124,58,237,.22), rgba(15,15,26,.92) 46%, rgba(14,165,233,.18));
        border: 1px solid var(--pm-border); border-radius: 18px;
        padding: 24px 26px; margin-bottom: 18px;
        display: flex; align-items: center; justify-content: space-between;
        flex-wrap: wrap; gap: 18px; overflow: hidden; position: relative;
    }
    .pm-hero-main { display: flex; align-items: center; gap: 18px; min-width: 0; flex: 1 1 420px; }
    .pm-mascot-box {
        width: 92px; height: 92px; flex: 0 0 auto; display: grid; place-items: center;
        background: rgba(21,21,31,.88); border: 1px solid var(--pm-border);
        border-radius: 24px; box-shadow: 0 0 0 1px rgba(56,189,248,.12), 0 14px 34px rgba(124,58,237,.35);
    }
    .pm-mascot { width: 82px; height: 78px; object-fit: contain; animation: pm-float 4.5s ease-in-out infinite; }
    @keyframes pm-float { 0%,100% { transform: translateY(0); } 50% { transform: translateY(-6px); } }
    .pm-brand { color: #c4b5fd; font-size: 11px; font-weight: 800; letter-spacing: .18em; margin-bottom: 4px; }
    .pm-hero h2 { color: #fff; margin: 0 0 6px 0; font-size: 28px; font-weight: 800; letter-spacing: .01em; }
    .pm-hero p { color: var(--pm-muted); margin: 0; font-size: 14px; line-height: 1.55; max-width: 560px; }
    .pm-online {
        display: inline-flex; align-items: center; gap: 6px; margin-top: 10px;
        border: 1px solid rgba(16,185,129,.35); background: rgba(16,185,129,.12); color: #34d399;
        border-radius: 999px; padding: 3px 10px; font-size: 10px; font-weight: 800; letter-spacing: .12em;
    }
    .pm-online i { width: 7px; height: 7px; border-radius: 50%; background: var(--pm-green); box-shadow: 0 0 10px var(--pm-green); }
    .pm-stats { display: flex; gap: 10px; flex-wrap: wrap; }
    .pm-stat {
        background: rgba(11,11,18,.72); border: 1px solid var(--pm-border-soft);
        border-radius: 16px; padding: 12px 18px; text-align: center; min-width: 96px;
        backdrop-filter: blur(10px);
    }
    .pm-stat .num { font-size: 24px; font-weight: 800; color: #fff; line-height: 1.1; }
    .pm-stat .lbl { font-size: 10px; color: var(--pm-muted); text-transform: uppercase; letter-spacing: .12em; font-weight: 700; }
    .pm-stat.green .num { color: #34d399; }
    .pm-stat.slate .num { color: #a1a1b5; }
    .pm-toolbar {
        background: rgba(21,21,31,.88); border: 1px solid var(--pm-border-soft);
        border-radius: 16px; padding: 14px; margin-bottom: 16px;
        display: flex; align-items: center; gap: 10px; flex-wrap: wrap;
        position: sticky; top: 10px; z-index: 50;
        box-shadow: 0 12px 30px rgba(2,6,23,.45); backdrop-filter: blur(14px);
    }
    .pm-search {
        flex: 1; min-width: 200px; background: #0f0f18; border: 1px solid var(--pm-border-soft);
        color: var(--pm-text); border-radius: 12px; padding: 10px 14px 10px 38px; font-size: 14px;
        background-image: url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='14' height='14' fill='%23a1a1b5' viewBox='0 0 16 16'%3E%3Cpath d='M11.7 10.3l3.1 3.1-1.4 1.4-3.1-3.1a6 6 0 1 1 1.4-1.4zM6 11a5 5 0 1 0 0-10 5 5 0 0 0 0 10z'/%3E%3C/svg%3E");
        background-repeat: no-repeat; background-position: 13px center;
    }
    .pm-search:focus { border-color: var(--pm-accent); outline: none; box-shadow: 0 0 0 3px rgba(139,92,246,.22); }
    .pm-btn {
        border: 1px solid var(--pm-border-soft); border-radius: 12px; padding: 10px 16px;
        font-size: 13px; font-weight: 700; cursor: pointer; color: var(--pm-text); background: var(--pm-card-2);
        transition: transform .15s, box-shadow .15s, opacity .15s, border-color .15s;
    }
    .pm-btn:hover { transform: translateY(-1px); border-color: var(--pm-border); }
    .pm-btn:disabled { opacity: .42; cursor: not-allowed; transform: none; }
    .pm-btn-install { background: var(--pm-grad); border-color: transparent; color: #fff; box-shadow: 0 8px 22px rgba(99,102,241,.38); }
    .pm-btn-uninstall { background: linear-gradient(135deg, #dc2626, #ef4444); border-color: transparent; color: #fff; box-shadow: 0 8px 22px rgba(220,38,38,.30); }
    .pm-count { font-size: 12px; color: var(--pm-muted); font-weight: 600; }
    .pm-grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(320px, 1fr)); gap: 14px; }
    .pm-card {
        background: linear-gradient(160deg, var(--pm-card-2) 0%, var(--pm-card) 72%);
        border: 1px solid var(--pm-border-soft); border-radius: 18px; padding: 18px;
        cursor: pointer; position: relative; overflow: hidden;
        transition: border-color .2s, box-shadow .2s, transform .15s;
    }
    .pm-card::before {
        content: ''; position: absolute; left: 0; right: 0; top: 0; height: 3px;
        background: rgba(148,163,184,.28); transition: background .2s;
    }
    .pm-card.installed::before { background: linear-gradient(90deg, var(--pm-green), #34d399); }
    .pm-card:hover { border-color: var(--pm-border); transform: translateY(-2px); box-shadow: 0 14px 32px rgba(2,6,23,.52), 0 0 24px rgba(124,58,237,.14); }
    .pm-card.checked { border-color: var(--pm-accent); box-shadow: 0 0 0 2px rgba(139,92,246,.38), 0 14px 32px rgba(2,6,23,.52); }
    .pm-card.checked-to-remove { border-color: var(--pm-red); box-shadow: 0 0 0 2px rgba(239,68,68,.32), 0 14px 32px rgba(2,6,23,.52); }
    .pm-card-head { display: flex; align-items: flex-start; gap: 12px; }
    .pm-check { width: 20px; height: 20px; margin-top: 2px; cursor: pointer; flex-shrink: 0; accent-color: var(--pm-accent); }
    .pm-check.remove { accent-color: var(--pm-red); }
    .pm-title { color: var(--pm-text); font-size: 15px; font-weight: 700; margin-bottom: 4px; }
    .pm-desc { color: var(--pm-muted); font-size: 12.5px; line-height: 1.55; margin-bottom: 12px; min-height: 36px; }
    .pm-meta { display: flex; align-items: center; justify-content: space-between; gap: 8px; flex-wrap: wrap; }
    .pm-badge { padding: 3px 11px; border-radius: 999px; font-size: 11px; font-weight: 700; display: inline-flex; align-items: center; gap: 5px; }
    .pm-badge.on { background: rgba(16,185,129,.14); color: #34d399; border: 1px solid rgba(16,185,129,.38); }
    .pm-badge.off { background: rgba(161,161,181,.10); color: #a1a1b5; border: 1px solid rgba(161,161,181,.28); }
    .pm-key { color: #c4b5fd; font-size: 11px; font-family: monospace; background: rgba(11,11,18,.72); padding: 2px 8px; border-radius: 999px; border: 1px solid var(--pm-border-soft); }
    .pm-card-actions { margin-top: 12px; padding-top: 12px; border-top: 1px dashed rgba(139,92,246,.28); display: flex; justify-content: flex-end; }
    .pm-btn-sm { border: none; border-radius: 10px; padding: 7px 18px; font-size: 12px; font-weight: 700; cursor: pointer; color: #fff; transition: opacity .15s, transform .15s; }
    .pm-btn-sm:hover { opacity: .9; transform: translateY(-1px); }
    .pm-btn-sm.install { background: var(--pm-grad); box-shadow: 0 6px 16px rgba(99,102,241,.34); }
    .pm-btn-sm.uninstall { background: linear-gradient(135deg, #dc2626, #ef4444); }
    .pm-tabs { display: flex; gap: 8px; flex-wrap: wrap; margin-bottom: 16px; }
    .pm-tab-btn {
        background: var(--pm-card); border: 1px solid var(--pm-border-soft); color: var(--pm-muted);
        padding: 10px 22px; border-radius: 999px; cursor: pointer; font-size: 14px; font-weight: 700;
        transition: all .2s;
    }
    .pm-tab-btn.active { background: var(--pm-grad); border-color: transparent; color: #fff; box-shadow: 0 8px 22px rgba(99,102,241,.36); }
    .pm-tab-btn:hover { border-color: var(--pm-border); color: #fff; }
    .config-section {
        background: linear-gradient(160deg, var(--pm-card-2) 0%, var(--pm-card) 72%);
        border: 1px solid var(--pm-border-soft); border-radius: 18px; padding: 24px; margin-bottom: 16px;
    }
    .config-section h3 { color: #ddd6fe; margin: 0 0 20px 0; font-size: 17px; font-weight: 800; }
    .config-input {
        background: #0f0f18; border: 1px solid var(--pm-border-soft); color: var(--pm-text);
        border-radius: 12px; padding: 9px 12px; width: 100%; font-size: 14px; transition: border-color .2s, box-shadow .2s;
    }
    .config-input:focus { border-color: var(--pm-accent); outline: none; box-shadow: 0 0 0 3px rgba(139,92,246,.20); }
    .config-label { color: var(--pm-muted); font-size: 13px; font-weight: 600; margin-bottom: 5px; display: block; }
    .btn-save-config {
        background: var(--pm-grad); color: #fff; border: none; padding: 11px 28px; border-radius: 12px;
        font-size: 14px; font-weight: 800; cursor: pointer; box-shadow: 0 8px 22px rgba(99,102,241,.38); transition: transform .15s;
    }
    .btn-save-config:hover { transform: translateY(-1px); }
    .alert-custom { border-radius: 14px; padding: 15px 20px; margin-bottom: 16px; font-size: 14px; border: 1px solid var(--pm-border-soft); }
    .output-box {
        background: #0f0f18; border: 1px solid var(--pm-border-soft); border-radius: 14px; padding: 14px;
        color: var(--pm-muted); font-family: monospace; font-size: 12px; max-height: 220px;
        overflow-y: auto; white-space: pre-wrap; margin-bottom: 16px;
    }
    .editable-name, .editable-desc {
        background: transparent; border: 1px solid transparent; border-radius: 10px;
        padding: 6px 9px; width: 100%; transition: all .2s;
    }
    .editable-name { color: var(--pm-text); font-size: 14px; font-weight: 700; }
    .editable-desc { color: var(--pm-muted); font-size: 13px; }
    .editable-name:hover, .editable-name:focus, .editable-desc:hover, .editable-desc:focus {
        background: #0f0f18; border-color: var(--pm-border); outline: none;
    }
    .pm-empty {
        text-align: center; color: var(--pm-muted); padding: 42px 20px;
        border: 1px dashed var(--pm-border); border-radius: 18px; font-size: 14px; background: rgba(21,21,31,.72);
    }
    .pm-empty img { width: 72px; height: 68px; object-fit: contain; display: block; margin: 0 auto 10px; opacity: .92; }
    .pm-note {
        background: linear-gradient(135deg, rgba(56,189,248,.14), rgba(124,58,237,.12));
        border: 1px solid rgba(56,189,248,.34); border-radius: 16px; padding: 16px 20px;
        margin-bottom: 16px; display: flex; align-items: center; gap: 14px;
    }
    .pm-note img { width: 52px; height: 50px; object-fit: contain; flex: 0 0 auto; }
    @media (max-width: 640px) {
        .pm-wrap { padding: 12px; border-radius: 16px; }
        .pm-hero { padding: 18px; }
        .pm-hero-main { flex-basis: 100%; align-items: flex-start; }
        .pm-mascot-box { width: 72px; height: 72px; border-radius: 20px; }
        .pm-mascot { width: 64px; height: 60px; }
        .pm-hero h2 { font-size: 23px; }
        .pm-stats { width: 100%; }
        .pm-stat { flex: 1; min-width: 0; padding: 10px 6px; }
        .pm-grid { grid-template-columns: 1fr; }
        .pm-toolbar { top: 6px; }
        .pm-search { flex-basis: 100%; }
        .config-section { padding: 18px 14px; }
    }
    @media (prefers-reduced-motion: reduce) {
        .pm-mascot { animation: none; }
        .pm-card, .pm-btn, .pm-btn-sm, .btn-save-config { transition: none; }
    }
</style>

@php
    $totalProt = count($protections);
    $installedProt = collect($protections)->where('installed', true)->count();
    $notInstalledProt = $totalProt - $installedProt;
    $pmMascot = 'data:image/png;base64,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';
@endphp

<div class="pm-wrap">

{{-- Notifikasi --}}
@if(session('success'))
    <div class="alert alert-success alert-custom">{!! nl2br(e(session('success'))) !!}</div>
@endif
@if(session('error'))
    <div class="alert alert-danger alert-custom">{!! nl2br(e(session('error'))) !!}</div>
@endif
@if(session('output'))
    <div class="output-box">{{ session('output') }}</div>
@endif

{{-- Hero + Statistik --}}
<div class="pm-hero">
    <div class="pm-hero-main">
        <div class="pm-mascot-box"><img class="pm-mascot" src="{{ $pmMascot }}" alt="Maskot Jhonaley"></div>
        <div>
            <div class="pm-brand">JHONALEY STORE</div>
            <h2>Protect Manager</h2>
            <p>Centang fitur proteksi yang ingin diaktifkan, lalu klik <b>Terapkan</b>. Setiap fitur berdiri sendiri dan bisa dinyalakan/dimatikan satu per satu.</p>
            <span class="pm-online"><i></i>ONLINE</span>
        </div>
    </div>
    <div class="pm-stats">
        <div class="pm-stat"><div class="num">{{ $totalProt }}</div><div class="lbl">Total Fitur</div></div>
        <div class="pm-stat green"><div class="num">{{ $installedProt }}</div><div class="lbl">Aktif</div></div>
        <div class="pm-stat slate"><div class="num">{{ $notInstalledProt }}</div><div class="lbl">Nonaktif</div></div>
    </div>
</div>

{{-- Tab Navigation --}}
<div class="pm-tabs">
    <button class="pm-tab-btn active" onclick="showTab('protections', this)">Proteksi</button>
    <button class="pm-tab-btn" onclick="showTab('config', this)">Konfigurasi</button>
</div>

{{-- TAB: Proteksi --}}
<div id="tab-protections">
    <form id="bulkInstallForm" action="{{ route('admin.protect-manager.bulk-install') }}" method="POST">
        @csrf
    </form>
    <form id="bulkUninstallForm" action="{{ route('admin.protect-manager.bulk-uninstall') }}" method="POST" onsubmit="return confirm('Uninstall semua proteksi yang dicentang? Blok proteksi akan dihapus langsung.');">
        @csrf
    </form>

    {{-- Toolbar --}}
    <div class="pm-toolbar">
        <input type="text" id="pmSearch" class="pm-search" placeholder="Cari fitur proteksi..." oninput="filterCards(this.value)">
        <button type="button" class="pm-btn" id="btnSelectInactive" title="Centang semua yang belum terinstall">Pilih nonaktif</button>
        <button type="button" class="pm-btn" id="btnSelectActive" title="Centang semua yang sudah terinstall">Pilih aktif</button>
        <button type="button" class="pm-btn" id="btnClearSelection" title="Batalkan semua centang">Bersihkan</button>
        <span class="pm-count" id="pmSelectedInfo">0 dipilih</span>
        <button type="submit" form="bulkInstallForm" class="pm-btn pm-btn-install" id="btnBulkInstall" disabled>Terapkan (<span id="cntInstall">0</span>)</button>
        <button type="submit" form="bulkUninstallForm" class="pm-btn pm-btn-uninstall" id="btnBulkUninstall" disabled>Uninstall (<span id="cntUninstall">0</span>)</button>
    </div>

    {{-- Protection Cards --}}
    <div class="pm-grid" id="pmGrid">
        @foreach($protections as $key => $prot)
        <div class="pm-card {{ $prot['installed'] ? 'installed' : '' }}" data-name="{{ strtolower($prot['name'] . ' ' . $prot['description'] . ' ' . $key) }}" onclick="cardClicked(event, this)">
            <div class="pm-card-head">
                @if(!$prot['installed'])
                <input type="checkbox" name="selected_protections[]" value="{{ $key }}" form="bulkInstallForm" class="pm-check protect-check">
                @else
                <input type="checkbox" name="selected_protections[]" value="{{ $key }}" form="bulkUninstallForm" class="pm-check remove protect-uninstall-check">
                @endif
                <div style="flex:1;">
                    <div class="pm-title">{{ $prot['name'] }}</div>
                    <div class="pm-desc">{{ $prot['description'] }}</div>
                </div>
            </div>
            <div class="pm-meta">
                @if($prot['installed'])
                    <span class="pm-badge on">● Aktif</span>
                @else
                    <span class="pm-badge off">○ Nonaktif</span>
                @endif
                <span class="pm-key">{{ $key }}</span>
            </div>
            <div class="pm-card-actions">
                @if(!$prot['installed'])
                <form action="{{ route('admin.protect-manager.install') }}" method="POST" style="display:inline;" onclick="event.stopPropagation()">
                    @csrf
                    <input type="hidden" name="protection_key" value="{{ $key }}">
                    <button type="submit" class="pm-btn-sm install" onclick="return confirm({{ \Illuminate\Support\Js::from('Install ' . $prot['name'] . '?') }})">Install</button>
                </form>
                @else
                <form action="{{ route('admin.protect-manager.uninstall') }}" method="POST" style="display:inline;" onclick="event.stopPropagation()">
                    @csrf
                    <input type="hidden" name="protection_key" value="{{ $key }}">
                    <button type="submit" class="pm-btn-sm uninstall" onclick="return confirm({{ \Illuminate\Support\Js::from('Uninstall ' . $prot['name'] . '? Blok proteksi akan dihapus langsung.') }})">Uninstall</button>
                </form>
                @endif
            </div>
        </div>
        @endforeach
    </div>
    <div class="pm-empty" id="pmEmpty" style="display:none;"><img src="{{ $pmMascot }}" alt="Maskot Jhonaley">Tidak ada fitur yang cocok dengan pencarian.</div>
</div>

{{-- TAB: Konfigurasi --}}
<div id="tab-config" style="display: none;">
    <div class="pm-note">
        <img src="{{ $pmMascot }}" alt="Maskot Jhonaley">
        <div>
            <strong style="color: #bae6fd;">Konfigurasi Bebas Diubah</strong>
            <p style="color: #cbd5e1; margin: 4px 0 0; font-size: 13px;">Setelah disimpan, fitur <b>Branding Footer</b> dan <b>Welcome Banner</b> yang aktif akan otomatis dipasang ulang dengan nilai baru. Fitur lain tidak ikut diubah.</p>
        </div>
    </div>

    <form action="{{ route('admin.protect-manager.update-config') }}" method="POST">
        @csrf
        <fieldset style="border:none;padding:0;margin:0;">

        {{-- 1. Brand Identity --}}
        <div class="config-section">
            <h3>Identitas Brand</h3>
            <p style="color:#a1a1b5;font-size:12px;margin:-12px 0 18px 0;">Nama dan label yang muncul di footer panel, judul tab browser, dan badge proteksi.</p>
            <div class="row">
                <div class="col-md-6">
                    <div class="form-group">
                        <label class="config-label">Nama Brand <span style="color:#a1a1b5;font-weight:400;">(footer, title)</span></label>
                        <input type="text" name="brand_name" value="{{ $config['brand_name'] ?? 'Jhonaley Store' }}" class="config-input" placeholder="Jhonaley Store">
                    </div>
                </div>
                <div class="col-md-6">
                    <div class="form-group">
                        <label class="config-label">Teks Proteksi <span style="color:#a1a1b5;font-weight:400;">(badge & pesan abort)</span></label>
                        <input type="text" name="brand_text" value="{{ $config['brand_text'] ?? 'Protect By Jhonaley' }}" class="config-input" placeholder="Protect By Jhonaley">
                    </div>
                </div>
                <div class="col-md-12">
                    <div class="form-group">
                        <label class="config-label">Judul Panel <span style="color:#a1a1b5;font-weight:400;">(tag &lt;title&gt; browser)</span></label>
                        <input type="text" name="panel_title" value="{{ $config['panel_title'] ?? ($config['brand_name'] ?? 'Jhonaley Store') }}" class="config-input" placeholder="Pterodactyl - Brand Anda">
                    </div>
                </div>
            </div>
        </div>

        {{-- 2. Kontak --}}
        <div class="config-section">
            <h3>Kontak &amp; Bot</h3>
            <p style="color:#a1a1b5;font-size:12px;margin:-12px 0 18px 0;">Akan muncul di footer panel, banner "Protected by", dan welcome banner. Awali dengan <code>@</code>.</p>
            <div class="row">
                <div class="col-md-4">
                    <div class="form-group">
                        <label class="config-label">Username Telegram Admin</label>
                        <input type="text" name="contact_telegram" value="{{ $config['contact_telegram'] ?? '@JhonaleyStoreId' }}" class="config-input" placeholder="@JhonaleyStoreId">
                    </div>
                </div>
                <div class="col-md-4">
                    <div class="form-group">
                        <label class="config-label">Username Telegram Admin 2 (Protected by)</label>
                        <input type="text" name="contact_telegram_2" value="{{ $config['contact_telegram_2'] ?? '@jhonaleytesti3' }}" class="config-input" placeholder="@adminkedua">
                    </div>
                </div>
                <div class="col-md-4">
                    <div class="form-group">
                        <label class="config-label">Username Bot Telegram</label>
                        <input type="text" name="bot_link" value="{{ $config['bot_link'] ?? '@upgradeuser_bot' }}" class="config-input" placeholder="@botanda">
                    </div>
                </div>
                <div class="col-md-12">
                    <div class="form-group">
                        <label class="config-label">Label Brand (Protected by)</label>
                        <input type="text" name="brand_label" value="{{ $config['brand_label'] ?? ($config['brand_name'] ?? 'Jhonaley Store') }}" class="config-input" placeholder="Nama brand untuk tag Protected by">
                        <small style="color:#a1a1b5;font-size:11px;">Teks pada label biru di banner "Protected by" halaman daftar server. Bisa beda dengan Nama Brand utama.</small>
                    </div>
                </div>
            </div>
        </div>

        {{-- 3. Welcome Banner --}}
        <div class="config-section">
            <h3>Welcome Banner (Client Dashboard)</h3>
            <p style="color:#a1a1b5;font-size:12px;margin:-12px 0 18px 0;">Banner info yang tampil di halaman daftar server client. Bisa pakai tag HTML seperti <code>&lt;a href="https://t.me/username"&gt;@username&lt;/a&gt;</code> untuk link Telegram.</p>
            <div class="row">
                <div class="col-md-12">
                    <div class="form-group">
                        <label class="config-label">Judul Banner</label>
                        <input type="text" name="welcome_title" value="{{ $config['welcome_title'] ?? 'Welcome To Server Jhonaley Store' }}" class="config-input" placeholder="Welcome To Server ...">
                    </div>
                </div>
                <div class="col-md-12">
                    <div class="form-group">
                        <label class="config-label">Pesan Banner</label>
                        <textarea name="welcome_message" class="config-input" rows="3" placeholder="Pesan welcome untuk client...">{{ $config['welcome_message'] ?? '' }}</textarea>
                    </div>
                </div>
            </div>
        </div>

        {{-- 4. Pesan Akses Ditolak (KUSTOM) --}}
        <div class="config-section">
            <h3>Pesan Akses Ditolak</h3>
            <p style="color:#a1a1b5;font-size:12px;margin:-12px 0 18px 0;">Override pesan default yang muncul ketika user mencoba akses fitur terproteksi. Kosongkan untuk pakai default.</p>
            <div class="row">
                <div class="col-md-12">
                    <div class="form-group">
                        <label class="config-label">Menu Admin <span style="color:#a1a1b5;font-weight:400;">(Nests / Settings / Nodes / Locations)</span></label>
                        <input type="text" name="deny_msg_admin" value="{{ $config['deny_msg_admin'] ?? '' }}" class="config-input" placeholder="Akses ditolak — hanya admin utama yang dapat membuka menu ini.">
                    </div>
                </div>
                <div class="col-md-12">
                    <div class="form-group">
                        <label class="config-label">Akses Server <span style="color:#a1a1b5;font-weight:400;">(intip server orang lain)</span></label>
                        <input type="text" name="deny_msg_server" value="{{ $config['deny_msg_server'] ?? '' }}" class="config-input" placeholder="Akses ditolak. Anda hanya bisa melihat server milik sendiri.">
                    </div>
                </div>
                <div class="col-md-12">
                    <div class="form-group">
                        <label class="config-label">Akses File Server <span style="color:#a1a1b5;font-weight:400;">(download / browse file)</span></label>
                        <input type="text" name="deny_msg_file" value="{{ $config['deny_msg_file'] ?? '' }}" class="config-input" placeholder="Anda tidak memiliki akses ke file server ini.">
                    </div>
                </div>
                <div class="col-md-12">
                    <div class="form-group">
                        <label class="config-label">Modifikasi Server <span style="color:#a1a1b5;font-weight:400;">(ubah owner / detail)</span></label>
                        <input type="text" name="deny_msg_modify" value="{{ $config['deny_msg_modify'] ?? '' }}" class="config-input" placeholder="Hanya admin utama yang bisa mengubah detail server.">
                    </div>
                </div>
            </div>
        </div>

        {{-- 5. Edit Nama Proteksi --}}
        <div class="config-section">
            <h3>Nama &amp; Deskripsi Proteksi</h3>
            <p style="color:#a1a1b5;font-size:12px;margin:-12px 0 18px 0;">Ubah label proteksi yang tampil di tab "Proteksi". Tidak mengubah perilaku script.</p>
            @foreach($protections as $key => $prot)
            <div style="padding: 12px 0; border-bottom: 1px solid rgba(139,92,246,.28);">
                <div class="row">
                    <div class="col-md-1" style="display: flex; align-items: center; justify-content: center;">
                        <span class="pm-key">{{ $key }}</span>
                    </div>
                    <div class="col-md-4">
                        <input type="text" name="protection_names[{{ $key }}]" value="{{ $prot['name'] }}" class="editable-name" placeholder="Nama proteksi">
                    </div>
                    <div class="col-md-7">
                        <input type="text" name="protection_descriptions[{{ $key }}]" value="{{ $prot['description'] }}" class="editable-desc" placeholder="Deskripsi">
                    </div>
                </div>
            </div>
            @endforeach
        </div>

        <div style="text-align: right; margin-top: 15px;">
            <button type="submit" class="btn-save-config">Simpan Konfigurasi</button>
        </div>
        </fieldset>
    </form>
</div>

</div>{{-- /pm-wrap --}}

<script>
function showTab(tab, btn) {
    document.getElementById('tab-protections').style.display = 'none';
    document.getElementById('tab-config').style.display = 'none';
    document.getElementById('tab-' + tab).style.display = 'block';

    document.querySelectorAll('.pm-tab-btn').forEach(b => b.classList.remove('active'));
    btn.classList.add('active');
}

function pmVisible(cb) {
    var card = cb.closest('.pm-card');
    return !card || card.style.display !== 'none';
}

function refreshSelectionUI() {
    var installCount = document.querySelectorAll('.protect-check:checked').length;
    var uninstallCount = document.querySelectorAll('.protect-uninstall-check:checked').length;
    document.getElementById('cntInstall').textContent = installCount;
    document.getElementById('cntUninstall').textContent = uninstallCount;
    document.getElementById('btnBulkInstall').disabled = installCount === 0;
    document.getElementById('btnBulkUninstall').disabled = uninstallCount === 0;
    document.getElementById('pmSelectedInfo').textContent = (installCount + uninstallCount) + ' dipilih';

    document.querySelectorAll('#pmGrid .pm-card').forEach(function (card) {
        var cb = card.querySelector('input[type="checkbox"]');
        if (!cb) return;
        card.classList.toggle('checked', cb.checked && cb.classList.contains('protect-check'));
        card.classList.toggle('checked-to-remove', cb.checked && cb.classList.contains('protect-uninstall-check'));
    });
}

function syncCardState() {
    refreshSelectionUI();
}

function setAll(selector, value) {
    document.querySelectorAll(selector).forEach(function (cb) {
        if (value && !pmVisible(cb)) return;
        cb.checked = value;
    });
    refreshSelectionUI();
}

document.addEventListener('click', function (e) {
    if (e.target.closest('#btnSelectInactive')) { setAll('.protect-check', true); return; }
    if (e.target.closest('#btnSelectActive')) { setAll('.protect-uninstall-check', true); return; }
    if (e.target.closest('#btnClearSelection')) {
        setAll('.protect-check', false);
        setAll('.protect-uninstall-check', false);
        return;
    }

});

document.addEventListener('change', function (e) {
    if (e.target.matches('.protect-check, .protect-uninstall-check')) {
        refreshSelectionUI();
    }
});

function cardClicked(event, card) {
    if (event.target.closest('button') || event.target.closest('form') || event.target.closest('a')) return;
    var cb = card.querySelector('input[type="checkbox"]');
    if (!cb) return;
    if (event.target !== cb) {
        cb.checked = !cb.checked;
    }
    refreshSelectionUI();
}

function filterCards(query) {
    var q = (query || '').toLowerCase().trim();
    var visible = 0;
    document.querySelectorAll('#pmGrid .pm-card').forEach(card => {
        var match = q === '' || (card.getAttribute('data-name') || '').indexOf(q) !== -1;
        card.style.display = match ? '' : 'none';
        if (match) {
            visible++;
        } else {
            var cb = card.querySelector('input[type="checkbox"]');
            if (cb) cb.checked = false;
        }
    });
    document.getElementById('pmEmpty').style.display = visible === 0 ? 'block' : 'none';
    refreshSelectionUI();
}

refreshSelectionUI();
</script>
@endsection
VIEWEOF

chmod 644 "$VIEW_PATH"
echo "✅ View dibuat: $VIEW_PATH"

# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
# BAGIAN 4: Tambah Route
# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🛣️  BAGIAN 4: Tambah Route"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

ROUTES_FILE="$PANEL_DIR/routes/admin.php"

if [ ! -f "$ROUTES_FILE" ]; then
    echo "❌ File routes tidak ditemukan: $ROUTES_FILE"
else
    cp "$ROUTES_FILE" "${ROUTES_FILE}.bak_${TIMESTAMP}"
    echo "💾 Backup: ${ROUTES_FILE}.bak_${TIMESTAMP}"

    if grep -q "protect-manager" "$ROUTES_FILE"; then
        echo "⚠️ Route protect-manager sudah ada, skip..."
    else
        # Tambahkan route di akhir file (sebelum closing bracket terakhir jika ada)
        cat >> "$ROUTES_FILE" << 'ROUTEEOF'

/*
|--------------------------------------------------------------------------
| Protect Manager Routes (PROTEKSI_JHONALEY_MASTER)
|--------------------------------------------------------------------------
*/
Route::group(['prefix' => 'protect-manager'], function () {
    Route::get('/', [\Pterodactyl\Http\Controllers\Admin\ProtectManagerController::class, 'index'])->name('admin.protect-manager');
    Route::post('/install', [\Pterodactyl\Http\Controllers\Admin\ProtectManagerController::class, 'install'])->name('admin.protect-manager.install');
    Route::post('/uninstall', [\Pterodactyl\Http\Controllers\Admin\ProtectManagerController::class, 'uninstall'])->name('admin.protect-manager.uninstall');
    Route::post('/update-config', [\Pterodactyl\Http\Controllers\Admin\ProtectManagerController::class, 'updateConfig'])->name('admin.protect-manager.update-config');
    
    Route::post('/bulk-install', [\Pterodactyl\Http\Controllers\Admin\ProtectManagerController::class, 'bulkInstall'])->name('admin.protect-manager.bulk-install');
    Route::post('/bulk-uninstall', [\Pterodactyl\Http\Controllers\Admin\ProtectManagerController::class, 'bulkUninstall'])->name('admin.protect-manager.bulk-uninstall');
});
ROUTEEOF
        echo "✅ Route ditambahkan"
    fi
fi

# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
# BAGIAN 5: Tambah Sidebar Menu (hanya ID 1)
# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📌 BAGIAN 5: Tambah Sidebar Menu"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Cari file sidebar/layout admin
LAYOUT_FILE=""
LAYOUT_CANDIDATES=(
    "$PANEL_DIR/resources/views/partials/admin/sidebar.blade.php"
    "$PANEL_DIR/resources/views/layouts/admin.blade.php"
    "$PANEL_DIR/resources/views/layouts/app.blade.php"
    "$PANEL_DIR/resources/views/layouts/master.blade.php"
)

for candidate in "${LAYOUT_CANDIDATES[@]}"; do
    if [ -f "$candidate" ]; then
        LAYOUT_FILE="$candidate"
        break
    fi
done

if [ -z "$LAYOUT_FILE" ]; then
    echo "❌ Layout file tidak ditemukan!"
    echo "⏭️ Skip penambahan sidebar. Tambahkan manual."
else
    echo "📂 Layout ditemukan: $LAYOUT_FILE"
    cp "$LAYOUT_FILE" "${LAYOUT_FILE}.bak_pm_${TIMESTAMP}"
    echo "💾 Backup: ${LAYOUT_FILE}.bak_pm_${TIMESTAMP}"

    if grep -q "PROTEKSI_JHONALEY_MASTER_SIDEBAR" "$LAYOUT_FILE"; then
        echo "⚠️ Sidebar Protect Manager sudah ada, skip..."
    else
        # Cari posisi sidebar - biasanya sebelum </ul> terakhir atau sebelum tag tertentu
        # Strategi: cari baris terakhir yang mengandung "</li>" di dalam sidebar
        # dan inject setelahnya

        # Metode 1: Cari "Settings" menu item sebagai anchor point (biasanya terakhir)
        SETTINGS_LINE=$(grep -n "Settings\|settings\|Configuration" "$LAYOUT_FILE" | grep -i "href\|route\|url" | tail -1 | cut -d: -f1)
        
        if [ -z "$SETTINGS_LINE" ]; then
            # Metode 2: Cari </ul> terakhir di sidebar
            SETTINGS_LINE=$(grep -n "</ul>" "$LAYOUT_FILE" | tail -1 | cut -d: -f1)
        fi

        if [ -n "$SETTINGS_LINE" ]; then
            # Cari </li> terdekat setelah SETTINGS_LINE
            TOTAL_LINES=$(wc -l < "$LAYOUT_FILE")
            INSERT_LINE=$SETTINGS_LINE
            for i in $(seq "$SETTINGS_LINE" $((SETTINGS_LINE + 15))); do
                if [ "$i" -gt "$TOTAL_LINES" ]; then break; fi
                if sed -n "${i}p" "$LAYOUT_FILE" | grep -q "</li>"; then
                    INSERT_LINE=$i
                    break
                fi
            done

            # Inject sidebar menu setelah INSERT_LINE menggunakan temp file
            TEMP_FILE=$(mktemp)
            head -n "$INSERT_LINE" "$LAYOUT_FILE" > "$TEMP_FILE"
            cat >> "$TEMP_FILE" << 'SIDEBAREOF'
                {{-- PROTEKSI_JHONALEY_MASTER_SIDEBAR: Protect Manager Menu --}}
                @if(Auth::user() && Auth::user()->id === 1)
                <li class="{{ Route::currentRouteName() === 'admin.protect-manager' ? 'active' : '' }}">
                    <a href="{{ route('admin.protect-manager') }}">
                        <i class="fa fa-shield"></i> <span>Protect Manager</span>
                    </a>
                </li>
                @endif
                {{-- END PROTEKSI_JHONALEY_MASTER_SIDEBAR --}}
SIDEBAREOF
            tail -n +"$((INSERT_LINE + 1))" "$LAYOUT_FILE" >> "$TEMP_FILE"
            mv "$TEMP_FILE" "$LAYOUT_FILE"
            chmod 644 "$LAYOUT_FILE"
            
            echo "✅ Sidebar menu ditambahkan di baris $INSERT_LINE"
        else
            echo "⚠️ Tidak bisa menemukan posisi sidebar yang tepat"
            echo "📝 Tambahkan manual di layout file:"
            echo '   @if(Auth::user() && Auth::user()->id === 1)'
            echo '   <li><a href="{{ route('\''admin.protect-manager'\'') }}"><i class="fa fa-shield"></i> <span>Protect Manager</span></a></li>'
            echo '   @endif'
        fi
    fi
fi

# Hotfix search server 500: blade daftar server lama bisa error saat
# pencarian (relasi user/node/allocation kosong, value filter bukan string,
# atau form lama name="query"). Perbaiki di tempat, backup dulu bila berubah.
SERVERS_INDEX_BLADE="$PANEL_DIR/resources/views/admin/servers/index.blade.php"
if [ -f "$SERVERS_INDEX_BLADE" ] && grep -q "Search Servers" "$SERVERS_INDEX_BLADE"; then
    python3 - "$SERVERS_INDEX_BLADE" "$TIMESTAMP" <<'PYSEARCH500'
import shutil, sys
path, ts = sys.argv[1], sys.argv[2]
with open(path, encoding='utf-8') as f:
    c = f.read()
orig = c
c = c.replace('name="query"', 'name="filter[*]"')
c = c.replace("value=\"{{ request()->input('query') }}\"",
              "value=\"{{ is_string(request()->input('filter.*')) ? request()->input('filter.*') : '' }}\"")
c = c.replace("value=\"{{ request()->input('filter.*') }}\"",
              "value=\"{{ is_string(request()->input('filter.*')) ? request()->input('filter.*') : '' }}\"")
c = c.replace("$servers->appends(['query' => Request::input('query')])->render()",
              "$servers->withQueryString()->render()")
for a, b in [
    ('$server->user->username', '$server->user?->username'),
    ('$server->node->name', '$server->node?->name'),
    ('$server->allocation->alias', '$server->allocation?->alias'),
    ('$server->allocation->port', '$server->allocation?->port'),
    ('auth()->user()->id', 'auth()->user()?->id'),
]:
    c = c.replace(a, b)
if c != orig:
    shutil.copy2(path, path + '.bak_search500_' + ts)
    with open(path, 'w', encoding='utf-8') as f:
        f.write(c)
    print('✅ Hotfix search server diterapkan ke daftar server')
PYSEARCH500
fi

# Hotfix Application API 500: halaman Admin -> Application API bisa error
# karena owner API key kosong, token key tidak bisa didekripsi (APP_KEY
# berubah), Auth kosong di filter blade, import Auth hilang di ApiController,
# guard store protect12d yatim tanpa marker, atau wrapper sidebar
# protect13a tidak seimbang. Perbaiki di tempat, backup dulu bila berubah.
python3 - "$PANEL_DIR" "$TIMESTAMP" <<'PYAPPAPI500'
import os, re, shutil, sys
panel, ts = sys.argv[1], sys.argv[2]

def read(path):
    try:
        with open(path, encoding='utf-8', errors='ignore') as f:
            return f.read()
    except OSError:
        return ''

def save(path, orig, new):
    if new == orig:
        return False
    try:
        shutil.copy2(path, path + '.bak_appapi500_' + ts)
    except OSError:
        pass
    with open(path, 'w', encoding='utf-8') as f:
        f.write(new)
    print('Hotfix Application API diterapkan: ' + os.path.relpath(path, panel))
    return True

blade_path = os.path.join(panel, 'resources/views/admin/api/index.blade.php')
if os.path.isfile(blade_path):
    c = read(blade_path)
    orig = c
    c = c.replace(
        '<a href="{{ route(\'admin.users.view\', $key->user->id) }}">{{ $key->user->username }}</a>',
        '@if($key->user)<a href="{{ route(\'admin.users.view\', $key->user->id) }}">{{ $key->user->username }}</a>@else &mdash; @endif')
    c = c.replace('@if (Auth::user()->is($key->user))',
                  '@if (Auth::user() && $key->user && Auth::user()->is($key->user))')
    c = c.replace('$__currentUserId = (int) Auth::user()->id;',
                  '$__currentUserId = (int) (Auth::user()?->id ?? 0);')
    c = c.replace(
        "$keys = $keys->filter(function($item) use ($__currentUserId) {\n"
        "            return (int) $item->user_id === $__currentUserId;\n"
        "        });",
        "$keys = (isset($keys) && is_object($keys) && method_exists($keys, 'filter')) ? $keys->filter(function($item) use ($__currentUserId) {\n"
        "            return (int) ($item->user_id ?? 0) === $__currentUserId;\n"
        "        }) : collect([]);")
    c = c.replace('$keys = isset($keys) ? $keys->filter(',
                  "$keys = (isset($keys) && is_object($keys) && method_exists($keys, 'filter')) ? $keys->filter(")
    c = c.replace('$key->user->username', '$key->user?->username')
    if 'rescue(' not in c:
        c = c.replace('decrypt($key->token)', "rescue(fn () => decrypt($key->token), '****')")
    save(blade_path, orig, c)

ctrl_path = os.path.join(panel, 'app/Http/Controllers/Admin/ApiController.php')
if os.path.isfile(ctrl_path):
    c = read(ctrl_path)
    orig = c
    if 'PROTEKSI_JHONALEY_APIKEY' not in c and '$targetUserId' in c \
            and 'Tidak bisa membuat API key atas nama User ID 1' in c:
        lines = c.split('\n')
        out = []
        i = 0
        while i < len(lines):
            if re.match(r'\s*\$targetUserId\s*=', lines[i]):
                scan = i + 1
                while scan < len(lines) and lines[scan].strip() == '':
                    scan += 1
                if scan < len(lines) and re.match(r'\s*if\s*\(\$targetUserId\s*===\s*1', lines[scan]):
                    depth = 0
                    seen = False
                    end = None
                    for j in range(scan, len(lines)):
                        depth += lines[j].count('{') - lines[j].count('}')
                        if '{' in lines[j]:
                            seen = True
                        if seen and depth <= 0:
                            end = j
                            break
                    if end is not None and 'Tidak bisa membuat API key atas nama User ID 1' in '\n'.join(lines[scan:end + 1]):
                        i = end + 1
                        continue
            out.append(lines[i])
            i += 1
        c = '\n'.join(out)
    if re.search(r'(?<!\\\\)\bAuth::user\(\)', c) and 'use Illuminate\\Support\\Facades\\Auth;' not in c:
        if 'use Pterodactyl\\Http\\Controllers\\Controller;' in c:
            c = c.replace('use Pterodactyl\\Http\\Controllers\\Controller;',
                          'use Pterodactyl\\Http\\Controllers\\Controller;\nuse Illuminate\\Support\\Facades\\Auth;', 1)
    save(ctrl_path, orig, c)

for rel in ('resources/views/partials/admin/sidebar.blade.php',
            'resources/views/layouts/admin.blade.php',
            'resources/views/layouts/app.blade.php'):
    path = os.path.join(panel, rel)
    if not os.path.isfile(path):
        continue
    c = read(path)
    if 'PROTEKSI_JHONALEY_APPAPI_MENU' not in c:
        continue
    opens = len(re.findall(r'@if\b', c))
    closes = len(re.findall(r'@endif\b', c))
    if opens == closes:
        continue
    src = c.split('\n')
    lines = []
    skip_next_if = False
    for idx, line in enumerate(src):
        if 'PROTEKSI_JHONALEY_APPAPI_MENU' in line:
            skip_next_if = 'END' not in line
            continue
        if skip_next_if and re.match(r'\s*@if\b', line):
            skip_next_if = False
            continue
        skip_next_if = False
        if re.match(r'\s*@endif\s*$', line) and idx + 1 < len(src) \
                and 'END PROTEKSI_JHONALEY_APPAPI_MENU' in src[idx + 1]:
            continue
        lines.append(line)
    fixed = '\n'.join(lines)
    if len(re.findall(r'@if\b', fixed)) == len(re.findall(r'@endif\b', fixed)):
        save(path, c, fixed)
PYAPPAPI500

# Hotfix pemulihan panel 500 sesudah bulk uninstall fitur Protect:
# rujukan middleware yatim di Kernel, file syntax rusak yang punya backup
# valid, dan cache view/config basi dibersihkan sebelum cek boot panel.
python3 - "$PANEL_DIR" "$TIMESTAMP" <<'PYRECOVER500'
import glob, os, re, shutil, subprocess, sys
panel, ts = sys.argv[1], sys.argv[2]

def read(path):
    try:
        with open(path, encoding='utf-8', errors='ignore') as f:
            return f.read()
    except OSError:
        return ''

def backup(path):
    try:
        shutil.copy2(path, path + '.bak_500fix_' + ts)
    except OSError:
        pass

kernel = os.path.join(panel, 'app/Http/Kernel.php')
if os.path.isfile(kernel):
    c = read(kernel)
    orig = c
    for cls in ('ProtectAdminUser', 'ProtectAdminOneApi'):
        mw = os.path.join(panel, 'app/Http/Middleware', cls + '.php')
        if cls in c and not os.path.isfile(mw):
            c = '\n'.join(line for line in c.split('\n') if cls not in line)
            print('Hotfix 500: rujukan middleware yatim ' + cls + ' dibuang dari Kernel')
    if c != orig:
        backup(kernel)
        with open(kernel, 'w', encoding='utf-8') as f:
            f.write(c)

def php_ok(path):
    try:
        r = subprocess.run(['php', '-l', path], capture_output=True, timeout=20)
        return r.returncode == 0
    except Exception:
        return True

known = [
    'app/Http/Kernel.php',
    'app/Http/Controllers/Admin/ApiController.php',
    'routes/admin.php',
    'app/Models/Server.php', 'app/Models/User.php',
    'app/Services/Servers/ServerDeletionService.php',
    'app/Services/Servers/DetailsModificationService.php',
    'app/Services/Users/UserCreationService.php',
    'app/Services/Users/UserUpdateService.php',
    'app/Services/Users/UserDeletionService.php',
]
candidates = set()
for rel in known:
    candidates.add(os.path.join(panel, rel))
for base in ('app/Http/Controllers', 'app/Http/Requests', 'app/Http/Middleware'):
    for path in glob.glob(os.path.join(panel, base, '**', '*.php'), recursive=True):
        if '.bak' in path:
            continue
        c = read(path)
        if 'PROTEKSI_' in c or 'ProtectAdmin' in c:
            candidates.add(path)

for path in sorted(candidates):
    if not os.path.isfile(path) or php_ok(path):
        continue
    backups = sorted(
        [b for b in glob.glob(path + '.bak*') if os.path.isfile(b)],
        key=lambda b: os.path.getmtime(b), reverse=True)
    restored = False
    for b in backups:
        if php_ok(b):
            backup(path)
            shutil.copy2(b, path)
            print('Hotfix 500: file syntax rusak dipulihkan dari backup valid: ' + os.path.relpath(path, panel))
            restored = True
            break
    if not restored:
        print('Peringatan 500: file syntax rusak tanpa backup valid: ' + os.path.relpath(path, panel))

def blade_bad(c):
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
    return bad

def safe_api_blade(c):
    c = c.replace(
        '<a href="{{ route(\'admin.users.view\', $key->user->id) }}">{{ $key->user->username }}</a>',
        '@if($key->user)<a href="{{ route(\'admin.users.view\', $key->user->id) }}">{{ $key->user->username }}</a>@else &mdash; @endif')
    c = c.replace('@if (Auth::user()->is($key->user))',
                  '@if (Auth::user() && $key->user && Auth::user()->is($key->user))')
    c = c.replace('$__currentUserId = (int) Auth::user()->id;',
                  '$__currentUserId = (int) (Auth::user()?->id ?? 0);')
    c = c.replace('$key->user->username', '$key->user?->username')
    if 'rescue(' not in c:
        c = c.replace('decrypt($key->token)', "rescue(fn () => decrypt($key->token), '****')")
    return c

for rel in ('resources/views/admin/api/index.blade.php',
            'resources/views/admin/servers/index.blade.php',
            'resources/views/partials/admin/sidebar.blade.php',
            'resources/views/layouts/admin.blade.php',
            'resources/views/layouts/app.blade.php'):
    path = os.path.join(panel, rel)
    if not os.path.isfile(path):
        continue
    c = read(path)
    if not blade_bad(c):
        continue
    backups = sorted(
        [b for b in glob.glob(path + '.bak*') if os.path.isfile(b)],
        key=lambda b: os.path.getmtime(b), reverse=True)
    restored = False
    for b in backups:
        bc = read(b)
        if blade_bad(bc):
            continue
        if rel.endswith('admin/api/index.blade.php'):
            bc = safe_api_blade(bc)
        if blade_bad(bc):
            continue
        backup(path)
        with open(path, 'w', encoding='utf-8') as f:
            f.write(bc)
        print('Hotfix 500: blade tidak seimbang dipulihkan dari backup valid: ' + rel)
        restored = True
        break
    if not restored:
        print('Peringatan 500: blade tidak seimbang tanpa backup valid: ' + rel)

for pattern in ('storage/framework/views/*.php', 'bootstrap/cache/config.php',
                'bootstrap/cache/routes-v7.php', 'bootstrap/cache/events.php'):
    for path in glob.glob(os.path.join(panel, pattern)):
        try:
            os.remove(path)
        except OSError:
            pass
print('Hotfix 500: cache view/config basi dibersihkan')
PYRECOVER500

# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
# BAGIAN 6: Clear Cache
# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
echo ""
echo "🧹 Membersihkan cache..."
# Script yang dieksekusi root harus milik root; API key hanya root.
chown root:root "$SCRIPTS_DIR/installprotect.sh" 2>/dev/null || true
chmod 750 "$SCRIPTS_DIR/installprotect.sh" 2>/dev/null || true
if [ -f "$SCRIPTS_DIR/.protect_api_key" ]; then
    chown root:root "$SCRIPTS_DIR/.protect_api_key" 2>/dev/null || true
    chmod 600 "$SCRIPTS_DIR/.protect_api_key" 2>/dev/null || true
fi
php -l "$CONTROLLER_PATH" >/dev/null || { echo "❌ Controller Protect Manager syntax error"; exit 1; }
cd "$PANEL_DIR"
php artisan about >/dev/null 2>&1 || { echo "❌ Panel tidak boot sesudah install Protect Manager"; exit 1; }
php artisan route:clear 2>/dev/null || true
php artisan config:clear 2>/dev/null || true
php artisan cache:clear 2>/dev/null || true
php artisan view:clear 2>/dev/null || true
echo "✅ Semua cache dibersihkan"

# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
# SELESAI
# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
echo ""
echo "==========================================="
echo "✅ MASTER INSTALLER SELESAI!"
echo "==========================================="
echo ""
echo "🛡️  Protect Manager berhasil diinstall!"
echo ""
echo "📌 Fitur:"
echo "   • Sidebar menu 'Protect Manager' (hanya untuk Admin ID 1)"
echo "   • Install/Uninstall proteksi via centang & klik"
echo "   • Edit nama brand, teks proteksi, kontak"
echo "   • Edit nama & deskripsi setiap proteksi"
echo "   • Kustomisasi pesan akses ditolak & judul panel"
echo "   • Bulk install (centang beberapa, terapkan sekaligus)"
echo ""
echo "✅ Semua script proteksi sudah otomatis didownload ke server."
echo ""
echo "🌐 Akses: Admin Panel → Sidebar → Protect Manager"
echo ""
echo "⚠️ Jika ada masalah, restore:"
[ -f "${CONTROLLER_PATH}.bak_${TIMESTAMP}" ] && echo "   cp ${CONTROLLER_PATH}.bak_${TIMESTAMP} ${CONTROLLER_PATH}"
echo "   rm ${VIEW_PATH}"
[ -f "${ROUTES_FILE}.bak_${TIMESTAMP}" ] && echo "   cp ${ROUTES_FILE}.bak_${TIMESTAMP} ${ROUTES_FILE}"
[ -f "${LAYOUT_FILE}.bak_pm_${TIMESTAMP}" ] && echo "   cp ${LAYOUT_FILE}.bak_pm_${TIMESTAMP} ${LAYOUT_FILE}"
echo "   cd $PANEL_DIR && php artisan view:clear && php artisan route:clear"
