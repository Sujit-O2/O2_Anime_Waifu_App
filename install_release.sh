#!/usr/bin/env bash

RED='\033[0;31m'
GREEN='\033[0;32m'
CYAN='\033[0;36m'
RESET='\033[0m'

APK_PATH="build/app/outputs/flutter-apk/app-arm64-v8a-release.apk"
WIFI_TARGET="${ADB_WIFI_TARGET:-}"
TARGET_SERIAL=""
LAUNCH_APP=1

usage() {
  cat <<'EOF'
Usage: install_release.sh [options]

Options:
  -w, --wifi HOST[:PORT]  Install over Wi-Fi via adb connect (default port 5555)
  -d, --device SERIAL     Use a specific adb device serial
  -n, --no-launch         Install only; do not launch the app
  -h, --help              Show this help

Examples:
  bash install_release.sh
  bash install_release.sh --wifi 192.168.1.25
  bash install_release.sh --wifi 192.168.1.25:5555 --no-launch
  ADB_WIFI_TARGET=192.168.1.25 bash install_release.sh
EOF
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    -w|--wifi)
      if [ -z "$2" ]; then
        echo -e "${RED}❌ Error: --wifi needs a host or host:port${RESET}"
        exit 1
      fi
      WIFI_TARGET="$2"
      shift 2
      ;;
    -d|--device)
      if [ -z "$2" ]; then
        echo -e "${RED}❌ Error: --device needs a serial${RESET}"
        exit 1
      fi
      TARGET_SERIAL="$2"
      shift 2
      ;;
    -n|--no-launch)
      LAUNCH_APP=0
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo -e "${RED}❌ Error: unknown option: $1${RESET}"
      usage
      exit 1
      ;;
  esac
done

echo -e "${CYAN}=== O2 Anime Waifu App Installer ===${RESET}\n"

if [ ! -f "$APK_PATH" ]; then
    echo -e "${RED}❌ Error: APK not found!${RESET}"
    echo "Expected it at: $APK_PATH"
    echo -e "Did you forget to run ${CYAN}bash build_release.sh${RESET}?"
    exit 1
fi

ADB_CMD="adb"
if ! command -v adb &> /dev/null; then
    if [ -f "$HOME/Android/Sdk/platform-tools/adb" ]; then
        ADB_CMD="$HOME/Android/Sdk/platform-tools/adb"
    elif [ -n "$ANDROID_HOME" ] && [ -f "$ANDROID_HOME/platform-tools/adb" ]; then
        ADB_CMD="$ANDROID_HOME/platform-tools/adb"
    elif [ -n "$ANDROID_SDK_ROOT" ] && [ -f "$ANDROID_SDK_ROOT/platform-tools/adb" ]; then
        ADB_CMD="$ANDROID_SDK_ROOT/platform-tools/adb"
    else
        echo -e "${RED}❌ Error: 'adb' command not found in PATH or default SDK locations.${RESET}"
        exit 1
    fi
fi

list_devices() {
  "$ADB_CMD" devices | awk 'NR > 1 && $2 == "device" {print $1}'
}

if [ -n "$WIFI_TARGET" ]; then
  case "$WIFI_TARGET" in
    *:*) ;;
    *) WIFI_TARGET="$WIFI_TARGET:5555" ;;
  esac

  echo "📶 Connecting to Wi-Fi device at $WIFI_TARGET..."
  CONNECT_OUTPUT="$("$ADB_CMD" connect "$WIFI_TARGET" 2>&1)"
  echo "$CONNECT_OUTPUT"

  if ! echo "$CONNECT_OUTPUT" | grep -Eqi "connected|already connected"; then
    USB_SERIAL="$(list_devices | sed -n '1p')"
    WIFI_PORT="${WIFI_TARGET##*:}"
    if [ -n "$USB_SERIAL" ]; then
      echo "🔌 Switching $USB_SERIAL to TCP/IP port $WIFI_PORT..."
      "$ADB_CMD" -s "$USB_SERIAL" tcpip "$WIFI_PORT"
      sleep 2
      CONNECT_OUTPUT="$("$ADB_CMD" connect "$WIFI_TARGET" 2>&1)"
      echo "$CONNECT_OUTPUT"
    fi
  fi

  TARGET_SERIAL="$WIFI_TARGET"
fi

if [ -z "$TARGET_SERIAL" ]; then
  TARGET_SERIAL="$(list_devices | sed -n '1p')"
fi

if [ -z "$TARGET_SERIAL" ]; then
    echo -e "${RED}❌ Error: No Android device detected.${RESET}"
    echo "Plug in over USB with Debugging enabled, or run: bash install_release.sh --wifi PHONE_IP"
    exit 1
fi

DEVICE_STATE="$("$ADB_CMD" devices | grep -w "$TARGET_SERIAL" | awk 'NR == 1 {print $2}')"
if [ "$DEVICE_STATE" != "device" ]; then
    echo -e "${RED}❌ Error: device '$TARGET_SERIAL' is not online.${RESET}"
    "$ADB_CMD" devices
    exit 1
fi

ADB_ARGS=(-s "$TARGET_SERIAL")

echo "📱 Installing optimized arm64 APK to $TARGET_SERIAL..."
if "$ADB_CMD" "${ADB_ARGS[@]}" install -r "$APK_PATH"; then
    echo -e "\n${GREEN}✅ App installed successfully!${RESET}"
    if [ "$LAUNCH_APP" -eq 1 ]; then
      echo "🚀 Launching the app..."
      "$ADB_CMD" "${ADB_ARGS[@]}" shell monkey -p com.example.anime_waifu -c android.intent.category.LAUNCHER 1 > /dev/null 2>&1
    fi
else
    echo -e "\n${RED}❌ Installation failed. See output above.${RESET}"
    exit 1
fi
