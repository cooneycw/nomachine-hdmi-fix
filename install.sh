#!/bin/bash
# NoMachine HDMI Dummy Plug Resolution Fix - Installer
# Run with: sudo ./install.sh

set -e

# Configuration - modify these as needed
RESOLUTION="1920x1080"
OUTPUT="HDMI-0"

echo "=== NoMachine HDMI Dummy Plug Resolution Fix ==="
echo "Target resolution: ${RESOLUTION}"
echo "Output: ${OUTPUT}"
echo ""

# Check if running as root
if [ "$EUID" -ne 0 ]; then
    echo "Please run as root: sudo ./install.sh"
    exit 1
fi

# Get the real user (not root)
REAL_USER="${SUDO_USER:-$USER}"
REAL_HOME=$(getent passwd "$REAL_USER" | cut -d: -f6)

echo "[1/6] Installing NVIDIA X configuration..."
mkdir -p /etc/X11/xorg.conf.d
cp configs/10-hdmi-resolution.conf /etc/X11/xorg.conf.d/
echo "  ✓ Created /etc/X11/xorg.conf.d/10-hdmi-resolution.conf"

echo "[2/6] Installing resolution script..."
cp configs/set-resolution.sh /usr/local/bin/
chmod +x /usr/local/bin/set-resolution.sh
echo "  ✓ Created /usr/local/bin/set-resolution.sh"

echo "[3/6] Installing GDM autostart..."
mkdir -p /usr/share/gdm/greeter/autostart
cat > /usr/share/gdm/greeter/autostart/set-resolution.desktop << EOF
[Desktop Entry]
Type=Application
Name=Set Resolution
Exec=/usr/local/bin/set-resolution.sh
X-GNOME-Autostart-Phase=Initialization
EOF
echo "  ✓ Created /usr/share/gdm/greeter/autostart/set-resolution.desktop"

echo "[4/6] Installing user autostart for ${REAL_USER}..."
mkdir -p "${REAL_HOME}/.config/autostart"
cp configs/set-resolution.desktop "${REAL_HOME}/.config/autostart/"
chown -R "${REAL_USER}:${REAL_USER}" "${REAL_HOME}/.config/autostart"
echo "  ✓ Created ${REAL_HOME}/.config/autostart/set-resolution.desktop"

echo "[5/6] Installing GDM monitor configuration..."
mkdir -p /var/lib/gdm3/.config
cp configs/monitors.xml /var/lib/gdm3/.config/
chown gdm:gdm /var/lib/gdm3/.config/monitors.xml
echo "  ✓ Created /var/lib/gdm3/.config/monitors.xml"

echo "[6/6] Installing user monitor configuration..."
mkdir -p "${REAL_HOME}/.config"
cp configs/monitors.xml "${REAL_HOME}/.config/"
chown "${REAL_USER}:${REAL_USER}" "${REAL_HOME}/.config/monitors.xml"
echo "  ✓ Created ${REAL_HOME}/.config/monitors.xml"

echo ""
echo "=== Installation Complete ==="
echo ""
echo "Next steps:"
echo "  1. Find your HDMI dummy plug vendor/product:"
echo "     grep 'DFP-0.*connected' /var/log/Xorg.*.log"
echo ""
echo "  2. Update monitors.xml files if needed (vendor/product values)"
echo ""
echo "  3. Restart GDM:"
echo "     sudo systemctl restart gdm3"
echo ""
echo "  4. Verify resolution:"
echo "     xrandr --current | head -5"
echo ""
