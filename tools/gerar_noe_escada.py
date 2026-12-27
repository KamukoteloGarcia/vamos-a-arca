# Gera as imagens do Noé a SUBIR A ESCADA, visto de costas
# (assets/noe/frames/climb_0..3.png), no mesmo tamanho e paleta dos outros frames.
#
# Ciclo de 4 imagens (braço e perna contrários, como numa escada a sério):
#   0: mão esquerda em cima + pé direito em cima
#   1: a passar (corpo a subir)
#   2: mão direita em cima + pé esquerdo em cima
#   3: a passar
#
# Coordenadas no espaço da imagem final (304 x 272, pés em y = 268).
# No jogo o Noé é desenhado com ~0.36 de escala, por isso:
#   corrimãos da escada a x = 152 ± 72   (no jogo: ± 26 px)
#   degraus a cada 44 px                 (no jogo: 16 px)
#
# Uso:  python tools/gerar_noe_escada.py
import math
import os
from PIL import Image, ImageDraw, ImageFilter

W, H = 304, 272
SS = 4                      # super-amostragem (suaviza os contornos)
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "noe", "frames")

# paleta tirada dos frames existentes
LINE = (56, 19, 6, 255)
RED = (214, 22, 10, 255)
RED_D = (150, 10, 4, 255)
RED_L = (242, 70, 40, 255)
GOLD = (240, 140, 40, 255)
GOLD_L = (252, 196, 90, 255)
CREAM = (249, 235, 204, 255)
CREAM_D = (226, 200, 160, 255)
SKIN = (248, 191, 118, 255)
SKIN_D = (222, 150, 95, 255)
HAIR = (250, 244, 236, 255)
HAIR_M = (216, 205, 222, 255)
HAIR_D = (185, 172, 206, 255)
ROPE = (222, 163, 109, 255)
ROPE_D = (176, 110, 60, 255)
WOOD = (150, 85, 40, 255)
WOOD_D = (110, 58, 26, 255)
SOLE = (133, 79, 63, 255)
SOLE_D = (90, 48, 30, 255)
OL = 3.0                    # espessura do contorno (px finais)

RAIL = 72.0
CX = 152.0


def P(x, y):
    return (x * SS, y * SS)


class Art:
    def __init__(self):
        self.im = Image.new("RGBA", (W * SS, H * SS), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)

    def poly(self, pts, fill, outline=True):
        q = [P(x, y) for x, y in pts]
        if outline:
            self.d.polygon(q, fill=LINE)
            # contorno: polígono "gordo" desenhado com linha grossa
            self.d.line(q + [q[0]], fill=LINE, width=int(OL * 2 * SS), joint="curve")
            for x, y in q:
                r = OL * SS
                self.d.ellipse((x - r, y - r, x + r, y + r), fill=LINE)
        self.d.polygon(q, fill=fill)

    def circ(self, c, r, fill, outline=True):
        x, y = c
        if outline:
            R = (r + OL) * SS
            self.d.ellipse((x * SS - R, y * SS - R, x * SS + R, y * SS + R), fill=LINE)
        R = r * SS
        self.d.ellipse((x * SS - R, y * SS - R, x * SS + R, y * SS + R), fill=fill)

    def ell(self, c, rx, ry, fill, outline=True):
        x, y = c
        if outline:
            self.d.ellipse(((x - rx - OL) * SS, (y - ry - OL) * SS, (x + rx + OL) * SS, (y + ry + OL) * SS), fill=LINE)
        self.d.ellipse(((x - rx) * SS, (y - ry) * SS, (x + rx) * SS, (y + ry) * SS), fill=fill)

    def limb(self, pts, w, fill, outline=True):
        q = [P(x, y) for x, y in pts]
        if outline:
            self.d.line(q, fill=LINE, width=int((w + OL * 2) * SS), joint="curve")
            for x, y in q:
                r = (w / 2 + OL) * SS
                self.d.ellipse((x - r, y - r, x + r, y + r), fill=LINE)
        self.d.line(q, fill=fill, width=int(w * SS), joint="curve")
        for x, y in q:
            r = w / 2 * SS
            self.d.ellipse((x - r, y - r, x + r, y + r), fill=fill)

    def stroke(self, pts, col, w):
        q = [P(x, y) for x, y in pts]
        self.d.line(q, fill=col, width=max(1, int(w * SS)), joint="curve")

    def arc(self, c, r, a0, a1, col, w):
        x, y = c
        self.d.arc(((x - r) * SS, (y - r) * SS, (x + r) * SS, (y + r) * SS), a0, a1, fill=col, width=int(w * SS))

    def done(self):
        return self.im.resize((W, H), Image.LANCZOS)


