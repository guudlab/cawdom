#!/usr/bin/env python3
"""KayKit (CC0) karakterini oyunun kahraman modeline çevirir.

KayKit Character Pack: Adventures 1.0 karakterleri (github.com/KayKit-Game-Assets/
KayKit-Character-Pack-Adventures-1.0) kendi iskeleti ve 76 klibiyle gelir; silahlar
modelin içinde ayrı ağlardır. Bu araç:
  - yalnızca oyunun kullandığı klipleri bırakır ve bizim adlarımızı verir
    (idle, run, attack, skill, dodge, hit, down, revive; bkz. HeroAnimator),
  - kullanılmayan silah/eşya ağlarını çıkarır,
  - isterse dokuyu değiştirir (ör. renk kaydırılmış atlas),
  - kullanılmayan veriyi atıp GLB'yi yeniden paketler.

Kullanım:
  python3 tools/kaykit_hero.py girdi.glb çıktı.glb spec.json
spec: {"clips": {"idle": "Idle", ...}, "drop_nodes": ["Mug", ...],
       "recolor": {"from": [100, 190], "to": 228, "value": 0.72} (isteğe bağlı)}
"""
import json
import struct
import sys
from pathlib import Path


def read(path):
    data = Path(path).read_bytes()
    off = 12
    js = None
    binary = b""
    while off < len(data):
        length, kind = struct.unpack("<II", data[off:off + 8])
        chunk = data[off + 8:off + 8 + length]
        if kind == 0x4E4F534A:
            js = json.loads(chunk)
        else:
            binary = chunk
        off += 8 + length
    return js, binary


def write(path, js, binary):
    text = json.dumps(js, separators=(",", ":")).encode()
    text += b" " * ((4 - len(text) % 4) % 4)
    binary += b"\0" * ((4 - len(binary) % 4) % 4)
    total = 12 + 8 + len(text) + 8 + len(binary)
    out = struct.pack("<III", 0x46546C67, 2, total)
    out += struct.pack("<II", len(text), 0x4E4F534A) + text
    out += struct.pack("<II", len(binary), 0x004E4942) + binary
    Path(path).write_bytes(out)


def recolor(g, b, rule):
    """Gömülü atlasta tonu [from0, from1] derece arasındaki doygun pikselleri
    `to` tonuna kaydırır ve `value` ile koyulaştırır. PNG baytı döner."""
    import io
    import numpy as np
    from PIL import Image
    view = g["bufferViews"][g["images"][0]["bufferView"]]
    start = view.get("byteOffset", 0)
    image = Image.open(io.BytesIO(b[start:start + view["byteLength"]])).convert("RGB")
    hsv = np.array(image.convert("HSV")).astype(float)
    hue = hsv[..., 0] * 360.0 / 255.0
    mask = (hue > rule["from"][0]) & (hue < rule["from"][1]) & (hsv[..., 1] / 255.0 > 0.3)
    hsv[..., 0][mask] = rule["to"] / 360.0 * 255.0
    hsv[..., 2][mask] *= rule.get("value", 1.0)
    hsv[..., 1][mask] = np.clip(hsv[..., 1][mask] * rule.get("saturation", 1.0), 0, 255)
    out = io.BytesIO()
    Image.fromarray(hsv.astype("uint8"), "HSV").convert("RGB").save(out, "PNG")
    return out.getvalue()


