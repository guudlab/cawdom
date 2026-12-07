"""Lobi karolarının ve altının 3B simgelerini Blender'da render eder (assets/ui/buttons).

Simgeler oyundaki Meshy modellerinden çıkar (kılıç, kalkan, kale, karga yuvası,
sandık, kahraman büstleri, altına boyanmış karga parası); yalnızca Sezon Yolu
yıldızı burada modellenir. Hepsi aynı ışıkta (sıcak ana ışık, soğuk kenar
ışığı) render edilir, sonra make_button_art.py'deki gibi mürekkep çizgisi ve
alt gölge eklenir. Kaan'ın seçimi "B: büyük ve taşan" (2026-12-07): simgeler
lobi karolarında büyük durur ve düğmenin kenarından taşar (lobby_screen.gd).

Kurulum (bir kez): python3.13 -m venv /tmp/bpyenv && /tmp/bpyenv/bin/pip install bpy pillow numpy scipy
Kullanım (depo kökünden):  /tmp/bpyenv/bin/python game/tools/render_icons_blender.py [ad ...]
Sonra .import dosyaları için:  godot --path game --headless --import
"""
import math
import sys
import tempfile
from pathlib import Path

import bpy
import numpy as np
from mathutils import Vector
from bpy_extras.object_utils import world_to_camera_view
from PIL import Image, ImageChops, ImageFilter
from scipy import ndimage

GAME = Path(__file__).resolve().parent.parent
ASSETS = GAME / "assets"
OUT = ASSETS / "ui" / "buttons"
SIZE = 256
INK = (43, 29, 68)


# --- Sahne -------------------------------------------------------------------

def reset() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 64
    scene.cycles.use_denoising = True
    scene.render.film_transparent = True
    scene.render.resolution_x = scene.render.resolution_y = 640
    scene.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("World")
    scene.world = world
    world.use_nodes = True
    background = world.node_tree.nodes["Background"]
    background.inputs[0].default_value = (0.55, 0.62, 0.8, 1)
    background.inputs[1].default_value = 0.6


def load(rel: str) -> list:
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(ASSETS / rel))
    made = []
    for obj in bpy.data.objects:
        if obj in before:
            continue
        # Meshy iskeletinin kemik şekli: görünmez ama sınır kutusunu bozar.
        if obj.name.startswith("Icosphere"):
            bpy.data.objects.remove(obj)
            continue
        made.append(obj)
    return made


def holder(objs: list):
    root = bpy.data.objects.new("Icon", None)
    bpy.context.collection.objects.link(root)
    for obj in objs:
        if obj.parent is None:
            obj.parent = root
    return root


def points(objs: list) -> list:
    graph = bpy.context.evaluated_depsgraph_get()
    found = []
    for obj in objs:
        if obj.type != "MESH" or obj.hide_render:
            continue
        evaluated = obj.evaluated_get(graph)
        mesh = evaluated.to_mesh()
        found += [obj.matrix_world @ v.co for v in list(mesh.vertices)[::3]]
        evaluated.to_mesh_clear()
    return found


def bounds(objs: list) -> tuple:
    found = points(objs)
    low = Vector((min(p.x for p in found), min(p.y for p in found), min(p.z for p in found)))
    high = Vector((max(p.x for p in found), max(p.y for p in found), max(p.z for p in found)))
    return low, high


def punchy(objs: list) -> None:
    """Dokuyu biraz doygunlaştırır: küçük simgede renkler daha iyi okunur."""
    for obj in objs:
        if obj.type != "MESH":
            continue
        for slot in obj.material_slots:
            material = slot.material
            if not material or not material.use_nodes:
                continue
            tree = material.node_tree
            bsdf = tree.nodes.get("Principled BSDF")
            if not bsdf or not bsdf.inputs["Base Color"].links:
                continue
            source = bsdf.inputs["Base Color"].links[0].from_socket
            hsv = tree.nodes.new("ShaderNodeHueSaturation")
            hsv.inputs["Saturation"].default_value = 1.15
            hsv.inputs["Value"].default_value = 1.05
            tree.links.new(source, hsv.inputs["Color"])
            tree.links.new(hsv.outputs["Color"], bsdf.inputs["Base Color"])
            bsdf.inputs["Roughness"].default_value = min(bsdf.inputs["Roughness"].default_value, 0.55)