def lerp(a, b, u):
    return (a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u)


def bez(a, c, b, n=10):
    """curva quadrática a -> b com controlo c"""
    out = []
    for i in range(n + 1):
        u = i / n
        out.append(((1 - u) ** 2 * a[0] + 2 * (1 - u) * u * c[0] + u * u * b[0],
                    (1 - u) ** 2 * a[1] + 2 * (1 - u) * u * c[1] + u * u * b[1]))
    return out


# ----------------------------------------------------------------- partes
def leg(a, hip, foot, lifted):
    """perna vista de trás: barriga da perna + calcanhar + sola da sandália"""
    knee = (foot[0] + (hip[0] - foot[0]) * 0.25, (hip[1] + foot[1]) * 0.5 - (6 if lifted else 0))
    a.limb([hip, knee, (foot[0], foot[1] - 12)], 17, SKIN)
    a.stroke([(knee[0] + 4, knee[1] + 2), (foot[0] + 4, foot[1] - 14)], SKIN_D, 3)   # sombra
    # tiras da sandália à volta do tornozelo
    a.limb([(foot[0] - 9, foot[1] - 16), (foot[0] + 9, foot[1] - 16)], 4, SOLE)
    a.limb([(foot[0] - 9, foot[1] - 9), (foot[0] + 9, foot[1] - 9)], 4, SOLE)
    # calcanhar + sola (vista de trás o pé fica "achatado" sobre o degrau)
    a.ell((foot[0], foot[1] - 5), 12, 5, SOLE)
    a.ell((foot[0], foot[1] - 3), 12, 3, SOLE_D, outline=False)


def arm(a, shoulder, hand, up):
    """manga vermelha larga + punho dourado + mão agarrada ao corrimão"""
    sx, sy = shoulder
    hx, hy = hand
    # cotovelo: para fora (o braço de cima quase esticado, o de baixo dobrado)
    side = -1 if hx < CX else 1
    mid = lerp(shoulder, hand, 0.5)
    bend = 10 if up else 22
    elbow = (mid[0] + side * bend, mid[1] + (4 if up else 8))
    wrist = lerp(elbow, hand, 0.72)
    # manga (mais larga em baixo, como nos outros frames)
    a.limb([shoulder, elbow], 30, RED)
    a.limb([elbow, wrist], 24, RED)
    a.stroke([(sx + side * 8, sy + 4), (elbow[0] + side * 9, elbow[1])], RED_D, 6)   # sombra
    a.stroke([(sx - side * 6, sy - 2), (elbow[0] - side * 6, elbow[1] - 3)], RED_L, 3)  # brilho
    # punho dourado
    ang = math.atan2(hand[1] - wrist[1], hand[0] - wrist[0])
    nx, ny = -math.sin(ang), math.cos(ang)
    cuff = [(wrist[0] + nx * 13, wrist[1] + ny * 13), (wrist[0] - nx * 13, wrist[1] - ny * 13)]
    a.limb(cuff, 7, GOLD)
    a.stroke(cuff, GOLD_L, 2)
    # antebraço (pele) curto
    a.limb([lerp(wrist, hand, 0.25), lerp(wrist, hand, 0.8)], 12, SKIN)
    # mão de costas, fechada à volta do corrimão: dorso + 4 dedos dobrados + polegar
    a.ell((hx, hy), 11, 10, SKIN)
    for k in range(4):
        fx = hx - 8 + k * 5.3
        a.ell((fx, hy - 8), 3.4, 4.6, SKIN)
    a.stroke([(hx - 9, hy - 4), (hx + 9, hy - 4)], SKIN_D, 1.6)     # dobra dos dedos
    for k in range(3):
        fx = hx - 5.4 + k * 5.3
        a.stroke([(fx, hy - 11), (fx, hy - 5)], LINE, 1.3)           # separação dos dedos
    a.ell((hx - side * 10, hy + 2), 4, 5.5, SKIN)                   # polegar (do lado de dentro)


