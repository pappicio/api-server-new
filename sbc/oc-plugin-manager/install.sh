#!/bin/sh
# oc-plugin on the SBC (tunneled mode). Run as your normal user; sudo is asked when needed.
# The official oc_plugin.py is used unmodified. Run again to update it.
set -eu
[ "$(id -u)" != 0 ] || { echo "ERROR: don't run as root/sudo"; exit 1; }
URL=${OC_PLUGIN_URL:-https://raw.githubusercontent.com/FlashForge-C5-Modding-Group/opencreator-fs/main/fs/usr/data/opencreator/plugin-manager/oc_plugin.py}
APP=$HOME/oc-plugin-manager
PLUGINS=$HOME/printer_data/plugins
BIN=${BIN_DIR:-/usr/local/bin}
UNITS=${UNIT_DIR:-/etc/systemd/system}
USER_NAME=$(id -un)
command -v git >/dev/null || { echo "ERROR: git is missing (sudo apt install git)"; exit 1; }
[ -d "$HOME/klipper" ] && [ -d "$HOME/moonraker" ] && [ -d "$HOME/printer_data/config" ] ||
    { echo "ERROR: klipper, moonraker or printer_data not found in $HOME"; exit 1; }

mkdir -p "$APP" "$PLUGINS"
curl -fsSL "$URL" -o "$APP/oc_plugin.py.new"
python3 -c 'import sys; compile(open(sys.argv[1]).read(), sys.argv[1], "exec")' "$APP/oc_plugin.py.new"
mv "$APP/oc_plugin.py.new" "$APP/oc_plugin.py"

cat > "$APP/oc-plugin" <<EOW
#!/bin/sh
[ "\$(id -u)" != 0 ] || { echo "oc-plugin: don't run with sudo"; exit 1; }
export OC_PLUGINS_DIR="\${OC_PLUGINS_DIR:-$PLUGINS}"
export OC_INSTALL_MODE=sbc
exec python3 "$APP/oc_plugin.py" "\$@"
EOW
chmod +x "$APP/oc-plugin"
sudo ln -sfn "$APP/oc-plugin" "$BIN/oc-plugin"

# as on SoC: sync links and includes at every Klipper / Moonraker start
for s in klipper moonraker; do
    sudo mkdir -p "$UNITS/$s.service.d"
    sudo tee "$UNITS/$s.service.d/oc-plugin.conf" >/dev/null <<EOU
[Service]
ExecStartPre=-$APP/oc-plugin sync --only $s
EOU
done
# plugin startup items; they stay running under this unit
sudo tee "$UNITS/oc-plugin-boot.service" >/dev/null <<EOU
[Unit]
Description=OpenCreator plugins: startup items
After=network-online.target moonraker.service
Wants=network-online.target

[Service]
Type=oneshot
RemainAfterExit=yes
User=$USER_NAME
ExecStart=$APP/oc-plugin boot
ExecStop=$APP/oc-plugin stop

[Install]
WantedBy=multi-user.target
EOU
sudo systemctl daemon-reload
sudo systemctl enable oc-plugin-boot.service
sudo systemctl start oc-plugin-boot.service
echo "DONE. Try: oc-plugin list"
