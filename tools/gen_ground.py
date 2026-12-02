#!/usr/bin/env python3
"""Arena zemininin dokularını üretir (geçici, el yapımı olmayan asset).

Çıktılar game/assets/environment/ground/ altına yazılır:
  ground_grass.png  döşenebilir çim (açık lekeler, ot tutamları, çiçekler)
  ground_path.png   döşenebilir toprak yol
  ground_mask.png   haritaya özel boya: R = yol, G = açık çim lekeleri,
                    B = arenanın dışındaki orman gölgesi

Sonuç her çalıştırmada aynıdır (sabit tohum). Gereken: numpy, Pillow.
Kullanım: python3 tools/gen_ground.py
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


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    rng = np.random.default_rng(20261202)
    make_grass(rng).save(OUT / "ground_grass.png", optimize=True)
    make_path(rng).save(OUT / "ground_path.png", optimize=True)
    make_mask(rng).save(OUT / "ground_mask.png", optimize=True)
    for name in ("ground_grass.png", "ground_path.png", "ground_mask.png"):
        print(name, (OUT / name).stat().st_size)


if __name__ == "__main__":
    main()
