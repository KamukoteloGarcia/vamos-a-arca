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

const ANIMS := {"walk": 8, "run": 8, "jump": 8, "celeb": 8, "laugh": 8, "carry": 8, "collect": 6,
	"blink": 1, "sleep": 1, "carry_idle": 1, "hit": 1}
const FPS := {"idle": 5.0, "walk": 10.0, "run": 15.0, "celeb": 9.0, "laugh": 10.0, "carry": 10.0, "collect": 18.0}
# palma da mão no frame "carry" (onde pousa o animal no Nível 2) – ver tools/gerar_animacoes.py
const CARRY_PALM := Vector2(86.8, 47.6)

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
				var p := ("%s%s.png" % [dir, a]) if ANIMS[a] == 1 else ("%s%s_%d.png" % [dir, a, i])
				if ResourceLoader.exists(p):
					arr.append(load(p))
			if not arr.is_empty():
				actor[a] = arr
	_cache[dir] = actor
	return actor

static func noe() -> Variant:
	# traje escolhido (autoload Game, obtido em tempo de execução)
	var dir := "res://assets/noe/frames/"
	var ml := Engine.get_main_loop()
	if ml is SceneTree:
		var g := (ml as SceneTree).root.get_node_or_null("Game")
		if g != null:
			dir = g.noe_frames_dir()
	var a = get_actor(dir)
	return a if a != null else get_actor("res://assets/noe/frames/")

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

# Posição da palma (em relação aos pés) para uma personagem com altura h.
static func palm_offset(h: float) -> Vector2:
	var s := h / BODY_H
	return Vector2((CARRY_PALM.x - FRAME_W * 0.5) * s, (CARRY_PALM.y - FOOT_Y) * s)

# Frame por índice (usado pelo NoeAnimator, que controla a fase da animação).
const FALLBACK := {"run": "walk", "carry": "walk", "carry_idle": "idle", "collect": "idle", "celeb": "jump", "hit": "jump", "blink": "idle", "laugh": "idle"}

static func frame_at(actor: Dictionary, anim: String, idx: int) -> Texture2D:
	if not actor.has(anim):
		anim = FALLBACK.get(anim, "idle")
		if not actor.has(anim):
			anim = "idle"
	var arr: Array = actor[anim]
	return arr[posmod(idx, arr.size())]

# Frame por fração do ciclo (0..1): serve para qualquer nº de frames (4, 8...)
static func frame_frac(actor: Dictionary, anim: String, f: float) -> Texture2D:
	if not actor.has(anim):
		anim = FALLBACK.get(anim, "idle")
		if not actor.has(anim):
			anim = "idle"
	var arr: Array = actor[anim]
	return arr[clampi(int(fposmod(f, 1.0) * arr.size()), 0, arr.size() - 1)]
