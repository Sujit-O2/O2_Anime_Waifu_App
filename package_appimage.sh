#!/bin/bash
# Creates an AppImage from the debug build
set -e

APPDIR="/tmp/O2Waifu.AppDir"
BUNDLE_DIR="build/linux/x64/debug/bundle"

echo "Creating AppImage..."

# Create AppDir structure
rm -rf "$APPDIR"
mkdir -p "$APPDIR/usr/bin"
mkdir -p "$APPDIR/usr/share/applications"
mkdir -p "$APPDIR/usr/share/icons/hicolor/256x256/apps"

# Copy bundle
cp -r "$BUNDLE_DIR"/* "$APPDIR/usr/bin/"

# Create desktop entry
cat > "$APPDIR/com.anime_waifu.desktop" << 'EOF'
[Desktop Entry]
Name=O2 Waifu
Comment=AI Voice Assistant
Exec=anime_waifu
Icon=anime_waifu
Terminal=false
Type=Application
Categories=Utility;AudioVideo;Audio;
EOF

# Download appimagetool if not present
if ! command -v appimagetool &>/dev/null; then
    wget -q "https://github.com/AppImage/AppImageKit/releases/download/continuous/appimagetool-x86_64.AppImage" \
        -O /tmp/appimagetool 2>/dev/null
    chmod +x /tmp/appimagetool
fi

/tmp/appimagetool "$APPDIR" "O2-Waifu-x86_64.AppImage" 2>/dev/null
echo "Created: O2-Waifu-x86_64.AppImage"
