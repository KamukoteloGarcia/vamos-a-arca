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
    yy = np.arange(H)[:, None]
    # abaixo da manga, a túnica pertence ao corpo (só a mão e o cajado rodam)
    xx = np.arange(W)[None, :]
    robe_zone = robe & (yy > 520) & (yy < 712) & (xx < 652)
    arm_r = (np.array(m2) > 0) & ~(feet & (left | right)) & ~robe_zone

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


# canelas (pintadas): do "joelho" escondido sob a túnica até ao tornozelo de cada pé
SHIN = {"l": {"knee": (240, 690), "ankle": (245, 760), "w": 62},
        "r": {"knee": (478, 735), "ankle": (478, 792), "w": 60}}
HEM_Y = 560   # a túnica balança abaixo desta linha (cintura)


def draw_shin(img, knee, ankle, w, skin):
    """Canela com sombreado (cor de pele, borda escura e luz)."""
    d = ImageDraw.Draw(img)
    kx, ky = knee
    ax, ay = ankle
    ang = math.atan2(ay - ky, ax - kx)
    nx, ny = -math.sin(ang), math.cos(ang)

    def quad(wk, wa):
        return [(kx + nx * wk, ky + ny * wk), (ax + nx * wa, ay + ny * wa), (ax - nx * wa, ay - ny * wa), (kx - nx * wk, ky - ny * wk)]
    dark = tuple(int(c * 0.72) for c in skin[:3]) + (255,)
    light = tuple(min(255, int(c * 1.08)) for c in skin[:3]) + (255,)
    d.polygon(quad(w * 0.5 + 4, w * 0.44 + 4), fill=dark)
    d.polygon(quad(w * 0.5, w * 0.44), fill=tuple(skin[:3]) + (255,))
    d.polygon([(kx + nx * w * 0.1, ky + ny * w * 0.1), (ax + nx * w * 0.08, ay + ny * w * 0.08),
               (ax + nx * w * 0.3, ay + ny * w * 0.3), (kx + nx * w * 0.32, ky + ny * w * 0.32)], fill=light)


def sway_lower(img, k):
    """A túnica balança: inclina a parte de baixo do corpo (abaixo de HEM_Y)."""
    if abs(k) < 1e-3:
        return img
    W, H = img.size
    sheared = img.transform((W, H), Image.AFFINE, (1, -k, HEM_Y * k, 0, 1, 0), resample=Image.BICUBIC)
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).rectangle((0, HEM_Y, W, H), fill=255)
    out = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    out.paste(img.crop((0, 0, W, HEM_Y)), (0, 0))
    return Image.alpha_composite(out, Image.composite(sheared, Image.new("RGBA", (W, H), (0, 0, 0, 0)), mask))


def compose(parts, size, body_dy=0.0, arm_rot=0.0, joint=None, arm_r_rot=0.0, sway=0.0, skin=(240, 176, 134)):
    out = Image.new("RGBA", size, (0, 0, 0, 0))
    fl, fr = parts["fl"], parts["fr"]
    # canelas (atrás de tudo): ligam a túnica a cada pé e mostram o joelho a dobrar
    shins = Image.new("RGBA", size, (0, 0, 0, 0))
    for side, f in (("r", fr), ("l", fl)):
        sh = SHIN[side]
        knee = (sh["knee"][0] + sway * (sh["knee"][1] - HEM_Y), sh["knee"][1] + body_dy)
        ankle = (sh["ankle"][0] + f[1], sh["ankle"][1] + f[2])
        draw_shin(shins, knee, ankle, sh["w"], skin)
    out = Image.alpha_composite(out, shins)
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
    out = Image.alpha_composite(out, sway_lower(layer(parts["body"], 0, body_dy), sway))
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


def gait(i, stride, lift, bob_amp):
    """Ciclo de passos: um pé SEMPRE no ar; o pé no ar avança, o do chão recua."""
    p = (i + 0.5) / 8 * math.tau
    lx, ly = -math.cos(p) * stride, -max(0.0, math.sin(p)) * lift
    rx, ry = math.cos(p) * stride, -max(0.0, -math.sin(p)) * lift
    bob = -abs(math.sin(p)) * bob_amp + bob_amp * 0.4
    return p, lx, ly, rx, ry, bob


