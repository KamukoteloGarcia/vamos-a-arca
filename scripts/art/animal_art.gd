class_name AnimalArt
extends RefCounted
# =====================================================================
# Animação dos animais por PARTES da própria imagem (sem novos desenhos):
# cada imagem é dividida em fatias e cada fatia move-se à volta da sua
# "articulação":
#   - patas (fundo da imagem), divididas em TRASEIRAS e DIANTEIRAS:
#     inclinam-se em sentidos opostos -> as patas alternam ao andar;
#   - cabeça/pescoço/orelhas (topo da imagem): balança à sua maneira;
#   - corpo: sobe e desce com os passos (mais pesado no elefante, etc.).
# Os parâmetros de cada espécie estão em SPEC (índices de assets/animals).
#
# Limite: as patas não estão separadas na arte original, por isso a fatia
# inclina a parte de baixo da imagem (não há joelhos). Para patas reais
# são precisos sprites novos (ver SPRITES.md).
# =====================================================================

# legs: fração da altura que são patas | neck: fração do topo que é cabeça/pescoço
# gait: velocidade dos passos | amp: amplitude das patas | bounce: subir/descer
# head: amplitude da cabeça | head_sp: velocidade da cabeça | style: extra
const DEFAULT := {"legs": 0.30, "neck": 0.30, "gait": 9.0, "amp": 0.30, "bounce": 0.025, "head": 0.06, "head_sp": 2.0, "style": ""}
const SPEC := {
	0: {"legs": 0.32, "neck": 0.35, "gait": 7.0, "amp": 0.28, "bounce": 0.02, "head": 0.07},          # vaca
	1: {"legs": 0.42, "neck": 0.40, "gait": 9.0, "amp": 0.34, "bounce": 0.03, "head": 0.08},          # cavalo
	2: {"legs": 0.26, "neck": 0.34, "gait": 9.0, "amp": 0.26, "bounce": 0.025, "head": 0.06},         # ovelha
	3: {"legs": 0.34, "neck": 0.38, "gait": 10.0, "amp": 0.32, "bounce": 0.03, "head": 0.09},         # cabra
	4: {"legs": 0.24, "neck": 0.30, "gait": 12.0, "amp": 0.30, "bounce": 0.035, "head": 0.05},        # porco: trote curto
	5: {"legs": 0.22, "neck": 0.45, "gait": 13.0, "amp": 0.35, "bounce": 0.03, "head": 0.16, "head_sp": 7.0, "style": "peck"},  # galinha
	6: {"legs": 0.30, "neck": 0.38, "gait": 8.0, "amp": 0.28, "bounce": 0.02, "head": 0.06},          # leão
	7: {"legs": 0.30, "neck": 0.45, "gait": 5.0, "amp": 0.20, "bounce": 0.04, "head": 0.07, "head_sp": 1.2, "style": "heavy"},  # elefante
	8: {"legs": 0.40, "neck": 0.40, "gait": 9.5, "amp": 0.34, "bounce": 0.03, "head": 0.08},          # zebra
	9: {"legs": 0.38, "neck": 0.48, "gait": 6.0, "amp": 0.26, "bounce": 0.02, "head": 0.12, "head_sp": 1.3},  # girafa: pescoço longo
	10: {"legs": 0.30, "neck": 0.38, "gait": 9.0, "amp": 0.30, "bounce": 0.025, "head": 0.06},        # tigre
	12: {"legs": 0.30, "neck": 0.40, "gait": 11.0, "amp": 0.32, "bounce": 0.03, "head": 0.08, "style": "wag"},   # cão
	13: {"legs": 0.26, "neck": 0.42, "gait": 10.0, "amp": 0.28, "bounce": 0.025, "head": 0.07},       # gato
	14: {"legs": 0.20, "neck": 0.42, "gait": 8.0, "amp": 0.20, "bounce": 0.0, "head": 0.12, "head_sp": 6.0, "style": "ears"},  # coelho
	15: {"legs": 0.20, "neck": 0.45, "gait": 12.0, "amp": 0.32, "bounce": 0.03, "head": 0.10, "head_sp": 5.0, "style": "waddle"},  # pato
	16: {"legs": 0.22, "neck": 0.40, "gait": 11.0, "amp": 0.30, "bounce": 0.03, "head": 0.12, "head_sp": 5.0, "style": "peck"},  # peru
	17: {"legs": 0.30, "neck": 0.35, "gait": 6.5, "amp": 0.24, "bounce": 0.03, "head": 0.06, "style": "heavy"},   # boi
	24: {"legs": 0.20, "neck": 0.48, "gait": 11.0, "amp": 0.30, "bounce": 0.03, "head": 0.12, "head_sp": 4.0, "style": "waddle"},  # ganso
	25: {"legs": 0.18, "neck": 0.40, "gait": 12.0, "amp": 0.30, "bounce": 0.03, "head": 0.12, "head_sp": 6.0, "style": "peck"},  # pombo
	28: {"legs": 0.18, "neck": 0.40, "gait": 14.0, "amp": 0.25, "bounce": 0.04, "head": 0.08, "style": "ears"},   # hamster
	29: {"legs": 0.36, "neck": 0.45, "gait": 7.5, "amp": 0.28, "bounce": 0.025, "head": 0.09},        # lama
	30: {"legs": 0.38, "neck": 0.45, "gait": 6.0, "amp": 0.26, "bounce": 0.03, "head": 0.08, "style": "heavy"},   # camelo
	31: {"legs": 0.22, "neck": 0.45, "gait": 12.0, "amp": 0.34, "bounce": 0.03, "head": 0.16, "head_sp": 7.0, "style": "peck"},  # galo
	32: {"legs": 0.34, "neck": 0.40, "gait": 8.0, "amp": 0.30, "bounce": 0.03, "head": 0.08, "style": "ears"},    # burro
}