def robe(a, lift_l, lift_r, sway):
    """túnica creme por baixo + manto vermelho visto de trás + cinto de corda"""
    top = 120
    hem_l = 232 - lift_l
    hem_r = 232 - lift_r
    # túnica creme (aparece por baixo do manto)
    tun = [(104 + sway, top + 30), (200 + sway, top + 30), (206, hem_r + 7), (152, 242 - (lift_l + lift_r) * 0.45), (98, hem_l + 7)]
    a.poly(tun, CREAM)
    a.stroke([(122, hem_l + 4), (126, 244 - lift_l * 0.6)], CREAM_D, 3)
    a.stroke([(182, hem_r + 4), (178, 244 - lift_r * 0.6)], CREAM_D, 3)
    # manto vermelho (costas): ombros -> bainha ondulada
    hem = bez((86, hem_l), (152, 246 - (lift_l + lift_r) * 0.5), (218, hem_r), 14)
    body = [(108 + sway, top), (196 + sway, top), (212, 172)] + list(reversed(hem)) + [(92, 172)]
    a.poly(body, RED)
    # pregas / sombras
    a.stroke(bez((128 + sway, 140), (122, 190), (118, hem_l - 4), 8), RED_D, 5)
    a.stroke(bez((176 + sway, 140), (184, 190), (188, hem_r - 4), 8), RED_D, 5)
    a.stroke(bez((152 + sway, 150), (150, 200), (152, 240 - (lift_l + lift_r) * 0.5), 8), RED_D, 3)
    a.stroke(bez((112 + sway, 128), (100, 160), (96, 196), 6), RED_L, 3)
    # barra dourada na bainha
    trim = bez((88, hem_l - 6), (152, 240 - (lift_l + lift_r) * 0.5), (216, hem_r - 6), 14)
    a.limb(trim, 8, GOLD)
    a.stroke(bez((90, hem_l - 8), (152, 238 - (lift_l + lift_r) * 0.5), (214, hem_r - 8), 14), GOLD_L, 2)
    # cinto de corda (atrás) com o nó e as borlas
    belt = bez((100, 196), (152, 204), (206, 196), 12)
    a.limb(belt, 9, ROPE)
    for k in range(1, 12, 2):
        p = belt[k]
        a.stroke([(p[0] - 3, p[1] - 3), (p[0] + 3, p[1] + 3)], ROPE_D, 1.6)
    # (o nó e as borlas do cinto ficam à frente: de costas só se vê a corda)


def staff(a, sway):
    """cajado preso às costas com uma correia"""
    base = (128, 204)
    top = (194 + sway * 0.3, 16)
    a.limb([base, top], 9, WOOD)
    a.stroke([(base[0] + 2, base[1]), (top[0] + 2, top[1])], WOOD_D, 2.5)
    # gancho do cajado
    hook = [top, (top[0] + 2, top[1] - 10), (top[0] + 12, top[1] - 15), (top[0] + 21, top[1] - 9), (top[0] + 20, top[1] + 1)]
    a.limb(hook, 9, WOOD)
    # anel de corda no cajado
    a.limb([(top[0] - 6, top[1] + 30), (top[0] + 6, top[1] + 32)], 5, ROPE)


def strap(a, sway):
    # correia curta a prender o cajado (por baixo do cabelo, só se vê de lado)
    a.limb([(108 + sway, 150), (196 + sway, 168)], 7, SOLE)
    a.stroke([(108 + sway, 148), (196 + sway, 166)], (170, 110, 80, 255), 2)


