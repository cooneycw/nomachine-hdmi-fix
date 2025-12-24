#!/bin/bash
# NoMachine HDMI Dummy Plug Resolution Fix - Uninstaller
# Run with: sudo ./uninstall.sh

set -e

echo "=== NoMachine HDMI Dummy Plug Resolution Fix - Uninstaller ==="
echo ""

# Check if running as root
if [ "$EUID" -ne 0 ]; then
    echo "Please run as root: sudo ./uninstall.sh"
    exit 1
fi

# Get the real user (not root)
REAL_USER="${SUDO_USER:-$USER}"
REAL_HOME=$(getent passwd "$REAL_USER" | cut -d: -f6)

echo "Removing installed files..."

rm -f /etc/X11/xorg.conf.d/10-hdmi-resolution.conf && echo "  ✓ Removed X configuration"
rm -f /usr/local/bin/set-resolution.sh && echo "  ✓ Removed resolution script"
rm -f /usr/share/gdm/greeter/autostart/set-resolution.desktop && echo "  ✓ Removed GDM autostart"
rm -f "${REAL_HOME}/.config/autostart/set-resolution.desktop" && echo "  ✓ Removed user autostart"
rm -f /var/lib/gdm3/.config/monitors.xml && echo "  ✓ Removed GDM monitors.xml"
rm -f "${REAL_HOME}/.config/monitors.xml" && echo "  ✓ Removed user monitors.xml"

echo ""
echo "=== Uninstall Complete ==="
echo ""
echo "Restart GDM to apply changes:"
echo "  sudo systemctl restart gdm3"
echo ""
