#!/usr/bin/env python3
"""GLB içindeki bir düğümün yerini ve yönünü değiştirir (ağ ve animasyon aynen kalır).

Elde tutulan silahın tutuşunu düzeltmek içindir: silah, el kemiğinin çocuğu
olan bir düğümdür; ucu ağın -Z yönüdür, yassı yüzü X ekseni boyuncadır.

Kullanım:
  python3 tools/glb_node_pose.py <dosya.glb> <düğüm adı> \
      --tip X,Y,Z --edge X,Y,Z --at X,Y,Z
  --tip   ucun kemik uzayındaki yönü
  --edge  ağzın (ağın X ekseni) yaklaşık yönü; uca dik bileşeni alınır
  --at    tutuş noktasının kemik uzayındaki yeri
Ölçek değişmez.
"""
import argparse
import json
import math
import struct


def norm(v):
    n = math.sqrt(sum(c * c for c in v))
    return [c / n for c in v]


def cross(a, b):
    return [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]


def quat(x, y, z):
    """Sütunları x, y, z olan dönüş matrisinden kuaterniyon (x, y, z, w)."""
    m = [[x[0], y[0], z[0]], [x[1], y[1], z[1]], [x[2], y[2], z[2]]]
    t = m[0][0] + m[1][1] + m[2][2]
    if t > 0:
        s = math.sqrt(t + 1.0) * 2
        return [(m[2][1] - m[1][2]) / s, (m[0][2] - m[2][0]) / s, (m[1][0] - m[0][1]) / s, 0.25 * s]
    if m[0][0] > m[1][1] and m[0][0] > m[2][2]:
        s = math.sqrt(1.0 + m[0][0] - m[1][1] - m[2][2]) * 2
        return [0.25 * s, (m[0][1] + m[1][0]) / s, (m[0][2] + m[2][0]) / s, (m[2][1] - m[1][2]) / s]
    if m[1][1] > m[2][2]:
        s = math.sqrt(1.0 + m[1][1] - m[0][0] - m[2][2]) * 2
        return [(m[0][1] + m[1][0]) / s, 0.25 * s, (m[1][2] + m[2][1]) / s, (m[0][2] - m[2][0]) / s]
    s = math.sqrt(1.0 + m[2][2] - m[0][0] - m[1][1]) * 2
    return [(m[0][2] + m[2][0]) / s, (m[1][2] + m[2][1]) / s, 0.25 * s, (m[1][0] - m[0][1]) / s]


def vec(text):
    return [float(part) for part in text.split(",")]


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("file")
    parser.add_argument("node")
    parser.add_argument("--tip", type=vec, required=True)
    parser.add_argument("--edge", type=vec, required=True)
    parser.add_argument("--at", type=vec, required=True)
    args = parser.parse_args()

    data = open(args.file, "rb").read()
    json_len = struct.unpack("<I", data[12:16])[0]
    scene = json.loads(data[20:20 + json_len])
    rest = data[20 + json_len:]
    nodes = [n for n in scene["nodes"] if n.get("name") == args.node]
    if len(nodes) != 1:
        raise SystemExit("düğüm bulunamadı ya da birden fazla: %s" % args.node)

    tip = norm(args.tip)
    dot = sum(a * b for a, b in zip(args.edge, tip))
    x = norm([e - t * dot for e, t in zip(args.edge, tip)])
    z = [-c for c in tip]
    y = norm(cross(z, x))
    nodes[0]["rotation"] = quat(x, y, z)
    nodes[0]["translation"] = args.at
    nodes[0].pop("matrix", None)

    text = json.dumps(scene, separators=(",", ":")).encode("utf-8")
    text += b" " * (-len(text) % 4)
    out = data[:8] + struct.pack("<I", 12 + 8 + len(text) + len(rest))
    out += struct.pack("<II", len(text), 0x4E4F534A) + text + rest
    open(args.file, "wb").write(out)
    print("%s: %s -> rotation %s translation %s" % (args.file, args.node, nodes[0]["rotation"], args.at))


if __name__ == "__main__":
    main()