def convert(src, dst, spec):
    g, b = read(src)
    # Klipler: istenenleri yeni adlarıyla, aynı sırada.
    by_name = {a["name"]: a for a in g["animations"]}
    anims = []
    for new, old in spec["clips"].items():
        clip = json.loads(json.dumps(by_name[old]))
        clip["name"] = new
        anims.append(clip)
    g["animations"] = anims
    # Silah ve eşya ağlarını çıkar (düğüm kalır, ağı gider).
    drop = set(spec.get("drop_nodes", []))
    for node in g["nodes"]:
        if node.get("name") in drop:
            node.pop("mesh", None)
            node.pop("skin", None)
    # Boy: KayKit karakterleri ~2,4 m gelir, oyunun kahramanları 1,6 m.
    # "scale" sahnenin kök düğümlerine yazılır; oyun kodu ölçek bilmez.
    if spec.get("scale"):
        k = float(spec["scale"])
        for root in g["scenes"][g.get("scene", 0)]["nodes"]:
            g["nodes"][root]["scale"] = [k, k, k]
    # Doku değişimi: "recolor" atlasın bir renk aralığını başka renge kaydırır.
    new_texture = None
    if spec.get("recolor"):
        new_texture = recolor(g, b, spec["recolor"])
    # Kullanılan accessor ve bufferView'ları topla, yeniden paketle.
    used_meshes = {n["mesh"] for n in g["nodes"] if "mesh" in n}
    accessors = set()
    for i in used_meshes:
        for prim in g["meshes"][i]["primitives"]:
            accessors.update(prim["attributes"].values())
            if "indices" in prim:
                accessors.add(prim["indices"])
            for target in prim.get("targets", []):
                accessors.update(target.values())
    for skin in g.get("skins", []):
        if "inverseBindMatrices" in skin:
            accessors.add(skin["inverseBindMatrices"])
    for anim in g["animations"]:
        for sampler in anim["samplers"]:
            accessors.add(sampler["input"])
            accessors.add(sampler["output"])
    image_views = {img["bufferView"] for img in g.get("images", []) if "bufferView" in img}
    out = bytearray()
    view_map = {}
    new_views = []

    def add_view(i, payload=None):
        view = g["bufferViews"][i]
        start = view.get("byteOffset", 0)
        chunk = payload if payload is not None else b[start:start + view["byteLength"]]
        while len(out) % 4:
            out.append(0)
        copy = dict(view)
        copy["byteOffset"] = len(out)
        copy["byteLength"] = len(chunk)
        copy["buffer"] = 0
        out.extend(chunk)
        view_map[i] = len(new_views)
        new_views.append(copy)

    acc_map = {}
    new_accs = []
    for i in sorted(accessors):
        acc = dict(g["accessors"][i])
        if "bufferView" in acc:
            if acc["bufferView"] not in view_map:
                add_view(acc["bufferView"])
            acc["bufferView"] = view_map[acc["bufferView"]]
        acc_map[i] = len(new_accs)
        new_accs.append(acc)
    for i in sorted(image_views):
        add_view(i, new_texture)
    for img in g.get("images", []):
        if "bufferView" in img:
            img["bufferView"] = view_map[img["bufferView"]]
    for i in used_meshes:
        for prim in g["meshes"][i]["primitives"]:
            prim["attributes"] = {k: acc_map[v] for k, v in prim["attributes"].items()}
            if "indices" in prim:
                prim["indices"] = acc_map[prim["indices"]]
            prim["targets"] = [{k: acc_map[v] for k, v in t.items()} for t in prim.get("targets", [])]
            if not prim["targets"]:
                del prim["targets"]
    # Kullanılmayan ağları listeden çıkarmak yerine boş bırakmamak için
    # ağ dizinlerini yeniden numaralandır.
    mesh_map = {}
    new_meshes = []
    for i, mesh in enumerate(g["meshes"]):
        if i in used_meshes:
            mesh_map[i] = len(new_meshes)
            new_meshes.append(mesh)
    g["meshes"] = new_meshes
    for node in g["nodes"]:
        if "mesh" in node:
            node["mesh"] = mesh_map[node["mesh"]]
    for skin in g.get("skins", []):
        if "inverseBindMatrices" in skin:
            skin["inverseBindMatrices"] = acc_map[skin["inverseBindMatrices"]]
    for anim in g["animations"]:
        for sampler in anim["samplers"]:
            sampler["input"] = acc_map[sampler["input"]]
            sampler["output"] = acc_map[sampler["output"]]
    g["accessors"] = new_accs
    g["bufferViews"] = new_views
    g["buffers"] = [{"byteLength": len(out)}]
    write(dst, g, bytes(out))
    print(f"{dst}: {len(anims)} klip, {len(new_meshes)} ağ, {len(out) // 1024} KB")


if __name__ == "__main__":
    convert(sys.argv[1], sys.argv[2], json.loads(Path(sys.argv[3]).read_text()))
