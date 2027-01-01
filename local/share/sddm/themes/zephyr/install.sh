#!/bin/bash
# Zephyr SDDM Theme Installer — run with sudo:
#   sudo bash ~/.local/share/sddm/themes/zephyr/install.sh

set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
    echo "Please run with sudo: sudo bash $0"
    exit 1
fi

if [ -n "${SUDO_USER:-}" ]; then
    USER_NAME="$SUDO_USER"
    USER_HOME=$(getent passwd "$SUDO_USER" | cut -d: -f6)
else
    USER_NAME="${USER:-root}"
    USER_HOME="$HOME"
fi

SRC_THEME="$USER_HOME/.local/share/sddm/themes/zephyr"
DST_THEME="/usr/share/sddm/themes/zephyr"
CONF_DIR="/etc/sddm.conf.d"

echo "=== Zephyr SDDM Theme Installer ==="
echo "    user: $USER_NAME ($USER_HOME)"

if [ ! -d "$SRC_THEME" ]; then
    echo "Theme source not found: $SRC_THEME" >&2
    exit 1
fi

echo "[1/4] Copy theme files..."
mkdir -p "$DST_THEME/components" "$DST_THEME/orbs" "$DST_THEME/assets"
rm -rf "$DST_THEME/{components}"
cp -f "$SRC_THEME/Main.qml" "$DST_THEME/"
cp -f "$SRC_THEME/theme.conf" "$DST_THEME/"
cp -f "$SRC_THEME/metadata.desktop" "$DST_THEME/"
cp -f "$SRC_THEME"/components/*.qml "$DST_THEME/components/"
cp -f "$SRC_THEME"/assets/*.svg "$DST_THEME/assets/" 2>/dev/null || true
if [ -d "$SRC_THEME/profile" ]; then
    mkdir -p "$DST_THEME/profile"
    cp -f "$SRC_THEME"/profile/* "$DST_THEME/profile/" 2>/dev/null || true
fi
chmod -R a+rX "$DST_THEME"
if [ -f "$SRC_THEME/generate_orbs.py" ]; then
    cp -f "$SRC_THEME/generate_orbs.py" "$DST_THEME/"
fi
if [ -f "$SRC_THEME/zephyr-settings.py" ]; then
    install -m 755 "$SRC_THEME/zephyr-settings.py" /usr/local/bin/zephyr-settings
fi
if [ -f "$SRC_THEME/orbs/orb_a.png" ]; then
    cp -f "$SRC_THEME"/orbs/*.png "$DST_THEME/orbs/"
else
    python3 "$DST_THEME/generate_orbs.py" "$DST_THEME/orbs" "#ffb68f" || true
fi

echo "[2/4] Writing SDDM theme config..."
mkdir -p "$CONF_DIR"
cat > "$CONF_DIR/zephyr-theme.conf" << EOF
[Theme]
Current=zephyr
Dirs=/usr/share/sddm/themes
EOF

echo "[3/4] Setting up wallpaper access for sddm user..."
WALLPAPER=$(readlink -f "$USER_HOME/.local/state/velvet-wall-current" 2>/dev/null || true)
if [ -n "$WALLPAPER" ] && [ -f "$WALLPAPER" ]; then
    mkdir -p /var/lib/sddm/wallpapers
    ln -sf "$WALLPAPER" /var/lib/sddm/wallpapers/current.png
    chmod 755 /var/lib/sddm/wallpapers
    chmod -R o+r /var/lib/sddm/wallpapers 2>/dev/null || true
    sed -i "s|^wallpaper=.*|wallpaper=/var/lib/sddm/wallpapers/current.png|" "$DST_THEME/theme.conf"
    echo "    linked: $WALLPAPER -> /var/lib/sddm/wallpapers/current.png"
else
    echo "    WARNING: could not resolve $USER_HOME/.local/state/velvet-wall-current"
fi

echo "[4/4] Installing sync helpers..."
install -m 755 "$USER_HOME/bin/sync-sddm-with-velvet.sh" /usr/local/bin/sync-zephyr
install -m 755 "$USER_HOME/bin/wallpaper-to-sddm.py" /usr/local/bin/wallpaper-to-sddm.py
install -m 755 "$USER_HOME/bin/velvet-zephyr-sync" /usr/local/bin/velvet-zephyr-sync
install -m 755 "$USER_HOME/.local/bin/velvet-sddm-avatar" /usr/local/bin/velvet-sddm-avatar 2>/dev/null || true

# Allow the desktop user to refresh the login theme without a password prompt
mkdir -p /etc/polkit-1/rules.d
cat > /etc/polkit-1/rules.d/49-velvet-zephyr.rules << EOF
polkit.addRule(function(action, subject) {
    if (action.id == "org.freedesktop.policykit.exec" &&
        subject.user == "$USER_NAME" &&
        action.lookup("program") == "/usr/local/bin/velvet-zephyr-sync") {
        return polkit.Result.YES;
    }
});
EOF
chmod 644 /etc/polkit-1/rules.d/49-velvet-zephyr.rules
# Re-sync everything (wallpaper, palette, profile picture) into the installed theme
/usr/local/bin/velvet-zephyr-sync >/dev/null 2>&1 || true

echo
echo "Installation complete."
echo "Apply with:  sudo systemctl restart sddm   (or reboot)"
echo "Revert:      sudo rm $CONF_DIR/zephyr-theme.conf"
