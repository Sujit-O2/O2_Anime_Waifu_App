#!/usr/bin/env bash
# =============================================================================
#  build_release.sh  —  O2 Anime Waifu App  |  Release APK Builder
#  Usage:  bash build_release.sh
# =============================================================================

set -euo pipefail

# ── Colors ────────────────────────────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
RESET='\033[0m'

# ── Helpers ───────────────────────────────────────────────────────────────────
info()    { echo -e "${CYAN}[INFO]${RESET}  $*"; }
success() { echo -e "${GREEN}[OK]${RESET}    $*"; }
warn()    { echo -e "${YELLOW}[WARN]${RESET}  $*"; }
error()   { echo -e "${RED}[ERROR]${RESET} $*" >&2; exit 1; }
step()    { echo -e "\n${BOLD}${CYAN}━━━ $* ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"; }

# ── Go to project root (wherever this script lives) ───────────────────────────
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo -e "\n${BOLD}${GREEN}╔══════════════════════════════════════════════╗${RESET}"
echo -e "${BOLD}${GREEN}║   O2 Anime Waifu App — Release Build         ║${RESET}"
echo -e "${BOLD}${GREEN}╚══════════════════════════════════════════════╝${RESET}"
info "Project: $SCRIPT_DIR"
info "Time:    $(date '+%Y-%m-%d %H:%M:%S')"

DART_DEFINE_ARGS=()
DART_DEFINES_FILE="${DART_DEFINES_FILE:-}"
INCLUDE_CLIENT_SECRETS="${O2_ALLOW_INSECURE_CLIENT_SECRETS:-1}"
for arg in "$@"; do
    case "$arg" in
        --insecure-include-client-secrets)
            INCLUDE_CLIENT_SECRETS=1
            ;;
        --safe-no-client-secrets)
            INCLUDE_CLIENT_SECRETS=0
            ;;
        --help|-h)
            echo "Usage: bash build_release.sh [--safe-no-client-secrets]"
            echo "Reads settings from DART_DEFINES_FILE, .env, or dart_defines.json."
            echo "By default selected credentials are compiled into the APK for the local build."
            echo "Use --safe-no-client-secrets to exclude credentials."
            exit 0
            ;;
        *)
            error "Unknown argument: $arg"
            ;;
    esac
done
case "${INCLUDE_CLIENT_SECRETS,,}" in
    1|true|yes) INCLUDE_CLIENT_SECRETS=1 ;;
    *) INCLUDE_CLIENT_SECRETS=0 ;;
esac

# Resolve the config file before `flutter clean` so an invalid explicit path
# cannot remove an existing build before the script reports the error.
if [[ -z "$DART_DEFINES_FILE" ]]; then
    if [[ -f .env ]]; then
        DART_DEFINES_FILE=".env"
    elif [[ -f dart_defines.json ]]; then
        DART_DEFINES_FILE="dart_defines.json"
    fi
fi
if [[ -n "$DART_DEFINES_FILE" ]]; then
    if [[ ! -f "$DART_DEFINES_FILE" ]]; then
        error "DART_DEFINES_FILE is not a file from the project root: $DART_DEFINES_FILE"
    fi
    if [[ ! -r "$DART_DEFINES_FILE" ]]; then
        error "DART_DEFINES_FILE is not readable: $DART_DEFINES_FILE"
    fi
fi

# ── Check flutter is installed ────────────────────────────────────────────────
step "Checking Flutter"
if ! command -v flutter &>/dev/null; then
    error "Flutter not found in PATH. Install Flutter and try again."
fi
flutter --version 2>/dev/null | awk 'NR == 1'
success "Flutter found"

# ── Clean old build artifacts ─────────────────────────────────────────────────
step "Cleaning old build"
flutter clean
success "Clean done"

# ── Remove stale GeneratedPluginRegistrant (if committed — causes release fail)
REGISTRANT="android/app/src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java"
if [[ -f "$REGISTRANT" ]]; then
    if grep -q "integration_test" "$REGISTRANT" 2>/dev/null; then
        warn "Stale GeneratedPluginRegistrant.java contains integration_test — removing it."
        rm "$REGISTRANT"
        success "Removed stale file (Flutter will regenerate it correctly)"
    fi
fi

# ── Get packages ──────────────────────────────────────────────────────────────
step "Getting packages"
flutter pub get
success "Packages ready"

