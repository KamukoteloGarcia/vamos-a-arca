"""
Gera as animações do Noé e dos zombadores a partir da ilustração oficial
(assets/noe/noe_oficial.png), no formato do jogo (304x272, pés em y=268).

Animação "recorte" (como um boneco articulado):
  - a ilustração é separada em CORPO, BRAÇO ABERTO (roda no ombro) e dois PÉS;
  - caminhar: passos largos, pés levantam, braço balança, corpo sobe/desce;
  - saltar: agacha, encolhe os pés, braço para cima, estica ao cair, aterra;
  - comemorar: braço a acenar e pezinhos a dançar;
  - carregar (nível 2): braço levantado com a palma para cima (o animal vai na mão);
  - piscar / dormir: olhos fechados (pálpebras pintadas por cima).
Os zombadores são a mesma ilustração com outras cores, a andar e a apontar a rir.

Uso:  python tools/gerar_animacoes.py      (requer: pip install pillow numpy)
"""
import colorsys
import math
import os

import numpy as np
from PIL import Image, ImageDraw

SRC = "assets/noe/noe_oficial.png"
FRAME_W, FRAME_H, FOOT_Y, BODY_H = 304, 272, 268, 250

# zonas na ilustração (coordenadas da noe_oficial.png, 900x856)
FOOT_L_X = (95, 300)
FOOT_R_X = (395, 622)
ARM_POLY = [(0, 228), (322, 238), (342, 300), (287, 395), (263, 470), (252, 507), (118, 507), (0, 425)]
SHOULDER = (312, 322)
# braço do cajado (manga, mão e cajado) e o seu ombro
ARM_R_POLY = [(578, 318), (650, 296), (700, 0), (900, 0), (900, 856), (632, 856), (638, 700), (655, 540), (652, 420), (600, 410)]
SHOULDER_R = (600, 340)
PALM = (78, 292)                     # onde pousa o animal (palma da mão)
EYES = [(433, 118, 483, 172), (503, 112, 552, 168)]
MOUTH = (445, 200, 525, 255)
SKIN = (246, 196, 160)

LOOKS = [
    {"hair": (58, 36, 20), "robe_h": 0.60, "sat": 0.85, "val": 0.85, "skin": 1.00},
    {"hair": (28, 18, 12), "robe_h": 0.36, "sat": 0.70, "val": 0.70, "skin": 0.72},
    {"hair": (107, 58, 30), "robe_h": 0.78, "sat": 0.62, "val": 0.75, "skin": 0.95},
    {"hair": (40, 26, 16), "robe_h": 0.53, "sat": 0.70, "val": 0.68, "skin": 0.62},
    {"hair": (80, 74, 70), "robe_h": 0.08, "sat": 0.80, "val": 0.62, "skin": 0.85},
]


def hsv_arrays(a):
    rgb = a[..., :3] / 255.0
    mx = rgb.max(-1)
    mn = rgb.min(-1)
    d = mx - mn
    s = np.where(mx > 0, d / np.maximum(mx, 1e-6), 0)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    hr = ((g - b) / np.maximum(d, 1e-6)) % 6
    hg = (b - r) / np.maximum(d, 1e-6) + 2
    hb = (r - g) / np.maximum(d, 1e-6) + 4
    h = np.where(mx == r, hr, np.where(mx == g, hg, hb)) / 6.0
    h = np.where(d > 1e-6, h % 1.0, 0)
    return h, s, mx


def robe_mask(a):
    h, s, v = hsv_arrays(a)
    alpha = a[..., 3] > 20
    red = ((h < 0.05) | (h > 0.94)) & (s > 0.55)
    cream = (h > 0.07) & (h < 0.17) & (s < 0.38) & (v > 0.72)
    gold = (h > 0.05) & (h < 0.15) & (s > 0.55) & (v > 0.78)
    return alpha & (red | cream | gold)


