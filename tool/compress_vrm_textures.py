#!/usr/bin/env python3
"""Embed WebP textures into a single-file VRM (FEAT-PERF-002).

Why not Draco/KTX2? The app's three-vrm bundle ships no Draco or Basis
decoder, so Draco/KTX2-compressed meshes/textures would fail to load.
Textures are 43MB of the 46.5MB model (geometry is only 3.2MB), so
recompressing the embedded PNG textures to WebP (alpha preserved,
max 1024px) gives the same <15MB result while staying loader-safe.

Pipeline:
  1. Produce resized WebP textures (gltf-transform, order/name preserved):
       npx -y @gltf-transform/cli optimize in.vrm out/ \
         --compress false --texture-compress webp --texture-size 1024 \
         --simplify false --join false --palette false \
         --instance false --flatten false
     (gltf-transform writes external .webp files; names match image order)
  2. Embed them back into ONE VRM file with this script:
       python3 tool/compress_vrm_textures.py in.vrm out.vrm <webp_dir>

The output keeps the original geometry, skinning, morph targets and VRM
extensions untouched; only image bufferViews + mimeType change, and
textures gain EXT_texture_webp (three.js r160+ decodes WebP in WebView).
"""
import json
import os
import struct
import sys


def read_glb(path):
    with open(path, "rb") as f:
        magic, version, length = struct.unpack("<4sII", f.read(12))
        assert magic == b"glTF", "not a GLB/VRM file"
        clen, ctype = struct.unpack("<II", f.read(8))
        js = json.loads(f.read(clen))
        blen, btype = struct.unpack("<II", f.read(8))
        binary = f.read(blen)
    return js, binary


def write_glb(path, js, binary):
    js_bytes = json.dumps(js, separators=(",", ":")).encode()
    # Pad JSON chunk to 4-byte alignment with spaces (glTF spec).
    js_bytes += b" " * ((4 - len(js_bytes) % 4) % 4)
    binary = binary + b"\x00" * ((4 - len(binary) % 4) % 4)
    total = 12 + 8 + len(js_bytes) + 8 + len(binary)
    with open(path, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, total))
        f.write(struct.pack("<II", len(js_bytes), 0x4E4F534A))  # JSON
        f.write(js_bytes)
        f.write(struct.pack("<II", len(binary), 0x004E4942))  # BIN
        f.write(binary)


def main():
    if len(sys.argv) != 4:
        print(__doc__)
        return 1
    src, dst, webp_dir = sys.argv[1:4]
    js, binary = read_glb(src)
    buffer_views = js["bufferViews"]
    images = js["images"]

    webp_files = sorted(
        os.path.join(webp_dir, f) for f in os.listdir(webp_dir)
        if f.endswith(".webp")
    )
    assert len(webp_files) == len(images), (
        f"{len(webp_files)} webp files != {len(images)} images")

    # Map image index -> replacement bytes (order/name preserved upstream).
    image_bv_to_data = {}
    for idx, img in enumerate(images):
        with open(webp_files[idx], "rb") as f:
            image_bv_to_data[img["bufferView"]] = f.read()
        img["mimeType"] = "image/webp"

    # Safety: no accessor may share a bufferView with an image.
    accessor_bvs = {a["bufferView"] for a in js["accessors"] if "bufferView" in a}
    assert not (set(image_bv_to_data) & accessor_bvs), "shared bufferView!"

    # Rebuild binary: same bufferView order, recomputed offsets.
    new_bin = bytearray()
    for i, bv in enumerate(buffer_views):
        data = image_bv_to_data.get(i)
        if data is None:
            start = bv.get("byteOffset", 0)
            data = binary[start:start + bv["byteLength"]]
        new_bin += b"\x00" * ((4 - len(new_bin) % 4) % 4)
        bv["byteOffset"] = len(new_bin)
        bv["byteLength"] = len(data)
        new_bin += data
    js["buffers"][0]["byteLength"] = len(new_bin)

    # Advertise WebP support via EXT_texture_webp (source stays standard).
    for tex in js.get("textures", []):
        tex.setdefault("extensions", {})["EXT_texture_webp"] = {
            "source": tex["source"]}
    used = js.setdefault("extensionsUsed", [])
    if "EXT_texture_webp" not in used:
        used.append("EXT_texture_webp")

    write_glb(dst, js, bytes(new_bin))
    before, after = os.path.getsize(src), os.path.getsize(dst)
    print(f"{src}: {before/1e6:.1f}MB -> {dst}: {after/1e6:.1f}MB "
          f"(saved {(before-after)/1e6:.1f}MB, {(before-after)*100//before}%)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