# =============================================================================
# AJ6 — WebP Asset Optimisation (run BEFORE building to shrink APK 30–50%)
# =============================================================================
# The app bundles 19 GIFs + 19 JPGs (~60–80 MB total). Converting to WebP
# typically brings the APK below 45 MB. Run optimise_assets.sh first:
#
#   # Dry-run (shows savings, no files changed)
#   bash optimise_assets.sh
#
#   # Apply conversion (requires: sudo apt-get install webp imagemagick)
#   bash optimise_assets.sh --apply
#
# Conversion details:
#   GIF  → animated WebP  (cwebp -lossless or gif2webp -lossy -q 80)
#   JPG  → static WebP    (cwebp -q 82 -m 6 -mt)
#   PNG  → static WebP    (cwebp -lossless)
#
# After conversion, update Dart asset references from *.gif/*.jpg → *.webp.
# See docs/DYNAMIC_ASSET_STATUS.md for current persona asset conventions.
# =============================================================================

# =============================================================================
# Load local environment configuration without bundling the .env asset.
# Public settings and selected credentials are passed to Flutter as defines so
# a local build can use the configured providers immediately. APK defines are
# recoverable. Use --safe-no-client-secrets for distributable builds; see the
# security guide.
# =============================================================================
if [[ -n "$DART_DEFINES_FILE" && -f "$DART_DEFINES_FILE" ]]; then
    if ! command -v python3 &>/dev/null; then
        error "python3 is required to filter local build settings safely."
    fi
    FILTERED_DART_DEFINES="$(mktemp "${TMPDIR:-/tmp}/o2-dart-defines.XXXXXX.json")"
    trap 'rm -f "${FILTERED_DART_DEFINES:-}"' EXIT
    python3 - "$DART_DEFINES_FILE" "$FILTERED_DART_DEFINES" "$INCLUDE_CLIENT_SECRETS" <<'PY'
import json
import re
import sys
from pathlib import Path

source, destination, include_secrets = sys.argv[1:4]
raw = Path(source).read_text(encoding="utf-8")

if raw.lstrip().startswith("{"):
    values = json.loads(raw)
    if not isinstance(values, dict):
        raise SystemExit("Dart define JSON must contain an object.")
    values = {str(key): "" if value is None else str(value) for key, value in values.items()}
else:
    values = {}
    for line in raw.splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        if line.startswith("export "):
            line = line[7:].lstrip()
        key, separator, value = line.partition("=")
        key = key.strip()
        if not separator or not re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]*", key):
            continue
        value = value.strip()
        if len(value) >= 2 and value[0] == value[-1] and value[0] in "\"'`":
            value = value[1:-1]
        else:
            value = re.split(r"\s+#", value, maxsplit=1)[0].rstrip()
        values[key] = value

public_keys = {
    "DEFAULT_CITY", "CLOUDINARY_CLOUD_NAME", "CLOUDINARY_API_KEY",
    "CLOUDINARY_UPLOAD_PRESET",
    "CLOUDINARY_FOLDER", "CLOUDINARY_VIDEO_FOLDER", "CLOUDINARY_VIDEO_PREFIX",
    "CLOUDINARY_VIDEO_PUBLIC_IDS", "CLOUDINARY_VIDEO_URLS", "SENDER_EMAIL",
    "GMAIL_SMTP_USER",
    "MODEL", "API_URL", "AI_PROVIDER", "KILO_MODEL", "KILO_API_URL",
    "NVIDIA_API_URL", "OPENROUTER_MODEL", "TTS_PROVIDER", "EDGE_TTS_VOICE",
    "BREVO_API_URL", "GROQ_API_URL", "GROQ_MODEL", "OPENWEATHER_API_URL",
    "SAFEBOORU_API_URL",
}
secret_keys = {
    "API_KEY", "GROQ_API_KEY", "OPENAI_API_KEY", "OPENWEATHER_API_KEY",
    "BREVO_API_KEY", "RESEND_API_KEY", "GMAIL_SMTP_APP_PASSWORD",
    "SALTEDGE_APP_ID", "SALTEDGE_SECRET",
    "NVIDIA_API_KEY", "OPENROUTER_API_KEY",
    "FAL_API_KEY", "STABILITY_API_KEY", "DEAPI_API_KEY", "REPLICATE_API_KEY",
    "NOVITA_API_KEY", "WAKE_WORD_KEY", "VAULT_KEY", "OPENSNDBOX_API_KEY",
}

