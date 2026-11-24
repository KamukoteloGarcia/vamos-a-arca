"""
Gera os trajes do Noé recolorindo o manto vermelho em TODAS as imagens dele
(frames de animação, retrato do HUD e ilustração grande).

  assets/noe/trajes/<id>/frames/*.png   (mesmos nomes de assets/noe/frames)
  assets/noe/trajes/<id>/portrait.png   (retrato redondo do HUD)
  assets/noe/trajes/<id>/noe.png        (ilustração grande: ecrã de trajes, splash)

O traje "vermelho" é o original (não é gerado).
Uso:  python tools/gerar_trajes.py   (correr de novo sempre que os frames do Noé mudarem)
"""
import colorsys
import glob
import os

import numpy as np
from PIL import Image

# id -> (matiz alvo 0..1, fator de saturação, fator de brilho)
TRAJES = {
    "azul": (0.60, 0.92, 0.85),
    "verde": (0.34, 0.80, 0.72),
    "roxo": (0.78, 0.70, 0.78),
}


def big_parts(mask, min_area):
    """Só as manchas grandes (o manto); a boca/língua é pequena e isolada -> fica como está."""
    from PIL import ImageDraw
    m = Image.fromarray((mask * 255).astype(np.uint8), "L").copy()
    arr = np.array(m)
    keep = np.zeros(mask.shape, bool)
    while True:
        left = np.argwhere(arr == 255)
        if left.size == 0:
            break
        y, x = left[0]
        ImageDraw.floodfill(m, (int(x), int(y)), 77, thresh=0)
        arr = np.array(m)
        comp = arr == 77
        if comp.sum() >= min_area:
            keep |= comp
        arr[comp] = 1
        m = Image.fromarray(arr, "L").copy()
    return keep


def recolor(im, hue, ks, kv):
    a = np.array(im.convert("RGBA")).astype(np.float32)
    rgb = a[..., :3] / 255.0
    mx, mn = rgb.max(-1), rgb.min(-1)
    d = mx - mn
    s = np.where(mx > 0, d / np.maximum(mx, 1e-6), 0)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    h = np.where(mx == r, ((g - b) / np.maximum(d, 1e-6)) % 6, np.where(mx == g, (b - r) / np.maximum(d, 1e-6) + 2, (r - g) / np.maximum(d, 1e-6) + 4)) / 6.0
    h = np.where(d > 1e-6, h % 1.0, 0)
    # manto vermelho: vermelho bem saturado (a pele, o nariz e as bochechas são menos saturados)
    red = (a[..., 3] > 0) & ((h < 0.035) | (h > 0.95)) & (s > 0.62) & (mx > 0.25)
    red = big_parts(red, max(80, int((a[..., 3] > 0).sum() * 0.004)))
    if red.any():
        out = np.array([colorsys.hsv_to_rgb(hue, si * ks, vi * kv) for si, vi in zip(s[red], mx[red])]) * 255.0
        a[red, :3] = out
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")


def main():
    frames = sorted(glob.glob("assets/noe/frames/*.png"))
    for tid, (hue, ks, kv) in TRAJES.items():
        out = f"assets/noe/trajes/{tid}"
        os.makedirs(f"{out}/frames", exist_ok=True)
        for f in frames:
            recolor(Image.open(f), hue, ks, kv).save(f"{out}/frames/{os.path.basename(f)}")
        recolor(Image.open("assets/ui/ref/portrait.png"), hue, ks, kv).save(f"{out}/portrait.png")
        big = Image.open("assets/noe/noe_grande.png")
        recolor(big, hue, ks, kv).save(f"{out}/noe.png")
        print("traje", tid, "->", len(frames), "frames")


if __name__ == "__main__":
    main()
