#!/usr/bin/env bash

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
RESET='\033[0m'

APK_PATH="build/app/outputs/flutter-apk/app-arm64-v8a-release.apk"
WIFI_TARGET="${ADB_WIFI_TARGET:-}"
TARGET_SERIAL=""
LAUNCH_APP=1
SCAN_NETWORK=0
SCAN_TARGETS=()

usage() {
  cat <<'EOF'
Usage: install_release.sh [options]

Options:
  -w, --wifi HOST[:PORT|auto]  Install over Wi-Fi via adb connect (default port 5555)
  -s, --scan                   Scan the local Wi-Fi subnet and pick a detected phone
  -d, --device SERIAL          Use a specific adb device serial
  -n, --no-launch              Install only; do not launch the app
  -h, --help                   Show this help

Examples:
  bash install_release.sh
  bash install_release.sh --scan
  bash install_release.sh --wifi auto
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
    -s|--scan)
      SCAN_NETWORK=1
      shift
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

case "$WIFI_TARGET" in
  auto|scan)
    SCAN_NETWORK=1
    WIFI_TARGET=""
    ;;
esac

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

device_state() {
  "$ADB_CMD" devices | awk -v serial="$1" '$1 == serial {print $2; exit}'
}

device_label() {
  local serial="$1"
  local model
  model="$("$ADB_CMD" -s "$serial" shell getprop ro.product.model 2>/dev/null | tr -d '\r\n')"
  if [ -n "$model" ]; then
    printf '%s - %s' "$serial" "$model"
  else
    printf '%s' "$serial"
  fi
}

add_target() {
  local serial="$1"
  local existing
  [ -z "$serial" ] && return 0
  for existing in "${SCAN_TARGETS[@]}"; do
    [ "$existing" = "$serial" ] && return 0
  done
  SCAN_TARGETS+=("$serial")
}

local_subnet() {
  local route_line iface local_ip prefix base
  if command -v ip > /dev/null 2>&1; then
    route_line="$(ip route get 8.8.8.8 2>/dev/null)"
    iface="$(printf '%s\n' "$route_line" | awk '{for (i = 1; i <= NF; i++) if ($i == "dev") {print $(i + 1); exit}}')"
    local_ip="$(printf '%s\n' "$route_line" | awk '{for (i = 1; i <= NF; i++) if ($i == "src") {print $(i + 1); exit}}')"
    if [ -z "$iface" ] || [ -z "$local_ip" ]; then
      iface="$(ip -4 -o addr show scope global 2>/dev/null | awk 'NR == 1 {print $2}')"
      local_ip="$(ip -4 -o addr show dev "$iface" scope global 2>/dev/null | awk 'NR == 1 {split($4, a, "/"); print a[1]}')"
    fi
    prefix="$(ip -4 -o addr show dev "$iface" scope global 2>/dev/null | awk 'NR == 1 {split($4, a, "/"); print a[2]}')"
    prefix="${prefix:-24}"
    base="$(printf '%s\n' "$local_ip" | awk -F. '{print $1 "." $2 "." $3}')"
    printf '%s/%s\n' "$base" "$prefix"
    return 0
  fi
  return 1
}

scan_wifi_devices() {
  local subnet base prefix tmp_file ip target connect_output

  if ! subnet="$(local_subnet)"; then
    echo -e "${RED}❌ Error: could not detect the laptop Wi-Fi subnet (ip command missing).${RESET}"
    echo "Use: bash install_release.sh --wifi PHONE_IP"
    exit 1
  fi

  base="${subnet%/*}"
  prefix="${subnet##*/}"
  echo -e "${YELLOW}🔎 Scanning ${base}.0/${prefix} for ADB-enabled phones...${RESET}"

  tmp_file="$(mktemp)"
  if command -v nmap > /dev/null 2>&1; then
    nmap -n -p 5555 --open -oG - "${base}.0/${prefix}" 2>/dev/null \
      | awk '/Ports:/ {for (i = 1; i <= NF; i++) if ($i ~ /^5555\/open/) print $2}' > "$tmp_file"
  elif command -v timeout > /dev/null 2>&1 && command -v xargs > /dev/null 2>&1 && command -v seq > /dev/null 2>&1; then
    seq 1 254 | xargs -P 48 -I{} bash -c 'ip="'"$base"'.{}"; if timeout 0.2 bash -c "exec 3<>/dev/tcp/$ip/5555" 2>/dev/null; then echo "$ip"; fi' >> "$tmp_file"
  else
    echo -e "${RED}❌ Error: install nmap or coreutils timeout to scan the Wi-Fi subnet.${RESET}"
    rm -f "$tmp_file"
    exit 1
  fi

  sort -u "$tmp_file" -o "$tmp_file"
  while read -r ip; do
    [ -z "$ip" ] && continue
    target="$ip:5555"
    connect_output="$("$ADB_CMD" connect "$target" 2>&1)"
    if [ "$(device_state "$target")" = "device" ]; then
      add_target "$target"
    elif echo "$connect_output" | grep -Eqi "unauthorized|offline"; then
      echo -e "${YELLOW}⚠️  $target is reachable but not authorized. Accept the USB/ADB prompt on the phone.${RESET}"
    fi
  done < "$tmp_file"
  rm -f "$tmp_file"
}

select_target() {
  local include_usb="$1"
  local serial choice

  if [ "$include_usb" = "1" ]; then
    while read -r serial; do
      add_target "$serial"
    done < <(list_devices)
  fi

  scan_wifi_devices

  if [ "${#SCAN_TARGETS[@]}" -eq 0 ]; then
    echo -e "${RED}❌ Error: no phones detected.${RESET}"
    echo "Enable Wireless debugging / ADB over Wi-Fi on the phone, or connect it by USB once."
    exit 1
  fi

  if [ "${#SCAN_TARGETS[@]}" -eq 1 ]; then
    TARGET_SERIAL="${SCAN_TARGETS[0]}"
    echo -e "${GREEN}✅ Detected one device: $(device_label "$TARGET_SERIAL")${RESET}"
    return
  fi

  echo -e "${CYAN}📱 Detected devices:${RESET}"
  for i in "${!SCAN_TARGETS[@]}"; do
    echo "  [$((i + 1))] $(device_label "${SCAN_TARGETS[$i]}")"
  done

  if [ ! -t 0 ]; then
    TARGET_SERIAL="${SCAN_TARGETS[0]}"
    echo -e "${GREEN}✅ Auto-selected first device: $(device_label "$TARGET_SERIAL")${RESET}"
    return
  fi

  while true; do
    read -r -p "Select device number [1-${#SCAN_TARGETS[@]}]: " choice
    case "$choice" in
      ''|*[!0-9]*)
        echo -e "${RED}Enter a number.${RESET}"
        continue
        ;;
    esac
    if [ "$choice" -ge 1 ] && [ "$choice" -le "${#SCAN_TARGETS[@]}" ]; then
      TARGET_SERIAL="${SCAN_TARGETS[$((choice - 1))]}"
      echo -e "${GREEN}✅ Selected: $(device_label "$TARGET_SERIAL")${RESET}"
      return
    fi
    echo -e "${RED}Invalid selection.${RESET}"
  done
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

if [ -z "$TARGET_SERIAL" ] && [ "$SCAN_NETWORK" -eq 1 ]; then
  select_target 1
fi

if [ -z "$TARGET_SERIAL" ]; then
  TARGET_SERIAL="$(list_devices | sed -n '1p')"
fi

if [ -z "$TARGET_SERIAL" ]; then
  select_target 0
fi

DEVICE_STATE="$(device_state "$TARGET_SERIAL")"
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
