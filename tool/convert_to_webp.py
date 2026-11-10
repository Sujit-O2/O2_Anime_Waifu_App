#!/usr/bin/env python3
"""Convert assets/img JPG/GIF -> WebP (FEAT-PERF-001).

Pipeline for the O2 Anime Waifu App asset size reduction:
  * JPG  -> static WebP (q82, max dimension capped per file role)
  * GIF  -> animated WebP (q80, original frame durations + loop preserved)
    (single-frame GIFs become static WebP)

Usage:
  python3 tool/convert_to_webp.py            # dry-run report (default)
  python3 tool/convert_to_webp.py --apply    # convert + delete originals

Requires: Pillow  python3 -m pip install Pillow
Originals are removed only with --apply; they remain recoverable via git.
Update Dart references from .jpg/.gif to .webp after applying.
"""
import argparse
import os
import sys

try:
    from PIL import Image
except ImportError:
    Image = None  # type: ignore[assignment]

MAX_SIDE = {
    "app_icon": 512,
    "avatar": 1024,
}
DEFAULT_MAX_SIDE = 1920
JPG_QUALITY = 82
GIF_QUALITY = 80
# Noisy / photo-like animated GIFs compress poorly at q80 (WebP can exceed
# the GIF palette size); these stems were verified smaller at q60.
GIF_QUALITY_OVERRIDES = {
    "debug_area": 60,
    "sidebar_bg": 60,
    "sidebar_top": 60,
}

if Image is None:
    RESAMPLE = None
else:
    try:  # Pillow >= 9.1 moved resampling filters under Image.Resampling
        RESAMPLE = Image.Resampling.LANCZOS
    except AttributeError:
        RESAMPLE = Image.LANCZOS  # type: ignore[attr-defined]


def convert_image(src: str) -> str:
    if Image is None:
        raise RuntimeError("Pillow not installed: python3 -m pip install Pillow")

    out = os.path.splitext(src)[0] + ".webp"
    stem = os.path.splitext(os.path.basename(src))[0]
    max_side = MAX_SIDE.get(stem, DEFAULT_MAX_SIDE)

    if src.lower().endswith((".jpg", ".jpeg", ".png")):
        im = Image.open(src).convert("RGB")
        if max(im.size) > max_side:
            im.thumbnail((max_side, max_side), RESAMPLE)  # type: ignore[arg-type]
        im.save(out, quality=JPG_QUALITY, method=6)
        return out

    # GIF (possibly animated)
    im = Image.open(src)
    frames, durations = [], []
    try:
        while True:
            frames.append(im.convert("RGBA").copy())
            durations.append(im.info.get("duration", 100))
            im.seek(im.tell() + 1)
    except EOFError:
        pass
    if len(frames) <= 1:
        frame = frames[0]
        if max(frame.size) > max_side:
            frame.thumbnail((max_side, max_side), RESAMPLE)  # type: ignore[arg-type]
        frame.convert("RGB").save(out, quality=JPG_QUALITY, method=6)
    else:
        frames[0].save(
            out,
            save_all=True,
            append_images=frames[1:],
            duration=durations,
            loop=0,
            quality=GIF_QUALITY_OVERRIDES.get(stem, GIF_QUALITY),
            method=6,
        )
    return out


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--apply", action="store_true", help="convert and delete originals")
    ap.add_argument("--root", default="assets/img", help="assets directory to scan")
    args = ap.parse_args()

    try:
        import PIL  # noqa: F401
    except ImportError:
        print("Pillow not installed: python3 -m pip install Pillow", file=sys.stderr)
        return 1

    files = []
    for dirpath, _, names in os.walk(args.root):
        for name in sorted(names):
            if name.lower().endswith((".jpg", ".jpeg", ".png", ".gif")):
                files.append(os.path.join(dirpath, name))

    total_before = total_after = 0
    for src in files:
        before = os.path.getsize(src)
        total_before += before
        if args.apply:
            out = convert_image(src)
            after = os.path.getsize(out)
            total_after += after
            os.remove(src)
            print(f"{src} {before//1024}KB -> {out} {after//1024}KB")
        else:
            print(f"[dry] {src} {before//1024}KB")

    if args.apply:
        print(
            f"\nConverted {len(files)} files: "
            f"{total_before/1e6:.1f}MB -> {total_after/1e6:.1f}MB "
            f"(saved {(total_before-total_after)/1e6:.1f}MB, "
            f"{(total_before-total_after)*100//max(total_before,1)}%)"
        )
    else:
        print(f"\nDry-run: {len(files)} files, {total_before/1e6:.1f}MB. "
              "Re-run with --apply to convert.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
