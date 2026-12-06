"""Düğmelerin üstündeki 3B görünümlü simgeleri üretir (assets/ui/buttons/*.png).

Kaynaklar oyunda zaten bulunan CC0 model resimleridir (assets/ui/items, portraits,
art; bkz. assets/LICENSES-CC0.md). Bu betik onları kare tuvale oturtur, bazılarını
birleştirir (çapraz kılıçlar, iki kahraman) ve mine düğmenin üstünde seçilsinler
diye çevrelerine ince mürekkep çizgisi ile alt gölge ekler.

Kullanım (depo kökünden):  python3 game/tools/make_button_art.py
Sonra .import dosyaları için:  godot --path game --headless --import
"""
from pathlib import Path
from PIL import Image, ImageChops, ImageFilter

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
}

if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    for name, make in ART.items():
        picture = make()
        # Zaten çizgili gelen resimlere (portre, yıldız) ikinci çizgi eklenmez.
        if name not in ("season",):
            picture = finish(picture)
        picture.save(OUT / f"{name}.png")
        print(name)
