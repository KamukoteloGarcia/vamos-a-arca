"""
Gera os zombadores (aldeões) a partir da ARTE ILUSTRADA do Noé
(assets/noe/frames: idle, walk_0..3, ...), com outra aparência:
  - cabelo e barba escuros (castanho, preto, ruivo, grisalho)
  - manto de outra cor
  - tom de pele diferente
Assim andam com a mesma animação de caminhada, no mesmo estilo.

  assets/people/<i>/frames/idle.png, walk_0..3.png

Uso:  python tools/gerar_pessoas.py      (correr depois de tools/importar_noe.py)
"""
import colorsys
import glob
import os

import numpy as np
from PIL import Image, ImageDraw

SRC = "assets/noe/frames"
FRAMES = ["idle", "walk_0", "walk_1", "walk_2", "walk_3"]

# cabelo/barba (RGB), manto (matiz, sat, brilho), pele (fator)
LOOKS = [
    {"hair": (70, 42, 22), "robe": (0.60, 0.85, 0.80), "skin": 1.00},   # castanho, manto azul
    {"hair": (30, 22, 18), "robe": (0.36, 0.75, 0.65), "skin": 0.70},   # preto, manto verde
    {"hair": (130, 62, 28), "robe": (0.78, 0.65, 0.72), "skin": 0.95},  # ruivo, manto roxo
    {"hair": (45, 30, 20), "robe": (0.52, 0.70, 0.62), "skin": 0.62},   # escuro, manto azul-petróleo
    {"hair": (105, 100, 98), "robe": (0.08, 0.80, 0.58), "skin": 0.85}, # grisalho, manto castanho
]


def hsv(a):
    rgb = a[..., :3] / 255.0
    mx, mn = rgb.max(-1), rgb.min(-1)
    d = mx - mn
    s = np.where(mx > 0, d / np.maximum(mx, 1e-6), 0)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    h = np.where(mx == r, ((g - b) / np.maximum(d, 1e-6)) % 6, np.where(mx == g, (b - r) / np.maximum(d, 1e-6) + 2, (r - g) / np.maximum(d, 1e-6) + 4)) / 6.0
    return np.where(d > 1e-6, h % 1.0, 0), s, mx


def big_parts(mask, min_area):
    """Só as manchas grandes (cabelo, barba, manto). Olhos, dentes e boca são pequenos."""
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


def make(im, look):
    a = np.array(im.convert("RGBA")).astype(np.float32)
    h, s, v = hsv(a)
    alpha = a[..., 3] > 0
    area = int(alpha.sum())
    H = a.shape[0]
    rows = np.arange(H)[:, None]
    top = alpha & (rows < np.nonzero(alpha.any(1))[0].max() * 0.75 + 1)  # cabelo/barba ficam na parte de cima
    # cabelo e barba: branco/lilás pouco saturado e claro
    hair = big_parts(top & (s < 0.22) & (v > 0.62), max(60, int(area * 0.012)))
    k = (0.5 + 0.8 * v[hair])[:, None]
    a[hair, :3] = np.clip(np.array(look["hair"], np.float32) * k, 0, 255)
    # manto vermelho -> outra cor
    red = big_parts(alpha & ((h < 0.035) | (h > 0.95)) & (s > 0.62) & (v > 0.25), max(60, int(area * 0.004)))
    hh, ks, kv = look["robe"]
    if red.any():
        a[red, :3] = np.array([colorsys.hsv_to_rgb(hh, si * ks, vi * kv) for si, vi in zip(s[red], v[red])]) * 255.0
    # pele
    if look["skin"] < 0.99:
        skin = alpha & ~hair & ~red & (h > 0.02) & (h < 0.1) & (s > 0.2) & (s < 0.65) & (v > 0.55)
        a[skin, :3] *= look["skin"]
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")


def main():
    for i, look in enumerate(LOOKS):
        out = f"assets/people/{i}/frames"
        os.makedirs(out, exist_ok=True)
        for f in glob.glob(f"{out}/*.png") + glob.glob(f"{out}/*.png.import"):
            os.remove(f)  # tira os frames antigos (estilo anterior)
        for n in FRAMES:
            make(Image.open(f"{SRC}/{n}.png"), look).save(f"{out}/{n}.png")
        print("aldeão", i, "->", out)


if __name__ == "__main__":
    main()
