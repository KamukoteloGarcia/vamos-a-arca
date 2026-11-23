"""
Recorta uma folha de sprites (gerada por IA ou desenhada) em frames prontos
para o jogo, no MESMO formato do projeto Valente:
  - cada frame 304x272 px, fundo transparente
  - personagem com ~250 px de altura e os PÉS na linha y=268, centrada
  - todos os frames com a mesma escala (a personagem não "salta" ao animar)

Uso (no terminal, na pasta do projeto):
  python tools/fatiar_sprites.py <folha.png> <n_frames> <pasta_saida> <nome> [--linhas N] [--tirar-fundo]

Exemplos:
  python tools/fatiar_sprites.py noe_corre.png 8 assets/noe/frames run --tirar-fundo
      -> assets/noe/frames/run_0.png ... run_7.png
  python tools/fatiar_sprites.py noe_parado.png 1 assets/noe/frames idle --tirar-fundo
      -> assets/noe/frames/idle.png

Requer: pip install pillow
"""
import argparse
import os
from collections import deque

from PIL import Image

FRAME_W, FRAME_H, FOOT_Y, BODY_H = 304, 272, 268, 250


def remove_background(img: Image.Image, tol: int = 40) -> Image.Image:
    """Torna transparente o fundo liso (branco/cor sólida) a partir das bordas."""
    img = img.convert("RGBA")
    w, h = img.size
    px = img.load()
    bg = px[0, 0][:3]
    seen = bytearray(w * h)
    q = deque([(x, y) for x in range(w) for y in (0, h - 1)] + [(x, y) for y in range(h) for x in (0, w - 1)])
    while q:
        x, y = q.popleft()
        i = y * w + x
        if seen[i]:
            continue
        seen[i] = 1
        r, g, b, a = px[x, y]
        if a == 0 or abs(r - bg[0]) + abs(g - bg[1]) + abs(b - bg[2]) <= tol:
            px[x, y] = (r, g, b, 0)
            for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if 0 <= nx < w and 0 <= ny < h and not seen[ny * w + nx]:
                    q.append((nx, ny))
    return img


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("folha")
    ap.add_argument("n", type=int, help="número de frames na folha")
    ap.add_argument("saida")
    ap.add_argument("nome", help="idle | run | jump | celeb | laugh")
    ap.add_argument("--linhas", type=int, default=1)
    ap.add_argument("--tirar-fundo", action="store_true")
    a = ap.parse_args()

    sheet = Image.open(a.folha).convert("RGBA")
    if a.tirar_fundo:
        sheet = remove_background(sheet)
    cols = (a.n + a.linhas - 1) // a.linhas
    cw, ch = sheet.width // cols, sheet.height // a.linhas
    crops = []
    for i in range(a.n):
        cx, cy = (i % cols) * cw, (i // cols) * ch
        cell = sheet.crop((cx, cy, cx + cw, cy + ch))
        bbox = cell.getchannel("A").point(lambda v: 255 if v > 16 else 0).getbbox()
        if bbox is None:
            print(f"aviso: frame {i} vazio")
            continue
        crops.append(cell.crop(bbox))

    max_h = max(c.height for c in crops)
    max_w = max(c.width for c in crops)
    scale = min(BODY_H / max_h, (FRAME_W - 4) / max_w)  # mesma escala para todos os frames
    os.makedirs(a.saida, exist_ok=True)
    for i, c in enumerate(crops):
        c = c.resize((max(1, round(c.width * scale)), max(1, round(c.height * scale))), Image.LANCZOS)
        out = Image.new("RGBA", (FRAME_W, FRAME_H), (0, 0, 0, 0))
        out.paste(c, ((FRAME_W - c.width) // 2, FOOT_Y - c.height), c)
        name = a.nome if a.n == 1 else f"{a.nome}_{i}"
        path = os.path.join(a.saida, name + ".png")
        out.save(path)
        print("gravado", path)


if __name__ == "__main__":
    main()
