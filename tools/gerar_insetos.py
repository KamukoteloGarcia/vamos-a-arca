"""Gera os novos animais do Nível 3 no estilo plano dos outros (assets/animals/N.png).

42 abelha · 43 borboleta · 44 joaninha · 45 formiga · 46 gafanhoto (insetos)
47 salamandra (anfíbio)

Todos a olhar para a DIREITA, fundo transparente, ~90 px de altura (como os outros).
Uso: python tools/gerar_insetos.py
"""
import math, os
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "animals")
S = 8            # supersampling
W, H = 90, 90    # tamanho final

def canvas():
    im = Image.new("RGBA", (W * S, H * S), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)

def P(x, y):
    return (x * S, y * S)

def ell(d, cx, cy, rx, ry, fill, outline=None, w=0):
    d.ellipse([P(cx - rx, cy - ry), P(cx + rx, cy + ry)], fill=fill, outline=outline, width=int(w * S))

def poly(d, pts, fill, outline=None, w=0):
    d.polygon([P(x, y) for x, y in pts], fill=fill, outline=outline)
    if outline and w:
        d.line([P(x, y) for x, y in pts + [pts[0]]], fill=outline, width=int(w * S), joint="curve")

def line(d, pts, fill, w):
    d.line([P(x, y) for x, y in pts], fill=fill, width=int(w * S), joint="curve")

def leg(d, x0, y0, x1, y1, x2, y2, col, w=2.2):
    line(d, [(x0, y0), (x1, y1), (x2, y2)], col, w)

def eye(d, cx, cy, r=3.2, look=0.8):
    ell(d, cx, cy, r, r, (255, 255, 255, 255))
    ell(d, cx + look, cy, r * 0.62, r * 0.62, (35, 30, 30, 255))
    ell(d, cx + look + r * 0.25, cy - r * 0.3, r * 0.22, r * 0.22, (255, 255, 255, 255))

def smile(d, cx, cy, r, col=(60, 35, 25, 255)):
    d.arc([P(cx - r, cy - r * 0.6), P(cx + r, cy + r)], 20, 160, fill=col, width=int(1.4 * S))

def save(im, n, trim=True):
    im = im.resize((W, H), Image.LANCZOS)
    if trim:
        bb = im.getchannel("A").point(lambda v: 255 if v > 8 else 0).getbbox()
        im = im.crop(bb)
    im.save(os.path.join(OUT, f"{n}.png"))
    print(n, im.size)

DARK = (52, 36, 30, 255)

def abelha():
    im, d = canvas()
    # asas (atrás)
    ell(d, 40, 30, 13, 17, (205, 235, 255, 200), (150, 190, 220, 255), 1.2)
    ell(d, 52, 32, 11, 14, (215, 240, 255, 200), (150, 190, 220, 255), 1.2)
    # ferrão
    poly(d, [(14, 54), (22, 50), (22, 58)], DARK)
    # abdómen às riscas
    ab = Image.new("RGBA", im.size, (0, 0, 0, 0)); da = ImageDraw.Draw(ab)
    ell(da, 38, 55, 19, 15, (255, 200, 40, 255))
    for x in (30, 41):
        da.rectangle([P(x, 35), P(x + 5.5, 75)], fill=DARK)
    mask = Image.new("L", im.size, 0); ImageDraw.Draw(mask).ellipse([P(19, 40), P(57, 70)], fill=255)
    im.paste(ab, (0, 0), mask)
    d = ImageDraw.Draw(im)
    ell(d, 33, 60, 12, 5, (255, 225, 120, 120))
    # cabeça
    ell(d, 62, 52, 13, 12.5, (255, 205, 60, 255))
    ell(d, 66, 58, 4, 2.4, (255, 150, 120, 160))
    eye(d, 66, 49, 3.6, 0.9)
    smile(d, 68, 54, 3.2)
    # antenas
    line(d, [(60, 41), (58, 30), (54, 25)], DARK, 1.8); ell(d, 54, 25, 2.2, 2.2, DARK)
    line(d, [(66, 41), (69, 30), (73, 26)], DARK, 1.8); ell(d, 73, 26, 2.2, 2.2, DARK)
    # patinhas
    for x in (32, 40, 48):
        leg(d, x, 68, x - 2, 76, x + 1, 80, DARK, 2.0)
    save(im, 42)

def borboleta():
    im, d = canvas()
    # asas de trás
    poly(d, [(44, 46), (22, 52), (16, 70), (28, 78), (44, 60)], (120, 80, 220, 255), (70, 40, 150, 255), 1.5)
    poly(d, [(46, 46), (66, 54), (70, 72), (58, 78), (46, 60)], (120, 80, 220, 255), (70, 40, 150, 255), 1.5)
    # asas da frente
    poly(d, [(44, 44), (12, 18), (6, 34), (16, 50), (42, 50)], (90, 170, 255, 255), (40, 90, 180, 255), 1.5)
    poly(d, [(47, 44), (76, 14), (86, 30), (76, 48), (49, 50)], (90, 170, 255, 255), (40, 90, 180, 255), 1.5)
    # manchas
    for (x, y, r, c) in ((18, 32, 6, (255, 220, 80, 255)), (74, 30, 6, (255, 220, 80, 255)),
                         (24, 66, 4.5, (255, 150, 200, 255)), (62, 66, 4.5, (255, 150, 200, 255)),
                         (12, 26, 2.5, (255, 255, 255, 255)), (80, 24, 2.5, (255, 255, 255, 255))):
        ell(d, x, y, r, r, c)
    # corpo
    ell(d, 45.5, 58, 4.2, 18, (80, 55, 45, 255))
    ell(d, 46, 37, 7, 6.5, (95, 65, 52, 255))
    eye(d, 49, 36, 2.6, 0.7)
    line(d, [(44, 31), (38, 18), (33, 13)], DARK, 1.6); ell(d, 33, 13, 2, 2, DARK)
    line(d, [(49, 31), (55, 18), (60, 13)], DARK, 1.6); ell(d, 60, 13, 2, 2, DARK)
    save(im, 43)

