"""Ödül resimlerinin dışındaki mürekkep çizgisini soyar (yalnızca dış kenardan,
mürekkep rengine yakın pikseller, en çok DEPTH piksel)."""
import sys, numpy as np
from PIL import Image
INK = np.array([43, 29, 68], float)
DEPTH = 12
def strip(src, dst):
    im = np.array(Image.open(src).convert("RGBA")).astype(float)
    rgb, a = im[..., :3], im[..., 3]
    inkish = (np.linalg.norm(rgb - INK, axis=-1) < 34)
    removed = a < 8
    for _ in range(DEPTH):
        n = np.zeros_like(removed)
        n[1:] |= removed[:-1]; n[:-1] |= removed[1:]; n[:, 1:] |= removed[:, :-1]; n[:, :-1] |= removed[:, 1:]
        grow = n & inkish & ~removed
        if not grow.any(): break
        removed |= grow
    out = im.copy()
    out[removed, 3] = 0
    # Kalan kenarı yumuşat: soyulan bölgeye komşu pikselleri yarı saydam yap.
    n = np.zeros_like(removed)
    n[1:] |= removed[:-1]; n[:-1] |= removed[1:]; n[:, 1:] |= removed[:, :-1]; n[:, :-1] |= removed[:, 1:]
    edge = n & ~removed
    out[edge, 3] *= 0.6
    Image.fromarray(out.clip(0, 255).astype(np.uint8)).save(dst)
for s in sys.argv[2:]:
    import os
    strip(s, os.path.join(sys.argv[1], os.path.basename(s)))