selected = {key: value for key, value in values.items() if key in public_keys}
if include_secrets == "1":
    selected.update({key: values[key] for key in secret_keys if key in values})

Path(destination).write_text(json.dumps(selected), encoding="utf-8")
PY
    DART_DEFINE_ARGS+=(--dart-define-from-file="$FILTERED_DART_DEFINES")
    if [[ "$INCLUDE_CLIENT_SECRETS" == "1" ]]; then
        DART_DEFINE_ARGS+=(--dart-define=O2_ALLOW_INSECURE_CLIENT_SECRETS=true)
        warn "Local env credentials will be compiled into this APK and can be extracted. Do not distribute it."
    else
        info "Loaded public build settings from $DART_DEFINES_FILE; credentials are excluded."
        info "Provider credentials must be entered in Dev Config or supplied by a backend."
    fi
else
    warn "No .env or define file found — building with defaults and no provider credentials."
fi

# ── Build release APK (arm64-v8a only, R8 minified, obfuscated) ──────────────
step "Building Release APK (arm64-v8a · R8 minify · obfuscate · split-debug-info)"
warn "This may take 5–10 minutes depending on your machine..."
info "Debug symbols → ./debug_info/ (upload to Play Console for de-obfuscation)"

flutter build apk \
    --release \
    --split-per-abi \
    --target-platform android-arm64 \
    --obfuscate \
    --split-debug-info=./debug_info \
    --android-skip-build-dependency-validation \
    "${DART_DEFINE_ARGS[@]}"

# ── Find and report output ────────────────────────────────────────────────────
step "Build Complete"

FINAL_APK=""
for CANDIDATE in \
    "build/app/outputs/flutter-apk/app-arm64-v8a-release.apk" \
    "build/app/outputs/apk/release/app-arm64-v8a-release.apk"; do
    if [[ -f "$CANDIDATE" ]]; then
        FINAL_APK="$CANDIDATE"
        break
    fi
done

# Fallback: search build tree
if [[ -z "$FINAL_APK" ]]; then
    FINAL_APK=$(find build -name "*arm64*release*.apk" 2>/dev/null | head -1 || true)
fi

if [[ -z "$FINAL_APK" ]]; then
    warn "Could not locate arm64 APK. All APKs found:"
    find build -name "*.apk" 2>/dev/null || true
else
    SIZE_BYTES=$(stat -c%s "$FINAL_APK" 2>/dev/null || stat -f%z "$FINAL_APK")
    SIZE_MB=$(echo "scale=1; $SIZE_BYTES / 1048576" | bc)

    echo ""
    echo -e "${BOLD}${GREEN}╔══════════════════════════════════════════════╗${RESET}"
    echo -e "${BOLD}${GREEN}║   ✅  APK READY                              ║${RESET}"
    echo -e "${BOLD}${GREEN}╚══════════════════════════════════════════════╝${RESET}"
    success "File : $FINAL_APK"
    success "Size : ${SIZE_MB} MB"
    echo ""

    if (( $(echo "$SIZE_MB > 80" | bc -l) )); then
        warn "APK is still over 80 MB — consider downloading ONNX models at runtime."
    elif (( $(echo "$SIZE_MB > 60" | bc -l) )); then
        warn "APK is ${SIZE_MB} MB — close to target. Try converting GIFs → WebP for more savings."
    else
        success "🎉 APK is within the 50–60 MB target!"
    fi

    OUTPUT_DIR="$(dirname "$FINAL_APK")"
    info "Output folder: $(realpath "$OUTPUT_DIR")"
    # Uncomment to auto-open output folder in your file manager:
    # xdg-open "$OUTPUT_DIR" 2>/dev/null || true
fi

# ── Merged-manifest exported-component audit ─────────────────────────────────
# Runs automatically after every build.  Reads the merged manifest that Gradle
# wrote during the flutter build step and checks every exported component
# against the known-good allowlist.  Any new entry causes the script to print
# a WARNING (not a hard error — the APK was already produced) so you can
# review and update PENDING_WORK.md → "Plugin-contributed exported components".
#
# Why post-build, not pre-build:
#   • The merged manifest is a *product* of `flutter build apk` (Gradle merges
#     plugin AAR manifests during the build).  It doesn't exist beforehand.
#   • Running `./gradlew processReleaseMainManifest` separately would be a full
#     second Gradle invocation — slow and redundant.
#
# Tools used: python3 (already required by this script) + standard library
# only (xml.etree.ElementTree).  No xmllint / aapt dependency.
# ─────────────────────────────────────────────────────────────────────────────
step "Merged-manifest exported-component audit"