def joaninha():
    im, d = canvas()
    for x in (32, 44, 56):
        leg(d, x, 66, x - 4, 74, x - 6, 78, DARK, 2.2)
    # carapaça vermelha
    ell(d, 42, 54, 27, 21, (230, 45, 40, 255))
    ell(d, 36, 46, 14, 8, (255, 120, 110, 150))
    line(d, [(46, 34), (40, 75)], DARK, 1.8)
    for (x, y, r) in ((28, 50, 4.6), (34, 64, 4.2), (50, 46, 4.4), (56, 60, 4.6), (44, 70, 3)):
        ell(d, x, y, r, r, DARK)
    # cabeça
    ell(d, 70, 54, 11, 10.5, DARK)
    ell(d, 73, 51, 3.4, 3.4, (255, 255, 255, 255)); ell(d, 74, 51, 2, 2, (20, 20, 20, 255))
    ell(d, 66, 50, 2.4, 2.4, (255, 255, 255, 255))
    line(d, [(70, 44), (72, 36), (76, 32)], DARK, 1.6); ell(d, 76, 32, 1.8, 1.8, DARK)
    line(d, [(74, 45), (79, 38), (83, 36)], DARK, 1.6); ell(d, 83, 36, 1.8, 1.8, DARK)
    save(im, 44)

def formiga():
    im, d = canvas()
    BR = (150, 70, 40, 255); BR2 = (185, 95, 55, 255)
    # patas (6)
    for x, k in ((38, -1), (46, 0), (54, 1)):
        leg(d, x, 58, x - 6 + k * 3, 48 + 20, x - 10 + k * 6, 78, DARK, 2.0)
        leg(d, x, 58, x + 4 + k * 3, 66, x + 8 + k * 5, 78, DARK, 2.0)
    ell(d, 22, 54, 14, 11, BR)      # abdómen
    ell(d, 18, 50, 6, 3.5, BR2)
    ell(d, 44, 55, 8.5, 6.5, BR)    # tórax
    ell(d, 64, 48, 11, 10, BR)      # cabeça
    ell(d, 61, 44, 4, 2.6, BR2)
    eye(d, 68, 46, 3.4, 0.8)
    smile(d, 69, 51, 2.8)
    line(d, [(64, 39), (62, 28), (56, 22)], DARK, 1.6)
    line(d, [(69, 39), (73, 28), (79, 23)], DARK, 1.6)
    save(im, 45)

def gafanhoto():
    im, d = canvas()
    G = (110, 190, 60, 255); G2 = (150, 220, 90, 255); GD = (70, 140, 40, 255)
    # perna traseira grande (atrás)
    poly(d, [(30, 52), (48, 30), (54, 34), (36, 58)], GD)
    line(d, [(50, 32), (40, 66), (34, 74)], GD, 3)
    # corpo comprido
    ell(d, 40, 56, 28, 9.5, G)
    ell(d, 36, 52, 18, 3.5, G2)
    for x in (22, 30, 38):
        line(d, [(x, 49), (x - 2, 63)], GD, 1.3)
    # asa
    poly(d, [(22, 50), (58, 46), (54, 54), (18, 56)], (140, 200, 80, 255), GD, 1.2)
    # pernas da frente
    leg(d, 58, 62, 56, 70, 60, 76, GD, 2.2)
    leg(d, 50, 63, 46, 71, 49, 77, GD, 2.2)
    # cabeça
    ell(d, 70, 52, 11, 11, G)
    eye(d, 73, 49, 4, 0.9)
    smile(d, 74, 56, 3)
    line(d, [(70, 42), (66, 26), (58, 14)], GD, 1.6)
    line(d, [(74, 42), (76, 26), (72, 12)], GD, 1.6)
    save(im, 46)

def salamandra():
    im, d = canvas()
    O = (255, 130, 40, 255); O2 = (255, 175, 90, 255); OD = (200, 85, 25, 255)
    # cauda ondulada
    pts = []
    for k in range(40):
        u = k / 39
        pts.append((8 + u * 40, 60 + math.sin(u * 5.5) * 5 * (1 - u)))
    line(d, pts, O, 9)
    line(d, pts[:12], O, 5)
    # patas
    for x in (40, 62):
        leg(d, x, 62, x - 6, 70, x - 10, 72, OD, 3.2)
        leg(d, x + 3, 62, x + 8, 70, x + 12, 72, OD, 3.2)
    ell(d, 54, 60, 20, 8.5, O)
    ell(d, 52, 56, 13, 3, O2)
    for (x, y, r) in ((44, 58, 2.4), (52, 62, 2.2), (60, 57, 2.6), (24, 59, 2), (32, 62, 1.8)):
        ell(d, x, y, r, r, (40, 30, 30, 255))
    ell(d, 76, 56, 11, 8.5, O)
    eye(d, 79, 51, 3.4, 0.8)
    smile(d, 80, 58, 3.5)
    save(im, 47)

if __name__ == "__main__":
    for f in (abelha, borboleta, joaninha, formiga, gafanhoto, salamandra):
        f()
