#!/usr/bin/env bash
# Build and install the app on a phone over WiFi (Android Wireless ADB).
#
# First-time setup on the phone (Android 11+):
#   Developer options -> Wireless debugging -> ON
#   1) tool/install_wifi.sh pair 192.168.1.42:37119 123456
#   2) tool/install_wifi.sh 192.168.1.42:42231
#
# Pairing code and connect port come from the phone's wireless-debugging
# screen (they differ). Alternatively, after one USB session, run
# `adb tcpip 5555` and then: tool/install_wifi.sh 192.168.1.42
set -euo pipefail
cd "$(git rev-parse --show-toplevel 2>/dev/null || cd "$(dirname "${BASH_SOURCE[0]}")/..")"

ADB="${ADB:-}"
if [ -z "$ADB" ]; then
  for c in "$(command -v adb || true)" "$HOME/Android/Sdk/platform-tools/adb" \
           "${ANDROID_HOME:-}/platform-tools/adb" "${ANDROID_SDK_ROOT:-}/platform-tools/adb"; do
    if [ -n "$c" ] && [ -x "$c" ]; then ADB="$c"; break; fi
  done
fi
[ -n "$ADB" ] || {
  echo "error: adb not found. Install Android SDK platform-tools or set ADB=/path/to/adb" >&2
  exit 1
}

usage() {
  cat <<EOF
Usage:
  $0                                   # AUTO: discover phone (USB or wireless debugging) → build release → install
  $0 auto [release|debug|profile] [--launch]   # same as above with explicit options
  $0 <ip[:port]> [release|debug|profile] [--launch]
  $0 pair <ip:pair_port> <pairing_code>
  $0 net                   # show connected WiFi SSID, gateway IP and hotspot hints
  $0 status

Examples:
  $0 net                           # check which network/hotspot this PC is on
  $0                                # finds the phone automatically, builds release, installs
  $0 auto debug --launch            # auto-discover, debug build, launch afterwards
  $0 pair 192.168.1.42:37119 123456     # one-time pairing (Android 11+)
  $0 192.168.1.42                       # build release + install over WiFi (port 5555)
  $0 192.168.1.42:42231 debug           # build debug + install (wireless-debugging port)
  $0 status                             # list connected devices
EOF
}

discover_phone() {
  # Prefer a directly attached USB device first.
  local usb
  usb="$("$ADB" devices | awk 'NR>1 && $2=="device" && $1 !~ /:/ {print $1; exit}')"
  if [ -n "$usb" ]; then
    echo "usb $usb"
    return 0
  fi
  # Then mDNS-discovered wireless-debugging services (same WiFi required).
  local addr
  addr="$("$ADB" mdns services 2>/dev/null \
    | grep '_adb-tls-connect' \
    | grep -oE '([0-9]{1,3}\.){3}[0-9]{1,3}:[0-9]+' \
    | head -1)"
  if [ -n "$addr" ]; then
    echo "mdns $addr"
    return 0
  fi
  return 1
}

ARG1="${1:-}"
if [ -z "$ARG1" ] || [ "$ARG1" = "auto" ]; then
  echo "==> Auto-discovering phone via USB / wireless-debugging mDNS…"
  FOUND="$(discover_phone || true)"
  if [ -z "$FOUND" ]; then
    echo "error: no phone found." >&2
    echo "  * enable Wireless debugging on the phone (same WiFi as this PC), or" >&2
    echo "  * plug the phone in via USB, then re-run, or" >&2
    echo "  * pair once: $0 pair <ip>:<pair_port> <code>" >&2
    exit 1
  fi
  MODE="${FOUND%% *}"
  ARG1="${FOUND#* }"
  if [ "$MODE" = "usb" ]; then
    echo "    found USB device: $ARG1"
    ADDR="$ARG1"
    USB=1
  else
    echo "    found wireless-debugging service: $ARG1"
    USB=0
  fi
  # Build: from arg, or ask interactively when none given (Enter = release).
  BUILD=""
  case "${2:-}" in
    "")
      if [ -t 0 ]; then
        printf "Install which build? [r]elease / [d]ebug / [p]rofile (Enter = release): "
        read -r ans
        case "$(printf '%s' "$ans" | tr '[:upper:]' '[:lower:]')" in
          "" | r | release) BUILD=release ;;
          d | debug) BUILD=debug ;;
          p | profile) BUILD=profile ;;
          *) echo "error: unknown build '$ans'" >&2; exit 1 ;;
        esac
      else
        BUILD=release
      fi ;;
    release | debug | profile) BUILD="$2" ;;
    *) echo "error: build must be release|debug|profile (got '$2')" >&2; exit 1 ;;
  esac
  # Launch: from --launch flag, or ask interactively (Enter = no).
  LAUNCH=0
  case "${3:-}" in
    --launch) LAUNCH=1 ;;
    "")
      if [ -t 0 ]; then
        printf "Launch the app after install? [y/N]: "
        read -r launch_ans
        case "$(printf '%s' "$launch_ans" | tr '[:upper:]' '[:lower:]')" in
          y | yes) LAUNCH=1 ;;
          *) LAUNCH=0 ;;
        esac
      fi ;;
    *) echo "error: unknown option '${3}'" >&2; exit 1 ;;
  esac
  SKIP_CONNECT="$USB"