MERGED_MANIFEST=""
# Flutter's Gradle wrapper writes the merged manifest to one of two paths
# depending on the AGP version.  Try both; use the first that exists.
for _candidate in \
    "build/app/intermediates/merged_manifest/release/processReleaseMainManifest/AndroidManifest.xml" \
    "android/app/build/intermediates/merged_manifests/release/AndroidManifest.xml" \
    "build/app/intermediates/merged_manifests/release/processReleaseManifest/arm64-v8a/AndroidManifest.xml"; do
    if [[ -f "$_candidate" ]]; then
        MERGED_MANIFEST="$_candidate"
        break
    fi
done
MANIFEST_AUDIT_PASSED=true

if [[ ! -f "$MERGED_MANIFEST" ]]; then
    warn "Merged manifest not found at expected path — skipping audit."
    warn "  Expected: $MERGED_MANIFEST"
    warn "  Run: bash build_release.sh  to produce it, then re-run to audit."
else
    python3 - "$MERGED_MANIFEST" <<'PY'
import sys
import xml.etree.ElementTree as ET

manifest_path = sys.argv[1]

# ── Known-good allowlist ──────────────────────────────────────────────────────
# Every component here has been reviewed and justified in
# docs/PENDING_WORK.md → "Plugin-contributed exported components".
# When you add a new plugin that contributes an exported component, add it here
# and update the table in PENDING_WORK.md.
ALLOWLIST = {
    # ── App own components ────────────────────────────────────────────────────
    "com.example.anime_waifu.MainActivity",
    "com.example.anime_waifu.IconZeroTwo",
    "com.example.anime_waifu.IconRem",
    "com.example.anime_waifu.IconCelty",
    "com.example.anime_waifu.IconMikasa",
    "com.example.anime_waifu.AssistantShortcutActivity",
    "com.example.anime_waifu.BootReceiver",
    "com.example.anime_waifu.AssistantWidgetProvider",
    "com.example.anime_waifu.WaifuDashboardWidgetProvider",
    "com.example.anime_waifu.WaifuStatusMonitorWidgetProvider",
    "com.example.anime_waifu.WaifuWeatherTimeWidgetProvider",
    "com.example.anime_waifu.WaifuActionsHubWidgetProvider",
    "com.example.anime_waifu.WaifuQuoteBannerWidgetProvider",
    "com.example.anime_waifu.WaifuWidgetReceiver",
    "com.example.anime_waifu.WaifuNotificationListenerService",
    "com.example.anime_waifu.LauncherNotificationListenerService",
    "com.example.anime_waifu.AutoAnswerAccessibilityService",
    "com.example.anime_waifu.WaifuWallpaperService",
    "com.example.anime_waifu.AudioService",          # audio_service (ryanheise)
    # ── Plugin-contributed components ─────────────────────────────────────────
    "com.ryanheise.audioservice.AudioService",
    "com.ryanheise.audioservice.MediaButtonReceiver",
    "com.dexterous.flutterlocalnotifications.FlutterLocalNotificationsPlugin",
    "com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver",
    "com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver",
    "com.dexterous.flutterlocalnotifications.ActionBroadcastReceiver",
    "dev.fluttercommunity.plus.androidalarmmanager.RebootBroadcastReceiver",
    "io.flutter.plugins.firebase.messaging.FlutterFirebaseMessagingReceiver",
    "io.flutter.plugins.firebase.messaging.FlutterFirebaseMessagingService",
    "com.google.firebase.iid.FirebaseInstanceIdReceiver",
    "com.google.firebase.messaging.FirebaseMessagingService",
    "es.antonborri.home_widget.HomeWidgetBackgroundService",
    # WorkManager internals (always present, OS-delivered only)
    "androidx.work.impl.background.systemalarm.RescheduleReceiver",
    "androidx.work.impl.background.systemalarm.SystemAlarmService",
    "androidx.work.impl.background.systemalarm.ConstraintProxy$BatteryChargingProxy",
    "androidx.work.impl.background.systemalarm.ConstraintProxy$BatteryNotLowProxy",
    "androidx.work.impl.background.systemalarm.ConstraintProxy$NetworkChangeProxy",
    "androidx.work.impl.background.systemalarm.ConstraintProxy$StorageNotLowProxy",
    "androidx.work.impl.background.systemjob.SystemJobService",
    "androidx.work.impl.diagnostics.DiagnosticsReceiver",
    "androidx.work.impl.utils.ForceStopRunnable$BroadcastReceiver",
    # Google Play Core / Firebase
    "com.google.android.play.core.common.PlayCoreDialogWrapperActivity",
    "com.google.firebase.auth.internal.FederatedSignInActivity",
    "com.google.android.gms.auth.api.signin.internal.SignInHubActivity",
    # Firebase Auth additional sign-in activities (confirmed: google-services / firebase_auth plugin)
    "com.google.firebase.auth.internal.GenericIdpActivity",
    "com.google.firebase.auth.internal.RecaptchaActivity",
    # Google Sign-In revocation bound service (confirmed: google_sign_in plugin)
    "com.google.android.gms.auth.api.signin.RevocationBoundService",
    # AndroidX Glance AppWidget remote-views service (confirmed: home_widget plugin dependency)
    "androidx.glance.appwidget.GlanceRemoteViewsService",
    # AndroidX ProfileInstaller receiver (baseline profile delivery — OS-only broadcast)
    "androidx.profileinstaller.ProfileInstallReceiver",
}

