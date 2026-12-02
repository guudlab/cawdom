import sys, json, struct, os
def load(p):
    with open(p,'rb') as f: d=f.read()
    magic,ver,length=struct.unpack('<III',d[:12])
    assert magic==0x46546C67
    off=12; js=None; binlen=0
    while off<len(d):
        clen,ctype=struct.unpack('<II',d[off:off+8])
        if ctype==0x4E4F534A: js=json.loads(d[off+8:off+8+clen])
        else: binlen=clen
        off+=8+clen
    return js,binlen,len(d)
for p in sys.argv[1:]:
    try:
        g,binlen,size=load(p)
    except Exception as e:
        print(os.path.basename(p),"ERR",e); continue
    acc=g.get('accessors',[])
    tris=0; verts=0; prims=0; mn=[1e9]*3; mx=[-1e9]*3
    for m in g.get('meshes',[]):
        for pr in m['primitives']:
            prims+=1
            pa=acc[pr['attributes']['POSITION']]
            verts+=pa['count']
            cnt=acc[pr['indices']]['count'] if 'indices' in pr else pa['count']
            tris+=cnt//3
            for i in range(3):
                mn[i]=min(mn[i],pa['min'][i]); mx[i]=max(mx[i],pa['max'][i])
    skins=g.get('skins',[])
    joints=[len(s['joints']) for s in skins]
    jn=[g['nodes'][j].get('name','') for j in skins[0]['joints']][:70] if skins else []
    anims=[(a.get('name'),round(max(acc[s['input']]['max'][0] for s in a['samplers']),2)) for a in g.get('animations',[])]
    imgs=[(i.get('mimeType'),i.get('name')) for i in g.get('images',[])]
    mats=[(m.get('name'),list(m.get('pbrMetallicRoughness',{}).keys()),'normal' in str(m.keys())) for m in g.get('materials',[])]
    roots=[(g['nodes'][n].get('name'),g['nodes'][n].get('scale'),g['nodes'][n].get('rotation')) for n in g['scenes'][g.get('scene',0)]['nodes']]
    print(f"== {os.path.basename(p)} {size/1e6:.1f}MB gen={g['asset'].get('generator')}")
    print(f"  tris={tris} verts={verts} meshes={len(g.get('meshes',[]))} prims={prims} mats={len(mats)} nodes={len(g.get('nodes',[]))}")
    print(f"  bbox min={[round(x,3) for x in mn]} max={[round(x,3) for x in mx]} size={[round(mx[i]-mn[i],3) for i in range(3)]}")
    print(f"  roots={roots}")
    print(f"  skins={joints} anims={anims}")
    if jn: print("  joints:",jn)
    print(f"  images={imgs} mats={mats} ext={g.get('extensionsUsed')}")
