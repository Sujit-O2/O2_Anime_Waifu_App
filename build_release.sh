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
# See docs/asset_migration_guide.md for the full step-by-step guide.
# =============================================================================

# =============================================================================
# AJ7 — --dart-define Secret Migration (replaces .env file in APK)
# =============================================================================
# Keys are injected at build time from dart_defines.json (gitignored — copy
# dart_defines.example.json and fill in real values, or generate it from .env).
# No API keys are hardcoded in Dart code.
# NOTE: dart-define values are still embedded in the binary (extractable with
# `strings`), so for a PUBLIC Play release move keys behind a backend proxy.
# Full migration guide: docs/dart_define_migration.md
# =============================================================================
DART_DEFINE_ARGS=()
DART_DEFINES_FILE="${DART_DEFINES_FILE:-}"
if [[ -z "$DART_DEFINES_FILE" ]]; then
    if [[ -f .env ]]; then
        DART_DEFINES_FILE=".env"
    elif [[ -f dart_defines.json ]]; then
        DART_DEFINES_FILE="dart_defines.json"
    fi
fi

if [[ -n "$DART_DEFINES_FILE" && -f "$DART_DEFINES_FILE" ]]; then
    DART_DEFINE_ARGS+=(--dart-define-from-file="$DART_DEFINES_FILE")
    info "Using $DART_DEFINES_FILE for --dart-define secrets"
else
    warn "No dart_defines.json or .env found — building WITHOUT keys (app runs offline / key must be set in Dev Config)"
    warn "Create dart_defines.json from dart_defines.example.json, or create .env, then rebuild"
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

echo ""
info "Done at $(date '+%Y-%m-%d %H:%M:%S')"
