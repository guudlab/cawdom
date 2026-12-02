"""GLB küçültücü: base color'ı yeniden boyutlar, normal/RM texture'larını atar, materyali mat yapar."""
import sys, json, struct, io
from PIL import Image

def read(p):
    d = open(p, 'rb').read(); off = 12; js = None; b = b''
    while off < len(d):
        l, t = struct.unpack('<II', d[off:off+8])
        if t == 0x4E4F534A: js = json.loads(d[off+8:off+8+l])
        else: b = d[off+8:off+8+l]
        off += 8 + l
    return js, b

def main(src, dst, size):
    g, b = read(src)
    keep_img = set()
    for m in g.get('materials', []):
        pbr = m.setdefault('pbrMetallicRoughness', {})
        pbr.pop('metallicRoughnessTexture', None)
        pbr['metallicFactor'] = 0.0; pbr['roughnessFactor'] = 0.8
        for k in ('normalTexture', 'occlusionTexture', 'emissiveTexture', 'extensions'): m.pop(k, None)
        m.pop('emissiveFactor', None)
        if 'baseColorTexture' in pbr:
            keep_img.add(g['textures'][pbr['baseColorTexture']['index']]['source'])
    # yeni image/texture listesi
    img_map = {}; new_imgs = []; payload = {}
    for i in sorted(keep_img):
        im = g['images'][i]; bv = g['bufferViews'][im['bufferView']]
        raw = b[bv.get('byteOffset', 0):bv.get('byteOffset', 0)+bv['byteLength']]
        pil = Image.open(io.BytesIO(raw)).convert('RGB')
        if max(pil.size) > size: pil = pil.resize((size, size), Image.LANCZOS)
        out = io.BytesIO(); pil.save(out, 'JPEG', quality=90, optimize=True)
        img_map[i] = len(new_imgs); payload[im['bufferView']] = out.getvalue()
        new_imgs.append({'bufferView': im['bufferView'], 'mimeType': 'image/jpeg'})
    drop_bv = {im['bufferView'] for i, im in enumerate(g.get('images', [])) if i not in keep_img}
    tex_map = {}; new_tex = []
    for ti, t in enumerate(g.get('textures', [])):
        if t['source'] in img_map:
            tex_map[ti] = len(new_tex); nt = {'source': img_map[t['source']]}
            if 'sampler' in t: nt['sampler'] = t['sampler']
            new_tex.append(nt)
    for m in g.get('materials', []):
        bt = m['pbrMetallicRoughness'].get('baseColorTexture')
        if bt: bt['index'] = tex_map[bt['index']]
    g['images'] = new_imgs; g['textures'] = new_tex
    # bufferView'ları yeniden paketle
    bv_map = {}; new_bvs = []; nb = bytearray()
    for i, bv in enumerate(g['bufferViews']):
        if i in drop_bv: continue
        data = payload.get(i, b[bv.get('byteOffset', 0):bv.get('byteOffset', 0)+bv['byteLength']])
        while len(nb) % 4: nb.append(0)
        n = dict(bv); n['byteOffset'] = len(nb); n['byteLength'] = len(data); n['buffer'] = 0
        nb += data; bv_map[i] = len(new_bvs); new_bvs.append(n)
    while len(nb) % 4: nb.append(0)
    g['bufferViews'] = new_bvs
    for a in g.get('accessors', []):
        if 'bufferView' in a: a['bufferView'] = bv_map[a['bufferView']]
        if 'sparse' in a: raise SystemExit('sparse accessor desteklenmiyor')
    for im in g['images']: im['bufferView'] = bv_map[im['bufferView']]
    g['buffers'] = [{'byteLength': len(nb)}]
    for k in ('extensionsUsed', 'extensionsRequired'):
        if k in g:
            g[k] = [e for e in g[k] if e not in ('KHR_materials_volume', 'FB_ngon_encoding')]
            if not g[k]: del g[k]
    for m in g.get('meshes', []):
        for pr in m['primitives']:
            if 'extensions' in pr:
                pr['extensions'].pop('FB_ngon_encoding', None)
                if not pr['extensions']: del pr['extensions']
    js = json.dumps(g, separators=(',', ':')).encode()
    while len(js) % 4: js += b' '
    total = 12 + 8 + len(js) + 8 + len(nb)
    with open(dst, 'wb') as f:
        f.write(struct.pack('<III', 0x46546C67, 2, total))
        f.write(struct.pack('<II', len(js), 0x4E4F534A)); f.write(js)
        f.write(struct.pack('<II', len(nb), 0x004E4942)); f.write(nb)

if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2], int(sys.argv[3]))
