# NoMachine HDMI Dummy Plug Resolution Fix

A complete guide to fixing resolution issues when using NoMachine with HDMI dummy plugs (headless adapters) on NVIDIA GPUs, particularly in Proxmox GPU passthrough scenarios.

## The Problem

When using an HDMI dummy plug (headless adapter) for remote desktop access via NoMachine, you may experience:

- **Extreme resolutions** (4K+) that NoMachine struggles to handle
- **Resolution instability** after disconnect/reconnect cycles
- **Missing standard resolutions** like 1920x1080
- **Conflicts between X server and GNOME display settings**

### Root Cause

Many HDMI dummy plugs (especially 4K-capable ones like "FL_ HDMI2K" / Fit-Headless) advertise only high resolutions via their EDID data. Common symptoms:

```
$ xrandr
HDMI-0 connected primary 4096x2304+0+0
   4096x2160     23.98 +
   3840x2160     23.98
   2560x1440     30.00
   # Note: No 1920x1080!
```

Additionally, GNOME/mutter may conflict with X server settings, causing the resolution to reset unpredictably.

## Environment

This fix was developed and tested on:

- **OS**: Ubuntu 22.04 LTS
- **GPU**: NVIDIA GeForce RTX 3090 Ti (GPU passthrough from Proxmox)
- **Driver**: NVIDIA 580.95.05
- **Desktop**: GNOME (GDM3)
- **Remote Access**: NoMachine (physical desktop session)
- **HDMI Dummy Plug**: FL_ HDMI2K (Fit-Headless 4K adapter)

## Solution Overview

The fix involves:

1. **NVIDIA X configuration** - Override mode validation to allow 1920x1080
2. **GNOME monitors.xml** - Tell GNOME to use 1920x1080
3. **Autostart scripts** - Ensure resolution is set after login

## Installation

### Step 1: Create NVIDIA X Configuration

Create `/etc/X11/xorg.conf.d/10-hdmi-resolution.conf`:

```bash
sudo tee /etc/X11/xorg.conf.d/10-hdmi-resolution.conf << 'EOF'
Section "Device"
    Identifier "nvidia"
    Driver "nvidia"
    Option "ModeValidation" "NoMaxPClkCheck,NoEdidMaxPClkCheck,NoMaxSizeCheck,NoHorizSyncCheck,NoVertRefreshCheck,NoVirtualSizeCheck,NoEdidModes,AllowNonEdidModes"
    Option "UseEdidFreqs" "false"
    Option "ExactModeTimingsDVI" "true"
EndSection

Section "Screen"
    Identifier "Screen0"
    Device "nvidia"
    Monitor "HDMI-0"
    DefaultDepth 24
    Option "MetaModes" "1920x1080"
    SubSection "Display"
        Depth 24
        Modes "1920x1080" "1280x720"
    EndSubSection
EndSection

Section "Monitor"
    Identifier "HDMI-0"
    HorizSync 30-83
    VertRefresh 50-75
    Modeline "1920x1080" 148.50 1920 2008 2052 2200 1080 1084 1089 1125 +hsync +vsync
    Option "PreferredMode" "1920x1080"
EndSection
EOF
```

### Step 2: Create Resolution Script

```bash
sudo tee /usr/local/bin/set-resolution.sh << 'EOF'
#!/bin/bash
sleep 2
export DISPLAY=:0
xrandr --output HDMI-0 --mode 1920x1080 2>/dev/null || true
EOF
sudo chmod +x /usr/local/bin/set-resolution.sh
```

### Step 3: Create GDM Autostart

```bash
sudo mkdir -p /usr/share/gdm/greeter/autostart
sudo tee /usr/share/gdm/greeter/autostart/set-resolution.desktop << 'EOF'
[Desktop Entry]
Type=Application
Name=Set Resolution
Exec=/usr/local/bin/set-resolution.sh
X-GNOME-Autostart-Phase=Initialization
EOF
```

### Step 4: Create User Autostart

```bash
mkdir -p ~/.config/autostart
tee ~/.config/autostart/set-resolution.desktop << 'EOF'
[Desktop Entry]
Type=Application
Name=Set Resolution
Exec=/usr/local/bin/set-resolution.sh
X-GNOME-Autostart-Phase=Applications
EOF
```

### Step 5: Create GNOME Monitor Configurations