def head(a, sway, tilt):
    """cabeça de trás: orelhas a espreitar e cabelo branco ondulado até aos ombros"""
    hc = (152 + sway + tilt, 70)
    # orelhas
    for sx in (-1, 1):
        a.ell((hc[0] + sx * 38, hc[1] + 8), 7, 10, SKIN)
        a.ell((hc[0] + sx * 39, hc[1] + 8), 3, 5.5, SKIN_D, outline=False)
    # pontas da barba a aparecer dos lados (é muito comprida)
    for sx in (-1, 1):
        a.ell((hc[0] + sx * 36, hc[1] + 40), 10, 15, HAIR_M)
    # cabelo: topo redondo + madeixas a cair (mais estreitas em baixo, deixam ver os ombros)
    top = [(0, -16, 36), (-22, -4, 24), (22, -4, 24), (-27, 18, 19), (27, 18, 19), (0, 8, 34)]
    low = [(-20, 40, 16), (20, 40, 16), (0, 40, 24), (-12, 58, 13), (12, 58, 13), (0, 62, 14)]
    for dx, dy, r in top + low:
        a.circ((hc[0] + dx, hc[1] + dy), r, LINE)
    for dx, dy, r in low:
        a.circ((hc[0] + dx, hc[1] + dy), r, HAIR_M, outline=False)
    for dx, dy, r in low:
        a.circ((hc[0] + dx, hc[1] + dy - 3), r - 3, HAIR, outline=False)
    for dx, dy, r in top:
        a.circ((hc[0] + dx, hc[1] + dy), r, HAIR, outline=False)
    # madeixas (lilás) que dão a direção do cabelo, do risco para baixo
    locks = [((-3, -46), (-24, -20), (-30, 22)), ((0, -46), (-10, -6), (-14, 40)), ((3, -46), (12, -6), (14, 42)),
             ((5, -44), (26, -18), (30, 22)), ((-18, 26), (-24, 46), (-12, 68)), ((18, 26), (22, 48), (10, 70)), ((0, 20), (2, 48), (-2, 72))]
    for p0, c, p1 in locks:
        a.stroke(bez((hc[0] + p0[0], hc[1] + p0[1]), (hc[0] + c[0], hc[1] + c[1]), (hc[0] + p1[0], hc[1] + p1[1]), 12), HAIR_D, 2.6)
    # caracóis nas pontas
    for dx, dy in ((-20, 50), (20, 50), (0, 70), (-30, 28), (30, 28)):
        a.arc((hc[0] + dx, hc[1] + dy), 6, 20, 200, HAIR_D, 2.4)
    # brilho no topo
    a.arc((hc[0] - 4, hc[1] - 12), 22, 215, 285, (255, 255, 255, 255), 4)


# ----------------------------------------------------------------- poses
RUNG = 44.0
FEET = 268.0


def pose(i):
    """devolve (mão_esq, mão_dir, pé_esq, pé_dir, sway, tilt)"""
    hi = FEET - RUNG * 5      # 48
    lo = FEET - RUNG * 4      # 92
    if i == 0:   # mão esq. em cima, pé dir. em cima
        return (CX - RAIL, hi), (CX + RAIL, lo), (CX - 28, FEET), (CX + 28, FEET - RUNG), -3, -2
    if i == 2:   # espelho
        return (CX - RAIL, lo), (CX + RAIL, hi), (CX - 28, FEET - RUNG), (CX + 28, FEET), 3, 2
    # a passar: as duas mãos a meio, um pé a subir
    mid = (hi + lo) * 0.5
    if i == 1:
        return (CX - RAIL, mid + 6), (CX + RAIL, mid - 6), (CX - 28, FEET - RUNG * 0.45), (CX + 28, FEET - RUNG * 0.55), 0, 0
    return (CX - RAIL, mid - 6), (CX + RAIL, mid + 6), (CX - 28, FEET - RUNG * 0.55), (CX + 28, FEET - RUNG * 0.45), 0, 0


def frame(i):
    a = Art()
    hl, hr, fl, fr, sway, tilt = pose(i)
    lift_l = (FEET - fl[1]) * 0.85
    lift_r = (FEET - fr[1]) * 0.85
    # pernas (por trás do manto)
    leg(a, (CX - 22, 214), fl, fl[1] < FEET)
    leg(a, (CX + 22, 214), fr, fr[1] < FEET)
    robe(a, lift_l, lift_r, sway)
    staff(a, sway)
    strap(a, sway)
    # braços: o que está mais em baixo é desenhado primeiro
    sl = (CX - 40 + sway, 132)
    sr = (CX + 40 + sway, 132)
    arms = [(sl, hl, hl[1] < hr[1]), (sr, hr, hr[1] < hl[1])]
    arms.sort(key=lambda t: -t[1][1])
    for s, h, up in arms:
        arm(a, s, h, up)
    head(a, sway, tilt)
    im = a.done()
    # sombra suave igual à dos outros frames (alpha ligeiramente translúcido nas bordas)
    return im


def main():
    os.makedirs(OUT, exist_ok=True)
    for i in range(4):
        im = frame(i)
        im.save(os.path.join(OUT, "climb_%d.png" % i))
    print("ok: climb_0..3.png em", os.path.abspath(OUT))


if __name__ == "__main__":
    main()
