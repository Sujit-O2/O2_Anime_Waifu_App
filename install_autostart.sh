#!/bin/bash
mkdir -p ~/.config/autostart
cat > ~/.config/autostart/com.anime_waifu.desktop << EOF
[Desktop Entry]
Name=O2 Waifu
Comment=AI Voice Assistant
Exec=/home/$(whoami)/.local/bin/o2-waifu
Terminal=false
Type=Application
X-GNOME-Autostart-enabled=true
EOF
echo "Auto-start installed. App will launch on next login."
