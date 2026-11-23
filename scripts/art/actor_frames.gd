class_name ActorFrames
extends RefCounted
# =====================================================================
# Personagens em SPRITES ilustrados (mesmo formato do projeto Valente).
#
# Cada personagem tem uma pasta com PNG do MESMO tamanho (304x272) e com
# os pés na mesma linha (FOOT_Y), a olhar para a DIREITA:
#   idle.png                parado
#   run_0.png .. run_7.png  a andar/correr
#   jump_0.png .. jump_7.png  salto (1-3 sobe, 4-5 topo, 6 cai, 7 aterra)
#   celeb_0.png .. celeb_7.png  comemorar / braços no ar
#   laugh_0.png .. laugh_7.png  (só zombadores) a rir e apontar
# Só o idle.png é obrigatório; as animações em falta usam o idle.
#
# Pastas:
#   Noé        -> res://assets/noe/frames/
#   Zombadores -> res://assets/people/0/frames/, .../1/frames/, ...
# Se a pasta não tiver idle.png, o jogo usa o desenho vetorial (CharacterArt).
# =====================================================================

const FRAME_W := 304.0
const FRAME_H := 272.0
const FOOT_Y := 268.0        # linha dos pés dentro do frame
const BODY_H := 250.0        # altura aproximada da personagem dentro do frame

const ANIMS := {"run": 8, "jump": 8, "celeb": 8, "laugh": 8}
const FPS := {"idle": 5.0, "run": 14.0, "celeb": 7.0, "laugh": 9.0}

static var _cache := {}

# Devolve {"idle": [tex], "run": [...], ...} ou null se não houver sprites.
static func get_actor(dir: String) -> Variant:
	if _cache.has(dir):
		return _cache[dir]
	var actor = null
	if ResourceLoader.exists(dir + "idle.png"):
		actor = {"idle": [load(dir + "idle.png")]}
		for a in ANIMS:
			var arr: Array = []
			for i in ANIMS[a]:
				var p := "%s%s_%d.png" % [dir, a, i]
				if ResourceLoader.exists(p):
					arr.append(load(p))
			if not arr.is_empty():
				actor[a] = arr
	_cache[dir] = actor
	return actor

static func noe() -> Variant:
	return get_actor("res://assets/noe/frames/")

static func person(i: int) -> Variant:
	var dir := "res://assets/people/%d/frames/" % i
	var a = get_actor(dir)
	if a == null and i > 0:
		a = get_actor("res://assets/people/0/frames/")  # reaproveita o 1.º se só houver um
	return a

# Escolhe o frame certo. anim: idle | run | jump | celeb | laugh ; air_v: velocidade vertical (salto)
static func frame(actor: Dictionary, anim: String, t: float, air_v := 0.0) -> Texture2D:
	if anim == "jump" and actor.has("jump"):
		var j: Array = actor["jump"]
		var idx := 2 if air_v < -250.0 else (4 if air_v < 150.0 else 6)
		return j[mini(idx, j.size() - 1)]
	if not actor.has(anim):
		anim = "idle"
	var arr: Array = actor[anim]
	var i := int(t * float(FPS.get(anim, 10.0))) % arr.size()
	return arr[i]

# Desenha o frame com os pés na origem de xf; h = altura da personagem em px.
static func draw(ci: CanvasItem, xf: Transform2D, h: float, tex: Texture2D, mod := Color.WHITE) -> void:
	var s := h / BODY_H
	ci.draw_set_transform_matrix(xf)
	ci.draw_texture_rect(tex, Rect2(-FRAME_W * 0.5 * s, -FOOT_Y * s, FRAME_W * s, FRAME_H * s), false, mod)
