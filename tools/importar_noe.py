"""
Importa as folhas ilustradas do Noé (art_src/noe/) para frames do jogo
(assets/noe/frames/, 304x272, pés em y=268, olhando para a direita).

  art_src/noe/walk_sheet.png  -> idle.png, walk_0..3.png   (4 frames de caminhada)
  art_src/noe/jump_sheet.png  -> jump_0..7.png             (agachar, impulso, topo, aterragem)
  art_src/noe/sleep.png       -> sleep.png

O que faz em cada frame:
  - tira o fundo preto (folha sem transparência) a partir das bordas;
  - remove a sombra no chão, terra, relva e pedras (zona dos pés), pó e "Zzz";
  - fica só com a figura (componente ligada à cabeça);
  - mesma escala para todos os frames, pés na linha y=268, cabeça alinhada.

Uso:  python tools/importar_noe.py     (depois: python tools/gerar_animacoes.py
      gera os estados que ainda não têm arte: recolher, carregar, festejar, pancada)
"""
import colorsys
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SRC = "art_src/noe"
OUT = "assets/noe/frames"
FRAME_W, FRAME_H, FOOT_Y, BODY_H = 304, 272, 268, 250

# sementes (um ponto na cabeça de cada figura) em cada folha
WALK_SEEDS = [(180, 330), (560, 330), (960, 330), (1350, 330)]
JUMP_SEEDS = [(230, 520), (560, 400), (960, 230), (1340, 480)]
SLEEP_SEED = (760, 330)
# retângulos com pó / riscos / faíscas a apagar na folha do salto (x0, y0, x1, y1)
JUMP_FX = [(0, 800, 75, 900), (315, 800, 370, 900), (380, 760, 468, 925), (380, 872, 520, 925),
           (790, 650, 905, 820), (1095, 800, 1222, 915), (1445, 790, 1536, 905)]


def hsv(a):
    rgb = a[..., :3].astype(np.float32) / 255.0
    mx, mn = rgb.max(-1), rgb.min(-1)
    d = mx - mn
    s = np.where(mx > 0, d / np.maximum(mx, 1e-6), 0)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    h = np.where(mx == r, ((g - b) / np.maximum(d, 1e-6)) % 6, np.where(mx == g, (b - r) / np.maximum(d, 1e-6) + 2, (r - g) / np.maximum(d, 1e-6) + 4)) / 6.0
    return np.where(d > 1e-6, h % 1.0, 0), s, mx


