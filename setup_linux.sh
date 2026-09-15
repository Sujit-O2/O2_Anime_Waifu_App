#!/bin/bash
# O2-WAIFU Linux Setup Script
set -e

echo "=== O2-WAIFU Linux Setup ==="

# Check dependencies
echo "[1/6] Checking dependencies..."
check_cmd() {
    if ! command -v "$1" &>/dev/null; then
        echo "  Installing $1..."
        if command -v dnf &>/dev/null; then
            sudo dnf install -y "$2" 2>/dev/null || echo "  WARN: Could not install $1"
        elif command -v apt &>/dev/null; then
            sudo apt install -y "$2" 2>/dev/null || echo "  WARN: Could not install $1"
        fi
    else
        echo "  ✓ $1 found"
    fi
}

check_cmd "arecord" "alsa-utils"
check_cmd "aplay" "alsa-utils"
check_cmd "notify-send" "libnotify"
check_cmd "piper" ""
check_cmd "python3" "python3"
check_cmd "xclip" "xclip"
check_cmd "nmcli" "NetworkManager"
check_cmd "upower" "upower"

# Install Python packages
echo "[2/6] Installing Python packages..."
pip3 install vosk 2>/dev/null || echo "  WARN: vosk install failed"
pip3 install openwakeword 2>/dev/null || echo "  WARN: openwakeword install failed"

# Download voice models
echo "[3/6] Downloading voice models..."
mkdir -p ~/.local/share/piper-voices/en/en_US/amy/medium
mkdir -p ~/.local/share/vosk-models
mkdir -p ~/.local/share/wakeword
mkdir -p ~/.local/bin

# Download Piper if not present
if [ ! -f ~/.local/bin/piper ]; then
    echo "  Downloading Piper..."
    PIPER_VERSION="2023.11.14-2"
    ARCH=$(uname -m)
    if [ "$ARCH" = "x86_64" ]; then
        wget -q "https://github.com/rhasspy/piper/releases/download/${PIPER_VERSION}/piper_linux_x86_64.tar.gz" -O /tmp/piper.tar.gz 2>/dev/null || true
        tar -xzf /tmp/piper.tar.gz -C /tmp/ 2>/dev/null || true
        cp /tmp/piper/piper ~/.local/bin/piper 2>/dev/null || echo "  WARN: Piper download failed"
        chmod +x ~/.local/bin/piper 2>/dev/null || true
    fi
fi

# Download Piper voice model if not present
if [ ! -f ~/.local/share/piper-voices/en/en_US/amy/medium/en_US-amy-medium.onnx ]; then
    echo "  Downloading Piper voice model..."
    wget -q "https://huggingface.co/rhasspy/piper-voices/resolve/main/en/en_US/amy/medium/en_US-amy-medium.onnx" \
        -O ~/.local/share/piper-voices/en/en_US/amy/medium/en_US-amy-medium.onnx 2>/dev/null || echo "  WARN: Piper model download failed"
fi

# Download Vosk model if not present
if [ ! -d ~/.local/share/vosk-models/vosk-model-small-en-us-0.15 ]; then
    echo "  Downloading Vosk model..."
    wget -q "https://alphacephei.com/vosk/models/vosk-model-small-en-us-0.15.zip" -O /tmp/vosk.zip 2>/dev/null || true
    cd /tmp && unzip -o vosk.zip -d ~/.local/share/vosk-models/ 2>/dev/null || echo "  WARN: Vosk model download failed"
    cd -
fi

# Build the app
echo "[4/6] Building the app..."
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"
export PKG_CONFIG_PATH="$HOME/.local/lib/pkgconfig"
mkdir -p build/native_assets/linux
flutter pub get
flutter build linux --debug

# Install .desktop file
echo "[5/6] Installing desktop entry..."
mkdir -p ~/.local/share/applications
cp linux/com.anime_waifu.desktop ~/.local/share/applications/
update-desktop-database ~/.local/share/applications/ 2>/dev/null || true

# Create symlink for easy launching
echo "[6/6] Creating convenience links..."
mkdir -p ~/.local/bin
ln -sf "$SCRIPT_DIR/build/linux/x64/debug/bundle/anime_waifu" ~/.local/bin/o2-waifu

echo ""
echo "=== Setup Complete! ==="
echo "Run with: ~/.local/bin/o2-waifu"
echo "Or find 'O2 Waifu' in your app launcher"
echo ""