else

if [ "$ARG1" = "pair" ]; then
  "$ADB" pair "${2:?ip:pair_port}" "${3:?pairing code}"
  exit 0
fi
if [ "$ARG1" = "status" ]; then
  "$ADB" devices -l
  exit 0
fi
if [ "$ARG1" = "net" ]; then
  SSID=""
  GW=""
  DEV=""
  LIP=""
  if command -v nmcli >/dev/null 2>&1; then
    SSID="$(nmcli -t -f SSID,ACTIVE dev wifi 2>/dev/null | awk -F: '$NF=="yes"{print $1; exit}')"
  fi
  if command -v ip >/dev/null 2>&1; then
    GW="$(ip route show default 2>/dev/null | awk '{print $3; exit}')"
    DEV="$(ip route show default 2>/dev/null | awk '{print $5; exit}')"
    [ -n "$DEV" ] && LIP="$(ip -brief addr show "$DEV" 2>/dev/null | awk '{print $3}' | cut -d/ -f1)"
  fi
  echo "Connected WiFi SSID : ${SSID:-unknown (nmcli missing)}"
  echo "Interface           : ${DEV:-unknown (ip missing)}"
  echo "Laptop IP           : ${LIP:-unknown}"
  echo "Gateway             : ${GW:-unknown}"
  echo ""
  echo "If this WiFi is your phone's hotspot, the phone IS the gateway (${GW})."
  echo "When wireless debugging is ON, the phone advertises its IP:port there."
  echo "  * Android 11+ : $0 ${GW}:<port> debug --launch   (port from the Wireless debugging screen)"
  echo "  * legacy over USB once : adb tcpip 5555  &&  $0 ${GW}"
  echo "Note: mDNS discovery usually does NOT cross a phone hotspot; explicit IP works."
  exit 0
fi
if [ "$ARG1" = "-h" ] || [ "$ARG1" = "--help" ]; then
  usage
  exit 0
fi

BUILD="${2:-release}"
case "$BUILD" in
  release|debug|profile) ;;
  *) echo "error: build must be release|debug|profile (got '$BUILD')" >&2; exit 1 ;;
esac
LAUNCH=0
case "${3:-}" in
  --launch) LAUNCH=1 ;;
  "") ;;
  *) echo "error: unknown option '${3}'" >&2; exit 1 ;;
esac
fi # end auto/explicit branch

ADDR="$ARG1"
SKIP_CONNECT="${SKIP_CONNECT:-0}"

if [ "$SKIP_CONNECT" = "0" ]; then
  case "$ADDR" in
    *:*) ;;
    *) ADDR="$ADDR:5555" ;;
  esac

  echo "==> adb connect $ADDR"
  CONNECT_OUT="$("$ADB" connect "$ADDR" 2>&1)"
  echo "$CONNECT_OUT"
  case "$CONNECT_OUT" in
    *connected*|*"already connected"*) ;;
    *)
      echo ""
      echo "error: could not connect to $ADDR" >&2
      echo "hints:" >&2
      echo "  * phone and PC must be on the SAME WiFi network" >&2
      echo "  * Android 11+: use the connect port shown under Wireless debugging (changes every time)" >&2
      echo "  * one-time first: adb pair <ip>:<pair_port> <code>" >&2
      echo "  * or USB once: adb tcpip 5555  &&  $0 $ARG1 ${BUILD:-release}" >&2
      echo "  * unauthorized? tap Allow on the phone, then retry" >&2
      echo "  * or just run: $0            (auto-discovery)" >&2
      exit 1
      ;;
  esac
fi

echo "==> flutter build apk --$BUILD"
flutter build apk "--$BUILD"

APK="build/app/outputs/flutter-apk/app-$BUILD.apk"
[ -f "$APK" ] || { echo "error: expected APK not found: $APK" >&2; exit 1; }

echo "==> adb -s $ADDR install -r $APK"
"$ADB" -s "$ADDR" install -r "$APK"

if [ "$LAUNCH" = "1" ]; then
  echo "==> launching com.example.anime_waifu/.MainActivity"
  "$ADB" -s "$ADDR" shell am start -n com.example.anime_waifu/.MainActivity
fi

echo "done: installed $BUILD on $ADDR"
