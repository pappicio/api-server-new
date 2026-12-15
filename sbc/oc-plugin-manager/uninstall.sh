#!/bin/sh
# Removes oc-plugin from the SBC. Installed plugins must be removed first.
set -eu
APP=$HOME/oc-plugin-manager
PLUGINS=$HOME/printer_data/plugins
BIN=${BIN_DIR:-/usr/local/bin}
UNITS=${UNIT_DIR:-/etc/systemd/system}
if [ -x "$APP/oc-plugin" ] && "$APP/oc-plugin" list | grep -qv '^No plugins installed'; then
    echo "Remove the plugins first (oc-plugin remove ID):"; "$APP/oc-plugin" list; exit 1
fi
sudo systemctl disable --now oc-plugin-boot.service || true
sudo rm -f "$UNITS/oc-plugin-boot.service" "$UNITS/klipper.service.d/oc-plugin.conf" "$UNITS/moonraker.service.d/oc-plugin.conf" "$BIN/oc-plugin"
sudo systemctl daemon-reload
rm -rf "$APP"
echo "DONE."
