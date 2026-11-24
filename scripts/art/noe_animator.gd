class_name NoeAnimator
extends RefCounted
# =====================================================================
# Máquina de estados de animação do Noé (partilhada pelos níveis).
#
# Estados: IDLE, WALK, RUN, JUMP (preparação/impulso/subida), FALL, LAND,
#          COLLECT, HIT, DEATH, SLEEP, CARRY, CELEB
#
# Uso por frame:
#   anim.update(delta, {"speed": abs(vel.x), "on_ground": ..., "vy": vel.y,
#                       "carry": bool, "dead": bool, "win": bool})
#   CharacterArt.draw_noe(ci, xf, h, t, anim.opts())
#   anim.collect()   -> dispara a animação de recolha
#
# A fase da caminhada avança com a DISTÂNCIA percorrida (não com o tempo),
# por isso os pés acompanham a velocidade e não "deslizam".
# Prioridades: DEATH > HIT > COLLECT > JUMP/FALL > LAND > CARRY > RUN/WALK > SLEEP > IDLE
# =====================================================================

enum State { IDLE, WALK, RUN, JUMP, FALL, LAND, COLLECT, HIT, DEATH, SLEEP, CARRY, CELEB }

const RUN_SPEED := 360.0       # acima disto, corre
const WALK_CYCLE := 150.0      # px percorridos por ciclo de caminhada (2 passos)
const RUN_CYCLE := 230.0       # px por ciclo de corrida
const LAND_TIME := 0.16
const COLLECT_TIME := 0.34
const SLEEP_AFTER := 5.0

var state: State = State.IDLE
var state_t := 0.0
var phase := 0.0
var air_t := 0.0
var land_t := 0.0
var collect_t := -1.0
var idle_t := 0.0
var vy := 0.0
var t := 0.0
var _was_ground := true
var _speed := 0.0

func collect() -> void:
	collect_t = 0.0

func reset() -> void:
	state = State.IDLE
	state_t = 0.0
	phase = 0.0
	air_t = 0.0
	land_t = 0.0
	collect_t = -1.0
	idle_t = 0.0
	_was_ground = true

func update(delta: float, p: Dictionary) -> void:
	t += delta
	var speed: float = p.get("speed", 0.0)
	_speed = speed
	var on_ground: bool = p.get("on_ground", true)
	vy = p.get("vy", 0.0)
	# transições de chão/ar
	if on_ground and not _was_ground:
		land_t = LAND_TIME
	if not on_ground:
		air_t += delta
	else:
		air_t = 0.0
	_was_ground = on_ground
	land_t = maxf(0.0, land_t - delta)
	if collect_t >= 0.0:
		collect_t += delta
		if collect_t > COLLECT_TIME:
			collect_t = -1.0
	# fase dos passos (pela distância)
	if on_ground and speed > 5.0:
		phase += speed * delta / (RUN_CYCLE if speed >= RUN_SPEED else WALK_CYCLE)
	idle_t = idle_t + delta if (on_ground and speed <= 5.0 and collect_t < 0.0) else 0.0
	var ns: State
	if p.get("dead", false):
		ns = State.DEATH
	elif p.get("hit", false):
		ns = State.HIT
	elif p.get("win", false):
		ns = State.CELEB
	elif collect_t >= 0.0:
		ns = State.COLLECT
	elif not on_ground:
		ns = State.JUMP if vy < 150.0 else State.FALL
	elif land_t > 0.0:
		ns = State.LAND
	elif p.get("carry", false):
		ns = State.CARRY
	elif speed >= RUN_SPEED:
		ns = State.RUN
	elif speed > 5.0:
		ns = State.WALK
	elif idle_t > SLEEP_AFTER:
		ns = State.SLEEP
	else:
		ns = State.IDLE
	if ns != state:
		state = ns
		state_t = 0.0
	else:
		state_t += delta

# Opções para CharacterArt.draw_noe (animação + frame + inclinação do corpo)
func opts() -> Dictionary:
	var o := {"lean": 0.0}
	var step := int(fposmod(phase, 1.0) * 8.0)
	match state:
		State.IDLE:
			o["anim"] = "blink" if fmod(t + 0.37, 3.7) < 0.14 else "idle"
		State.SLEEP:
			o["anim"] = "sleep"
			o["sleep"] = true
		State.WALK:
			o["anim"] = "walk"
			o["f"] = fposmod(phase, 1.0)
			o["lean"] = 0.03
		State.RUN:
			o["anim"] = "run"
			o["f"] = fposmod(phase, 1.0)
			o["lean"] = 0.09
		State.JUMP:
			o["anim"] = "jump"
			if air_t < 0.06:
				o["idx"] = 0          # preparação: agachado
			elif air_t < 0.12:
				o["idx"] = 1          # impulso
			elif vy < -300.0:
				o["idx"] = 2          # a subir, pernas dobradas
			elif vy < -120.0:
				o["idx"] = 3
			else:
				o["idx"] = 4 + int(t * 8.0) % 2  # topo
			o["lean"] = 0.05
		State.FALL:
			o["anim"] = "jump"
			o["idx"] = 6
			o["lean"] = -0.03
		State.LAND:
			o["anim"] = "jump"
			o["idx"] = 7              # aterragem: joelhos dobram
		State.COLLECT:
			o["anim"] = "collect"
			o["idx"] = mini(5, int(collect_t / COLLECT_TIME * 6.0))
			o["lean"] = 0.08
		State.HIT, State.DEATH:
			o["anim"] = "hit"
		State.CARRY:
			if _speed > 5.0:
				o["anim"] = "carry"
				o["f"] = fposmod(phase, 1.0)
				o["lean"] = 0.05
			else:
				o["anim"] = "carry_idle"
		State.CELEB:
			o["anim"] = "celeb"
			o["idx"] = int(t * 9.0) % 8
	return o