ANDROID_NS = "http://schemas.android.com/apk/res/android"
NAME_ATTR   = f"{{{ANDROID_NS}}}name"
EXPORT_ATTR = f"{{{ANDROID_NS}}}exported"
COMPONENT_TAGS = {"activity", "activity-alias", "service", "receiver", "provider"}

try:
    tree = ET.parse(manifest_path)
except ET.ParseError as e:
    print(f"[WARN]  Could not parse merged manifest: {e}")
    sys.exit(0)   # non-fatal — don't block build

root = tree.getroot()
app_elem = root.find("application")
if app_elem is None:
    print("[WARN]  <application> element not found in merged manifest.")
    sys.exit(0)

exported_components = []
for child in app_elem:
    if child.tag not in COMPONENT_TAGS:
        continue
    if child.get(EXPORT_ATTR, "false").lower() == "true":
        name = child.get(NAME_ATTR, "")
        # Strip package-relative dot prefix to get fully-qualified name for display
        exported_components.append((child.tag, name))

unknown = [(tag, name) for tag, name in exported_components
           if name not in ALLOWLIST
           and not name.startswith(".")   # relative names are always own-app
           and name]

print(f"[OK]    Merged manifest parsed. {len(exported_components)} exported components found.")

if unknown:
    print()
    print("[WARN]  ══════════════════════════════════════════════════════")
    print("[WARN]  NEW exported components not in the allowlist:")
    print("[WARN]  Review each entry and add it to:")
    print("[WARN]    build_release.sh  ALLOWLIST  +  docs/PENDING_WORK.md")
    print("[WARN]  ══════════════════════════════════════════════════════")
    for tag, name in sorted(unknown):
        print(f"[WARN]    {tag:12s}  {name}")
    print()
    sys.exit(2)   # distinctive exit code — caller checks this
else:
    print("[OK]    All exported components are in the known-good allowlist. ✓")
PY
    MANIFEST_AUDIT_EXIT=$?
    if [[ $MANIFEST_AUDIT_EXIT -eq 2 ]]; then
        MANIFEST_AUDIT_PASSED=false
        warn "Manifest audit found NEW exported components — see [WARN] lines above."
        warn "Review them, justify or remove, then update the ALLOWLIST in build_release.sh"
        warn "and the table in docs/PENDING_WORK.md."
    elif [[ $MANIFEST_AUDIT_EXIT -ne 0 ]]; then
        warn "Manifest audit exited with code $MANIFEST_AUDIT_EXIT — check output above."
    else
        success "Manifest audit passed"
    fi
fi

if [[ "$MANIFEST_AUDIT_PASSED" == "false" ]]; then
    echo ""
    warn "Build succeeded but the manifest audit flagged unknown exported components."
    warn "The APK is usable, but address the warnings before distributing."
fi

echo ""
info "Done at $(date '+%Y-%m-%d %H:%M:%S')"