def remove_black_bg(img):
    """Folha RGB com fundo preto: o preto ligado às bordas passa a transparente."""
    a = np.array(img.convert("RGBA"))
    dark = (a[..., :3].max(-1) < 30).astype(np.uint8) * 255
    m = Image.fromarray(dark, "L").copy()  # cópia: imagens vindas de numpy podem ser só de leitura
    W, H = m.size
    for xy in [(0, 0), (W - 1, 0), (0, H - 1), (W - 1, H - 1)]:
        if m.getpixel(xy) == 255:
            ImageDraw.floodfill(m, xy, 128, thresh=0)
    bg = np.array(m) == 128
    # bordas suaves: perto do fundo, a transparência segue o brilho (sem contorno preto)
    near = np.array(Image.fromarray((bg * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(5))) > 0
    bright = a[..., :3].max(-1).astype(np.float32)
    alpha = np.where(bg, 0, np.where(near, np.clip((bright - 30) / 60.0, 0, 1) * 255, 255))
    a[..., 3] = alpha.astype(np.uint8)
    return a


def clean_ground(a, y_from, kinds=("shadow", "grass", "dirt", "stone")):
    """Remove sombra, terra, relva e pedras abaixo de y_from."""
    h, s, v = hsv(a)
    H = a.shape[0]
    low = np.zeros(h.shape, bool)
    low[y_from:, :] = True
    shadow = (h > 0.58) & (h < 0.88) & (s > 0.08) & (s < 0.5) & (v < 0.85)
    grass = (h > 0.17) & (h < 0.45) & (s > 0.25)
    dirt = ((h > 0.075) & (h < 0.135) & (s > 0.3) & (s < 0.7) & (v > 0.55) & (v < 0.9)) |            ((h > 0.07) & (h < 0.13) & (s > 0.6) & (v > 0.8))
    stone = (s < 0.18) & (v > 0.35) & (v < 0.88)
    sel = {"shadow": shadow, "grass": grass, "dirt": dirt, "stone": stone}
    any_k = np.zeros(h.shape, bool)
    for k in kinds:
        any_k |= sel[k]
    kill = low & any_k
    a = a.copy()
    a[kill, 3] = 0
    return a


def fill_leg_holes(img, frac=0.45, min_area=60):
    """Manchas pretas fechadas na parte de BAIXO da figura (entre as pernas) = fundo.
    Na parte de cima não mexe (são as pupilas dos olhos)."""
    a = np.array(img)
    H = a.shape[0]
    y0 = int(H * (1.0 - frac))
    dark = (a[..., :3].max(-1) < 30) & (a[..., 3] > 0)
    dark[:y0] = False
    m = Image.fromarray((dark * 255).astype(np.uint8), "L").copy()
    arr = np.array(m)
    while True:
        left = np.argwhere(arr == 255)
        if left.size == 0:
            break
        y, x = left[0]
        ImageDraw.floodfill(m, (int(x), int(y)), 77, thresh=0)
        arr = np.array(m)
        comp = arr == 77
        if comp.sum() >= min_area:
            a[comp, 3] = 0
        arr[comp] = 1
        m = Image.fromarray(arr, "L").copy()
    return Image.fromarray(a)


def figure(a, seed):
    """Só a figura ligada à semente (descarta pó, riscos, Zzz, restos)."""
    mask = Image.fromarray(((a[..., 3] > 60) * 255).astype(np.uint8), "L").copy()
    sx, sy = seed
    # procura um pixel opaco perto da semente
    arr = np.array(mask)
    ys, xs = np.nonzero(arr[max(0, sy - 60):sy + 60, max(0, sx - 60):sx + 60])
    if ys.size == 0:
        raise SystemExit(f"semente sem figura: {seed}")
    k = np.argmin((ys - 60) ** 2 + (xs - 60) ** 2)
    px, py = int(xs[k] + max(0, sx - 60)), int(ys[k] + max(0, sy - 60))
    ImageDraw.floodfill(mask, (px, py), 128, thresh=0)
    comp = np.array(mask) == 128
    comp = np.array(Image.fromarray((comp * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(5))) > 0
    out = a.copy()
    out[..., 3] = np.where(comp, a[..., 3], 0)
    bbox = Image.fromarray(out).getchannel("A").point(lambda v: 255 if v > 20 else 0).getbbox()
    return Image.fromarray(out).crop(bbox)


def head_cx(img):
    """Centro horizontal da cabeça (25% de cima), para alinhar os frames."""
    a = np.array(img.getchannel("A"))
    top = a[: max(1, a.shape[0] // 4)] > 40
    xs = np.nonzero(top.any(0))[0]
    return (xs.min() + xs.max()) / 2.0 if xs.size else img.width / 2.0


def place(img, scale, name):
    w, h = max(1, round(img.width * scale)), max(1, round(img.height * scale))
    if h > FOOT_Y - 2 or w > FRAME_W - 2:  # não cabe: encolhe só este
        k = min((FOOT_Y - 2) / h, (FRAME_W - 2) / w)
        w, h = max(1, round(w * k)), max(1, round(h * k))
    cx = head_cx(img) * w / img.width
    small = img.resize((w, h), Image.LANCZOS)
    out = Image.new("RGBA", (FRAME_W, FRAME_H), (0, 0, 0, 0))
    out.paste(small, (int(round(FRAME_W * 0.5 - cx)), FOOT_Y - h), small)
    out.save(os.path.join(OUT, name + ".png"))
    print("gravado", name, (w, h))


def main():
    os.makedirs(OUT, exist_ok=True)
    walk = np.array(Image.open(os.path.join(SRC, "walk_sheet.png")).convert("RGBA"))
    walk = clean_ground(walk, 690)
    wf = [figure(walk, s) for s in WALK_SEEDS]
    scale = BODY_H / wf[0].height          # escala comum: o Noé de pé mede BODY_H
    place(wf[0], scale, "idle")
    # versão grande (alta resolução) para o ecrã de trajes e o splash
    big = wf[0].copy()
    big.thumbnail((700, 700), Image.LANCZOS)
    big.save("assets/noe/noe_grande.png")
    for i, f in enumerate(wf):
        place(f, scale, f"walk_{i}")

    jump = remove_black_bg(Image.open(os.path.join(SRC, "jump_sheet.png")))
    jump = clean_ground(jump, 760, ("shadow",))  # no salto só há sombras (o resto é a túnica)
    for x0, y0, x1, y1 in JUMP_FX:
        jump[y0:y1, x0:x1, 3] = 0
    jf = [fill_leg_holes(figure(jump, s)) for s in JUMP_SEEDS]
    # a folha do salto foi desenhada noutra escala: iguala pela largura da cabeça
    jscale = scale * (head_width(wf[0]) / head_width(jf[0]))
    print("escala caminhada", round(scale, 4), "salto", round(jscale, 4))
    # 0 agachar | 1-3 impulso/subida | 4-6 topo/queda | 7 aterragem
    for i, k in enumerate([0, 1, 1, 1, 2, 2, 2, 3]):
        place(jf[k], jscale, f"jump_{i}")

    sl = np.array(Image.open(os.path.join(SRC, "sleep.png")).convert("RGBA"))
    sl = clean_ground(sl, 860)
    sf = figure(sl, SLEEP_SEED)
    sscale = scale * (head_width(wf[0]) / head_width(sf))
    place(sf, sscale, "sleep")

    # estados sem arte própria, feitos com as poses novas (o estilo não se mistura):
    #   recolher = agacha e estende os braços | festejar = pulinhos de punhos no ar | pancada = braços no ar
    import shutil
    seq = {"collect": ["idle", "jump_0", "jump_7", "jump_7", "jump_0", "idle"],
           "celeb": ["jump_0", "jump_1", "jump_4", "jump_4", "jump_1", "jump_0", "jump_7", "idle"]}
    for anim, names in seq.items():
        for i, n in enumerate(names):
            shutil.copyfile(os.path.join(OUT, n + ".png"), os.path.join(OUT, f"{anim}_{i}.png"))
    shutil.copyfile(os.path.join(OUT, "jump_4.png"), os.path.join(OUT, "hit.png"))
    # frames antigos (pose antiga) que deixam de fazer sentido com a arte nova
    old = ["blink.png", "carry_idle.png"] + [f"run_{i}.png" for i in range(8)] + [f"walk_{i}.png" for i in range(4, 8)]         + [f"carry_{i}.png" for i in range(8)]
    for n in old:
        p = os.path.join(OUT, n)
        if os.path.exists(p):
            os.remove(p)


def head_width(img):
    """Largura do cabelo + barba brancos (não muda com a pose dos braços/cajado)."""
    a = np.array(img)
    h, sat, v = hsv(a)
    hair = (a[..., 3] > 60) & (sat < 0.2) & (v > 0.75)
    hair[int(a.shape[0] * 0.55):] = False
    xs = np.nonzero(hair.any(0))[0]
    return float(xs.max() - xs.min()) if xs.size else float(img.width)


if __name__ == "__main__":
    main()
