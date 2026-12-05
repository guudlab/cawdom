#!/usr/bin/env python3
"""Gömülü (data URI) .gltf dosyasını .glb'ye çevirir.

Kullanım: gltf_to_glb.py girdi.gltf çıktı.glb [--strip-images]

--strip-images: gömülü dokuları atar (doku oyunda ayrı dosyadan verilir;
bkz. AiEnemy.texture_path). Quaternius Ultimate Monsters paketinde bütün
modeller aynı atlas dokuyu kullanır, ayrı tutmak her modelden ~9 KB kazandırır.
"""
import base64
import json
import struct
import sys


def main() -> None:
    src, dst = sys.argv[1], sys.argv[2]
    strip = "--strip-images" in sys.argv[3:]
    with open(src, encoding="utf-8") as f:
        g = json.load(f)
    blobs = []
    for buf in g.get("buffers", []):
        uri = buf.get("uri", "")
        if not uri.startswith("data:"):
            sys.exit("yalnızca gömülü buffer desteklenir")
        blobs.append(base64.b64decode(uri.split(",", 1)[1]))
    image_views = set()
    if strip:
        image_views = {img["bufferView"] for img in g.get("images", []) if "bufferView" in img}
        for mat in g.get("materials", []):
            pbr = mat.get("pbrMetallicRoughness", {})
            pbr.pop("baseColorTexture", None)
            pbr.pop("metallicRoughnessTexture", None)
            for key in ("normalTexture", "occlusionTexture", "emissiveTexture"):
                mat.pop(key, None)
        for key in ("images", "textures", "samplers"):
            g.pop(key, None)
    # Bütün buffer'ları tek bin içinde birleştir; atılan görsellerin view'larını boşalt.
    out = bytearray()
    remap = {}
    for i, view in enumerate(g.get("bufferViews", [])):
        data = blobs[view.get("buffer", 0)][view.get("byteOffset", 0):view.get("byteOffset", 0) + view["byteLength"]]
        if i in image_views:
            data = b""
        while len(out) % 4:
            out.append(0)
        remap[i] = len(out)
        view["buffer"] = 0
        view["byteOffset"] = len(out)
        view["byteLength"] = len(data)
        out += data
    while len(out) % 4:
        out.append(0)
    g["buffers"] = [{"byteLength": len(out)}]
    if strip:
        # Boş kalan view'ları listeden çıkarmak indeksleri bozar; boyu 0 olanı 4 bayta çek.
        for view in g["bufferViews"]:
            if view["byteLength"] == 0:
                view["byteLength"] = 4
                view["byteOffset"] = 0
    js = json.dumps(g, separators=(",", ":")).encode()
    while len(js) % 4:
        js += b" "
    total = 12 + 8 + len(js) + 8 + len(out)
    with open(dst, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, total))
        f.write(struct.pack("<II", len(js), 0x4E4F534A) + js)
        f.write(struct.pack("<II", len(out), 0x004E4942) + bytes(out))


if __name__ == "__main__":
    main()
