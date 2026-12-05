#!/usr/bin/env python3
"""Arena zemininin dokularını üretir (geçici, el yapımı olmayan asset).

Çıktılar game/assets/environment/ground/ altına yazılır:
  ground_grass.png  döşenebilir çim (açık lekeler, ot tutamları, çiçekler)
  ground_path.png   döşenebilir toprak yol
  ground_mask.png   haritaya özel boya: R = yol, G = açık çim lekeleri,
                    B = arenanın dışındaki orman gölgesi

Bölüm 2 (Sisli Bataklık) için ayrıca:
  marsh_moss.png    döşenebilir yosunlu bataklık zemini
  marsh_mud.png     döşenebilir ıslak çamur (yolun yerine)
  marsh_mask.png    bataklık haritasının boyası (aynı kanallar)
  frost_snow.png    döşenebilir karlı zemin (bölüm 3)
  frost_ice.png     döşenebilir buz ve sıkışmış kar (yolun yerine)
  frost_mask.png    Donmuş Geçit haritasının boyası (aynı kanallar)
  canyon_ash.png    döşenebilir kül ve bazalt zemin (bölüm 4)
  canyon_path.png   döşenebilir sıkışmış kızıl toprak (yolun yerine)
  canyon_mask.png   Kor Kanyonu'nun boyası; uzun harita olduğu için maske
                    (0, -26) merkezli ve 42 m yarı kenarlıdır (CANYON_*)

Sonuç her çalıştırmada aynıdır (sabit tohum). Gereken: numpy, Pillow.
  desert_*.png      Kum Harabeleri (bölüm 5): kum, taş döşeme, boya
  grove_*.png       Çürük Koru (bölüm 6): yosun, taş patika, boya

Kullanım: python3 tools/gen_ground.py [canyon | desert]   (yalnızca o bölümün dokuları;
desert hem bölüm 5'i hem 6'yı üretir)
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parent.parent / "game/assets/environment/ground"
TILE = 1024
MASK = 512
# Maskenin kapladığı alanın yarı kenarı (metre). ground.gdshader ile aynı olmalı.
MASK_EXTENT = 24.0
ARENA_HALF = 14.0


def periodic_noise(size, rng, octaves):
    """Kenarları birbirine oturan (döşenebilir) yumuşak gürültü, 0-1 arası."""
    ys, xs = np.mgrid[0:size, 0:size] / size * 2 * np.pi
    out = np.zeros((size, size))
    for freq, weight in octaves:
        for _ in range(4):
            fx, fy = rng.integers(-freq, freq + 1, 2)
            if fx == 0 and fy == 0:
                fx = freq
            out += weight * np.sin(fx * xs + fy * ys + rng.uniform(0, 2 * np.pi))
    out -= out.min()
    return out / out.max()


def smoothstep(lo, hi, x):
    t = np.clip((x - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def lerp_color(a, b, t):
    a = np.array(a, dtype=float)
    b = np.array(b, dtype=float)
    return a + (b - a) * t[..., None]


def wrapped(draw_fn, size, x, y):
    """Kenara taşan şekli karşı kenarda da çizer; doku dikişsiz kalır."""
    for dx in (-size, 0, size):
        for dy in (-size, 0, size):
            draw_fn(x + dx, y + dy)


def make_grass(rng):
    base = periodic_noise(TILE, rng, [(2, 1.0), (3, 0.6), (5, 0.3)])
    fine = periodic_noise(TILE, rng, [(9, 1.0), (14, 0.6)])
    blobs = smoothstep(0.56, 0.62, base)
    img = lerp_color((104, 162, 82), (120, 176, 90), blobs)
    img += (fine[..., None] - 0.5) * 9.0
    canvas = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), "RGB")

    # Ot tutamları ve çiçekler 2 kat büyük çizilip küçültülür (yumuşak kenar).
    scale = 2
    layer = Image.new("RGBA", (TILE * scale, TILE * scale), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    big = TILE * scale

    def tuft(x, y):
        height = rng.uniform(26, 40)
        for i, lean in enumerate((-0.18, 0.12, 0.3)[: rng.integers(2, 4)]):
            x0 = x + i * 15
            draw.line([(x0, y), (x0 + lean * height, y - height * rng.uniform(0.8, 1.0))],
                      fill=(66, 124, 64, 255), width=9)
            draw.ellipse([x0 + lean * height - 4.5, y - height - 4.5,
                          x0 + lean * height + 4.5, y - height + 4.5], fill=(66, 124, 64, 255))

    def flower(x, y, petal):
        r = 9
        for k in range(5):
            a = k * 2 * np.pi / 5
            px, py = x + np.cos(a) * r, y + np.sin(a) * r
            draw.ellipse([px - 7, py - 7, px + 7, py + 7], fill=petal + (255,))
        draw.ellipse([x - 6, y - 6, x + 6, y + 6], fill=(242, 173, 51, 255))

    for _ in range(46):
        x, y = rng.uniform(0, big, 2)
        wrapped(tuft, big, x, y)
    petals = [(246, 233, 208), (243, 123, 168), (246, 233, 208)]
    for i in range(9):
        x, y = rng.uniform(0, big, 2)
        wrapped(lambda fx, fy: flower(fx, fy, petals[i % 3]), big, x, y)
    layer = layer.resize((TILE, TILE), Image.LANCZOS)
    canvas.paste(layer, (0, 0), layer)
    return canvas


def make_path(rng):
    base = periodic_noise(TILE, rng, [(3, 1.0), (6, 0.5)])
    fine = periodic_noise(TILE, rng, [(17, 1.0), (29, 0.7)])
    img = lerp_color((214, 199, 150), (228, 215, 170), smoothstep(0.45, 0.6, base))
    img += (fine[..., None] - 0.5) * 12.0
    canvas = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), "RGB")
    scale = 2
    layer = Image.new("RGBA", (TILE * scale, TILE * scale), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    big = TILE * scale

    def pebble(x, y):
        rx, ry = rng.uniform(8, 20), rng.uniform(6, 13)
        draw.ellipse([x - rx, y - ry, x + rx, y + ry], fill=(190, 174, 128, 255))
        draw.ellipse([x - rx * 0.6, y - ry - 2, x + rx * 0.5, y + ry * 0.2], fill=(202, 187, 140, 255))

    for _ in range(40):
        x, y = rng.uniform(0, big, 2)
        wrapped(pebble, big, x, y)
    layer = layer.resize((TILE, TILE), Image.LANCZOS)
    canvas.paste(layer, (0, 0), layer)
    return canvas


def world_to_mask(x, z):
    return ((x + MASK_EXTENT) / (2 * MASK_EXTENT) * MASK, (z + MASK_EXTENT) / (2 * MASK_EXTENT) * MASK)


def make_mask(rng):
    px_per_m = MASK / (2 * MASK_EXTENT)
    scale = 4
    path = Image.new("L", (MASK * scale, MASK * scale), 0)
    draw = ImageDraw.Draw(path)

    def blob(x, z, radius):
        cx, cy = world_to_mask(x, z)
        r = radius * px_per_m
        draw.ellipse([(cx - r) * scale, (cy - r) * scale, (cx + r) * scale, (cy + r) * scale], fill=255)

    def trail(points, radius, wobble=0.35):
        """Noktalar arasında, genişliği hafifçe oynayan kıvrımlı bir yol."""
        for (x0, z0), (x1, z1) in zip(points, points[1:]):
            steps = int(max(abs(x1 - x0), abs(z1 - z0)) * 3) + 1
            for i in range(steps + 1):
                t = i / steps
                blob(x0 + (x1 - x0) * t, z0 + (z1 - z0) * t, radius * (1 + rng.uniform(-wobble, wobble)))

    # Ana yol: sol alttan girip ortadan geçer, sağ üstten çıkar.
    trail([(-20, 9), (-12, 7.5), (-6, 4.5), (-1, 3.5), (4, 0.5), (9, -3), (13, -7.5), (20, -11)], 2.1)
    # Oyuncuların başladığı açıklık.
    for x, z, r in ((0, 5, 3.6), (-2.5, 4.5, 2.6), (2.8, 5.6, 2.4)):
        blob(x, z, r)
    # Karga kulübesine çıkan patika.
    trail([(-3, 2.5), (-5.5, -3.5), (-8.5, -7.5)], 1.25, 0.25)
    path = path.resize((MASK, MASK), Image.LANCZOS).filter(ImageFilter.GaussianBlur(3.2))

    # Açık çim lekeleri: büyük, yumuşak adacıklar.
    patches = periodic_noise(MASK, rng, [(2, 1.0), (4, 0.7), (7, 0.35)])
    patches = smoothstep(0.52, 0.6, patches)

    # Arenanın dışı: çitten uzaklaştıkça koyulaşan orman zemini.
    ys, xs = np.mgrid[0:MASK, 0:MASK]
    wx = xs / MASK * 2 * MASK_EXTENT - MASK_EXTENT
    wz = ys / MASK * 2 * MASK_EXTENT - MASK_EXTENT
    outside = np.maximum(np.abs(wx), np.abs(wz)) - (ARENA_HALF + 0.7)
    shade = smoothstep(0.0, 6.0, outside)

    rgb = np.stack([
        np.asarray(path, dtype=float),
        patches * 255.0,
        shade * 255.0,
    ], axis=-1)
    return Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), "RGB")


def make_moss(rng):
    """Bataklık zemini: koyu zeytin yosunu, açık yosun lekeleri, ince sazlar."""
    base = periodic_noise(TILE, rng, [(2, 1.0), (3, 0.6), (5, 0.3)])
    fine = periodic_noise(TILE, rng, [(11, 1.0), (19, 0.6)])
    img = lerp_color((88, 116, 70), (112, 138, 80), smoothstep(0.5, 0.62, base))
    img += (fine[..., None] - 0.5) * 12.0
    canvas = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), "RGB")
    scale = 2
    layer = Image.new("RGBA", (TILE * scale, TILE * scale), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    big = TILE * scale

    def reed(x, y):
        height = rng.uniform(30, 52)
        for i in range(rng.integers(2, 4)):
            x0 = x + i * 11
            lean = rng.uniform(-0.25, 0.25)
            draw.line([(x0, y), (x0 + lean * height, y - height)], fill=(70, 92, 56, 255), width=7)

    def clover(x, y):
        for k in range(3):
            a = k * 2 * np.pi / 3
            px, py = x + np.cos(a) * 8, y + np.sin(a) * 8
            draw.ellipse([px - 8, py - 8, px + 8, py + 8], fill=(126, 156, 86, 255))

    for _ in range(40):
        x, y = rng.uniform(0, big, 2)
        wrapped(reed, big, x, y)
    for _ in range(26):
        x, y = rng.uniform(0, big, 2)
        wrapped(clover, big, x, y)
    layer = layer.resize((TILE, TILE), Image.LANCZOS)
    canvas.paste(layer, (0, 0), layer)
    return canvas


def make_mud(rng):
    """Islak çamur: koyu kahve, parlak ıslak lekeler ve küçük taşlar."""
    base = periodic_noise(TILE, rng, [(3, 1.0), (6, 0.5)])
    fine = periodic_noise(TILE, rng, [(17, 1.0), (29, 0.7)])
    img = lerp_color((112, 92, 66), (132, 110, 78), smoothstep(0.42, 0.6, base))
    wet = smoothstep(0.7, 0.78, periodic_noise(TILE, rng, [(4, 1.0), (7, 0.5)]))
    img = img * (1 - 0.18 * wet[..., None]) + wet[..., None] * np.array([18.0, 22.0, 20.0])
    img += (fine[..., None] - 0.5) * 12.0
    canvas = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), "RGB")
    scale = 2
    layer = Image.new("RGBA", (TILE * scale, TILE * scale), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    big = TILE * scale

    def stone(x, y):
        rx, ry = rng.uniform(7, 16), rng.uniform(5, 11)
        draw.ellipse([x - rx, y - ry, x + rx, y + ry], fill=(98, 88, 72, 255))

    for _ in range(30):
        x, y = rng.uniform(0, big, 2)
        wrapped(stone, big, x, y)
    layer = layer.resize((TILE, TILE), Image.LANCZOS)
    canvas.paste(layer, (0, 0), layer)
    return canvas


def make_marsh_mask(rng):
    """Bataklık haritası: ortada geniş çamur alanı, kıvrımlı çamur yollar."""
    px_per_m = MASK / (2 * MASK_EXTENT)
    scale = 4
    path = Image.new("L", (MASK * scale, MASK * scale), 0)
    draw = ImageDraw.Draw(path)

    def blob(x, z, radius):
        cx, cy = world_to_mask(x, z)
        r = radius * px_per_m
        draw.ellipse([(cx - r) * scale, (cy - r) * scale, (cx + r) * scale, (cy + r) * scale], fill=255)

    def trail(points, radius, wobble=0.4):
        for (x0, z0), (x1, z1) in zip(points, points[1:]):
            steps = int(max(abs(x1 - x0), abs(z1 - z0)) * 3) + 1
            for i in range(steps + 1):
                t = i / steps
                blob(x0 + (x1 - x0) * t, z0 + (z1 - z0) * t, radius * (1 + rng.uniform(-wobble, wobble)))

    # İki çamur yolu çaprazlama geçer; ortada oyuncuların başladığı çamur alanı.
    trail([(-20, -10), (-11, -6), (-4, -1), (0, 3), (5, 6), (12, 9), (20, 13)], 2.0)
    trail([(18, -14), (9, -9), (3, -4), (-2, 2), (-8, 8), (-16, 18)], 1.5)
    for x, z, r in ((0, 4.5, 3.4), (-2.8, 3.0, 2.4), (2.6, 6.0, 2.2), (0, -7, 2.6)):
        blob(x, z, r)
    path = path.resize((MASK, MASK), Image.LANCZOS).filter(ImageFilter.GaussianBlur(3.6))
    patches = smoothstep(0.5, 0.6, periodic_noise(MASK, rng, [(3, 1.0), (5, 0.7), (9, 0.35)]))
    ys, xs = np.mgrid[0:MASK, 0:MASK]
    wx = xs / MASK * 2 * MASK_EXTENT - MASK_EXTENT
    wz = ys / MASK * 2 * MASK_EXTENT - MASK_EXTENT
    outside = np.maximum(np.abs(wx), np.abs(wz)) - (ARENA_HALF + 0.7)
    shade = smoothstep(0.0, 6.0, outside)
    rgb = np.stack([np.asarray(path, dtype=float), patches * 255.0, shade * 255.0], axis=-1)
    return Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), "RGB")


def make_snow(rng):
    """Karlı zemin: mavimsi beyaz kar, hafif gölgeli tümsekler, kuru ot uçları."""
    base = periodic_noise(TILE, rng, [(2, 1.0), (4, 0.6), (7, 0.3)])
    fine = periodic_noise(TILE, rng, [(13, 1.0), (23, 0.6)])
    img = lerp_color((206, 218, 230), (236, 242, 248), smoothstep(0.42, 0.62, base))
    img += (fine[..., None] - 0.5) * 10.0
    canvas = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), "RGB")
    scale = 2
    layer = Image.new("RGBA", (TILE * scale, TILE * scale), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    big = TILE * scale

    def stalk(x, y):
        height = rng.uniform(16, 30)
        for i in range(rng.integers(2, 4)):
            x0 = x + i * 7
            lean = rng.uniform(-0.3, 0.3)
            draw.line([(x0, y), (x0 + lean * height, y - height)], fill=(150, 140, 112, 255), width=5)

    def drift(x, y):
        rx, ry = rng.uniform(30, 60), rng.uniform(10, 18)
        draw.ellipse([x - rx, y - ry, x + rx, y + ry], fill=(190, 204, 222, 90))

    for _ in range(18):
        x, y = rng.uniform(0, big, 2)
        wrapped(drift, big, x, y)
    for _ in range(14):
        x, y = rng.uniform(0, big, 2)
        wrapped(stalk, big, x, y)
    layer = layer.resize((TILE, TILE), Image.LANCZOS)
    canvas.paste(layer, (0, 0), layer)
    return canvas


def make_ice(rng):
    """Buz: açık mavi, ince çatlaklar ve donmuş kar lekeleri."""
    base = periodic_noise(TILE, rng, [(3, 1.0), (5, 0.5)])
    fine = periodic_noise(TILE, rng, [(17, 1.0), (31, 0.6)])
    img = lerp_color((150, 192, 220), (186, 218, 236), smoothstep(0.4, 0.62, base))
    frost = smoothstep(0.66, 0.74, periodic_noise(TILE, rng, [(4, 1.0), (9, 0.5)]))
    img = img * (1 - frost[..., None]) + frost[..., None] * np.array([226.0, 236.0, 244.0])
    img += (fine[..., None] - 0.5) * 8.0
    canvas = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), "RGB")
    scale = 2
    layer = Image.new("RGBA", (TILE * scale, TILE * scale), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    big = TILE * scale

    def crack(x, y):
        points = [(x, y)]
        for _ in range(rng.integers(3, 6)):
            px, py = points[-1]
            a = rng.uniform(0, 2 * np.pi)
            points.append((px + np.cos(a) * rng.uniform(14, 30), py + np.sin(a) * rng.uniform(14, 30)))
        draw.line(points, fill=(236, 246, 252, 220), width=3)

    for _ in range(22):
        x, y = rng.uniform(0, big, 2)
        wrapped(crack, big, x, y)
    layer = layer.resize((TILE, TILE), Image.LANCZOS)
    canvas.paste(layer, (0, 0), layer)
    return canvas


def make_frost_mask(rng):
    """Donmuş Geçit: ortada donmuş göl, kuzeyden güneye buzlu geçit yolu."""
    px_per_m = MASK / (2 * MASK_EXTENT)
    scale = 4
    path = Image.new("L", (MASK * scale, MASK * scale), 0)
    draw = ImageDraw.Draw(path)

    def blob(x, z, radius):
        cx, cy = world_to_mask(x, z)
        r = radius * px_per_m
        draw.ellipse([(cx - r) * scale, (cy - r) * scale, (cx + r) * scale, (cy + r) * scale], fill=255)

    def trail(points, radius, wobble=0.3):
        for (x0, z0), (x1, z1) in zip(points, points[1:]):
            steps = int(max(abs(x1 - x0), abs(z1 - z0)) * 3) + 1
            for i in range(steps + 1):
                t = i / steps
                blob(x0 + (x1 - x0) * t, z0 + (z1 - z0) * t, radius * (1 + rng.uniform(-wobble, wobble)))

    # Kuzeyden güneye kıvrılan geçit ve ortadaki donmuş göl.
    trail([(2, -24), (1, -14), (-1, -7), (0, 0), (2, 7), (0, 14), (-3, 24)], 1.8)
    trail([(-22, -4), (-13, -3), (-6, -1)], 1.2)
    for x, z, r in ((0, 1.5, 3.8), (-2.2, -1.0, 2.6), (2.4, 3.6, 2.4)):
        blob(x, z, r)
    path = path.resize((MASK, MASK), Image.LANCZOS).filter(ImageFilter.GaussianBlur(3.0))
    patches = smoothstep(0.5, 0.62, periodic_noise(MASK, rng, [(3, 1.0), (6, 0.6), (11, 0.3)]))
    ys, xs = np.mgrid[0:MASK, 0:MASK]
    wx = xs / MASK * 2 * MASK_EXTENT - MASK_EXTENT
    wz = ys / MASK * 2 * MASK_EXTENT - MASK_EXTENT
    outside = np.maximum(np.abs(wx), np.abs(wz)) - (ARENA_HALF + 0.7)
    shade = smoothstep(0.0, 6.0, outside)
    rgb = np.stack([np.asarray(path, dtype=float), patches * 255.0, shade * 255.0], axis=-1)
    return Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), "RGB")


# Kor Kanyonu maskesinin merkezi ve yarı kenarı (metre); map_scenery.gd temasıyla aynı.
CANYON_CENTER = (0.0, -26.0)
CANYON_EXTENT = 42.0
# Kanyonun yürünebilir alanı (ArenaMap.BOUNDS["canyon"]): x, z aralıkları.
CANYON_X = (-11.0, 11.0)
CANYON_Z = (-62.0, 10.0)


def make_ash(rng):
    """Kül zemin: koyu kızıl-kahve bazalt, sönük kor lekeleri ve ince çatlaklar."""
    base = periodic_noise(TILE, rng, [(2, 1.0), (5, 0.6), (9, 0.3)])
    fine = periodic_noise(TILE, rng, [(15, 1.0), (27, 0.6)])
    img = lerp_color((78, 46, 38), (104, 64, 50), smoothstep(0.4, 0.65, base))
    img += (fine[..., None] - 0.5) * 14.0
    canvas = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), "RGB")
    scale = 2
    layer = Image.new("RGBA", (TILE * scale, TILE * scale), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    big = TILE * scale

    def crack(x, y):
        points = [(x, y)]
        for _ in range(rng.integers(3, 6)):
            px, py = points[-1]
            a = rng.uniform(0, 2 * np.pi)
            points.append((px + np.cos(a) * rng.uniform(16, 34), py + np.sin(a) * rng.uniform(16, 34)))
        draw.line(points, fill=(52, 28, 24, 230), width=5)
        draw.line(points, fill=(196, 84, 36, 150), width=2)

    def cinder(x, y):
        r = rng.uniform(5, 11)
        draw.ellipse([x - r, y - r * 0.7, x + r, y + r * 0.7], fill=(58, 40, 36, 255))
        draw.ellipse([x - r * 0.5, y - r * 0.6, x + r * 0.3, y], fill=(84, 64, 58, 255))

    for _ in range(26):
        x, y = rng.uniform(0, big, 2)
        wrapped(crack, big, x, y)
    for _ in range(50):
        x, y = rng.uniform(0, big, 2)
        wrapped(cinder, big, x, y)
    layer = layer.resize((TILE, TILE), Image.LANCZOS)
    canvas.paste(layer, (0, 0), layer)
    return canvas


def make_canyon_path(rng):
    """Yol: sıkışmış kızıl toprak, yer yer kül ve küçük taşlar."""
    base = periodic_noise(TILE, rng, [(3, 1.0), (6, 0.5)])
    fine = periodic_noise(TILE, rng, [(17, 1.0), (29, 0.7)])
    img = lerp_color((150, 92, 64), (172, 112, 78), smoothstep(0.45, 0.6, base))
    img += (fine[..., None] - 0.5) * 12.0
    canvas = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), "RGB")
    scale = 2
    layer = Image.new("RGBA", (TILE * scale, TILE * scale), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    big = TILE * scale

    def pebble(x, y):
        rx, ry = rng.uniform(8, 18), rng.uniform(6, 12)
        draw.ellipse([x - rx, y - ry, x + rx, y + ry], fill=(112, 70, 54, 255))
        draw.ellipse([x - rx * 0.6, y - ry - 2, x + rx * 0.5, y + ry * 0.2], fill=(134, 88, 66, 255))

    for _ in range(36):
        x, y = rng.uniform(0, big, 2)
        wrapped(pebble, big, x, y)
    layer = layer.resize((TILE, TILE), Image.LANCZOS)
    canvas.paste(layer, (0, 0), layer)
    return canvas


def make_canyon_mask(rng):
    """Kor Kanyonu: güneyden kuzeye köprülerden geçen yol, boss platformu."""
    cx0, cz0 = CANYON_CENTER
    px_per_m = MASK / (2 * CANYON_EXTENT)
    scale = 4
    path = Image.new("L", (MASK * scale, MASK * scale), 0)
    draw = ImageDraw.Draw(path)

    def to_mask(x, z):
        return ((x - cx0 + CANYON_EXTENT) * px_per_m, (z - cz0 + CANYON_EXTENT) * px_per_m)

    def blob(x, z, radius):
        cx, cy = to_mask(x, z)
        r = radius * px_per_m
        draw.ellipse([(cx - r) * scale, (cy - r) * scale, (cx + r) * scale, (cy + r) * scale], fill=255)

    def trail(points, radius, wobble=0.3):
        for (x0, z0), (x1, z1) in zip(points, points[1:]):
            steps = int(max(abs(x1 - x0), abs(z1 - z0)) * 3) + 1
            for i in range(steps + 1):
                t = i / steps
                blob(x0 + (x1 - x0) * t, z0 + (z1 - z0) * t, radius * (1 + rng.uniform(-wobble, wobble)))

    # Başlangıçtan iki köprüye ayrılan, ortada birleşip tek köprüden boss'a giden yol.
    trail([(0, 9), (0.5, 4), (-1.5, -4), (-4, -11), (-5, -15), (-5, -22), (-3, -27), (0, -33), (0, -38),
           (0, -44), (0, -48)], 1.7)
    trail([(0.5, 4), (3, -6), (5.5, -12), (6, -15), (6, -22), (3, -26), (0, -30)], 1.5)
    for x, z, r in ((0, 5, 3.4), (-2.4, 4.5, 2.4), (2.6, 5.6, 2.2)):
        blob(x, z, r)
    # Boss platformu: geniş, yuvarlak taş alan.
    blob(0, -54.5, 7.5)
    path = path.resize((MASK, MASK), Image.LANCZOS).filter(ImageFilter.GaussianBlur(3.0))
    patches = smoothstep(0.5, 0.62, periodic_noise(MASK, rng, [(3, 1.0), (6, 0.6), (11, 0.3)]))
    ys, xs = np.mgrid[0:MASK, 0:MASK]
    wx = xs / px_per_m - CANYON_EXTENT + cx0
    wz = ys / px_per_m - CANYON_EXTENT + cz0
    outside = np.maximum(
        np.maximum(CANYON_X[0] - wx, wx - CANYON_X[1]),
        np.maximum(CANYON_Z[0] - wz, wz - CANYON_Z[1]))
    shade = smoothstep(0.0, 5.0, outside + 0.7)
    rgb = np.stack([np.asarray(path, dtype=float), patches * 255.0, shade * 255.0], axis=-1)
    return Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), "RGB")


def make_canyon():
    canyon = np.random.default_rng(20261206)
    make_ash(canyon).save(OUT / "canyon_ash.png", optimize=True)
    make_canyon_path(canyon).save(OUT / "canyon_path.png", optimize=True)
    make_canyon_mask(canyon).save(OUT / "canyon_mask.png", optimize=True)
    for name in ("canyon_ash.png", "canyon_path.png", "canyon_mask.png"):
        print(name, (OUT / name).stat().st_size)


# --- Bölüm 5 (Kum Harabeleri) ve 6 (Çürük Koru) ---

DESERT_CENTER = (0.0, 0.0)
DESERT_EXTENT = 28.0
DESERT_X = (-22.0, 22.0)
DESERT_Z = (-22.0, 22.0)
GROVE_CENTER = (0.0, -12.0)
GROVE_EXTENT = 30.0
GROVE_X = (-24.0, 24.0)
GROVE_Z = (-34.0, 10.0)


def make_tile(rng, dark, light, fine_amp, specks):
    """Döşenebilir taban: iki renk arasında yumuşak lekeler ve küçük benekler.
    `specks`: (adet, renk, en küçük yarıçap, en büyük yarıçap) listesi."""
    base = periodic_noise(TILE, rng, [(2, 1.0), (5, 0.6), (9, 0.3)])
    fine = periodic_noise(TILE, rng, [(15, 1.0), (27, 0.6)])
    img = lerp_color(dark, light, smoothstep(0.38, 0.66, base))
    img += (fine[..., None] - 0.5) * fine_amp
    canvas = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), "RGB")
    scale = 2
    layer = Image.new("RGBA", (TILE * scale, TILE * scale), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    big = TILE * scale
    for count, color, rmin, rmax in specks:
        def speck(x, y, color=color, rmin=rmin, rmax=rmax):
            r = rng.uniform(rmin, rmax)
            draw.ellipse([x - r, y - r * 0.7, x + r, y + r * 0.7], fill=color)
        for _ in range(count):
            x, y = rng.uniform(0, big, 2)
            wrapped(speck, big, x, y)
    layer = layer.resize((TILE, TILE), Image.LANCZOS)
    canvas.paste(layer, (0, 0), layer)
    return canvas


def make_paving(rng, mortar, stone_dark, stone_light):
    """Döşenebilir yıkık taş döşeme: düzensiz kare taşlar, aralarında harç."""
    big = TILE * 2
    layer = Image.new("RGB", (big, big), mortar)
    draw = ImageDraw.Draw(layer)
    cell = big // 12
    for gy in range(12):
        for gx in range(12):
            if rng.uniform() < 0.12:
                continue
            x0 = gx * cell + rng.uniform(4, 10)
            y0 = gy * cell + rng.uniform(4, 10)
            x1 = (gx + 1) * cell - rng.uniform(4, 10)
            y1 = (gy + 1) * cell - rng.uniform(4, 10)
            t = rng.uniform()
            c = tuple(int(a + (b - a) * t) for a, b in zip(stone_dark, stone_light))
            draw.rounded_rectangle([x0, y0, x1, y1], radius=10, fill=c)
    img = layer.resize((TILE, TILE), Image.LANCZOS)
    fine = periodic_noise(TILE, rng, [(17, 1.0), (31, 0.6)])
    arr = np.asarray(img, dtype=float) + (fine[..., None] - 0.5) * 14.0
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB")


def make_region_mask(rng, center, extent, xr, zr, paint):
    """Haritanın boyası: `paint(blob, trail, rect)` yolları çizer. B kanalı
    yürünebilir alanın dışını koyulaştırır."""
    cx0, cz0 = center
    px_per_m = MASK / (2 * extent)
    scale = 4
    path = Image.new("L", (MASK * scale, MASK * scale), 0)
    draw = ImageDraw.Draw(path)

    def to_mask(x, z):
        return ((x - cx0 + extent) * px_per_m, (z - cz0 + extent) * px_per_m)

    def blob(x, z, radius):
        cx, cy = to_mask(x, z)
        r = radius * px_per_m
        draw.ellipse([(cx - r) * scale, (cy - r) * scale, (cx + r) * scale, (cy + r) * scale], fill=255)

    def trail(points, radius, wobble=0.3):
        for (x0, z0), (x1, z1) in zip(points, points[1:]):
            steps = int(max(abs(x1 - x0), abs(z1 - z0)) * 3) + 1
            for i in range(steps + 1):
                t = i / steps
                blob(x0 + (x1 - x0) * t, z0 + (z1 - z0) * t, radius * (1 + rng.uniform(-wobble, wobble)))

    paint(blob, trail)
    path = path.resize((MASK, MASK), Image.LANCZOS).filter(ImageFilter.GaussianBlur(3.0))
    patches = smoothstep(0.5, 0.62, periodic_noise(MASK, rng, [(3, 1.0), (6, 0.6), (11, 0.3)]))
    ys, xs = np.mgrid[0:MASK, 0:MASK]
    wx = xs / px_per_m - extent + cx0
    wz = ys / px_per_m - extent + cz0
    outside = np.maximum(np.maximum(xr[0] - wx, wx - xr[1]), np.maximum(zr[0] - wz, wz - zr[1]))
    shade = smoothstep(0.0, 5.0, outside + 0.7)
    rgb = np.stack([np.asarray(path, dtype=float), patches * 255.0, shade * 255.0], axis=-1)
    return Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), "RGB")


def paint_desert(blob, trail):
    # Orta meydan, harabelere ve vahaya giden taş yollar.
    blob(0, 0, 7.0)
    trail([(0, 0), (-5, -6), (-10, -11), (-14, -14)], 1.6)
    trail([(0, 0), (6, 5), (10, 9)], 1.5)
    trail([(0, 0), (0, -10), (0, -20)], 1.5)
    trail([(0, 0), (10, -1), (20, -2)], 1.4)
    blob(-14, -14, 5.2)


def paint_grove(blob, trail):
    # Odaları birleştiren taş patikalar ve odaların ortası.
    blob(0, 0, 5.0)
    trail([(0, 2), (-9, -2), (-16, -4)], 1.4)
    trail([(0, 2), (9, -2), (16, -4)], 1.4)
    trail([(0, 2), (0, -13), (0, -24)], 1.4)
    blob(-16, -4, 3.5)
    blob(16, -4, 3.5)
    blob(0, -24, 6.0)


def make_desert_grove():
    desert = np.random.default_rng(20261207)
    make_tile(desert, (196, 156, 104), (222, 186, 132), 12.0,
              [(70, (176, 136, 90, 255), 4, 9), (40, (232, 204, 156, 255), 3, 7)]).save(OUT / "desert_sand.png", optimize=True)
    make_paving(desert, (150, 118, 84), (186, 152, 112), (214, 182, 138)).save(OUT / "desert_paving.png", optimize=True)
    make_region_mask(desert, DESERT_CENTER, DESERT_EXTENT, DESERT_X, DESERT_Z, paint_desert).save(
        OUT / "desert_mask.png", optimize=True)
    grove = np.random.default_rng(20261208)
    make_tile(grove, (52, 44, 62), (74, 64, 84), 12.0,
              [(60, (40, 34, 48, 255), 4, 9), (50, (96, 150, 120, 220), 2, 4), (30, (120, 90, 150, 220), 2, 5)]).save(
        OUT / "grove_moss.png", optimize=True)
    make_paving(grove, (48, 42, 56), (72, 66, 82), (90, 84, 102)).save(OUT / "grove_stone.png", optimize=True)
    make_region_mask(grove, GROVE_CENTER, GROVE_EXTENT, GROVE_X, GROVE_Z, paint_grove).save(
        OUT / "grove_mask.png", optimize=True)
    for name in ("desert_sand.png", "desert_paving.png", "desert_mask.png",
                 "grove_moss.png", "grove_stone.png", "grove_mask.png"):
        print(name, (OUT / name).stat().st_size)


def main():
    import sys
    if "canyon" in sys.argv[1:]:
        make_canyon()
        return
    if "desert" in sys.argv[1:] or "grove" in sys.argv[1:]:
        make_desert_grove()
        return
    OUT.mkdir(parents=True, exist_ok=True)
    rng = np.random.default_rng(20261202)
    make_grass(rng).save(OUT / "ground_grass.png", optimize=True)
    make_path(rng).save(OUT / "ground_path.png", optimize=True)
    make_mask(rng).save(OUT / "ground_mask.png", optimize=True)
    marsh = np.random.default_rng(20261204)
    make_moss(marsh).save(OUT / "marsh_moss.png", optimize=True)
    make_mud(marsh).save(OUT / "marsh_mud.png", optimize=True)
    make_marsh_mask(marsh).save(OUT / "marsh_mask.png", optimize=True)
    frost = np.random.default_rng(20261205)
    make_snow(frost).save(OUT / "frost_snow.png", optimize=True)
    make_ice(frost).save(OUT / "frost_ice.png", optimize=True)
    make_frost_mask(frost).save(OUT / "frost_mask.png", optimize=True)
    for name in ("ground_grass.png", "ground_path.png", "ground_mask.png",
                 "marsh_moss.png", "marsh_mud.png", "marsh_mask.png",
                 "frost_snow.png", "frost_ice.png", "frost_mask.png"):
        print(name, (OUT / name).stat().st_size)
    make_canyon()
    make_desert_grove()


if __name__ == "__main__":
    main()
