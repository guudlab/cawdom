"""GLB animasyon düzenleyici.

Kullanım: glb_anim.py girdi.glb çıktı.glb spec.json
spec: [{"match": "kaynak adının başı", "name": "idle", "duration": 0.4 | null,
        "trim": "auto" | [t0, t1] | null, "in_place": true|false}]
- Eşleşmeyen animasyonlar atılır.
- trim "auto": hareketin olduğu aralığı bulur. duration: klibi bu süreye sıkıştırır.
- in_place: Hips kemiğinin yatay (x, z) hareketini sabitler.
- Sabit kalan scale ve (Hips dışı) translation izleri atılır.
"""
import sys, json, struct
import numpy as np

N = {'SCALAR': 1, 'VEC3': 3, 'VEC4': 4}

def load(p):
    d = open(p, 'rb').read(); off = 12; g = None; b = b''
    while off < len(d):
        l, t = struct.unpack('<II', d[off:off+8])
        if t == 0x4E4F534A: g = json.loads(d[off+8:off+8+l])
        else: b = d[off+8:off+8+l]
        off += 8 + l
    return g, b

def arr(g, b, i):
    a = g['accessors'][i]; bv = g['bufferViews'][a['bufferView']]; n = N[a['type']]
    assert a['componentType'] == 5126 and 'byteStride' not in bv
    st = bv.get('byteOffset', 0) + a.get('byteOffset', 0)
    return np.frombuffer(b, dtype='<f4', count=a['count']*n, offset=st).reshape(a['count'], n).copy()

def active_range(g, b, anim):
    energy = None; T = None
    for c in anim['channels']:
        if c['target']['path'] != 'rotation': continue
        s = anim['samplers'][c['sampler']]; v = arr(g, b, s['output'])
        dv = np.abs(np.diff(v, axis=0)).sum(axis=1)
        if energy is None: energy = np.zeros(len(dv)); T = arr(g, b, s['input'])[:, 0]
        if len(dv) == len(energy): energy += dv
    k = np.convolve(energy, np.ones(3)/3, mode='same')
    idx = np.where(k > 0.15 * k.max())[0]
    i0 = max(0, idx[0] - 2); i1 = min(len(T) - 1, idx[-1] + 3)
    return float(T[i0]), float(T[i1])

