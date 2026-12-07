"""Arayüz portrelerini oyunun 3D modellerinden Blender (Cycles) ile çizer.

Yüz portreleri (HUD sağlık kartı, dalga çubuğu, boss kartı) 256x256,
boydan kahraman resimleri (<ad>_full: sonuç ekranı, lobi, pencereler) 512x512.
Çerçeve, halka ve arka plan oyunda düz (Casual) çizilir; burada yalnızca
saydam arka planlı resim üretilir.

Kullanım (Blender 4.2+ ya da `pip install bpy`, Python 3.13):
    python game/tools/render_portraits_blender.py [ad1 ad2 ...]
    blender -b -P game/tools/render_portraits_blender.py -- [ad1 ad2 ...]

Notlar:
- glTF, bone_heuristic=TEMPERANCE ile alınır; yoksa kemiğe bağlı silah ve
  kalkan modelden metrelerce uzağa düşer.
- Meshy ağları kaynaklanır (weld) ve yumuşak gölgelenir; yoksa köşeli görünür.
- Modeller içe alınınca +Y'ye bakar; `turn` buna göre derecedir (+ sola döner).
- `frac`: Head kemiği çevresinde kadraja giren boy oranı; 1.0 bütün model.
"""
import os
import sys
import math
import bpy
import bmesh  # bpy'den sonra yüklenmeli
import mathutils

GAME = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
OUT = os.path.join(GAME, "assets", "ui", "portraits")
HEROES = os.path.join(GAME, "assets", "characters", "heroes")
MESHY = os.path.join(GAME, "assets", "characters", "meshy")

# ad, model, frac, turn, yoff, size
SUBJECTS = [
    ("hero_knight", f"{HEROES}/hero_knight/hero_knight.glb", 0.36, 25, 0.0, 256),
    ("hero_archer", f"{HEROES}/hero_archer/hero_archer.glb", 0.34, -30, -0.01, 256),
    ("hero_mage", f"{HEROES}/hero_mage/hero_mage.glb", 0.42, -30, 0.03, 256),
    ("hero_knight_full", f"{HEROES}/hero_knight/hero_knight.glb", 1.0, 20, 0.0, 512),
    ("hero_archer_full", f"{HEROES}/hero_archer/hero_archer.glb", 1.0, -20, 0.0, 512),
    ("hero_mage_full", f"{HEROES}/hero_mage/hero_mage.glb", 1.0, -20, 0.0, 512),
    ("boss_bramble_king", f"{MESHY}/bramble_king/bramble_king.glb", 0.62, -25, 0.03, 256),
    ("boss_fog_beast", f"{MESHY}/fog_beast/fog_beast.glb", 0.6, -25, 0.0, 256),
    ("boss_frost_giant", f"{MESHY}/frost_giant/frost_giant.glb", 0.6, -25, 0.0, 256),
    ("boss_ash_dragon", f"{MESHY}/ash_dragon/ash_dragon.glb", 0.6, -25, 0.0, 256),
    ("boss_cyclops", f"{MESHY}/cyclops/cyclops.glb", 0.6, -25, 0.0, 256),
]


