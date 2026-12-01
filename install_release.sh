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

DEVICE_COUNT=$("$ADB_CMD" devices | grep -w "device" | wc -l)
if [ "$DEVICE_COUNT" -eq 0 ]; then
    echo -e "${RED}❌ Error: No Android device detected.${RESET}"
    echo "Please plug in your phone and ensure USB Debugging is enabled."
    exit 1
fi

# 3. Install the APK
echo "📱 Installing optimized arm64 APK to your device..."
"$ADB_CMD" install -r "$APK_PATH"

if [ $? -eq 0 ]; then
    echo -e "\n${GREEN}✅ App installed successfully!${RESET}"
    
    # Optional: Automatically launch the app on the phone
    echo "🚀 Launching the app on your device..."
    "$ADB_CMD" shell monkey -p com.example.anime_waifu -c android.intent.category.LAUNCHER 1 > /dev/null 2>&1
else
    echo -e "\n${RED}❌ Installation failed. See output above.${RESET}"
fi