For GDM (login screen):
```bash
sudo tee /var/lib/gdm3/.config/monitors.xml << 'EOF'
<monitors version="2">
  <configuration>
    <logicalmonitor>
      <x>0</x>
      <y>0</y>
      <scale>1</scale>
      <primary>yes</primary>
      <monitor>
        <monitorspec>
          <connector>HDMI-0</connector>
          <vendor>FL_</vendor>
          <product>HDMI2K</product>
          <serial></serial>
        </monitorspec>
        <mode>
          <width>1920</width>
          <height>1080</height>
          <rate>60.00</rate>
        </mode>
      </monitor>
    </logicalmonitor>
  </configuration>
</monitors>
EOF
sudo chown gdm:gdm /var/lib/gdm3/.config/monitors.xml
```

For user session:
```bash
mkdir -p ~/.config
tee ~/.config/monitors.xml << 'EOF'
<monitors version="2">
  <configuration>
    <logicalmonitor>
      <x>0</x>
      <y>0</y>
      <scale>1</scale>
      <primary>yes</primary>
      <monitor>
        <monitorspec>
          <connector>HDMI-0</connector>
          <vendor>FL_</vendor>
          <product>HDMI2K</product>
          <serial></serial>
        </monitorspec>
        <mode>
          <width>1920</width>
          <height>1080</height>
          <rate>60.00</rate>
        </mode>
      </monitor>
    </logicalmonitor>
  </configuration>
</monitors>
EOF
```

### Step 6: Restart GDM

```bash
sudo systemctl restart gdm3
```

## Verification

After restart, verify the resolution:

```bash
xrandr --current | head -5
```

Expected output:
```
Screen 0: minimum 8 x 8, current 1920 x 1080, maximum 32767 x 32767
HDMI-0 connected primary 1920x1080+0+0 ...
```

## Customization

### Different Resolution

To use a different resolution (e.g., 2560x1440), modify:

1. In `10-hdmi-resolution.conf`: Change `MetaModes` and `Modes`
2. In `set-resolution.sh`: Change the `--mode` parameter
3. In `monitors.xml` files: Change `<width>` and `<height>`

### Different HDMI Dummy Plug

Find your dummy plug's vendor/product info:
```bash
grep -i "DFP-0" /var/log/Xorg.*.log | grep connected
```

Update the `<vendor>` and `<product>` tags in `monitors.xml` accordingly.

### Different Output Port

If using DisplayPort instead of HDMI:
1. Replace `HDMI-0` with `DP-0` (or appropriate port)
2. Replace `DFP-0` references as needed

## Troubleshooting

### Check Xorg Log for Errors

```bash
grep -iE '(error|warning|mode|edid)' /var/log/Xorg.*.log | tail -50
```

### Verify Mode Validation is Applied

```bash
grep "Mode Validation" /var/log/Xorg.*.log
```

Should show:
```
Mode Validation Overrides for FL_ HDMI2K (DFP-0):
    NoEdidModes
    AllowNonEdidModes
```

### Resolution Resets After NoMachine Disconnect

Run the resolution script manually:
```bash
/usr/local/bin/set-resolution.sh
```

### GDM Won't Start

If GDM fails to start after these changes:
```bash
# Boot to recovery mode or SSH in, then:
sudo rm /etc/X11/xorg.conf.d/10-hdmi-resolution.conf
sudo systemctl restart gdm3
```

## How It Works

### The ModeValidation Flags

| Flag | Purpose |
|------|---------|
| `NoMaxPClkCheck` | Ignore maximum pixel clock limits |
| `NoEdidMaxPClkCheck` | Ignore EDID pixel clock limits |
| `NoMaxSizeCheck` | Ignore maximum resolution limits |
| `NoHorizSyncCheck` | Ignore horizontal sync limits |
| `NoVertRefreshCheck` | Ignore vertical refresh limits |
| `NoVirtualSizeCheck` | Ignore virtual size limits |
| `NoEdidModes` | Don't use modes from EDID |
| `AllowNonEdidModes` | Allow modes not in EDID |

### Why Autostart Scripts?

GNOME's mutter window manager reads `monitors.xml` but may not apply it correctly with non-standard EDIDs. The autostart scripts ensure xrandr sets the resolution after GNOME initializes, overriding any incorrect automatic configuration.

## Files Reference

| File | Purpose |
|------|---------|
| `/etc/X11/xorg.conf.d/10-hdmi-resolution.conf` | NVIDIA X configuration |
| `/usr/local/bin/set-resolution.sh` | Resolution setting script |
| `/usr/share/gdm/greeter/autostart/set-resolution.desktop` | GDM autostart |
| `~/.config/autostart/set-resolution.desktop` | User session autostart |
| `/var/lib/gdm3/.config/monitors.xml` | GDM monitor config |
| `~/.config/monitors.xml` | User monitor config |

## License

MIT License - Feel free to use and modify as needed.

## Contributing

Issues and pull requests welcome! If you've tested this on different hardware or found improvements, please contribute.