def frames_for(a, outdir, noe=True, skin=(240, 176, 134)):
    os.makedirs(outdir, exist_ok=True)
    H, W = a.shape[:2]
    size = (W, H)
    body, arm, arm_r, fl, fr = split(a)
    cbody = split(close_eyes(a))[0]
    joint = tuple(int(c) for c in a[SHOULDER[1] + 30, SHOULDER[0] - 10, :4])

    def frame(name, lx=0, ly=0, rx=0, ry=0, bdy=0.0, rl=0.0, rr=0.0, sway=0.0, closed=False):
        parts = {"body": cbody if closed else body, "arm": arm, "arm_r": arm_r, "fl": (fl, lx, ly), "fr": (fr, rx, ry)}
        normalize(compose(parts, size, bdy, rl, joint, rr, sway, skin)).save(os.path.join(outdir, name + ".png"))

    frame("idle")
    # WALK: passos médios, braços ao contrário das pernas, túnica a balançar
    for i in range(8):
        p, lx, ly, rx, ry, bob = gait(i, 95, 60, 12)
        if noe:
            frame(f"walk_{i}", lx, ly, rx, ry, bob, 16 * math.cos(p), -15 * math.cos(p), 0.06 * math.cos(p))
        else:  # zombador: braço a apontar e a abanar enquanto anda
            frame(f"walk_{i}", lx, ly, rx, ry, bob, -30 + 16 * math.sin(p * 2), -12 * math.cos(p), 0.06 * math.cos(p))
    if not noe:
        # LAUGH: parado a gargalhar, dobra-se e aponta com o braço a abanar
        for i in range(8):
            p = i / 8 * math.tau
            frame(f"laugh_{i}", 8, -abs(math.sin(p * 2)) * 10, -8, 0, 8 + abs(math.sin(p * 2)) * 10,
                  -34 + 18 * math.sin(p * 2), 6 * math.sin(p), 0.03 * math.sin(p * 2))
        print("frames em", outdir)
        return
    # RUN: passos largos, pés bem levantados, braços com grande balanço, mais salto do corpo
    for i in range(8):
        p, lx, ly, rx, ry, bob = gait(i, 150, 110, 22)
        frame(f"run_{i}", lx, ly, rx, ry, bob, 30 * math.cos(p), -26 * math.cos(p), 0.10 * math.cos(p))
    frame("blink", closed=True)
    frame("sleep", bdy=8, rl=10, rr=-5, closed=True)
    # JUMP: 0 preparação (agacha) | 1 impulso | 2-3 a subir (pernas dobradas) | 4-5 topo | 6 a cair | 7 aterragem
    jump = [(25, 0, 26, 14, -10, 0.0), (15, -15, -6, -18, 10, 0.02), (40, -85, -12, -36, 16, 0.05), (45, -100, -16, -40, 18, 0.06),
            (45, -110, -18, -42, 18, 0.06), (40, -100, -16, -36, 14, 0.05), (-30, -25, -6, -26, 8, -0.04), (30, 0, 28, 12, -8, 0.0)]
    for i, (sp, lift, bdy, rl, rr, sw) in enumerate(jump):
        frame(f"jump_{i}", sp, lift, -sp, lift if i < 6 else 0, bdy, rl, rr, sw)
    # COLLECT: inclina-se, o braço vai buscar e levanta (recolha)
    col = [(0, 0, 0, 0), (12, -10, 12, 4), (20, -40, 16, 8), (16, -66, 10, 10), (8, -44, 4, 6), (0, -12, 0, 2)]
    for i, (bdy, rl, step, rr) in enumerate(col):
        frame(f"collect_{i}", step * 2, 0, -step, 0, bdy, rl, rr, 0.03)
    # HIT: susto (olhos fechados, braços no ar)
    frame("hit", 18, -20, -18, 0, -8, -48, 22, 0.05, closed=True)
    # CELEB: braço a acenar, cajado no ar, pés a dançar
    for i in range(8):
        p = i / 8 * math.tau
        frame(f"celeb_{i}", 14, -max(0.0, math.sin(p)) * 45, -14, -max(0.0, -math.sin(p)) * 45,
              -abs(math.sin(p)) * 14, -35 - math.sin(p * 2) * 18, 10 + 6 * math.sin(p * 2), 0.04 * math.sin(p))
    # CARRY: braço levantado com a palma para cima (a andar e parado)
    carry = -62
    for i in range(8):
        p, lx, ly, rx, ry, bob = gait(i, 90, 60, 12)
        frame(f"carry_{i}", lx, ly, rx, ry, bob, carry + 3 * math.sin(p), -14 * math.cos(p), 0.06 * math.cos(p))
    frame("carry_idle", rl=carry)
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
    if os.path.exists("art_src/noe/walk_sheet.png"):
        print("Noé: há arte ilustrada (art_src/noe) -> usar tools/importar_noe.py")
    else:
        frames_for(a, "assets/noe/frames")
    if os.path.exists("art_src/noe/walk_sheet.png"):
        print("Zombadores: usar tools/gerar_pessoas.py (feitos a partir da arte ilustrada)")
        return
    for i, look in enumerate(LOOKS):
        skin = tuple(int(c * look["skin"]) for c in (240, 176, 134))
        frames_for(recolor(a, look), f"assets/people/{i}/frames", noe=False, skin=skin)


if __name__ == "__main__":
    main()