def goldify(objs: list) -> None:
    """Mavi kalkan parasını parlak altına çevirir (parlaklık → altın rampası)."""
    for obj in objs:
        if obj.type != "MESH":
            continue
        for slot in obj.material_slots:
            tree = slot.material.node_tree
            bsdf = tree.nodes.get("Principled BSDF")
            source = bsdf.inputs["Base Color"].links[0].from_socket
            gray = tree.nodes.new("ShaderNodeRGBToBW")
            tree.links.new(source, gray.inputs[0])
            ramp = tree.nodes.new("ShaderNodeValToRGB")
            tree.links.new(gray.outputs[0], ramp.inputs[0])
            stops = ramp.color_ramp.elements
            stops[0].position = 0.15
            stops[0].color = (0.42, 0.17, 0.02, 1)
            stops[1].position = 0.95
            stops[1].color = (1.0, 0.86, 0.42, 1)
            stops.new(0.5).color = (0.98, 0.58, 0.08, 1)
            tree.links.new(ramp.outputs[0], bsdf.inputs["Base Color"])
            bsdf.inputs["Metallic"].default_value = 0.85
            bsdf.inputs["Roughness"].default_value = 0.28


def star() -> list:
    import bmesh
    mesh_builder = bmesh.new()
    corners = []
    for i in range(10):
        radius = 1.0 if i % 2 == 0 else 0.46
        angle = math.pi / 2 + i * math.pi / 5
        corners.append(mesh_builder.verts.new((radius * math.cos(angle), 0, radius * math.sin(angle))))
    mesh_builder.faces.new(corners)
    mesh = bpy.data.meshes.new("star")
    mesh_builder.to_mesh(mesh)
    obj = bpy.data.objects.new("star", mesh)
    bpy.context.collection.objects.link(obj)
    solid = obj.modifiers.new("solid", "SOLIDIFY")
    solid.thickness = 0.34
    solid.offset = 0
    bevel = obj.modifiers.new("bevel", "BEVEL")
    bevel.width = 0.13
    bevel.segments = 6
    bevel.limit_method = "ANGLE"
    bevel.profile = 0.55
    smooth = obj.modifiers.new("smooth", "SUBSURF")
    smooth.levels = 1
    smooth.render_levels = 2
    material = bpy.data.materials.new("gold")
    material.use_nodes = True
    bsdf = material.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (1.0, 0.62, 0.06, 1)
    bsdf.inputs["Metallic"].default_value = 0.9
    bsdf.inputs["Roughness"].default_value = 0.25
    obj.data.materials.append(material)
    for polygon in mesh.polygons:
        polygon.use_smooth = True
    obj.rotation_euler = (0, 0, math.radians(-8))
    return [obj]


def weapon(rel: str, roll: float) -> tuple:
    objs = load(rel)
    root = holder(objs)
    # Silahlarda +Y saptan uca gider: ekranda yukarı, çapraz dursun.
    root.rotation_euler = (math.radians(90), math.radians(roll), 0)
    punchy(objs)
    return objs, root


def hero(name: str) -> list:
    objs = load(f"characters/heroes/hero_{name}/hero_{name}.glb")
    for obj in objs:
        if obj.type == "ARMATURE":
            obj.animation_data_create()
            action = bpy.data.actions.get("idle")
            obj.animation_data.action = action
            if action and action.slots:
                obj.animation_data.action_slot = action.slots[0]
        if obj.name.endswith("_Silah") or obj.name.endswith("_Kalkan"):
            obj.hide_render = True
    bpy.context.scene.frame_set(1)
    punchy(objs)
    return [obj for obj in objs if obj.type == "MESH" and not obj.hide_render]


