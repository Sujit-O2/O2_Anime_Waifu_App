#!/usr/bin/env bash

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
CYAN='\033[0;36m'
RESET='\033[0m'

APK_PATH="build/app/outputs/flutter-apk/app-arm64-v8a-release.apk"

echo -e "${CYAN}=== O2 Anime Waifu App Installer ===${RESET}\n"

# 1. Check if APK exists
if [ ! -f "$APK_PATH" ]; then
    echo -e "${RED}❌ Error: APK not found!${RESET}"
    echo "Expected it at: $APK_PATH"
    echo -e "Did you forget to run ${CYAN}bash build_release.sh${RESET}?"
    exit 1
fi

# 2. Find ADB (fallback to Android SDK default path if not in global PATH)
ADB_CMD="adb"
if ! command -v adb &> /dev/null; then
    if [ -f "$HOME/Android/Sdk/platform-tools/adb" ]; then
        ADB_CMD="$HOME/Android/Sdk/platform-tools/adb"
    elif [ -n "$ANDROID_HOME" ] && [ -f "$ANDROID_HOME/platform-tools/adb" ]; then
        ADB_CMD="$ANDROID_HOME/platform-tools/adb"
    else
        echo -e "${RED}❌ Error: 'adb' command not found in PATH or default SDK locations.${RESET}"
        exit 1
    fi
fi

mapfile -t DEVICES < <("$ADB_CMD" devices | tail -n +2 | while read -r serial state; do
    [ "$state" = "device" ] && printf '%s\n' "$serial"
done)
DEVICE_COUNT=${#DEVICES[@]}
if [ "$DEVICE_COUNT" -eq 0 ]; then
    echo -e "${RED}❌ Error: No Android device detected.${RESET}"
    echo "Please plug in your phone and ensure USB Debugging is enabled."
    exit 1
fi

if [ -n "${ADB_SERIAL:-}" ]; then
    SELECTED_DEVICE="$ADB_SERIAL"
elif [ "$DEVICE_COUNT" -eq 1 ]; then
    SELECTED_DEVICE="${DEVICES[0]}"
else
    echo -e "${CYAN}Multiple devices detected:${RESET}"
    for i in "${!DEVICES[@]}"; do
        model=$("$ADB_CMD" -s "${DEVICES[$i]}" shell getprop ro.product.model 2>/dev/null | tr -d '\r')
        printf "  %d) %s (%s)\n" "$((i + 1))" "${DEVICES[$i]}" "${model:-unknown}"
    done
    while true; do
        read -r -p "Select device [1-$DEVICE_COUNT]: " choice
        if [[ "$choice" =~ ^[0-9]+$ ]] && [ "$choice" -ge 1 ] && [ "$choice" -le "$DEVICE_COUNT" ]; then
            SELECTED_DEVICE="${DEVICES[$((choice - 1))]}"
            break
        fi
        echo -e "${RED}Invalid selection.${RESET}"
    done
fi

if ! printf '%s\n' "${DEVICES[@]}" | grep -qx "$SELECTED_DEVICE"; then
    echo -e "${RED}❌ Error: Device '$SELECTED_DEVICE' is not connected.${RESET}"
    exit 1
fi

ADB=("$ADB_CMD" -s "$SELECTED_DEVICE")
echo -e "📱 Selected device: ${CYAN}$SELECTED_DEVICE${RESET}"

DEVICE_ABIS=$("${ADB[@]}" shell getprop ro.product.cpu.abilist 2>/dev/null | tr -d '\r')
if [[ "$APK_PATH" == *arm64* ]] && [[ "$DEVICE_ABIS" != *arm64-v8a* ]]; then
    echo -e "${RED}❌ Error: Selected device does not support arm64-v8a.${RESET}"
    echo "Device ABIs: ${DEVICE_ABIS:-unknown}"
    echo "Build an x86_64 APK for this emulator, or select your phone."
    exit 1
fi

# 3. Install the APK
echo "📱 Installing optimized arm64 APK..."
"${ADB[@]}" install -r "$APK_PATH"

if [ $? -eq 0 ]; then
    echo -e "\n${GREEN}✅ App installed successfully!${RESET}"

    # Optional: Automatically launch the app on the phone
    echo "🚀 Launching the app on your device..."
    "${ADB[@]}" shell monkey -p com.example.anime_waifu -c android.intent.category.LAUNCHER 1 > /dev/null 2>&1
else
    echo -e "\n${RED}❌ Installation failed. See output above.${RESET}"
fi
