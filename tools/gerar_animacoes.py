"""
Gera as animações do Noé e dos zombadores a partir da ilustração oficial
(assets/noe/noe_oficial.png), no formato do jogo (304x272, pés em y=268).

Como funciona (animação "recorte", como um boneco articulado):
  - a ilustração é separada em CORPO e dois PÉS (tudo abaixo da bainha da túnica);
  - em cada frame os pés andam para a frente/trás e levantam-se, e o corpo fica por cima;
  - os zombadores são a mesma ilustração com outras cores (cabelo/barba escuros,
    mantos de outras cores, tons de pele diferentes), por isso ficam no MESMO estilo.

Uso:  python tools/gerar_animacoes.py
Requer: pip install pillow numpy
"""
import colorsys
import math
import os

import numpy as np
from PIL import Image

SRC = "assets/noe/noe_oficial.png"
FRAME_W, FRAME_H, FOOT_Y, BODY_H = 304, 272, 268, 250

# zonas na ilustração (coordenadas da noe_oficial.png, 900x856)
FOOT_L_X = (95, 300)     # pé da esquerda
FOOT_R_X = (395, 622)    # pé da direita (sem o fundo do cajado)
EYES = [(425, 112, 490, 175), (500, 108, 555, 170)]
MOUTH = (445, 200, 525, 255)

# zombadores: cabelo, cor do manto (matiz 0..1), escurecer pele
LOOKS = [
    {"hair": (58, 36, 20), "robe_h": 0.60, "sat": 0.85, "val": 0.85, "skin": 1.00},  # castanho, manto azul
    {"hair": (28, 18, 12), "robe_h": 0.36, "sat": 0.70, "val": 0.70, "skin": 0.72},  # preto, manto verde
    {"hair": (107, 58, 30), "robe_h": 0.78, "sat": 0.62, "val": 0.75, "skin": 0.95}, # ruivo, manto roxo
    {"hair": (40, 26, 16), "robe_h": 0.53, "sat": 0.70, "val": 0.68, "skin": 0.62},  # escuro, manto azul-petróleo
    {"hair": (80, 74, 70), "robe_h": 0.08, "sat": 0.80, "val": 0.62, "skin": 0.85},  # grisalho, manto castanho
]


def load():
    im = Image.open(SRC).convert("RGBA")
    return np.array(im).astype(np.float32)


def hsv_arrays(a):
    rgb = a[..., :3] / 255.0
    mx = rgb.max(-1)
    mn = rgb.min(-1)
    d = mx - mn
    s = np.where(mx > 0, d / np.maximum(mx, 1e-6), 0)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    h = np.zeros_like(mx)
    m = d > 1e-6
    hr = ((g - b) / np.maximum(d, 1e-6)) % 6
    hg = (b - r) / np.maximum(d, 1e-6) + 2
    hb = (r - g) / np.maximum(d, 1e-6) + 4
    h = np.where(mx == r, hr, np.where(mx == g, hg, hb)) / 6.0
    h = np.where(m, h % 1.0, 0)
    return h, s, mx


def robe_mask(a):
    h, s, v = hsv_arrays(a)
    alpha = a[..., 3] > 20
    red = ((h < 0.05) | (h > 0.94)) & (s > 0.55)
    cream = (h > 0.07) & (h < 0.17) & (s < 0.38) & (v > 0.72)
    gold = (h > 0.05) & (h < 0.15) & (s > 0.55) & (v > 0.78)
    return alpha & (red | cream | gold)


def split(a):
    """Devolve (corpo, pé_esq, pé_dir) como arrays RGBA do tamanho da imagem."""
    H, W = a.shape[:2]
    robe = robe_mask(a)
    feet = np.zeros((H, W), bool)
    ys = np.arange(H)
    for x0, x1 in (FOOT_L_X, FOOT_R_X):
        for x in range(x0, x1):
            col = robe[560:, x]
            idx = np.nonzero(col)[0]
            hem = 560 + (idx.max() if idx.size else 0)
            feet[hem + 2:, x] = True
    left = np.zeros((H, W), bool)
    left[:, FOOT_L_X[0]:FOOT_L_X[1]] = True
    right = np.zeros((H, W), bool)
    right[:, FOOT_R_X[0]:FOOT_R_X[1]] = True
    fl = a.copy(); fl[..., 3] *= (feet & left)
    fr = a.copy(); fr[..., 3] *= (feet & right)
    body = a.copy(); body[..., 3] *= ~(feet & (left | right))
    return body, fl, fr


def to_img(arr):
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")