# --- Işık, kamera, render ----------------------------------------------------

def light(name: str, where: Vector, energy: float, color: tuple, size: float) -> None:
    data = bpy.data.lights.new(name, "AREA")
    data.energy = energy
    data.color = color
    data.size = size
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    obj.location = where
    obj.rotation_euler = (-where).to_track_quat("-Z", "Y").to_euler()


def shoot(name: str, objs: list, elev: float, azim: float, fill: float = 0.88,
        target: Vector | None = None, region: tuple | None = None) -> Image.Image:
    bpy.context.view_layer.update()
    low, high = bounds(objs)
    centre = (low + high) / 2 if target is None else target
    reach = max(1.0, (high - low).length / 2.5)
    for args in (("key", Vector((-4, -6, 7)), 900, (1.0, 0.93, 0.82), 3),
            ("rim", Vector((5, 5, 3)), 1400, (0.75, 0.85, 1.0), 2),
            ("fill", Vector((6, -5, 1)), 250, (1, 1, 1), 4)):
        light(args[0], args[1] * reach + centre, args[2] * reach * reach, args[3], args[4] * reach)
    camera_data = bpy.data.cameras.new("Camera")
    camera_data.lens = 60
    camera = bpy.data.objects.new("Camera", camera_data)
    bpy.context.collection.objects.link(camera)
    e, a = math.radians(elev), math.radians(azim)
    distance = 12 * reach
    camera.location = centre + Vector((distance * math.cos(e) * math.sin(a),
        -distance * math.cos(e) * math.cos(a), distance * math.sin(e)))
    camera.rotation_euler = (centre - camera.location).to_track_quat("-Z", "Y").to_euler()
    scene = bpy.context.scene
    scene.camera = camera
    # Nesne karenin `fill` kadarını doldursun: odak uzaklığı ve kaydırma ile.
    found = points(objs)
    if region:
        found = [p for p in found if region[0] <= p.z <= region[1]]
    for _ in range(6):
        bpy.context.view_layer.update()
        seen = [world_to_camera_view(scene, camera, p) for p in found]
        xs, ys = [c.x for c in seen], [c.y for c in seen]
        extent = max(max(xs) - min(xs), max(ys) - min(ys))
        camera_data.shift_x += (max(xs) + min(xs)) / 2 - 0.5
        camera_data.shift_y += (max(ys) + min(ys)) / 2 - 0.5
        camera_data.lens = max(1.0, camera_data.lens * fill / extent)
    with tempfile.TemporaryDirectory() as folder:
        scene.render.filepath = f"{folder}/{name}.png"
        bpy.ops.render.render(write_still=True)
        return Image.open(scene.render.filepath).convert("RGBA").copy()


# --- Simgeler ----------------------------------------------------------------

def make_attack() -> Image.Image:
    objs, _ = weapon("characters/weapons/kilic.glb", 45)
    return shoot("attack", objs, 10, 0)


def make_duel() -> Image.Image:
    first, first_root = weapon("characters/weapons/kilic.glb", 40)
    second, second_root = weapon("characters/weapons/kilic_diken.glb", -40)
    first_root.location.y = -0.02
    second_root.location.y = 0.02
    bpy.context.view_layer.update()
    low_a, high_a = bounds(first)
    low_b, high_b = bounds(second)
    second_root.location.x += (low_a.x + high_a.x) / 2 - (low_b.x + high_b.x) / 2
    second_root.location.z += (low_a.z + high_a.z) / 2 - (low_b.z + high_b.z) / 2
    return shoot("duel", first + second, 8, 0)


def make_gear() -> Image.Image:
    objs = load("characters/weapons/kalkan.glb")
    holder(objs).rotation_euler = (math.radians(90), 0, 0)
    punchy(objs)
    return shoot("gear", objs, 12, 18)