static func spec(sp: int) -> Dictionary:
	var d: Dictionary = DEFAULT.duplicate()
	d.merge(SPEC.get(sp, {}), true)
	return d

# Desenha o animal (origem = pés, a olhar para a direita) com altura h.
# xf: transformação absoluta (inclui câmara e flip). moving: a andar?
static func draw(ci: CanvasItem, xf: Transform2D, tex: Texture2D, h: float, t: float, sp: int, moving: bool, ph := 0.0, mod := Color.WHITE) -> void:
	var S := spec(sp)
	var ts := tex.get_size()
	var w := ts.x * h / ts.y
	var g := t * float(S["gait"]) + ph
	var mv := 1.0 if moving else 0.0
	var style: String = S["style"]
	# corpo: sobe e desce com os passos (o elefante "pesa" mais)
	var bob := -absf(sin(g)) * float(S["bounce"]) * h * mv
	if style == "heavy" and moving:
		bob = -pow(absf(sin(g)), 3.0) * float(S["bounce"]) * h * 1.5
	var roll := sin(g) * 0.025 * mv if style == "waddle" else 0.0
	var peck := 0.0
	if style == "peck":
		var pc := fposmod(t * 0.7 + ph, 3.0)
		peck = maxf(0.0, sin(clampf(pc - 2.4, 0.0, 0.6) / 0.6 * PI)) * 0.35  # bica o chão de vez em quando
	var base := xf * Transform2D(roll + peck * 0.25, Vector2.ONE, 0.0, Vector2(0, bob))
	var legs: float = S["legs"]
	var neck: float = S["neck"]
	var y_leg := -h * legs          # linha das ancas/ombros (topo das patas)
	var y_neck := -h * (1.0 - neck) # base do pescoço
	var src_leg := ts.y * (1.0 - legs)
	var src_neck := ts.y * neck
	# --- patas: traseiras (esquerda) e dianteiras (direita) em oposição ---
	var amp: float = float(S["amp"]) * mv + 0.02 * (1.0 - mv) * sin(t * 1.5 + ph)
	var back := sin(g) * amp
	var front := sin(g + PI) * amp
	_slice(ci, base, tex, Rect2(0, src_leg, ts.x * 0.5, ts.y - src_leg), Rect2(-w * 0.5, y_leg, w * 0.5, -y_leg), y_leg, back, mod)
	_slice(ci, base, tex, Rect2(ts.x * 0.5, src_leg, ts.x * 0.5, ts.y - src_leg), Rect2(0, y_leg, w * 0.5, -y_leg), y_leg, front, mod)
	# --- corpo (meio) ---
	var mid_h := (y_leg - y_neck)
	var breathe := 1.0 + sin(t * 2.0 + ph) * 0.015
	ci.draw_set_transform_matrix(base * Transform2D(0.0, Vector2(1.0, breathe), 0.0, Vector2(0, y_leg)) * Transform2D(0.0, Vector2(0, -y_leg)))
	ci.draw_texture_rect_region(tex, Rect2(-w * 0.5, y_neck, w, mid_h), Rect2(0, src_neck, ts.x, src_leg - src_neck), mod)
	# --- cabeça / pescoço / orelhas ---
	var hs := float(S["head_sp"])
	var head := sin(t * hs + ph) * float(S["head"])
	match style:
		"ears":
			head = sin(t * hs + ph) * float(S["head"]) * (0.5 + 0.5 * absf(sin(t * 0.8 + ph)))
		"peck":
			head = -peck + sin(g) * 0.06 * mv
		"wag":
			head = sin(t * 9.0 + ph) * 0.05
		"heavy":
			head = sin(t * hs + ph) * float(S["head"]) + sin(g) * 0.03 * mv
	if moving and style != "peck":
		head += sin(g) * 0.04
	var top_xf := base * Transform2D(0.0, Vector2(1.0, breathe), 0.0, Vector2(0, y_leg)) * Transform2D(0.0, Vector2(0, -y_leg))
	_slice(ci, top_xf, tex, Rect2(0, 0, ts.x, src_neck), Rect2(-w * 0.5, -h, w, h * neck), y_neck, head, mod, true)

# Desenha uma fatia inclinada à volta da linha y_pivot (topo da fatia para patas,
# base da fatia para a cabeça). skew em radianos.
static func _slice(ci: CanvasItem, base: Transform2D, tex: Texture2D, src: Rect2, dst: Rect2, y_pivot: float, skew: float, mod: Color, pivot_bottom := false) -> void:
	var k := -skew if pivot_bottom else skew
	var xf := base * Transform2D(0.0, Vector2.ONE, k, Vector2(0, y_pivot)) * Transform2D(0.0, Vector2(0, -y_pivot))
	ci.draw_set_transform_matrix(xf)
	ci.draw_texture_rect_region(tex, dst, src, mod)