def main(src, dst, spec_path):
    g, b = load(src); spec = json.load(open(spec_path))
    new_data = []   # (accessor dict without bufferView, bytes)
    def add(a, typ):
        a = np.ascontiguousarray(a, dtype='<f4')
        acc = {'componentType': 5126, 'count': len(a), 'type': typ}
        if typ == 'SCALAR': acc['min'] = [float(a.min())]; acc['max'] = [float(a.max())]
        new_data.append((acc, a.tobytes())); return ('new', len(new_data) - 1)
    anims = []; report = []
    for sp in spec:
        src_anim = next((a for a in g.get('animations', []) if a.get('name', '').startswith(sp['match'])), None) \
            if not sp.get('exact') else next((a for a in g.get('animations', []) if a.get('name') == sp['match']), None)
        if src_anim is None: report.append(f"YOK: {sp['name']} ({sp['match'][:30]})"); continue
        trim = sp.get('trim')
        if trim == 'auto': trim = active_range(g, b, src_anim)
        samplers = []; channels = []; tcache = {}
        for c in src_anim['channels']:
            s = src_anim['samplers'][c['sampler']]; node = g['nodes'][c['target']['node']]
            path = c['target']['path']; hips = node.get('name', '').endswith('Hips')
            t = arr(g, b, s['input'])[:, 0]; v = arr(g, b, s['output'])
            if path == 'scale': continue
            if path == 'translation' and not hips:
                rest = np.array(node.get('translation', [0, 0, 0]), dtype='<f4')
                if np.abs(v - rest).max() < 1e-3: continue
            if trim:
                m = (t >= trim[0] - 1e-4) & (t <= trim[1] + 1e-4)
                if m.sum() == 0:  # seyrek (sabit) iz: en yakın anahtarı al
                    j = int(np.abs(t - trim[0]).argmin()); t = np.zeros(1, dtype='<f4'); v = v[j:j+1]
                else: t = t[m] - t[m][0]; v = v[m]
            if sp.get('duration') and t[-1] > 0: t = t * (sp['duration'] / t[-1])
            if path == 'translation' and hips and sp.get('in_place'):
                v[:, 0] = v[0, 0]; v[:, 2] = v[0, 2]
            key = (s['input'], len(t))
            if key not in tcache: tcache[key] = add(t.reshape(-1, 1), 'SCALAR')
            samplers.append({'input': tcache[key], 'output': add(v, 'VEC3' if v.shape[1] == 3 else 'VEC4'),
                             'interpolation': s.get('interpolation', 'LINEAR')})
            channels.append({'sampler': len(samplers) - 1, 'target': c['target']})
        dur = max(new_data[s['input'][1]][0]['max'][0] for s in samplers)
        report.append(f"{sp['name']:10s} {dur:5.2f}s kanal={len(channels)} kesim={trim and [round(x,2) for x in trim]}")
        anims.append({'name': sp['name'], 'samplers': samplers, 'channels': channels})
    # kullanılan eski accessor'lar
    used = set()
    for m in g.get('meshes', []):
        for pr in m['primitives']:
            used.update(pr['attributes'].values())
            if 'indices' in pr: used.add(pr['indices'])
            for tg in pr.get('targets', []): used.update(tg.values())
    for sk in g.get('skins', []):
        if 'inverseBindMatrices' in sk: used.add(sk['inverseBindMatrices'])
    old_acc = g['accessors']; amap = {}; accs = []
    for i in sorted(used): amap[i] = len(accs); accs.append(dict(old_acc[i]))
    used_bv = {a['bufferView'] for a in accs} | {im['bufferView'] for im in g.get('images', []) if 'bufferView' in im}
    nb = bytearray(); bvs = []; bvmap = {}
    for i, bv in enumerate(g['bufferViews']):
        if i not in used_bv: continue
        while len(nb) % 4: nb.append(0)
        n = dict(bv); st = bv.get('byteOffset', 0); n['byteOffset'] = len(nb); n['buffer'] = 0
        nb += b[st:st+bv['byteLength']]; bvmap[i] = len(bvs); bvs.append(n)
    for a in accs: a['bufferView'] = bvmap[a['bufferView']]
    for im in g.get('images', []):
        if 'bufferView' in im: im['bufferView'] = bvmap[im['bufferView']]
    newmap = {}
    for j, (acc, data) in enumerate(new_data):
        while len(nb) % 4: nb.append(0)
        bvs.append({'buffer': 0, 'byteOffset': len(nb), 'byteLength': len(data)}); nb += data
        acc['bufferView'] = len(bvs) - 1; newmap[j] = len(accs); accs.append(acc)
    while len(nb) % 4: nb.append(0)
    for m in g.get('meshes', []):
        for pr in m['primitives']:
            pr['attributes'] = {k: amap[v] for k, v in pr['attributes'].items()}
            if 'indices' in pr: pr['indices'] = amap[pr['indices']]
            for tg in pr.get('targets', []):
                for k in tg: tg[k] = amap[tg[k]]
    for sk in g.get('skins', []):
        if 'inverseBindMatrices' in sk: sk['inverseBindMatrices'] = amap[sk['inverseBindMatrices']]
    for a in anims:
        for s in a['samplers']: s['input'] = newmap[s['input'][1]]; s['output'] = newmap[s['output'][1]]
    g['accessors'] = accs; g['bufferViews'] = bvs; g['buffers'] = [{'byteLength': len(nb)}]
    if anims: g['animations'] = anims
    else: g.pop('animations', None)
    js = json.dumps(g, separators=(',', ':')).encode()
    while len(js) % 4: js += b' '
    with open(dst, 'wb') as f:
        f.write(struct.pack('<III', 0x46546C67, 2, 28 + len(js) + len(nb)))
        f.write(struct.pack('<II', len(js), 0x4E4F534A)); f.write(js)
        f.write(struct.pack('<II', len(nb), 0x004E4942)); f.write(nb)
    print('\n'.join(report))

if __name__ == '__main__':
    main(*sys.argv[1:4])
