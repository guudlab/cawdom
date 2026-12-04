"""GLB yeniden boyayıcı: tüm materyallerin rengini tek bir renkle değiştirir.

Kenney modellerinin baseColorFactor değerleri sRGB olarak yazılmış; Godot'ta soluk
görünüyorlar. Bu araç her materyale haritanın paletinden doğrusal (linear) bir
renk verir, dokuyu atar ve materyali mat yapar.

Kullanım: python3 tools/glb_recolor.py girdi.glb çıktı.glb RRGGBB [ad=RRGGBB ...]
İlk renk varsayılandır; "ad=RRGGBB" o adlı materyale (ör. grass=4a3a36) kendi rengini verir.
"""
import json
import struct
import sys


def read(path):
    data = open(path, "rb").read()
    offset = 12
    js = None
    binary = b""
    while offset < len(data):
        length, kind = struct.unpack("<II", data[offset:offset + 8])
        chunk = data[offset + 8:offset + 8 + length]
        if kind == 0x4E4F534A:
            js = json.loads(chunk)
        else:
            binary = chunk
        offset += 8 + length
    return js, binary


def write(path, js, binary):
    raw = json.dumps(js, separators=(",", ":")).encode()
    raw += b" " * ((4 - len(raw) % 4) % 4)
    binary += b"\0" * ((4 - len(binary) % 4) % 4)
    total = 12 + 8 + len(raw) + (8 + len(binary) if binary else 0)
    out = struct.pack("<III", 0x46546C67, 2, total)
    out += struct.pack("<II", len(raw), 0x4E4F534A) + raw
    if binary:
        out += struct.pack("<II", len(binary), 0x004E4942) + binary
    open(path, "wb").write(out)


def linear(hex_color):
    rgb = [int(hex_color[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    return [c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in rgb] + [1.0]


def main(src, dst, colors):
    js, binary = read(src)
    default = colors[0]
    named = dict(c.split("=", 1) for c in colors[1:])
    for material in js.get("materials", []):
        pbr = material.setdefault("pbrMetallicRoughness", {})
        pbr["baseColorFactor"] = linear(named.get(material.get("name", ""), default))
        pbr.pop("baseColorTexture", None)
        pbr["metallicFactor"] = 0.0
        pbr["roughnessFactor"] = 1.0
    write(dst, js, binary)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2], sys.argv[3:])
