#!/usr/bin/env bash
# OpenCreator API Server - SBC side: installs/updates the Mode Monitor.
# Sent over SSH by scripts/install_sbc.sh (runs on the external Klipper host).
# The tarball follows this script as a heredoc consumed by OC_UNPACK.
set -Eeuo pipefail

say() { printf '[SBC] %s\n' "$*"; }
die() { printf '[SBC] ERROR: %s\n' "$*" >&2; exit 1; }

OC_UNPACK() {
    [[ "$(id -u)" -ne 0 ]] || die "Log in as the regular user, not root."
    command -v python3 >/dev/null || die "python3 not found"

    say "[1/2] Installing Mode Monitor..."
    sudo -v || die "sudo is required for this user."

    local home="$HOME" stamp app_dir cfg
    stamp="$(date +%Y%m%d-%H%M%S)"
    app_dir="$(systemctl show -p WorkingDirectory klipper-mode-monitor.service 2>/dev/null | cut -d= -f2-)"
    [[ -n "$app_dir" && -d "$app_dir" && "$app_dir" != "/" ]] || app_dir="$home/klipper_mode_monitor"
    cfg="$home/printer_data/config/config.json"
    mkdir -p "$app_dir" "$home/printer_data/config/backup"

    if [[ -f "$app_dir/klipper_mode_monitor.py" ]]; then
        tar czf "$home/printer_data/config/backup/oc-mode-monitor-$stamp.tgz" \
            --exclude='__pycache__' -C "$app_dir" . && say "Backup: printer_data/config/backup/oc-mode-monitor-$stamp.tgz"
    fi

    base64 -d | tar xz -C "$app_dir"
    say "Mode Monitor files in $app_dir"

    # The web server injects integration/opencreator-inject.js: keep it readable.
    chmod 755 "$app_dir" "$app_dir/integration" 2>/dev/null || true
    chmod 644 "$app_dir/integration/opencreator-inject.js" 2>/dev/null || true

    # install.sh needs config.json with creator_ip: create it on a fresh SBC.
    if [[ ! -f "$cfg" ]]; then
        [[ "${OC_CREATOR_HOST:-}" =~ ^[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*$ ]] || die "Invalid Creator host"
        printf '{\n  "creator_ip": "%s"\n}\n' "$OC_CREATOR_HOST" > "$cfg"
        say "Created $cfg"
    fi

    OC_APP_DIR="$app_dir"
    bash "$app_dir/install.sh"
}

OC_PLUGIN_MANAGER() {
    say "[2/2] Installing OC Plugin Manager..."
    local d="$HOME/oc-plugin-manager-for-SBC"
    mkdir -p "$d" && cp "$OC_APP_DIR"/oc-plugin-manager/* "$d/" ||
        { say "ERROR: OC Plugin Manager files missing."; exit 3; }
    sh "$d/install.sh" || { say "ERROR: OC Plugin Manager install failed."; exit 3; }
    say "OC Plugin Manager installed."
}
