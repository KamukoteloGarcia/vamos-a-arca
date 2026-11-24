# Personagens ilustradas (estilo Valente)

O jogo já está preparado para usar o Noé e os zombadores **em sprites pintados**, no mesmo formato do projeto *O Valente*. Enquanto os PNG não existirem, o jogo usa os desenhos vetoriais atuais. Não é preciso mudar código.

## 1. Onde pôr os ficheiros

| Personagem | Pasta |
|---|---|
| Noé | `assets/noe/frames/` |
| Zombador 1 | `assets/people/0/frames/` |
| Zombador 2 … 5 | `assets/people/1/frames/` … `assets/people/4/frames/` |

Se só existir o zombador 1, os outros usam o mesmo.

## 2. Nomes dos ficheiros (iguais aos do Valente)

| Ficheiro | Animação | Obrigatório |
|---|---|---|
| `idle.png` | parado | **sim** |
| `run_0.png` … `run_7.png` | a andar/correr | recomendado |
| `jump_0.png` … `jump_7.png` | salto (1-3 sobe, 4-5 topo, 6 cai, 7 aterra) | recomendado |
| `celeb_0.png` … `celeb_7.png` | comemora / braços no ar (também quando o Noé carrega um animal) | recomendado |
| `laugh_0.png` … `laugh_7.png` | só zombadores: a rir e apontar | recomendado |

Formato: **304×272 px**, fundo transparente, personagem a olhar para a **direita**, pés na linha y=268. Quem trata disso é a ferramenta abaixo.

## 3. Gerar as imagens (prompts prontos)

Usem o mesmo gerador do Valente e anexem o `idle.png` do Valente como **referência de estilo**.

**Noé, parado (idle)**
> Stylized 3D cartoon character for a children's Bible game, same art style as the reference image (soft Pixar-like shading, bold clean shapes, warm lighting). Noah: kind elderly man, long flowing white beard, warm brown skin, cream head cloth with a brown band, deep blue robe with golden trim and a golden sash, red-brown mantle over one shoulder, wooden shepherd's staff in his front hand, leather sandals. Full body, side view facing right, standing, friendly smile. Plain white background, no shadow, no text.

**Noé, corrida (8 frames)**
> Same Noah character, same style. Sprite sheet: 8 frames of a run cycle in a single horizontal row, equal spacing, side view facing right, staff in hand, beard and mantle moving with the motion. Plain white background, no text.

**Noé, salto (8 frames)**
> Same Noah character, same style. Sprite sheet: 8 frames of a jump in a single row: crouch, take-off, rising, top (2 frames), falling, landing. Side view facing right. Plain white background.

**Noé, comemorar (8 frames)**
> Same Noah character, same style. Sprite sheet: 8 frames in one row, joyful celebration with both arms raised, small hop, smiling. Side view facing right. Plain white background.

**Zombador (fazer 5 variações de roupa, pele e cabelo)**
> Stylized 3D cartoon villager from biblical times, same art style as the reference, comic (not scary) character for kids: simple tunic with a belt, sandals or boots. Sprite sheet: 8 frames in one row, laughing loudly and pointing forward with one hand, the other hand on the belly, head tilted back. Side view facing right. Plain white background.

## 4. Recortar a folha para o jogo

Na pasta do projeto (precisa de `pip install pillow`):

```
python tools/fatiar_sprites.py noe_parado.png 1 assets/noe/frames idle --tirar-fundo
python tools/fatiar_sprites.py noe_corre.png  8 assets/noe/frames run  --tirar-fundo
python tools/fatiar_sprites.py noe_salto.png  8 assets/noe/frames jump --tirar-fundo
python tools/fatiar_sprites.py noe_festa.png  8 assets/noe/frames celeb --tirar-fundo
python tools/fatiar_sprites.py zomba1.png     8 assets/people/0/frames laugh --tirar-fundo
```

A ferramenta remove o fundo liso, põe todos os frames na mesma escala (cerca de 250 px de altura), alinha os pés e grava os PNG com os nomes certos. Se a folha tiver várias linhas, juntem `--linhas 2`.

Depois abram o projeto no Godot (para importar os PNG) e joguem: o Noé e os zombadores passam a usar os sprites em todo o jogo, incluindo menus, níveis e miniaturas.

## 5. Noé oficial e animações (já no jogo)

A ilustração oficial está em `assets/noe/noe_oficial.png`. As animações (caminhar, saltar, comemorar) e os 5 zombadores são gerados a partir dela:

```
python tools/gerar_animacoes.py
```

Se trocarem a ilustração do Noé, corram este comando outra vez.

## 6. Animais no estilo das ilustrações

Cada animal é um PNG em `assets/animals/<número>.png` (fundo transparente, a olhar para a **direita**, qualquer tamanho). Basta substituir o ficheiro: o jogo inteiro passa a usar o novo desenho.

| Nº | Animal | Nº | Animal | Nº | Animal |
|---|---|---|---|---|---|
| 0 | vaca | 14 | coelho | 28 | hamster |
| 1 | cavalo | 15 | pato | 29 | lama |
| 2 | ovelha | 16 | peru | 30 | camelo |
| 3 | cabra | 17 | boi | 31 | galo |
| 4 | porco | 18 | lobo | 32 | burro |
| 5 | galinha | 19 | rinoceronte | 33 | águia |
| 6 | leão | 20 | hipopótamo | 34 | coruja |
| 7 | elefante | 21 | macaco | 35 | flamingo |
| 8 | zebra | 22 | canguru | 36 | pinguim |
| 9 | girafa | 23 | crocodilo | 37 | pavão |
| 10 | tigre | 24 | ganso | 38 | cobra |
| 11 | urso | 25 | pombo | 39 | lagarto |
| 12 | cão | 26 | papagaio | 40 | cisne |
| 13 | gato | 27 | tartaruga | 41 | sapo |

**Prompt (trocar o nome do animal):**
> Cute stylized 3D cartoon [giraffe] for a children's Bible game, same art style as the reference image (soft Pixar-like shading, big friendly eyes, warm colors). Full body, side view facing right, standing, happy expression. Transparent background, no shadow, no text.

Para tirar fundo branco e cortar as margens, podem usar: `python tools/fatiar_sprites.py girafa.png 1 . 9 --tirar-fundo` e depois mover `9.png` para `assets/animals/`.
