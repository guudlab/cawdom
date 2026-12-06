"""Düğmelerin üstündeki 3B görünümlü simgeleri üretir (assets/ui/buttons/*.png).

Kaynaklar oyunda zaten bulunan CC0 model resimleridir (assets/ui/items, portraits,
art; bkz. assets/LICENSES-CC0.md). Bu betik onları kare tuvale oturtur, bazılarını
birleştirir (çapraz kılıçlar, iki kahraman) ve mine düğmenin üstünde seçilsinler
diye çevrelerine ince mürekkep çizgisi ile alt gölge ekler.

Karşılığı olan bir model resmi bulunmayan soyut simgeler (duraklat, ayarlar,
kapat, oklar, atıl...) düz SVG'den kabartılır: şekil bir yükseklik alanına
çevrilir, sol üstten ışıklandırılır, altına kalınlık ve çevresine çizgi eklenir.
Böylece onlar da düz çizim değil, şişkin 3B parça gibi durur (glyph_*.png).

Kullanım (depo kökünden):  python3 game/tools/make_button_art.py --godot <godot>
(--godot, SVG'leri büyütüp PNG'ye çevirmek için gerekir; bkz. rasterize_icons.gd.)
Sonra .import dosyaları için:  godot --path game --headless --import
"""
import argparse
import subprocess
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

UI = Path(__file__).resolve().parent.parent / "assets" / "ui"
OUT = UI / "buttons"
SIZE = 192
INK = (43, 29, 68)


def load(rel: str, scale: float = 1.0, rotate: float = 0.0, flip: bool = False) -> Image.Image:
    image = Image.open(UI / rel).convert("RGBA")
    image = image.crop(image.getbbox())
    if flip:
        image = image.transpose(Image.FLIP_LEFT_RIGHT)
    if rotate:
        image = image.rotate(rotate, resample=Image.BICUBIC, expand=True)
        image = image.crop(image.getbbox())
    side = (SIZE - 28) * scale
    ratio = side / max(image.size)
    return image.resize((max(1, round(image.width * ratio)), max(1, round(image.height * ratio))), Image.LANCZOS)


def canvas(*layers: tuple[Image.Image, float, float]) -> Image.Image:
    """Katmanları tuvale koyar; (resim, x kayması, y kayması) tuval oranıdır."""
    made = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    for image, dx, dy in layers:
        x = round((SIZE - image.width) / 2 + dx * SIZE)
        y = round((SIZE - image.height) / 2 + dy * SIZE)
        made.alpha_composite(image, (x, y))
    return made


def finish(image: Image.Image) -> Image.Image:
    alpha = image.getchannel("A")
    # Mürekkep çizgisi: alfa kanalını genişlet.
    grown = alpha.filter(ImageFilter.MaxFilter(7)).filter(ImageFilter.GaussianBlur(0.8))
    outline = Image.new("RGBA", image.size, INK + (0,))
    outline.putalpha(grown.point(lambda v: min(255, int(v * 1.4))))
    # Alt gölge: çizginin 5 piksel aşağı kaymış yarı saydam kopyası.
    shadow = Image.new("RGBA", image.size, INK + (0,))
    shadow.putalpha(ImageChops.offset(grown, 0, 6).point(lambda v: int(v * 0.5)))
    made = Image.alpha_composite(shadow, outline)
    return Image.alpha_composite(made, image)


# --- Kabartma (düz şekilden 3B parça) ---------------------------------------

RASTER: Path | None = None
LIGHT = np.array([-0.35, -0.75, 0.56]) / np.linalg.norm([-0.35, -0.75, 0.56])
HALF = (LIGHT + np.array([0.0, 0.0, 1.0])) / np.linalg.norm(LIGHT + np.array([0.0, 0.0, 1.0]))
# Ton: gölge, orta, açık, parlama ve yan duvar (kalınlık) rengi.
TONES = {
    "white": ("#8f9bd0", "#dfe6ff", "#ffffff", "#ffffff", "#7682bd"),
    "gold": ("#c9741a", "#ffc23a", "#ffe98a", "#fffbe0", "#a85a10"),
    "fire": ("#c4321e", "#ff7a2a", "#ffd04a", "#fff6c8", "#8f1f1a"),
    "green": ("#2f9a48", "#7fe07a", "#d6ffb8", "#ffffff", "#1f7a3a"),
}