def render(glb, out, frac, turn, yoff, size, act="idle", ff=0.3):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=glb, bone_heuristic='TEMPERANCE')
    for o in list(bpy.data.objects):
        if o.name.startswith('Icosphere'): bpy.data.objects.remove(o)
    sc = bpy.context.scene
    meshes = [o for o in sc.objects if o.type == 'MESH']
    arms = [o for o in sc.objects if o.type == 'ARMATURE']
    # pose
    chosen = None
    for ar in arms:
        acts = [x for x in bpy.data.actions]
        m = [x for x in acts if x.name.lower() == act.lower()] or [x for x in acts if act.lower() in x.name.lower()] or acts
        if m:
            chosen = m[0]
            ar.animation_data_create()
            ar.animation_data.action = chosen
            try:
                ar.animation_data.action_slot = chosen.slots[0]
            except Exception: pass
            for t in list(ar.animation_data.nla_tracks): ar.animation_data.nla_tracks.remove(t)
    if chosen:
        s, e = chosen.frame_range
        sc.frame_set(int(s + (e - s) * ff))
    # turn
    root = bpy.data.objects.new("Root", None); sc.collection.objects.link(root)
    for o in sc.objects:
        if o.parent is None and o is not root: o.parent = root
    root.rotation_euler.z = math.radians(180 + turn)
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    pts = []
    for o in meshes:
        ev = o.evaluated_get(dg); me = ev.to_mesh()
        mw = ev.matrix_world
        pts += [mw @ v.co for i, v in enumerate(me.vertices) if i % 5 == 0]
        ev.to_mesh_clear()
    mn = mathutils.Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    mx = mathutils.Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    H = mx.z - mn.z
    # frame: around the head bone if there is one, else the top `frac`
    head = None
    for ar in arms:
        for pb in ar.pose.bones:
            if pb.name.lower() in ("head", "mixamorig:head"):
                head = ar.matrix_world @ pb.head
    yoff = yoff
    if head is not None and frac < 0.9:
        center = mathutils.Vector((head.x, head.y, head.z + H * (0.06 + yoff)))
        w = H * frac
    else:
        top = mx.z; bot = mx.z - H * frac
        sel = [p for p in pts if p.z >= bot]
        cx = (min(p.x for p in sel) + max(p.x for p in sel)) / 2
        w = max(max(p.x for p in sel) - min(p.x for p in sel), top - bot)
        center = mathutils.Vector((cx, (mn.y + mx.y) / 2, (top + bot) / 2 + H * yoff))
    cam_d = bpy.data.cameras.new("C"); cam_d.lens = 70
    cam = bpy.data.objects.new("C", cam_d); sc.collection.objects.link(cam); sc.camera = cam
    fov = 2 * math.atan(36 / 2 / cam_d.lens)
    if frac >= 0.9:
        w *= 1.06
    dist = (w / 2) / math.tan(fov / 2) + (mx.y - mn.y) / 2
    dirv = mathutils.Vector((0, 1, 0.08)).normalized()
    cam.location = center + dirv * dist
    cam.rotation_euler = (center - cam.location).to_track_quat('-Z', 'Y').to_euler()
    if frac >= 0.9:
        # Boydan: dik (orthographic) kamera, modelin izdüşümüne tam oturur.
        rot = cam.rotation_euler.to_matrix()
        right, up = rot.col[0], rot.col[1]
        xs = [p.dot(right) for p in pts]
        ys = [p.dot(up) for p in pts]
        cam_d.type = 'ORTHO'
        cam_d.ortho_scale = max(max(xs) - min(xs), max(ys) - min(ys)) * 1.08
        shift = right * ((max(xs) + min(xs)) / 2 - center.dot(right)) + up * ((max(ys) + min(ys)) / 2 - center.dot(up))
        cam.location += shift
    # outline (inverted hull)
    ink = bpy.data.materials.new("Ink"); ink.use_nodes = True
    nt = ink.node_tree; nt.nodes.clear()
    em = nt.nodes.new("ShaderNodeEmission"); em.inputs[0].default_value = (0.08, 0.04, 0.10, 1)
    o_ = nt.nodes.new("ShaderNodeOutputMaterial")
    geo = nt.nodes.new("ShaderNodeNewGeometry"); tr = nt.nodes.new("ShaderNodeBsdfTransparent"); mix = nt.nodes.new("ShaderNodeMixShader")
    lp = nt.nodes.new("ShaderNodeLightPath"); inv = nt.nodes.new("ShaderNodeMath"); inv.operation = "SUBTRACT"; inv.inputs[0].default_value = 1.0
    nt.links.new(lp.outputs["Is Camera Ray"], inv.inputs[1]); mx_ = nt.nodes.new("ShaderNodeMath"); mx_.operation = "MAXIMUM"
    nt.links.new(geo.outputs["Backfacing"], mx_.inputs[0]); nt.links.new(inv.outputs[0], mx_.inputs[1]); nt.links.new(mx_.outputs[0], mix.inputs[0]); nt.links.new(em.outputs[0], mix.inputs[1]); nt.links.new(tr.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], o_.inputs[0])
    ink.use_backface_culling = True
    for o in meshes:
        for poly in o.data.polygons: poly.use_smooth = True
        if 'custom_normal' in o.data.attributes : o.data.attributes.remove(o.data.attributes['custom_normal'])
        bm = bmesh.new(); bm.from_mesh(o.data); nv = len(bm.verts)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=H*0.0005); print('WELD', o.name, nv, len(bm.verts), len(bm.faces)); bm.to_mesh(o.data); bm.free()
        for poly in o.data.polygons: poly.use_smooth = True
        if 'sharp_edge' in o.data.attributes: o.data.attributes.remove(o.data.attributes['sharp_edge'])
        for mat in o.data.materials:
            if mat and mat is not ink and mat.use_nodes:
                b = mat.node_tree.nodes.get("Principled BSDF")
                if b:
                    for nm in ("Roughness", "Metallic"):
                        for l in list(b.inputs[nm].links): mat.node_tree.links.remove(l)
                    b.inputs["Metallic"].default_value = 0.0
                    b.inputs["Roughness"].default_value = 0.7
                    if "Specular IOR Level" in b.inputs: b.inputs["Specular IOR Level"].default_value = 0.08
                    for nm in ("Coat Weight","Sheen Weight","Emission Strength"):
                        if nm in b.inputs and not b.inputs[nm].links: b.inputs[nm].default_value = 0.0
    # lights
    def light(kind, loc, energy, color, size=1.0):
        d = bpy.data.lights.new(kind, 'AREA'); d.energy = energy * H*H; d.color = color; d.size = size * H
        l = bpy.data.objects.new(kind, d); sc.collection.objects.link(l)
        l.location = center + mathutils.Vector(loc) * H
        l.rotation_euler = (center - l.location).to_track_quat('-Z', 'Y').to_euler()
    light("Key", (-1.2, 2.0, 1.6), 170, (1.0, 0.95, 0.86), 1.2)
    light("Fill", (1.8, 1.6, 0.3), 45, (0.80, 0.88, 1.0), 1.5)
    light("Rim", (1.2, -2.2, 1.4), 260, (1.0, 0.9, 0.75), 0.6)
    w_ = bpy.data.worlds.new("W"); sc.world = w_; w_.use_nodes = True
    w_.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.58, 0.68, 1)
    w_.node_tree.nodes["Background"].inputs[1].default_value = 0.35
    r = sc.render
    r.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = 64; sc.cycles.use_denoising = True
    r.film_transparent = True; r.resolution_x = r.resolution_y = size
    sc.view_settings.view_transform = 'Standard'; sc.view_settings.look = 'None'
    r.filepath = out; r.image_settings.file_format = 'PNG'; r.image_settings.color_mode = 'RGBA'
    bpy.ops.render.render(write_still=True)
    print("yazıldı:", out)


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    for name, model, frac, turn, yoff, size in SUBJECTS:
        if argv and name not in argv:
            continue
        render(model, os.path.join(OUT, name + ".png"), frac, turn, yoff, size)