def split(a):
    """(corpo, braço, pé_esq, pé_dir) como arrays RGBA do tamanho da imagem."""
    H, W = a.shape[:2]
    robe = robe_mask(a)
    feet = np.zeros((H, W), bool)
    for x0, x1 in (FOOT_L_X, FOOT_R_X):
        for x in range(x0, x1):
            idx = np.nonzero(robe[560:, x])[0]
            hem = 560 + (idx.max() if idx.size else 0)
            feet[hem + 2:, x] = True
    left = np.zeros((H, W), bool); left[:, FOOT_L_X[0]:FOOT_L_X[1]] = True
    right = np.zeros((H, W), bool); right[:, FOOT_R_X[0]:FOOT_R_X[1]] = True
    m = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m).polygon(ARM_POLY, fill=255)
    arm = np.array(m) > 0
    m2 = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m2).polygon(ARM_R_POLY, fill=255)
    arm_r = (np.array(m2) > 0) & ~(feet & (left | right))

    def take(mask):
        p = a.copy()
        p[..., 3] *= mask
        return p
    return (take(~(feet & (left | right)) & ~arm & ~arm_r), take(arm), take(arm_r), take(feet & left), take(feet & right))


def close_eyes(a):
    """Pálpebras fechadas: cobre os olhos com pele e desenha a linha das pestanas."""
    img = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")
    d = ImageDraw.Draw(img)
    for x0, y0, x1, y1 in EYES:
        d.ellipse((x0 - 2, y0 - 2, x1 + 2, y1 + 2), fill=SKIN + (255,))
        d.ellipse((x0 + 2, y0 + 4, x1 - 2, y1 - 8), fill=(236, 180, 146, 255))
        d.arc((x0 + 4, y0 + 8, x1 - 4, y1 + 6), 20, 160, fill=(70, 40, 25, 255), width=6)
    return np.array(img).astype(np.float32)


def layer(arr, dx=0.0, dy=0.0, rot=0.0, pivot=(0, 0)):
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")
    if rot:
        img = img.rotate(rot, resample=Image.BICUBIC, center=pivot)
    out = Image.new("RGBA", img.size, (0, 0, 0, 0))
    out.paste(img, (int(round(dx)), int(round(dy))))
    return out


def compose(parts, size, body_dy=0.0, arm_rot=0.0, joint=None, arm_r_rot=0.0):
    out = Image.new("RGBA", size, (0, 0, 0, 0))
    fl, fr = parts["fl"], parts["fr"]
    out = Image.alpha_composite(out, layer(fr[0], fr[1], fr[2]))
    out = Image.alpha_composite(out, layer(fl[0], fl[1], fl[2]))
    piv = (SHOULDER[0], SHOULDER[1] + body_dy)
    out = Image.alpha_composite(out, layer(parts["arm"], 0, body_dy, arm_rot, piv))
    if joint is not None and abs(arm_rot) > 12:
        j = Image.new("RGBA", size, (0, 0, 0, 0))
        ImageDraw.Draw(j).ellipse((piv[0] - 46, piv[1] - 40, piv[0] + 40, piv[1] + 48), fill=joint)
        out = Image.alpha_composite(out, j)
    piv_r = (SHOULDER_R[0], SHOULDER_R[1] + body_dy)
    out = Image.alpha_composite(out, layer(parts["arm_r"], 0, body_dy, arm_r_rot, piv_r))
    out = Image.alpha_composite(out, layer(parts["body"], 0, body_dy))
    return out


