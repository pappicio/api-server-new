#!/opt/bin/sh
# If an SBC (external Klipper host) answers, install/update the Mode Monitor on
# it over SSH. Asks user / port / password every time. Never fatal.
PLUGIN_DIR="${OC_PLUGIN_DIR:-$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)}"
PYTHON="/usr/data/python-hf/bin/python3"
H="$PLUGIN_DIR/scripts/sbc_install.py"

SBC_IP="$("$PYTHON" -I "$H" detect 2>/dev/null)" || {
    echo "[API Server] No SBC found: SoC-only installation."
    exit 0
}
echo "[API Server] SBC found: $SBC_IP"

command -v ssh >/dev/null 2>&1 || { echo "[API Server] WARNING: ssh client missing, SBC not configured."; manual; exit 1; }
( : </dev/tty ) 2>/dev/null || { echo "[API Server] WARNING: no terminal for SSH password, SBC not configured. Run: sh $0"; manual; exit 1; }

URL_MM=https://github.com/pappicio/Raspberry-C5-klipper_mode_monitor
URL_OC=https://github.com/pappicio/oc-plugin-manager-for-SBC-

# $1 = oc: only the plugin manager is missing, otherwise both.
manual() {
    echo
    echo "[API Server] ===== INSTALL MANUALLY, directly on the SBC ====="
    [ "${1:-}" = oc ] || echo "  Mode Monitor:      $URL_MM"
    echo "  OC Plugin Manager: $URL_OC"
}

# Ctrl+C skips the SBC part only.
trap 'stty echo </dev/tty 2>/dev/null; echo; echo "[API Server] SBC setup skipped."; manual; exit 1' INT

printf "Install Mode Monitor + OC Plugin Manager on the SBC? [y/N]: " >/dev/tty; read -r A </dev/tty || A=""
case "$A" in y|Y|yes|YES|Yes) ;; *) echo "[API Server] SBC setup skipped."; exit 0;; esac

printf "SBC SSH user [pi]: " >/dev/tty; read -r U </dev/tty; U="${U:-pi}"
printf "SBC SSH port [22]: " >/dev/tty; read -r P </dev/tty; P="${P:-22}"
case "$P" in ''|*[!0-9]*) echo "[API Server] WARNING: invalid port."; manual; exit 1;; esac
case "$U" in ''|*[!A-Za-z0-9._-]*) echo "[API Server] WARNING: invalid user."; manual; exit 1;; esac

# Step 1 copies the installer, step 2 runs it with a terminal so sudo can ask.
F=.oc-sbc-setup.sh
echo "[API Server] Copying installer to the SBC (SSH password)..."
"$PYTHON" -I "$H" payload | ssh -p "$P" "$U@$SBC_IP" "cat > $F" ||
    { echo "[API Server] WARNING: copy to SBC failed."; manual; exit 1; }

echo "[API Server] Running installer on the SBC (SSH password, then sudo password if asked)..."
RC=0
ssh -tt -p "$P" "$U@$SBC_IP" "bash $F; r=\$?; rm -f $F; exit \$r" </dev/tty >/dev/tty 2>&1 || RC=$?
case "$RC" in
    0) echo "[API Server] SBC setup completed." ;;
    3) echo "[API Server] WARNING: Mode Monitor installed, OC Plugin Manager failed."; manual oc; exit 1 ;;
    *) echo "[API Server] WARNING: SBC installation failed."; manual; exit 1 ;;
esac
