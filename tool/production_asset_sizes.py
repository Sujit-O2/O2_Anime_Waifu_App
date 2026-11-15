#!/usr/bin/env python3
"""FEAT-PERF-003 — Production asset-size measurement (report).

Measures the actual on-disk footprint of the production asset payload and
prints a structured report. Exits 0 on success. This is a measurement tool,
not a budget validator.

Usage:
  python3 tool/production_asset_sizes.py            # human-readable report
  python3 tool/production_asset_sizes.py --json     # machine-readable JSON

Output fields (JSON):
  vrm.o2_waifu.vrm { bytes, mb_decimal, mib, image_count, image_bytes,
                    mime_types, draco, ktx2, webp, png }
  assets.img { file_count, by_extension, total_bytes }
  assets.web { file_count, total_bytes }
  assets.total { file_count, total_bytes }
  bundle_assets { three_min_js, three_vrm_js, waifu_bundle_js, vrm, total }
"""

import json
import os
import struct
import sys
from collections import Counter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
IMG_DIR = os.path.join(ROOT, "assets", "img")
VRM_FILE = os.path.join(ROOT, "assets", "vrm", "o2_waifu.vrm")
WEB_DIR = os.path.join(ROOT, "assets", "web")


def dir_summary(path):
    files = []
    if os.path.isdir(path):
        for dirpath, _, filenames in os.walk(path):
            for name in filenames:
                p = os.path.join(dirpath, name)
                try:
                    files.append((p, os.path.getsize(p)))
                except OSError:
                    pass
    total = sum(s for _, s in files)
    exts = Counter(os.path.splitext(n)[1].lower() for n, _ in files)
    return {
        "file_count": len(files),
        "total_bytes": total,
        "by_extension": dict(exts),
        "entries": [(p, s) for p, s in sorted(files, key=lambda x: -x[1])][:20],
    }


def vrm_summary(path):
    info = {
        "bytes": None, "mb_decimal": None, "mebibyte": None,
        "image_count": 0, "image_bytes": 0, "mime_types": [],
        "draco": False, "ktx2": False, "webp": False, "png": False,
        "images": [],
    }
    if not os.path.exists(path):
        return info
    info["bytes"] = os.path.getsize(path)
    info["mb_decimal"] = round(info["bytes"] / 1e6, 3)
    info["mebibyte"] = round(info["bytes"] / (1024 * 1024), 3)
    with open(path, "rb") as f:
        # GLB/VRM v2: 12-byte header
        header = f.read(12)
        if len(header) < 12:
            return info
        c0 = f.read(8)
        if len(c0) < 8:
            return info
        chunk_len = struct.unpack("<I", c0[:4])[0]
        js = f.read(chunk_len)
    try:
        import json
        d = json.loads(js.decode("utf-8"))
    except Exception:
        return info
    imgs = d.get("images", [])
    info["image_count"] = len(imgs)
    info["image_bytes"] = sum(
        (d["bufferViews"][im["bufferView"]]["byteLength"] if im.get("bufferView") is not None else 0)
        for im in imgs
    )
    info["mime_types"] = sorted({im.get("mimeType") for im in imgs if im.get("mimeType")})
    for im in imgs:
        if im.get("mimeType") == "image/webp":
            info["webp"] = True
        elif im.get("mimeType") == "image/png":
            info["png"] = True
    s = json.dumps(d)
    info["draco"] = "draco" in s.lower()
    info["ktx2"] = "ktx2" in s.lower()
    info["extensions_used"] = list(d.get("extensionsUsed", []))
    info["extensions_required"] = d.get("extensionsRequired")
    for im in imgs[:8]:
        info["images"].append({"name": im.get("name"), "mimeType": im.get("mimeType"),
                               "bufferView": im.get("bufferView")})
    return info


def main():
    vrm = vrm_summary(VRM_FILE)
    img = dir_summary(IMG_DIR)
    web = dir_summary(WEB_DIR)
    assets_total_files = 0
    assets_total_bytes = 0
    for d in (img, web):
        assets_total_files += d["file_count"]
        assets_total_bytes += d["total_bytes"]
    bundle = {
        "three_min_js": os.path.getsize(os.path.join(WEB_DIR, "three", "three.min.js")) if os.path.exists(os.path.join(WEB_DIR, "three", "three.min.js")) else 0,
        "three_vrm_js": os.path.getsize(os.path.join(WEB_DIR, "vrm", "three-vrm.js")) if os.path.exists(os.path.join(WEB_DIR, "vrm", "three-vrm.js")) else 0,
        "waifu_bundle_js": os.path.getsize(os.path.join(WEB_DIR, "vrm", "waifu_bundle.js")) if os.path.exists(os.path.join(WEB_DIR, "vrm", "waifu_bundle.js")) else 0,
        "vrm": vrm["bytes"] if vrm["bytes"] else 0,
    }
    bundle["total"] = sum(bundle.values())

    report = {
        "vrm.o2_waifu.vrm": vrm,
        "assets.img": img,
        "assets.web": web,
        "assets.total": {"file_count": assets_total_files, "total_bytes": assets_total_bytes},
        "bundle": bundle,
        "total_asset_payload_bytes": vrm["bytes"] + assets_total_bytes + (bundle["vrm"] if bundle["vrm"] else 0),
    }

    if "--json" in sys.argv:
        print(json.dumps(report, indent=2))
    else:
        print("=== Production asset-size measurement (as of %s) ===" % __import__("datetime").datetime.now().isoformat(timespec="seconds"))
        print()
        print("o2_waifu.vrm")
        print("  size: %s bytes = %.3f MB (%.3f MiB)" % (vrm["bytes"], vrm["mb_decimal"], vrm["mebibyte"]))
        print("  images: %d  (webp=%s, png=%s)" % (vrm["image_count"], vrm["webp"], vrm["png"]))
        print("  image payload: %d bytes (%d MB)" % (vrm["image_bytes"], round(vrm["image_bytes"] / 1e6, 3)))
        print("  extensionsUsed: %s" % vrm["extensions_used"])
        print("  draco/KTX2: %s/%s" % (vrm["draco"], vrm["ktx2"]))
        print()
        print("assets/img")
        print("  files: %d  (by extension: %s)" % (img["file_count"], img["by_extension"]))
        print("  total: %d bytes" % img["total_bytes"])
        print()
        print("assets/web")
        print("  files: %d  total: %d bytes" % (web["file_count"], web["total_bytes"]))
        print("  top files:")
        for p, s in web["entries"]:
            print("    %10d  %s" % (s, os.path.relpath(p, ROOT)))
        print()
        print("bundled web assets (referenced by flutter_assets)")
        for k, v in bundle.items():
            print("  %-22s %10d bytes" % (k, v))
        print("  bundle total: %d bytes" % bundle["total"])
        print()
        print("TOTAL asset payload: %d bytes = %.3f MB = %.3f MiB" % (
            vrm["bytes"] + assets_total_bytes + bundle["vrm"],
            (vrm["bytes"] + assets_total_bytes + bundle["vrm"]) / 1e6,
            (vrm["bytes"] + assets_total_bytes + bundle["vrm"]) / (1024 * 1024)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