def make_model(rel: str, elev: float, azim: float):
    def make() -> Image.Image:
        objs = load(rel)
        punchy(objs)
        return shoot(Path(rel).stem, objs, elev, azim)
    return make


def make_season() -> Image.Image:
    return shoot("season", star(), 10, 22, 0.9)


def make_coin() -> Image.Image:
    objs = load("props/pickups/pickup_shield.glb")
    goldify(objs)
    return shoot("coin", objs, 8, 25, 0.92)


def bust(name: str) -> Image.Image:
    objs = hero(name)
    bpy.context.view_layer.update()
    low, high = bounds(objs)
    height = high.z - low.z
    target = Vector(((low.x + high.x) / 2, (low.y + high.y) / 2, low.z + height * 0.78))
    return shoot("bust_" + name, objs, 8, -18, 0.92, target, (low.z + height * 0.58, high.z))


def make_heroes() -> Image.Image:
    return bust("knight")


def make_party() -> Image.Image:
    group = Image.new("RGBA", (1100, 760), (0, 0, 0, 0))
    for name, side, x, y in (("archer", 470, 40, 150), ("mage", 470, 590, 150), ("knight", 560, 270, 200)):
        reset()
        group.alpha_composite(bust(name).resize((side, side), Image.LANCZOS), (x, y))
    return group


ICONS = {
    "attack": make_attack,
    "duel": make_duel,
    "gear": make_gear,
    "kingdom": make_model("kingdom/meshy_kale.glb", 16, -20),
    "tower": make_model("kingdom/meshy_karga_yuvasi.glb", 12, -15),
    "shop": make_model("props/prop_chest_small.glb", 22, -25),
    "season": make_season,
    "coin": make_coin,
    "heroes": make_heroes,
    "party": make_party,
}


# --- Son işlem (make_button_art.finish ile aynı çizgi, 256 piksele ölçekli) ---

def despeckle(image: Image.Image) -> Image.Image:
    """Modelin yanındaki küçük kırıntıları (taş, yaprak) atar."""
    pixels = np.array(image)
    solid = pixels[..., 3] > 20
    labels, count = ndimage.label(solid)
    if count > 1:
        sizes = ndimage.sum(solid, labels, range(1, count + 1))
        keep = (sizes >= sizes.max() * 0.02)[labels - 1] & solid
        pixels[..., 3] = np.where(keep, pixels[..., 3], 0)
    return Image.fromarray(pixels)


def frame(image: Image.Image) -> Image.Image:
    image = despeckle(image)
    image = image.crop(image.getbbox())
    box = round(SIZE * 0.917)
    ratio = box / max(image.size)
    image = image.resize((max(1, round(image.width * ratio)), max(1, round(image.height * ratio))), Image.LANCZOS)
    made = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    made.alpha_composite(image, ((SIZE - image.width) // 2, (SIZE - image.height) // 2 - 4))
    return made


def finish(image: Image.Image) -> Image.Image:
    scale = SIZE / 192
    alpha = image.getchannel("A")
    grown = alpha.filter(ImageFilter.MaxFilter(2 * round(3 * scale) + 1)).filter(ImageFilter.GaussianBlur(0.8 * scale))
    outline = Image.new("RGBA", image.size, INK + (0,))
    outline.putalpha(grown.point(lambda v: min(255, int(v * 1.4))))
    shadow = Image.new("RGBA", image.size, INK + (0,))
    shadow.putalpha(ImageChops.offset(grown, 0, round(6 * scale)).point(lambda v: int(v * 0.5)))
    return Image.alpha_composite(Image.alpha_composite(shadow, outline), image)


if __name__ == "__main__":
    wanted = sys.argv[1:] or list(ICONS)
    OUT.mkdir(exist_ok=True)
    for icon in wanted:
        reset()
        finish(frame(ICONS[icon]())).save(OUT / f"{icon}.png")
        print(icon)