def normalize(img):
    s = BODY_H / img.height
    w = round(img.width * s)
    img = img.resize((w, BODY_H), Image.LANCZOS)
    out = Image.new("RGBA", (FRAME_W, FRAME_H), (0, 0, 0, 0))
    out.paste(img, ((FRAME_W - w) // 2, FOOT_Y - BODY_H), img)
    return out


def to_frame_xy(x, y, size):
    s = BODY_H / size[1]
    w = round(size[0] * s)
    return ((FRAME_W - w) // 2 + x * s, FOOT_Y - BODY_H + y * s)


def palm_after(rot, body_dy=0.0):
    px, py = PALM[0] - SHOULDER[0], PALM[1] - SHOULDER[1]
    r = math.radians(rot)  # PIL: ângulo positivo = sentido anti-horário
    nx = px * math.cos(r) + py * math.sin(r)
    ny = -px * math.sin(r) + py * math.cos(r)
    return SHOULDER[0] + nx, SHOULDER[1] + ny + body_dy


def walk_pose(i, stride=110, lift=80):
    """Um pé SEMPRE no ar (fase desfasada meio passo); braços ao contrário das pernas."""
    p = (i + 0.5) / 8 * math.tau
    lx, ly = -math.cos(p) * stride, -max(0.0, math.sin(p)) * lift
    rx, ry = math.cos(p) * stride, -max(0.0, -math.sin(p)) * lift
    bob = -abs(math.sin(p)) * 14 + 6
    return p, lx, ly, rx, ry, bob


def frames_for(a, outdir, noe=True):
    os.makedirs(outdir, exist_ok=True)
    H, W = a.shape[:2]
    size = (W, H)
    body, arm, arm_r, fl, fr = split(a)
    joint = tuple(int(c) for c in a[SHOULDER[1] + 30, SHOULDER[0] - 10, :4])

    def P(lx=0, ly=0, rx=0, ry=0, b=None):
        return {"body": body if b is None else b, "arm": arm, "arm_r": arm_r, "fl": (fl, lx, ly), "fr": (fr, rx, ry)}

    def save(img, name):
        normalize(img).save(os.path.join(outdir, name + ".png"))

    save(compose(P(), size), "idle")
    # caminhar como uma pessoa
    for i in range(8):
        p, lx, ly, rx, ry, bob = walk_pose(i)
        if noe:
            rot_l, rot_r = 20 * math.cos(p), -18 * math.cos(p)
        else:  # zombador: braço levantado a apontar e a abanar (a gozar)
            rot_l, rot_r = -30 + 16 * math.sin(p * 2), -14 * math.cos(p)
        save(compose(P(lx, ly, rx, ry), size, bob, rot_l, joint, rot_r), f"run_{i}")
    if not noe:
        print("frames em", outdir)
        return
    cbody = split(close_eyes(a))[0]
    save(compose(P(b=cbody), size), "blink")
    save(compose(P(b=cbody), size, 6, 8, joint, -4), "sleep")
    # saltar: (pés afastados, pés levantados, corpo, braço aberto, braço do cajado)
    jump = [(0, 0, 18, 0, 0), (20, -20, 6, -10, 6), (45, -75, -10, -30, 12), (55, -95, -16, -36, 14),
            (55, -100, -18, -38, 14), (50, -95, -16, -32, 10), (-30, -12, -4, -14, -6), (0, 0, 16, 4, 0)]
    for i, (sp, lift, bdy, ar, arr) in enumerate(jump):
        save(compose(P(sp, lift, -sp, lift), size, bdy, ar, joint, arr), f"jump_{i}")
    # comemorar: braço a acenar, cajado no ar, pés a dançar
    for i in range(8):
        p = i / 8 * math.tau
        save(compose(P(14, -max(0.0, math.sin(p)) * 45, -14, -max(0.0, -math.sin(p)) * 45), size,
                     -abs(math.sin(p)) * 14, -35 - math.sin(p * 2) * 18, joint, 10 + 6 * math.sin(p * 2)), f"celeb_{i}")
    # carregar: braço levantado com a palma para cima (a andar e parado)
    carry = -62
    for i in range(8):
        p, lx, ly, rx, ry, bob = walk_pose(i, 95, 70)
        save(compose(P(lx, ly, rx, ry), size, bob, carry + 3 * math.sin(p), joint, -12 * math.cos(p)), f"carry_{i}")
    save(compose(P(), size, 0, carry, joint), "carry_idle")
    px, py = palm_after(carry)
    fx, fy = to_frame_xy(px, py, size)
    print("PALMA (frame 304x272) =", round(fx, 1), round(fy, 1))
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
    hair = alpha & (s < 0.16) & (v > 0.45) & (yy < 560) & ~keep
    k = (0.55 + 0.75 * v[hair])[:, None]
    a[hair, :3] = np.clip(np.array(look["hair"]) * k, 0, 255)
    red = alpha & ((h < 0.035) | (h > 0.95)) & (s > 0.74) & ~keep
    if red.any():
        rgb = np.array([colorsys.hsv_to_rgb(look["robe_h"], si * look["sat"], vi * look["val"]) for si, vi in zip(s[red], v[red])]) * 255
        a[red, :3] = rgb
    if look["skin"] < 0.99:
        skin = alpha & (h > 0.02) & (h < 0.09) & (s > 0.22) & (s < 0.62) & (v > 0.6) & ~keep
        a[skin, :3] = a[skin, :3] * look["skin"]
    return a


def main():
    a = np.array(Image.open(SRC).convert("RGBA")).astype(np.float32)
    frames_for(a, "assets/noe/frames")
    for i, look in enumerate(LOOKS):
        frames_for(recolor(a, look), f"assets/people/{i}/frames", noe=False)


if __name__ == "__main__":
    main()
