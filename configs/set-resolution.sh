#!/bin/bash
# Resolution setting script for NoMachine/HDMI dummy plug
# Place this file in /usr/local/bin/ and make executable

sleep 2
export DISPLAY=:0
xrandr --output HDMI-0 --mode 1920x1080 2>/dev/null || true