def compose(parts, size):
    """parts: lista de (array, dx, dy) desenhados por ordem."""
    out = Image.new("RGBA", size, (0, 0, 0, 0))
    for arr, dx, dy in parts:
        layer = Image.new("RGBA", size, (0, 0, 0, 0))
        layer.paste(to_img(arr), (int(round(dx)), int(round(dy))))
        out = Image.alpha_composite(out, layer)
    return out


def normalize(img):
    """Mesma escala e posição do idle: altura 250 px, pés em y=268, centrado."""
    s = BODY_H / img.height
    w = round(img.width * s)
    img = img.resize((w, BODY_H), Image.LANCZOS)
    out = Image.new("RGBA", (FRAME_W, FRAME_H), (0, 0, 0, 0))
    out.paste(img, ((FRAME_W - w) // 2, FOOT_Y - BODY_H), img)
    return out


def frames_for(a, outdir, extras=True):
    os.makedirs(outdir, exist_ok=True)
    H, W = a.shape[:2]
    body, fl, fr = split(a)
    size = (W, H)
    normalize(to_img(a)).save(os.path.join(outdir, "idle.png"))
    # caminhada: pés alternam e levantam-se
    for i in range(8):
        p = i / 8 * math.tau
        lx, ly = math.sin(p) * 70, -max(0.0, math.cos(p)) * 34
        rx, ry = -math.sin(p) * 70, -max(0.0, -math.cos(p)) * 34
        f = compose([(fr, rx, ry), (fl, lx, ly), (body, 0, 0)], size)
        normalize(f).save(os.path.join(outdir, f"run_{i}.png"))
    if not extras:  # zombadores só andam (não saltam nem comemoram)
        print("frames em", outdir)
        return
    # salto: agacha, encolhe os pés no ar, estica ao cair, aterra
    jump = [(0, 0, 10), (10, -10, 4), (25, -28, 0), (30, -38, 0), (34, -44, 0), (34, -44, 0), (-20, -8, 0), (0, 0, 8)]
    for i, (sp, lift, crouch) in enumerate(jump):
        f = compose([(fr, -sp, lift), (fl, sp, lift), (body, 0, crouch)], size)
        normalize(f).save(os.path.join(outdir, f"jump_{i}.png"))
    # comemorar: pezinhos a dançar
    for i in range(8):
        p = i / 8 * math.tau
        f = compose([(fr, -10, -max(0.0, -math.sin(p)) * 30), (fl, 10, -max(0.0, math.sin(p)) * 30), (body, 0, 0)], size)
        normalize(f).save(os.path.join(outdir, f"celeb_{i}.png"))
    print("frames em", outdir)


def recolor(a, look):
    a = a.copy()
    h, s, v = hsv_arrays(a)
    alpha = a[..., 3] > 0
    H, W = a.shape[:2]
    yy, xx = np.mgrid[0:H, 0:W]
    keep = np.zeros((H, W), bool)
    for x0, y0, x1, y1 in EYES + [MOUTH]:
        keep |= (xx >= x0) & (xx < x1) & (yy >= y0) & (yy < y1)
    # cabelo, barba e sobrancelhas (branco/cinza) -> cor nova, mantendo a luz/sombra
    hair = alpha & (s < 0.16) & (v > 0.45) & (yy < 560) & ~keep
    tr, tg, tb = look["hair"]
    k = (0.55 + 0.75 * v[hair])[:, None]
    a[hair, :3] = np.clip(np.array([tr, tg, tb]) * k, 0, 255)
    # manto vermelho -> outra cor
    # só o vermelho MUITO saturado é manto (a sombra da pele é menos saturada)
    red = alpha & ((h < 0.035) | (h > 0.95)) & (s > 0.74) & ~keep
    nh = look["robe_h"]
    sv = s[red] * look["sat"]
    vv = v[red] * look["val"]
    rgb = np.array([colorsys.hsv_to_rgb(nh, si, vi) for si, vi in zip(sv, vv)]) * 255 if red.any() else np.zeros((0, 3))
    a[red, :3] = rgb
    # tom de pele
    if look["skin"] < 0.99:
        skin = alpha & (h > 0.02) & (h < 0.09) & (s > 0.22) & (s < 0.62) & (v > 0.6) & ~keep
        a[skin, :3] = a[skin, :3] * look["skin"]
    return a


def main():
    a = load()
    frames_for(a, "assets/noe/frames")
    for i, look in enumerate(LOOKS):
        frames_for(recolor(a, look), f"assets/people/{i}/frames", extras=False)


if __name__ == "__main__":
    main()