def _rgb(code: str) -> np.ndarray:
    return np.array([int(code[i:i + 2], 16) for i in (1, 3, 5)], float) / 255.0


def _ramp(value: np.ndarray, codes: tuple[str, ...]) -> np.ndarray:
    stops = np.array([_rgb(code) for code in codes])
    scaled = np.clip(value, 0.0, 1.0) * (len(stops) - 1)
    index = np.clip(np.floor(scaled).astype(int), 0, len(stops) - 2)
    part = (scaled - index)[..., None]
    return stops[index] * (1.0 - part) + stops[index + 1] * part


def glyph_mask(name: str, scale: float = 0.8) -> Image.Image:
    """Düz simgenin 512 piksellik tuvale ortalanmış alfa maskesi."""
    assert RASTER is not None, "kabartma simgeler için --godot gerekir"
    alpha = Image.open(RASTER / f"{name}.png").convert("RGBA").getchannel("A")
    alpha = alpha.crop(alpha.getbbox())
    ratio = 512 * scale / max(alpha.size)
    alpha = alpha.resize((round(alpha.width * ratio), round(alpha.height * ratio)), Image.LANCZOS)
    mask = Image.new("L", (512, 512), 0)
    mask.paste(alpha, ((512 - alpha.width) // 2, (512 - alpha.height) // 2 - 10))
    return mask


def emboss(mask: Image.Image, tone: str = "white", depth: int = 22) -> Image.Image:
    """512 piksellik maskeyi ışıklı, kalınlığı olan parçaya çevirir (SIZE boyunda döner)."""
    shade, mid, light, shine, wall = TONES[tone]
    alpha = np.asarray(mask, float) / 255.0
    soft = np.asarray(mask.filter(ImageFilter.GaussianBlur(11)), float) / 255.0
    # Kenardan içeri yükselen yuvarlak profil.
    height = np.clip((soft - 0.5) * 2.0, 0.0, 1.0) ** 0.6 * 26.0
    grad_y, grad_x = np.gradient(height)
    normal = np.dstack([-grad_x, -grad_y, np.ones_like(height)])
    normal /= np.linalg.norm(normal, axis=2, keepdims=True)
    diffuse = np.clip(normal @ LIGHT, 0.0, 1.0)
    specular = np.clip(normal @ HALF, 0.0, 1.0)
    top = _ramp(0.12 + 0.70 * diffuse - 0.16 * normal[..., 1] + 0.30 * specular ** 30, (shade, mid, light, shine))
    # Yan duvar: şeklin aşağı süpürülmüş hali.
    swept = alpha.copy()
    for step in range(2, depth + 1, 2):
        swept = np.maximum(swept, np.roll(alpha, step, axis=0))
    body = Image.fromarray((swept * 255).astype(np.uint8))
    grown = body.filter(ImageFilter.MaxFilter(17)).filter(ImageFilter.GaussianBlur(1.6))
    edge = np.asarray(grown, float) / 255.0
    edge = np.clip(edge * 1.4, 0.0, 1.0)
    color = np.broadcast_to(np.array(INK) / 255.0, top.shape).copy()
    color = color * (1.0 - swept[..., None]) + _rgb(wall) * swept[..., None]
    color = color * (1.0 - alpha[..., None]) + top * alpha[..., None]
    picture = Image.fromarray((np.dstack([color, edge]) * 255).astype(np.uint8), "RGBA")
    shadow = Image.new("RGBA", picture.size, INK + (0,))
    shadow.putalpha(ImageChops.offset(grown, 0, 14).point(lambda v: int(v * 0.45)))
    made = Image.alpha_composite(shadow, picture)
    made = made.crop((0, 0, 512, 512)).resize((SIZE - 12, SIZE - 12), Image.LANCZOS)
    return canvas((made, 0, 0.02))


def glyph(name: str, tone: str = "white", scale: float = 0.8) -> Image.Image:
    return emboss(glyph_mask(name, scale), tone)


def swoosh() -> Image.Image:
    """Dönen darbenin arkasındaki hilal: kabartılmış beyaz yay."""
    mask = Image.new("L", (512, 512), 0)
    draw = ImageDraw.Draw(mask)
    draw.ellipse((46, 46, 466, 466), fill=255)
    draw.ellipse((120, 70, 520, 470), fill=0)
    draw.polygon([(256, 0), (512, 0), (512, 256), (256, 256)], fill=0)
    return emboss(mask.filter(ImageFilter.GaussianBlur(2)), "white", 14)


ART = {
    "heroes": lambda: canvas((load("portraits/hero_knight.png"), 0, 0)),
    "gear": lambda: canvas((load("items/armor_metal.png", 0.94), 0, 0)),
    "tower": lambda: canvas((load("art/tower_floor.png"), 0, 0)),
    "shop": lambda: canvas((load("items/pouch.png", 0.9), 0, 0)),
    "duel": lambda: canvas((load("items/sword.png", 0.98, flip=True), 0, 0), (load("items/sword.png", 0.98), 0, 0)),
    "party": lambda: canvas((load("portraits/hero_mage.png", 0.74), 0.16, 0.02), (load("portraits/hero_knight.png", 0.82), -0.12, 0.0)),
    "kingdom": lambda: canvas((load("art/crest.png"), 0, 0)),
    "season": lambda: canvas((load("rewards/star_gold.png", 0.96), 0, 0)),
    "attack": lambda: canvas((load("items/sword_big.png", 1.0, rotate=-4), 0, 0)),
    # İfade çarkı.
    "emote_sword": lambda: canvas((load("items/sword.png", 0.98), 0, 0)),
    "emote_heart_fill": lambda: canvas((load("items/heart.png", 0.92), 0, 0)),
    # Kahraman yetenekleri.
    "skill_snowflake": lambda: canvas((load("items/snowflake.png", 0.98), 0, 0)),
}

# Bitmiş (çizgisi ve gölgesi üstünde) gelen simgeler: kabartmalar ve birleşimler.
READY = {
    "skill_spin": lambda: Image.alpha_composite(swoosh(), finish(canvas((load("items/sword_big.png", 0.9, rotate=-4), 0.03, 0)))),
    "skill_meteor": lambda: glyph("meteor", "fire", 0.84),
    "emote_check": lambda: glyph("check", "green", 0.74),
    "glyph_dash": lambda: glyph("dash", "white", 0.74),
    "glyph_pause": lambda: glyph("pause", "white", 0.66),
    "glyph_settings": lambda: glyph("settings", "white", 0.78),
    "glyph_close": lambda: glyph("close", "white", 0.66),
    "glyph_chevron": lambda: glyph("chevron", "white", 0.66),
    "glyph_chevron_left": lambda: glyph("chevron_left", "white", 0.66),
    "glyph_chat": lambda: glyph("chat", "white", 0.8),
    "glyph_plus": lambda: glyph("plus", "white", 0.66),
    "glyph_shirt": lambda: glyph("shirt", "white", 0.8),
}

if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--godot", help="Godot çalıştırılabilir dosyası (kabartma simgeler için)")
    options = parser.parse_args()
    OUT.mkdir(exist_ok=True)
    for name, make in ART.items():
        picture = make()
        # Zaten çizgili gelen resimlere (portre, yıldız) ikinci çizgi eklenmez.
        if name not in ("season",):
            picture = finish(picture)
        picture.save(OUT / f"{name}.png")
        print(name)
    if options.godot:
        with tempfile.TemporaryDirectory() as folder:
            RASTER = Path(folder)
            names = ["dash", "pause", "settings", "close", "chevron", "chevron_left", "chat", "plus", "check", "meteor", "shirt"]
            subprocess.run([options.godot, "--path", str(UI.parent.parent), "--headless",
                "-s", "tools/rasterize_icons.gd", "--", folder, *names], check=True, capture_output=True)
            for name, make in READY.items():
                make().save(OUT / f"{name}.png")
                print(name)
