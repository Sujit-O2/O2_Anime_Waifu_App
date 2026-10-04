#!/usr/bin/env bash
# =============================================================================
#  optimise_assets.sh  —  O2 Anime Waifu App  |  Asset Size Reduction
#  AJ6: Convert GIFs → animated WebP
#  AJ8: Convert JPG/PNG → static WebP
#
#  Prerequisites (install once):
#    Ubuntu/Debian:  sudo apt-get install webp imagemagick
#    macOS:          brew install webp imagemagick
#
#  Usage:
#    bash optimise_assets.sh              # dry-run (shows what would happen)
#    bash optimise_assets.sh --apply      # actually convert + overwrite
#    bash optimise_assets.sh --gif-only   # only GIF → animated WebP
#    bash optimise_assets.sh --jpg-only   # only JPG/PNG → static WebP
# =============================================================================

set -euo pipefail

APPLY=false
GIF_ONLY=false
JPG_ONLY=false

for arg in "$@"; do
  case "$arg" in
    --apply)    APPLY=true ;;
    --gif-only) GIF_ONLY=true ;;
    --jpg-only) JPG_ONLY=true ;;
  esac
done

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ASSETS_DIR="$SCRIPT_DIR/assets"

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'
CYAN='\033[0;36m'; BOLD='\033[1m'; RESET='\033[0m'

info()    { echo -e "${CYAN}[INFO]${RESET}  $*"; }
success() { echo -e "${GREEN}[OK]${RESET}    $*"; }
warn()    { echo -e "${YELLOW}[WARN]${RESET}  $*"; }
dryrun()  { echo -e "${YELLOW}[DRY]${RESET}   $*"; }

echo -e "\n${BOLD}${CYAN}━━━ O2 Asset Optimiser ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
$APPLY && info "Mode: APPLY (files will be converted)" || warn "Mode: DRY-RUN (use --apply to convert)"

# ── Check dependencies ────────────────────────────────────────────────────────
check_tool() {
  command -v "$1" &>/dev/null || {
    echo -e "${RED}[ERROR]${RESET} '$1' not found. Install it first:"
    echo "  Ubuntu: sudo apt-get install webp imagemagick"
    echo "  macOS:  brew install webp imagemagick"
    exit 1
  }
}
check_tool cwebp
check_tool img2webp
check_tool convert   # ImageMagick — used for GIF frame extraction

# ── Counters ──────────────────────────────────────────────────────────────────
total_before_bytes=0
total_after_bytes=0
gif_count=0
jpg_count=0

human_size() { echo "$(echo "scale=1; $1 / 1024" | bc) KB"; }

# ── AJ6: Convert GIF → animated WebP ─────────────────────────────────────────
if ! $JPG_ONLY; then
  echo -e "\n${BOLD}── GIF → Animated WebP (AJ6) ──────────────────────────────────${RESET}"

  while IFS= read -r gif; do
    webp_out="${gif%.gif}.webp"
    before=$(stat -c%s "$gif" 2>/dev/null || stat -f%z "$gif")
    total_before_bytes=$((total_before_bytes + before))

    if $APPLY; then
      # Extract frames with ImageMagick then encode as animated WebP
      tmpdir=$(mktemp -d)
      convert "$gif" "$tmpdir/frame_%04d.png"
      frame_files=("$tmpdir"/frame_*.png)

      # Build img2webp command: -lossy -q 80 for good compression
      img2webp_cmd="img2webp -lossy -q 80"
      for frame in "${frame_files[@]}"; do
        img2webp_cmd="$img2webp_cmd -d 80 $frame"
      done
      img2webp_cmd="$img2webp_cmd -o $webp_out"
      eval "$img2webp_cmd" 2>/dev/null

      rm -rf "$tmpdir"

      after=$(stat -c%s "$webp_out" 2>/dev/null || stat -f%z "$webp_out" || echo 0)
      total_after_bytes=$((total_after_bytes + after))
      saving=$(( (before - after) * 100 / (before > 0 ? before : 1) ))
      success "$(basename "$gif") → $(basename "$webp_out")  $(human_size $before) → $(human_size $after)  (-${saving}%)"
    else
      # Estimate: animated WebP typically 50-70% of GIF
      estimated=$((before * 40 / 100))
      total_after_bytes=$((total_after_bytes + estimated))
      dryrun "$(basename "$gif") $(human_size $before) → ~$(human_size $estimated) (estimated -60%)"
    fi

    gif_count=$((gif_count + 1))
  done < <(find "$ASSETS_DIR" -name "*.gif" -type f | sort)
fi

# ── AJ8: Convert JPG/PNG → static WebP ───────────────────────────────────────
if ! $GIF_ONLY; then
  echo -e "\n${BOLD}── JPG/PNG → Static WebP (AJ8) ─────────────────────────────────${RESET}"

  while IFS= read -r img; do
    ext="${img##*.}"
    webp_out="${img%.*}.webp"
    before=$(stat -c%s "$img" 2>/dev/null || stat -f%z "$img")
    total_before_bytes=$((total_before_bytes + before))

    if $APPLY; then
      cwebp -q 85 "$img" -o "$webp_out" 2>/dev/null
      after=$(stat -c%s "$webp_out" 2>/dev/null || stat -f%z "$webp_out" || echo 0)
      total_after_bytes=$((total_after_bytes + after))
      saving=$(( (before - after) * 100 / (before > 0 ? before : 1) ))
      success "$(basename "$img") → $(basename "$webp_out")  $(human_size $before) → $(human_size $after)  (-${saving}%)"
    else
      estimated=$((before * 55 / 100))
      total_after_bytes=$((total_after_bytes + estimated))
      dryrun "$(basename "$img") $(human_size $before) → ~$(human_size $estimated) (estimated -45%)"
    fi

    jpg_count=$((jpg_count + 1))
  done < <(find "$ASSETS_DIR" \( -name "*.jpg" -o -name "*.jpeg" -o -name "*.png" \) -type f | sort)
fi

# ── Summary ───────────────────────────────────────────────────────────────────
echo ""
echo -e "${BOLD}━━━ Summary ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
info "GIFs converted : $gif_count"
info "JPGs converted : $jpg_count"
info "Before total   : $(human_size $total_before_bytes)"
info "After total    : $(human_size $total_after_bytes)"

if [ $total_before_bytes -gt 0 ]; then
  saving=$(( (total_before_bytes - total_after_bytes) * 100 / total_before_bytes ))
  success "Estimated saving: ~${saving}%  ($(human_size $((total_before_bytes - total_after_bytes))))"
fi

if ! $APPLY; then
  echo ""
  warn "This was a DRY-RUN. Run with --apply to actually convert files."
  warn "After converting, update pubspec.yaml asset paths (*.gif → *.webp, *.jpg → *.webp)."
  warn "See docs/asset_migration_guide.md for full step-by-step."
fi

echo ""
info "Done."
