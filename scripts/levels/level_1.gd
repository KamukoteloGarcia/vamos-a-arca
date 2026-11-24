extends Node2D
# =====================================================================
# NÍVEL 1 · A CONSTRUÇÃO DA ARCA  (Génesis 6:14-22)
#
# Tudo como a Bíblia descreve, só com o que existia naquele tempo:
#   - madeira de gofer (cipreste), cortada à machadinha       (Gén 6:14)
#   - compartimentos e três andares                            (Gén 6:14,16)
#   - betume por dentro e por fora                             (Gén 6:14)
#   - 300 côvados de comprido, 50 de largo, 30 de alto          (Gén 6:15)
#     (a Arca aqui tem 2400 x 240 px: a mesma proporção 10:1)
#   - uma janela a um côvado do topo e a porta ao lado          (Gén 6:16)
# Sem blocos, tijolos, mosaicos nem pregos de ferro: só troncos, tábuas,
# cavilhas de madeira, cordas, andaimes de madeira e betume.
#
# Fases:
#   1) Madeira de gofer: corta 8 árvores e leva os troncos ao estaleiro.
#      Cada tronco constrói uma parte: quilha, cavernas, 3 andares, casco.
#   2) Betume: enche o balde no pote ao lume e cobre as 6 partes do casco.
#   3) Porta e janela: leva-as da bancada para o seu lugar.
# No fim: "Assim fez Noé; conforme tudo o que Deus lhe mandou" (Gén 6:22).
# =====================================================================

const SCREEN_W := 1166.0
const SCREEN_H := 656.0
const WORLD_W := 4200.0
const GY := 520.0                # chão (pés)
const NOE_DRAW_H := 104.0
const WALK_SPEED := 300.0
const RUN_SPEED := 430.0
const CARRY_SPEED := 240.0
const RUN_AFTER := 0.5
const JUMP_SPEED := -700.0
const GRAVITY := 1900.0
const CAM_SMOOTH := 7.0

# --- a Arca (vista de lado) ---
const AX0 := 1600.0              # proa
const AX1 := 4000.0              # popa (comprimento 2400 = 300 côvados)
const BY := GY - 28.0            # fundo do casco (assente em cavaletes de madeira)
const CUBIT := 8.0               # 1 côvado = 8 px  -> 30 côvados = 240 px
const WALL_TOP := BY - 26.0 * CUBIT   # topo das paredes
const ROOF_BOT := WALL_TOP - 1.5 * CUBIT  # janela: a um côvado do topo (Gén 6:16)
const ROOF_TOP := BY - 30.0 * CUBIT
const DECKS := [BY - 8.0, BY - 76.0, BY - 144.0]   # chão dos três andares
const RAKE := 26.0               # inclinação da proa e da popa

# --- estaleiro ---
const PILE_X := 1470.0           # onde se entregam os troncos
const POT_X := 1330.0            # pote de betume ao lume
const BENCH_X := 1190.0          # bancada (porta e janela)
const BOARD_X := 1395.0          # quadro com as medidas
const DOOR_X := 2660.0           # porta ao lado (Gén 6:16)
const LADDER_X := 3560.0         # escada para pôr a janela
const TREE_XS := [150.0, 280.0, 400.0, 530.0, 650.0, 780.0, 900.0, 1030.0]
const WOOD_GOAL := 8
const SECTIONS := 6
const PITCH_USES := 3

const PART_MSG := [
	"A quilha está assente! (a base da Arca)",
	"As primeiras cavernas (as costelas da Arca)!",
	"Todas as cavernas de pé!",
	"Andar de baixo, com compartimentos! (Génesis 6:14)",
	"Segundo andar!",
	"Terceiro andar! \"Farás andares: baixo, segundo e terceiro\" (Génesis 6:16)",
	"As tábuas do casco, presas com cavilhas de madeira...",
	"Casco e cobertura prontos! Agora o betume.",
]
const PHASES := [
	{"title": "Madeira de gofer", "ref": "Génesis 6:14", "goal": WOOD_GOAL},
	{"title": "Betume por dentro e por fora", "ref": "Génesis 6:14", "goal": SECTIONS},
	{"title": "Porta e janela", "ref": "Génesis 6:16", "goal": 2},
]
const MOCKS := ["HA HA HA!", "Um barco em terra seca?!", "Chuva? Nunca vi!", "Onde está a água, Noé?", "Que ideia maluca!", "HI HI HI!"]
const PREACH := ["Deus vai mandar o dilúvio!", "Arrependei-vos e vinde!", "Há lugar na Arca para vós!"]
const REF := "res://assets/ui/ref/%s.png"
const ACT_SIZE := 150            # botão de ação (grande, para dedos pequenos)
# passos de cada fase (o passo atual brilha no painel do topo)
const STEPS := [
	["Vai à árvore", "Corta 3 vezes", "Pega no tronco", "Leva à Arca"],
	["Vai ao pote", "Enche o balde", "Vai à Arca", "Pinta"],
	["Vai à bancada", "Pega a peça", "Leva ao lugar", "Põe a peça"],
]
const STAR_COLS := [Color("ffd23f"), Color("ff7b54"), Color("6bd6ff"), Color("9be564"), Color("ff8ad8")]
const FINAL_TEXT := "\"Assim fez Noé; conforme a tudo o que Deus lhe mandou, assim o fez.\""

# --- estado ---
var state := "play"              # play | paused | done | win
var pause_prev := "play"
var t := 0.0
var font: Font = UiKit.font(800)
var tex_cache := {}
var view_w := SCREEN_W
var view_h := SCREEN_H
var off_y := 0.0
var safe := Rect2(0, 0, SCREEN_W, SCREEN_H)

var pos := Vector2(1250, GY)
var vel := Vector2.ZERO
var face := -1.0
var on_ground := true
var run_hold := 0.0
var noe_anim := NoeAnimator.new()
var cam_c := 1250.0              # centro da câmara (x no mundo)
var zoom := 1.0

var trees: Array = []            # {"x", "hp", "fall", "dir", "shake"}
var logs: Array = []             # troncos no chão {"x"}
var carry := ""                  # "" | "log" | "pitch" | "door" | "window"
var pitch_left := 0
var wood := 0                    # troncos entregues (0..8)
var coat: Array[float] = []      # betume de cada parte (0..1)
var door_done := false
var window_done := false
var swing_t := 0.0               # golpe de machado / pincelada em curso
var swing_kind := ""
var build_pop := 0.0             # brilho da última parte construída
var hammer_q := 0                # marteladas que ainda vão soar
var hammer_t := 0.0
var elapsed := 0.0
var done_t := 0.0
var preach_t := 4.0
var preach_msg := ""
var preach_a := 0.0
# vidas: 3 tentativas; pedras que os zombadores fazem rolar e árvores a cair tiram uma vida
var lives := Game.LIVES
var lost_t := 0.0                # animação do coração a partir
var hurt_t := 0.0                # Noé atingido (pisca e fica invencível)
var stones: Array = []           # {"x", "vx", "rot"}
var stone_warned := false
const STONE_R := 13.0
const HURT_TIME := 1.8
var taught := {}                 # ações que a criança já fez (o dedo de ajuda deixa de aparecer)
var act_press := 0.0             # animação de "carregar" no botão de ação
var act_rect := Rect2()          # onde está o botão de ação no ecrã

var mockers: Array = []
var parts: Array = []
var floaters: Array = []
var msg := ""
var mt := 0.0

var ui_layer: CanvasLayer
var touch_layer: CanvasLayer
var touch_btns: Array = []
var pause_btn: BaseButton
var pause_ui: Control
var win_ui: Control
var over_ui: Control

# =====================================================================
func _ready() -> void:
	Game.music("level1")
	position = Vector2.ZERO
	scale = Vector2.ONE
	var w := get_window()
	w.content_scale_size = Vector2i(int(SCREEN_W), int(SCREEN_H))
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	w.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	get_viewport().size_changed.connect(_layout)
	_add_action("move_left", [KEY_LEFT, KEY_A])
	_add_action("move_right", [KEY_RIGHT, KEY_D])
	_add_action("jump", [KEY_SPACE, KEY_UP, KEY_W])
	_add_action("interact", [KEY_E, KEY_F, KEY_ENTER])
	_add_action("pause", [KEY_ESCAPE, KEY_P])
	_make_touch_buttons()
	_make_ui()
	_layout()
	_start()
	set_state("play")

func _add_action(n: String, keys: Array) -> void:
	if not InputMap.has_action(n):
		InputMap.add_action(n)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(n, e)

func _start() -> void:
	trees.clear()
	for i in TREE_XS.size():
		trees.append({"x": TREE_XS[i], "hp": 3, "fall": 0.0, "dir": 1.0, "shake": 0.0, "h": 230.0 + _h(i + 3) * 60.0})
	logs.clear()
	coat.clear()
	for i in SECTIONS:
		coat.append(0.0)
	carry = ""
	pitch_left = 0
	wood = 0
	lives = Game.LIVES
	lost_t = 0.0
	hurt_t = 0.0
	stones.clear()
	stone_warned = false
	door_done = false
	window_done = false
	elapsed = 0.0
	done_t = 0.0
	zoom = 1.0
	pos = Vector2(1250, GY)
	vel = Vector2.ZERO
	face = -1.0
	noe_anim.reset()
	cam_c = clampf(pos.x, view_w * 0.5, WORLD_W - view_w * 0.5)
	parts.clear()
	floaters.clear()
	mockers.clear()
	for d in [[1110.0, 0], [2150.0, 1], [3020.0, 2], [3820.0, 3]]:
		mockers.append({"bx": d[0], "x": d[0], "look": d[1], "ph": randf() * 6.0, "throw": randf_range(3.0, 7.0)})
	say("Deus disse: \"Faz para ti uma arca de madeira de gofer\" (Génesis 6:14)", 6.0)

func say(s: String, secs: float) -> void:
	msg = s
	mt = secs

func phase() -> int:
	if wood < WOOD_GOAL:
		return 0
	if coated() < SECTIONS:
		return 1
	if not (door_done and window_done):
		return 2
	return 3

func coated() -> int:
	var n := 0
	for c in coat:
		if c >= 1.0:
			n += 1
	return n

func _layout() -> void:
	var vs := get_viewport_rect().size
	view_w = vs.x
	view_h = vs.y
	off_y = maxf(0.0, view_h - SCREEN_H)
	safe = Game.safe_rect(get_viewport())
	var m := 18.0
	if pause_btn != null:
		pause_btn.position = Vector2(safe.end.x - pause_btn.custom_minimum_size.x - m, safe.position.y + 10.0)
	# botão de ação no canto inferior direito (também desenhado no PC, com a tecla E)
	act_rect = Rect2(safe.end.x - ACT_SIZE - m, safe.end.y - ACT_SIZE - m - 26.0, ACT_SIZE, ACT_SIZE)
	for b in touch_btns:
		var bw: float = b.texture_normal.get_width()
		var by: float = safe.end.y - b.texture_normal.get_height() - m
		match String(b.name):
			"left": b.position = Vector2(safe.position.x + m, by)
			"right": b.position = Vector2(safe.position.x + m + bw + 16.0, by)
			"interact": b.position = act_rect.position
			"jump": b.position = Vector2(act_rect.position.x - bw - 18.0, by)

# ---------- interface ----------
func _make_touch_buttons() -> void:
	touch_layer = CanvasLayer.new()
	touch_layer.layer = 8
	add_child(touch_layer)
	for d in [["left", "move_left", "left"], ["right", "move_right", "right"], ["jump", "jump", "jump"], ["interact", "interact", "grab"]]:
		var b := TouchScreenButton.new()
		b.name = d[0]
		if d[0] == "interact":
			# botão de ação: só a área de toque; o desenho (ícone + nome da ação)
			# é feito em _draw_action_button(), porque muda com o que há para fazer
			var img := Image.create(ACT_SIZE, ACT_SIZE, false, Image.FORMAT_RGBA8)
			b.texture_normal = ImageTexture.create_from_image(img)
		else:
			b.texture_normal = UiKit.touch_texture(d[2], false, 110)
			b.texture_pressed = UiKit.touch_texture(d[2], true, 110)
		b.action = d[1]
		b.passby_press = true
		touch_layer.add_child(b)
		touch_btns.append(b)

func _make_ui() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 10
	add_child(ui_layer)
	var big := Vector2(330, 66)
	var mid := Vector2(330, 56)
	pause_ui = UiKit.modal("Pausa", "", [UiKit.button("Continuar", _toggle_pause, "primary", "play", big, 26),
		UiKit.button("Reiniciar nível", _on_retry, "secondary", "restart", mid, 22), UiKit.button("Menu principal", _on_menu, "ghost", "home", mid, 20)], 0.6, 50)
	win_ui = UiKit.modal("A Arca está pronta!", "Noé fez tudo como Deus mandou (Génesis 6:22).\nAgora é preciso reunir os animais!",
		[UiKit.button("Próximo nível", _on_next, "primary", "next", big, 26),
		UiKit.button("Jogar de novo", _on_retry, "secondary", "restart", mid, 22), UiKit.button("Menu principal", _on_menu, "ghost", "home", mid, 20)], 0.35, 54)
	over_ui = UiKit.modal("Game Over", "O Noé ficou sem vidas.",
		[UiKit.button("Tentar de novo", _on_retry, "primary", "restart", big, 26),
		UiKit.button("Menu principal", _on_menu, "ghost", "home", mid, 20)], 0.6, 60, Color("ff6b5a"))
	var pb := TextureButton.new()
	pb.texture_normal = load(REF % "pause")
	pb.ignore_texture_size = true
	pb.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	pb.custom_minimum_size = Vector2(64, 64)
	pb.size = Vector2(64, 64)
	pb.focus_mode = Control.FOCUS_NONE
	pb.pressed.connect(func():
		Game.sfx("click")
		_toggle_pause())
	pause_btn = pb
	ui_layer.add_child(pause_ui)
	ui_layer.add_child(win_ui)
	ui_layer.add_child(over_ui)
	ui_layer.add_child(pause_btn)

func set_state(s: String) -> void:
	state = s
	pause_btn.visible = s == "play" or s == "done"
	pause_ui.visible = s == "paused"
	win_ui.visible = s == "win"
	over_ui.visible = s == "over"
	touch_layer.visible = s == "play" and Game.touch_controls
	get_viewport().gui_release_focus()

func _toggle_pause() -> void:
	if state == "paused":
		set_state(pause_prev)
	elif state == "play" or state == "done":
		pause_prev = state
		set_state("paused")

func _on_retry() -> void:
	_start()
	set_state("play")

func _on_next() -> void:
	Game.go("res://cenas/levels/level_2.tscn")

func _on_menu() -> void:
	Game.go(Game.MAIN_MENU)

func on_back() -> void:
	if state in ["play", "done", "paused"]:
		_toggle_pause()
	elif state == "over":
		_on_menu()
	else:
		_on_menu()

# =====================================================================
# LOOP
# =====================================================================
func _process(delta: float) -> void:
	delta = minf(delta, 0.033)
	if get_viewport_rect().size != Vector2(view_w, view_h):
		_layout()
	if Input.is_action_just_pressed("pause"):
		_toggle_pause()
	if state == "paused":
		return
	t += delta
	match state:
		"play": _update_play(delta)
		"done": _update_done(delta)
	_update_world(delta)
	noe_anim.update(delta, {
		"speed": absf(vel.x) if state == "play" and on_ground else 0.0,
		"hit": hurt_t > HURT_TIME - 0.5,
		"on_ground": on_ground,
		"vy": vel.y,
		"carry": carry != "",
		"win": state == "win" or (state == "done" and done_t > 1.0),
	})
	# câmara: segue o Noé; no fim afasta-se para mostrar a Arca inteira
	var target := clampf(pos.x, view_w * 0.5 / zoom, WORLD_W - view_w * 0.5 / zoom)
	if state == "done" or state == "win":
		var fit := clampf(view_w / (AX1 - AX0 + 520.0), 0.3, 1.0)
		zoom = lerpf(zoom, fit, 1.0 - exp(-1.6 * delta))
		target = (AX0 + AX1) * 0.5 - 120.0
	cam_c = lerpf(cam_c, target, 1.0 - exp(-CAM_SMOOTH * delta * (0.35 if state != "play" else 1.0)))
	queue_redraw()

func _update_play(delta: float) -> void:
	elapsed += delta
	_move(delta)
	_interact(delta)
	_update_hazards(delta)
	if state != "play":
		return
	# entrega automática do tronco no estaleiro
	if carry == "log" and absf(pos.x - PILE_X) < 70.0:
		carry = ""
		wood += 1
		build_pop = 1.0
		hammer_q = 4
		hammer_t = 0.25
		Game.sfx("pickup")
		_burst(Vector2(_part_x(), BY - 120.0), 26)
		floaters.append({"p": Vector2(PILE_X, GY - 150.0), "l": 1.4, "txt": "+1 tronco"})
		say(PART_MSG[wood - 1], 4.0)
		if wood == WOOD_GOAL:
			say("Casco pronto! \"Betumá-la-ás por dentro e por fora com betume\" (Génesis 6:14)", 6.0)
	# o Noé prega aos que zombam (2 Pedro 2:5)
	preach_t -= delta
	preach_a = maxf(0.0, preach_a - delta * 0.5)
	if preach_t <= 0.0:
		preach_t = randf_range(7.0, 11.0)
		for m in mockers:
			if absf(float(m["x"]) - pos.x) < 260.0:
				preach_msg = PREACH[randi() % PREACH.size()]
				preach_a = 2.6
				break
	if phase() == 3:
		state = "done"
		done_t = 0.0
		carry = ""
		set_state("done")
		Game.sfx("win")
		say("", 0.0)

func _update_done(delta: float) -> void:
	done_t += delta
	vel = Vector2.ZERO
	if done_t > 1.5 and int(done_t * 2.0) != int((done_t - delta) * 2.0) and done_t < 6.0:
		_burst(Vector2(randf_range(AX0, AX1), ROOF_TOP - randf_range(20.0, 120.0)), 20)
	if done_t >= 7.0:
		Game.mark_complete(1)
		set_state("win")

# ---------- perigos: pedras a rolar e árvores a cair ----------
func _update_hazards(delta: float) -> void:
	hurt_t = maxf(0.0, hurt_t - delta)
	# os zombadores fazem rolar pedras na direção do Noé (só depois do 1.º tronco)
	if wood >= 1:
		for m in mockers:
			var dx := pos.x - float(m["x"])
			m["throw"] = float(m["throw"]) - delta
			if float(m["throw"]) <= 0.0 and absf(dx) > 160.0 and absf(dx) < 640.0:
				m["throw"] = randf_range(5.0, 9.0)
				stones.append({"x": float(m["x"]) + signf(dx) * 30.0, "vx": signf(dx) * randf_range(210.0, 260.0), "rot": 0.0, "d": 0.0})
				if not stone_warned:
					stone_warned = true
					say("Cuidado! Salta por cima das pedras (botão ↑ ou ESPAÇO)!", 4.0)
	for k in range(stones.size() - 1, -1, -1):
		var st: Dictionary = stones[k]
		var step := float(st["vx"]) * delta
		st["x"] = float(st["x"]) + step
		st["d"] = float(st["d"]) + absf(step)
		st["rot"] = float(st["rot"]) + step / STONE_R
		if float(st["d"]) > 900.0 or float(st["x"]) < 0.0 or float(st["x"]) > WORLD_W:
			stones.remove_at(k)
			continue
		# acerta se os pés do Noé estiverem baixos (não saltou)
		if hurt_t <= 0.0 and absf(float(st["x"]) - pos.x) < 16.0 + STONE_R and pos.y > GY - STONE_R * 2.0:
			stones.remove_at(k)
			_hurt("Uma pedra acertou no Noé!")
			if state != "play":
				return
	# árvore a cair em cima do Noé
	for tr in trees:
		var f: float = tr["fall"]
		if f > 0.78 and f < 1.0 and hurt_t <= 0.0:
			var dxt := (pos.x - float(tr["x"])) * float(tr["dir"])
			if dxt > 40.0 and dxt < float(tr["h"]) * 0.9:
				_hurt("Afasta-te quando a árvore cai!")
				return

func _hurt(why: String) -> void:
	lives -= 1
	lost_t = 1.0
	hurt_t = HURT_TIME
	Game.sfx("hit")
	vel = Vector2(-face * 180.0, -380.0)
	on_ground = false
	_burst(pos + Vector2(0, -60), 14, Color("ff6b5a"))
	if carry == "log":
		logs.append({"x": clampf(pos.x, 60.0, PILE_X - 120.0)})   # o tronco cai ao chão
		carry = ""
	if lives <= 0:
		lives = 0
		_set_over("%s
O Noé ficou sem vidas." % why)
		set_state("over")
		Game.sfx("wrong")
	else:
		say("%s Restam %d %s." % [why, lives, "vida" if lives == 1 else "vidas"], 3.5)

func _set_over(s2: String) -> void:
	if over_ui != null and over_ui.has_meta("sub"):
		var l := over_ui.get_meta("sub") as Label
		if l != null:
			l.text = s2

func _move(delta: float) -> void:
	var dir := Input.get_axis("move_left", "move_right")
	if swing_t > 0.0 and swing_kind == "chop":
		dir = 0.0  # não anda enquanto dá o golpe
	run_hold = run_hold + delta if dir != 0.0 else 0.0
	var spd := CARRY_SPEED if carry != "" else lerpf(WALK_SPEED, RUN_SPEED, clampf((run_hold - RUN_AFTER) / 0.3, 0.0, 1.0))
	vel.x = dir * spd
	if dir != 0.0:
		face = signf(dir)
	if Input.is_action_just_pressed("jump") and on_ground:
		vel.y = JUMP_SPEED * (0.8 if carry != "" else 1.0)
		on_ground = false
		Game.sfx("jump")
	if Input.is_action_just_released("jump") and vel.y < -200.0:
		vel.y *= 0.5
	vel.y += GRAVITY * delta
	pos += vel * delta
	pos.x = clampf(pos.x, 30.0, WORLD_W - 30.0)
	if pos.y >= GY:
		pos.y = GY
		vel.y = 0.0
		on_ground = true

# ---------- o que o Noé pode fazer onde está ----------
func _target() -> Dictionary:
	var ph := phase()
	if ph == 0:
		if carry == "log":
			return {}   # leva o tronco: a entrega na Arca é automática
		for l in logs.size():
			if absf(float(logs[l]["x"]) - pos.x) < 60.0:
				return {"kind": "log", "i": l}
		for i in trees.size():
			var tr: Dictionary = trees[i]
			if int(tr["hp"]) > 0 and absf(float(tr["x"]) - pos.x) < 62.0:
				return {"kind": "tree", "i": i}
	elif ph == 1:
		if carry == "" and absf(pos.x - POT_X) < 60.0:
			return {"kind": "pot"}
		if carry == "pitch":
			var s := _section_at(pos.x)
			if s >= 0 and coat[s] < 1.0:
				return {"kind": "section", "i": s}
	elif ph == 2:
		if carry == "" and absf(pos.x - BENCH_X) < 70.0:
			return {"kind": "bench"}
		if carry == "door" and absf(pos.x - DOOR_X) < 70.0:
			return {"kind": "door"}
		if carry == "window" and absf(pos.x - LADDER_X) < 70.0:
			return {"kind": "window"}
	return {}

# Para onde o jogador deve ir (seta de ajuda)
func _goal_x() -> float:
	match phase():
		0:
			if carry == "log":
				return PILE_X
			if logs.size() > 0:
				return float(logs[0]["x"])
			var best := -1.0
			for tr in trees:
				if int(tr["hp"]) > 0 and (best < 0.0 or absf(float(tr["x"]) - pos.x) < absf(best - pos.x)):
					best = float(tr["x"])
			return best
		1:
			if carry != "pitch":
				return POT_X
			var bx := -1.0
			for i in SECTIONS:
				var cx := _section_cx(i)
				if coat[i] < 1.0 and (bx < 0.0 or absf(cx - pos.x) < absf(bx - pos.x)):
					bx = cx
			return bx
		2:
			if carry == "door":
				return DOOR_X
			if carry == "window":
				return LADDER_X
			return BENCH_X
	return -1.0

func _interact(delta: float) -> void:
	swing_t = maxf(0.0, swing_t - delta)
	var tg := _target()
	var k: String = tg.get("kind", "")
	var press := Input.is_action_just_pressed("interact")
	var hold := Input.is_action_pressed("interact")
	if press:
		act_press = 1.0
	if press and k != "":
		taught[k] = true
	match k:
		"tree":
			if hold and swing_t <= 0.0:
				var tr: Dictionary = trees[int(tg["i"])]
				swing_t = 0.42
				swing_kind = "chop"
				face = signf(float(tr["x"]) - pos.x) if absf(float(tr["x"]) - pos.x) > 4.0 else face
				noe_anim.collect()
				tr["hp"] = int(tr["hp"]) - 1
				tr["shake"] = 0.3
				Game.sfx("chop", randf_range(0.9, 1.1))
				_chips(Vector2(float(tr["x"]), GY - 40.0), 10)
				if int(tr["hp"]) <= 0:
					tr["dir"] = face   # cai para o lado contrário ao Noé
					tr["fall"] = 0.001
					Game.sfx("timber", 1.6)
					say("Madeira!", 1.2)
		"log":
			if press:
				logs.remove_at(int(tg["i"]))
				carry = "log"
				noe_anim.collect()
				Game.sfx("pickup", 0.8)
				say("Leva o tronco para o estaleiro, junto da Arca!", 3.0)
		"pot":
			if press:
				carry = "pitch"
				pitch_left = PITCH_USES
				noe_anim.collect()
				Game.sfx("pickup", 0.7)
				say("Balde cheio de betume! Chega para %d partes do casco." % PITCH_USES, 3.0)
		"section":
			if hold:
				var i: int = tg["i"]
				# cada toque pinta um quarto; manter carregado também pinta
				coat[i] = minf(1.0, coat[i] + (0.25 if press else delta / 1.2))
				if swing_t <= 0.0:
					swing_t = 0.3
					swing_kind = "brush"
					noe_anim.collect()
					Game.sfx("hammer", 0.5)
					parts.append({"p": Vector2(pos.x + face * 30.0, GY - 70.0), "v": Vector2(randf_range(-20, 20), 40), "l": 0.8, "c": Color("2a1d12"), "s": 4.0, "g": 400.0})
				if coat[i] >= 1.0:
					pitch_left -= 1
					_burst(Vector2(_section_cx(i), BY - 110.0), 16, Color("ffd23f"))
					Game.sfx("pickup", 1.2)
					floaters.append({"p": Vector2(_section_cx(i), BY - 230.0), "l": 1.4, "txt": "Por dentro e por fora!"})
					if coated() == SECTIONS:
						carry = ""
						say("Tudo betumado! Agora a porta e a janela (Génesis 6:16)", 5.0)
					elif pitch_left <= 0:
						carry = ""
						say("O balde ficou vazio. Volta ao pote de betume.", 3.0)
		"bench":
			if press:
				carry = "door" if not door_done else "window"
				noe_anim.collect()
				Game.sfx("pickup", 0.8)
				if carry == "door":
					say("\"A porta da arca porás ao seu lado\" (Génesis 6:16)", 4.0)
				else:
					say("\"Farás uma janela... a um côvado do topo\" (Génesis 6:16)", 4.0)
		"door":
			if press:
				carry = ""
				door_done = true
				hammer_q = 5
				hammer_t = 0.1
				_burst(Vector2(DOOR_X, BY - 60.0), 30)
				say("A porta está no seu lugar, ao lado da Arca!", 3.5)
		"window":
			if press:
				carry = ""
				window_done = true
				hammer_q = 5
				hammer_t = 0.1
				_burst(Vector2(LADDER_X, ROOF_BOT), 30)

func _update_world(delta: float) -> void:
	mt = maxf(0.0, mt - delta)
	act_press = maxf(0.0, act_press - delta * 5.0)
	lost_t = maxf(0.0, lost_t - delta * 1.5)
	build_pop = maxf(0.0, build_pop - delta * 0.8)
	if hammer_q > 0:
		hammer_t -= delta
		if hammer_t <= 0.0:
			hammer_t = 0.16
			hammer_q -= 1
			Game.sfx("hammer", randf_range(0.9, 1.15))
	for tr in trees:
		tr["shake"] = maxf(0.0, float(tr["shake"]) - delta)
		var f: float = tr["fall"]
		if f > 0.0 and f < 1.0:
			f = minf(1.0, f + delta * (0.6 + f * 2.2))   # cai cada vez mais depressa
			tr["fall"] = f
			if f >= 1.0:
				var lx: float = float(tr["x"]) + float(tr["dir"]) * 70.0
				logs.append({"x": clampf(lx, 60.0, PILE_X - 200.0)})
				_chips(Vector2(lx, GY - 10.0), 16)
				Game.sfx("chop", 0.6)
	for m in mockers:
		m["x"] = float(m["bx"]) + sin(t * 0.35 + float(m["ph"])) * 60.0
	for k in range(parts.size() - 1, -1, -1):
		var p: Dictionary = parts[k]
		var v: Vector2 = p["v"]
		v.y += float(p["g"]) * delta
		p["v"] = v
		p["p"] = Vector2(p["p"]) + v * delta
		p["l"] = float(p["l"]) - delta * 1.1
		if p["l"] <= 0.0:
			parts.remove_at(k)
	for k in range(floaters.size() - 1, -1, -1):
		var f2: Dictionary = floaters[k]
		f2["p"] = Vector2(f2["p"]) + Vector2(0, -40.0 * delta)
		f2["l"] = float(f2["l"]) - delta
		if f2["l"] <= 0.0:
			floaters.remove_at(k)

func _burst(c: Vector2, n: int, fixed := Color(0, 0, 0, 0)) -> void:
	for i in n:
		var a := randf() * TAU
		var sp := randf_range(80.0, 260.0)
		var col: Color = fixed if fixed.a > 0.0 else STAR_COLS[randi() % 5]
		parts.append({"p": c, "v": Vector2(cos(a), sin(a) - 0.6) * sp, "l": 1.0, "c": col, "s": randf_range(4.0, 8.0), "g": 500.0, "star": true})

func _chips(c: Vector2, n: int) -> void:
	for i in n:
		var a := randf_range(PI * 1.1, PI * 1.9)
		parts.append({"p": c, "v": Vector2(cos(a), sin(a)) * randf_range(120.0, 280.0), "l": 0.9, "c": Color("d9a56a").lerp(Color("8a5a2b"), randf()), "s": randf_range(2.5, 4.5), "g": 900.0})

# ---------- geometria da Arca ----------
func _part_x() -> float:
	return clampf(lerpf(AX0, AX1, (wood - 0.5) / WOOD_GOAL), AX0 + 100.0, AX1 - 100.0)

func _section_x0(i: int) -> float:
	return AX0 + (AX1 - AX0) * i / SECTIONS

func _section_cx(i: int) -> float:
	return _section_x0(i) + (AX1 - AX0) / SECTIONS * 0.5

func _section_at(x: float) -> int:
	if x < AX0 - 40.0 or x > AX1 + 40.0:
		return -1
	return clampi(int((x - AX0) / ((AX1 - AX0) / SECTIONS)), 0, SECTIONS - 1)

# x do casco ao nível do fundo (a proa e a popa inclinam)
func _hull_poly(x0: float, x1: float, ytop: float, ybot: float) -> PackedVector2Array:
	var bl := maxf(x0, AX0 + RAKE)
	var br := minf(x1, AX1 - RAKE)
	var tl := x0
	var tr := x1
	# nos topos inclinados, interpola entre o topo (AX0) e o fundo (AX0+RAKE)
	var u_top := (ytop - WALL_TOP) / (BY - WALL_TOP)
	var u_bot := (ybot - WALL_TOP) / (BY - WALL_TOP)
	tl = maxf(x0, AX0 + RAKE * u_top)
	tr = minf(x1, AX1 - RAKE * u_top)
	bl = maxf(x0, AX0 + RAKE * u_bot)
	br = minf(x1, AX1 - RAKE * u_bot)
	return PackedVector2Array([Vector2(tl, ytop), Vector2(tr, ytop), Vector2(br, ybot), Vector2(bl, ybot)])

func _h(n: int) -> float:
	return fposmod(sin(float(n) * 12.9898) * 43758.5453, 1.0)

func _tex(path: String) -> Texture2D:
	if not tex_cache.has(path):
		tex_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return tex_cache[path]

func fmt(sec: float) -> String:
	var n := int(sec)
	return "%d:%02d" % [n / 60, n % 60]

# =====================================================================
# DESENHO
# =====================================================================
func _world_xf() -> Transform2D:
	return Transform2D(0.0, Vector2(zoom, zoom), 0.0, Vector2(view_w * 0.5 - cam_c * zoom, GY + off_y - GY * zoom))

func _draw() -> void:
	_draw_sky()
	_draw_far()
	var wxf := _world_xf()
	draw_set_transform_matrix(wxf)
	_draw_ground()
	_draw_site()
	_draw_ark()
	_draw_trees()
	for l in logs:
		_draw_log(Transform2D(0.0, Vector2(float(l["x"]), GY - 2.0)))
	_draw_scaffold()
	for st in stones:
		var sc := Vector2(float(st["x"]), GY - STONE_R)
		_ell(Vector2(sc.x, GY), STONE_R, 3.0, Color(0, 0, 0, 0.25))
		draw_circle(sc, STONE_R, Color("8d8a86"), true, -1.0, true)
		var rv := Vector2(cos(float(st["rot"])), sin(float(st["rot"]))) * STONE_R * 0.55
		draw_circle(sc + rv, STONE_R * 0.32, Color("6d6a66"), true, -1.0, true)
		draw_circle(sc - rv * 0.6 + Vector2(-3, -4), STONE_R * 0.25, Color("b4b1ac"), true, -1.0, true)
		draw_arc(sc, STONE_R, 0.0, TAU, 20, Color("4a4744"), 2.0, true)
	for m in mockers:
		_draw_mocker(m, wxf)
	_draw_noe(wxf)
	_draw_hints(wxf)
	for p in parts:
		var a: float = clampf(p["l"], 0.0, 1.0)
		var col: Color = p["c"]
		col.a = a
		if p.has("star"):
			_star(p["p"], float(p["s"]) * (0.5 + a * 0.5), col)
		else:
			draw_rect(Rect2(Vector2(p["p"]) - Vector2(2, 2), Vector2(p["s"], p["s"] * 0.6)), col)
	for f in floaters:
		var fa: float = clampf(f["l"], 0.0, 1.0)
		var fp: Vector2 = f["p"]
		_out(fp + Vector2(-200, 0), f["txt"], 22, Color(1.0, 0.85, 0.25, fa), 400.0, HORIZONTAL_ALIGNMENT_CENTER, fa)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if state == "done" or state == "win":
		_draw_final()
	_draw_hud()
	_draw_action_button()

# ---- céu de antes do dilúvio (sem arco-íris: esse só vem depois, Gén 9:13) ----
func _draw_sky() -> void:
	var top := Color("3d93e8")
	var bot := Color("cdeeff")
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(view_w, 0), Vector2(view_w, view_h), Vector2(0, view_h)]), PackedColorArray([top, top, bot, bot]))
	var sp := Vector2(view_w - 170.0, 110.0)
	for r in [130.0, 86.0, 58.0]:
		draw_circle(sp, r, Color(1, 0.93, 0.6, 0.10), true, -1.0, true)
	draw_circle(sp, 40.0, Color(1.0, 0.95, 0.65), true, -1.0, true)
	draw_circle(sp, 34.0, Color(1.0, 0.86, 0.4), true, -1.0, true)
	for k in 6:
		var cx := fposmod(t * (6.0 + k * 2.0) - cam_c * 0.04 + k * 260.0, view_w + 260.0) - 130.0
		var cy := 60.0 + (k % 3) * 38.0
		for o in [Vector2(-30, 14), Vector2(0, 16), Vector2(30, 14)]:
			draw_circle(Vector2(cx, cy) + o, 22.0, Color(0.8, 0.87, 0.96, 0.9), true, -1.0, true)
		for o in [Vector2(-30, 6), Vector2(-8, -10), Vector2(18, -6), Vector2(34, 6)]:
			draw_circle(Vector2(cx, cy) + o, 22.0, Color(1, 1, 1, 0.95), true, -1.0, true)

# montanhas e colinas ao longe (parallax)
func _draw_far() -> void:
	var gy := GY + off_y
	for layer in 3:
		var f: float = [0.08, 0.2, 0.4][layer]
		var col: Color = [Color("9db3e0"), Color("8fc77a"), Color("6fb35a")][layer]
		var base: float = gy - [70.0, 40.0, 14.0][layer]
		var amp: float = [120.0, 50.0, 26.0][layer]
		var x0 := (cam_c - view_w * 0.5) * f
		var pts := PackedVector2Array()
		var x := -20.0
		while x <= view_w + 40.0:
			var wx := x + x0
			var y := base - absf(sin(wx * 0.0021 + layer)) * amp - sin(wx * 0.009) * amp * 0.15
			pts.append(Vector2(x, y))
			x += 20.0
		pts.append(Vector2(view_w + 40.0, view_h))
		pts.append(Vector2(-20.0, view_h))
		draw_colored_polygon(pts, col)
		if layer == 2:
			# ciprestes ao longe
			var k0 := int(x0 / 70.0) - 1
			for k in range(k0, k0 + int(view_w / 70.0) + 3):
				var tx := k * 70.0 + _h(k) * 40.0 - x0
				var th := 40.0 + _h(k + 7) * 40.0
				var ty := base - absf(sin((tx + x0) * 0.0021 + layer)) * amp + 6.0
				draw_colored_polygon(PackedVector2Array([Vector2(tx - th * 0.16, ty), Vector2(tx, ty - th), Vector2(tx + th * 0.16, ty)]), Color("3f7f3a"))

func _draw_ground() -> void:
	var x0 := cam_c - view_w * 0.5 / zoom - 60.0
	var x1 := cam_c + view_w * 0.5 / zoom + 60.0
	var deep := GY + 400.0
	draw_rect(Rect2(x0, GY, x1 - x0, deep - GY), Color("a26a38"))
	draw_rect(Rect2(x0, GY + 60.0, x1 - x0, deep), Color("8f5b2f"))
	draw_rect(Rect2(x0, GY - 2.0, x1 - x0, 16.0), Color("6fbf3f"))
	draw_rect(Rect2(x0, GY - 2.0, x1 - x0, 3.0), Color("a8e06c"))
	var x := floorf(x0 / 22.0) * 22.0
	while x < x1:
		var hh := 4.0 + _h(int(x)) * 7.0
		draw_line(Vector2(x, GY), Vector2(x + 3.0 + sin(t * 2.0 + x) * 1.5, GY - hh), Color("5aa84a"), 2.0, true)
		x += 22.0
	# terra batida e aparas de madeira no estaleiro
	draw_rect(Rect2(BENCH_X - 120.0, GY - 1.0, AX1 - BENCH_X + 240.0, 10.0), Color("b9894f"))
	var sx := maxf(x0, BENCH_X - 100.0)
	while sx < minf(x1, AX1 + 100.0):
		draw_line(Vector2(sx, GY + 3.0), Vector2(sx + 7.0, GY + 1.0), Color("e8c48a"), 2.0)
		sx += 19.0 + _h(int(sx)) * 25.0

# ---- bancada, pote de betume, quadro com as medidas, pilha de tábuas ----
func _draw_site() -> void:
	# quadro com as medidas da Arca (Génesis 6:15)
	var bx := BOARD_X
	draw_rect(Rect2(bx - 66, GY - 120, 8, 120), Color("6b3f1c"))
	draw_rect(Rect2(bx + 58, GY - 120, 8, 120), Color("6b3f1c"))
	draw_style_box(UiKit.sb(Color("c8955a"), 6, Color("5a3216"), 3), Rect2(bx - 78, GY - 190, 156, 84))
	draw_line(Vector2(bx - 56, GY - 140), Vector2(bx + 56, GY - 140), Color("3a2210"), 3.0)
	draw_line(Vector2(bx - 56, GY - 140), Vector2(bx - 50, GY - 128), Color("3a2210"), 3.0)
	draw_line(Vector2(bx + 56, GY - 140), Vector2(bx + 50, GY - 128), Color("3a2210"), 3.0)
	draw_line(Vector2(bx - 50, GY - 128), Vector2(bx + 50, GY - 128), Color("3a2210"), 3.0)
	draw_line(Vector2(bx - 54, GY - 146), Vector2(bx + 54, GY - 146), Color("3a2210"), 2.0)
	draw_string(font, Vector2(bx - 78, GY - 166), "300 × 50 × 30", HORIZONTAL_ALIGNMENT_CENTER, 156, 17, Color("3a2210"))
	draw_string(font, Vector2(bx - 78, GY - 112), "côvados · Gén 6:15", HORIZONTAL_ALIGNMENT_CENTER, 156, 12, Color("3a2210"))
	# bancada de madeira com a porta e a janela por fazer
	var bb := BENCH_X
	draw_rect(Rect2(bb - 70, GY - 52, 140, 12), Color("8a5226"))
	draw_rect(Rect2(bb - 70, GY - 52, 140, 3), Color("b77a40"))
	for lx in [bb - 62.0, bb + 54.0]:
		draw_rect(Rect2(lx, GY - 40, 8, 40), Color("6b3f1c"))
	if not door_done and carry != "door":
		_draw_door_piece(Transform2D(0.12, Vector2(bb - 30, GY - 52)))
	if not window_done and carry != "window":
		_draw_window_piece(Transform2D(0.0, Vector2(bb + 34, GY - 54)))
	# maço e machado pousados
	draw_line(Vector2(bb + 6, GY - 58), Vector2(bb + 34, GY - 70), Color("6b3f1c"), 4.0)
	draw_rect(Rect2(bb + 30, GY - 80, 14, 18), Color("8a5226"))
	# pote de betume ao lume (fogueira de lenha, sem metal)
	var px := POT_X
	for k in 5:
		var fl := sin(t * 12.0 + k * 1.7) * 4.0
		var fx := px - 24.0 + k * 12.0
		draw_colored_polygon(PackedVector2Array([Vector2(fx - 7, GY - 4), Vector2(fx + fl * 0.4, GY - 26 - absf(fl) * 2.0), Vector2(fx + 7, GY - 4)]), Color("ff9a2a"))
		draw_colored_polygon(PackedVector2Array([Vector2(fx - 4, GY - 4), Vector2(fx + fl * 0.3, GY - 16 - absf(fl)), Vector2(fx + 4, GY - 4)]), Color("ffe14a"))
	for k in 3:
		draw_line(Vector2(px - 34 + k * 8, GY), Vector2(px + 10 + k * 10, GY - 10), Color("5a3216"), 5.0)
	var pot := PackedVector2Array()
	for i in 13:
		var a := PI * i / 12.0
		pot.append(Vector2(px + cos(a) * 34.0, GY - 50.0 + sin(a) * 30.0))
	pot.append(Vector2(px - 30, GY - 62))
	pot.append(Vector2(px + 30, GY - 62))
	pot.reverse()
	draw_colored_polygon(pot, Color("b0643a"))
	draw_rect(Rect2(px - 34, GY - 66, 68, 8), Color("8c4a28"))
	_ell(Vector2(px, GY - 63), 28.0, 5.0, Color("1d140d"))
	for k in 3:
		var bp := fposmod(t * 0.9 + k * 0.33, 1.0)
		draw_circle(Vector2(px - 14 + k * 14, GY - 64 - bp * 8.0), 3.0 * (1.0 - bp), Color("3a2a1e"), true, -1.0, true)
	for k in 3:
		var sp := fposmod(t * 0.4 + k * 0.33, 1.0)
		draw_circle(Vector2(px - 8 + k * 9 + sin(t + k) * 6.0, GY - 76 - sp * 60.0), 6.0 + sp * 10.0, Color(0.6, 0.6, 0.6, 0.35 * (1.0 - sp)), true, -1.0, true)
	if phase() == 1 and carry != "pitch":
		_draw_bucket(Transform2D(0.0, Vector2(px + 52, GY)))
	# pilha de tábuas (estaleiro)
	var n := mini(wood, 6) if wood < WOOD_GOAL else 2
	for k in n:
		var yy := GY - 10.0 - k * 10.0
		draw_rect(Rect2(PILE_X - 60 + (k % 2) * 6, yy, 120, 9), Color("c58a4e").darkened(0.08 * (k % 2)))
		draw_rect(Rect2(PILE_X - 60 + (k % 2) * 6, yy, 120, 2), Color("e0b27a"))
	draw_rect(Rect2(PILE_X - 52, GY - 6, 8, 6), Color("6b3f1c"))
	draw_rect(Rect2(PILE_X + 44, GY - 6, 8, 6), Color("6b3f1c"))

func _ell(c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 18:
		var a := i / 18.0 * TAU
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)

func _star(p: Vector2, s: float, col: Color) -> void:
	var r := s * 0.35
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -s), p + Vector2(r, -r), p + Vector2(s, 0), p + Vector2(r, r), p + Vector2(0, s), p + Vector2(-r, r), p + Vector2(-s, 0), p + Vector2(-r, -r)]), col)

# ---- a Arca, parte a parte ----
func _draw_ark() -> void:
	var L := AX0
	var R := AX1
	var ghost_a := 0.18 + 0.12 * sin(t * 4.0)
	# estacas a marcar o contorno no chão + contorno fantasma da Arca acabada
	if wood < WOOD_GOAL:
		var g := _hull_poly(L, R, WALL_TOP, BY)
		g.append(g[0])
		draw_polyline(g, Color(1, 1, 1, 0.22), 2.0)
		draw_line(Vector2(L - 10, ROOF_TOP), Vector2(R + 10, ROOF_TOP), Color(1, 1, 1, 0.15), 2.0)
	# cavaletes de madeira (o casco assenta neles)
	var x := L + 60.0
	while x < R - 40.0:
		draw_colored_polygon(PackedVector2Array([Vector2(x - 22, GY), Vector2(x - 6, BY), Vector2(x + 6, BY), Vector2(x + 22, GY)]), Color("7a4a24"))
		draw_line(Vector2(x - 16, GY - 10), Vector2(x + 16, GY - 10), Color("5a3216"), 3.0)
		x += 240.0
	if wood >= 1:
		# fundo interior (parede do outro lado, vista por entre as cavernas)
		var floors := mini(wood - 3, 3)
		for d in floors:
			var y0: float = DECKS[d]
			var y1: float = WALL_TOP if d == 2 else float(DECKS[d + 1])
			draw_colored_polygon(_hull_poly(L, R, y1, y0), Color("6e4524"))
			var yy := y1 + 12.0
			while yy < y0:
				draw_line(Vector2(L + 20, yy), Vector2(R - 20, yy), Color("5d3a1d"), 1.5)
				yy += 12.0
		# quilha
		draw_rect(Rect2(L + RAKE, BY - 12.0, R - L - RAKE * 2.0, 14.0), Color("5a3216"))
		draw_rect(Rect2(L + RAKE, BY - 12.0, R - L - RAKE * 2.0, 3.0), Color("8a5a2b"))
	# cavernas (costelas)
	if wood >= 2:
		var xe := (L + R) * 0.5 if wood == 2 else R
		var rx := L
		while rx <= xe + 0.1:
			var top := Vector2(rx, WALL_TOP)
			var bot := Vector2(clampf(rx, L + RAKE, R - RAKE), BY)
			draw_line(top, bot, Color("8a5a2b"), 8.0)
			draw_line(top + Vector2(-2, 0), bot + Vector2(-2, 0), Color("b07a45"), 2.0)
			rx += 80.0
		if wood >= 3:
			draw_rect(Rect2(L - 4.0, WALL_TOP - 4.0, R - L + 8.0, 10.0), Color("7a4a24"))
	# andares e compartimentos
	for d in range(3):
		if wood >= 4 + d:
			var y0: float = DECKS[d]
			var y1: float = WALL_TOP if d == 2 else float(DECKS[d + 1])
			var fl := _hull_poly(L, R, y0 - 6.0, y0 + 2.0)
			draw_colored_polygon(fl, Color("a86a35"))
			var cx := L + 120.0
			while cx < R - 80.0:
				draw_rect(Rect2(cx - 3.0, y1 + 4.0, 6.0, y0 - y1 - 8.0), Color("94602f"))
				cx += 150.0
			# rampas entre andares (para os animais subirem)
			var rp := L + 300.0 + d * 600.0
			if d < 2:
				draw_line(Vector2(rp, y0 - 4.0), Vector2(rp + 110.0, float(DECKS[d + 1]) + 2.0), Color("c08a52"), 6.0)
	# tábuas do casco (por fora), com cavilhas de madeira
	if wood >= 7:
		var ymid := BY - 110.0
		_planks(_hull_poly(L, R, ymid, BY), ymid, BY)
		if wood >= 8:
			_planks(_hull_poly(L, R, WALL_TOP, ymid), WALL_TOP, ymid)
			# cobertura (telhado) assente em prumos: o vão por baixo é a janela
			if not window_done:
				var px2 := L + 20.0
				while px2 < R - 10.0:
					draw_rect(Rect2(px2, ROOF_BOT, 5.0, WALL_TOP - ROOF_BOT), Color("7a4a24"))
					px2 += 120.0
			draw_colored_polygon(PackedVector2Array([Vector2(L - 14, ROOF_BOT), Vector2(R + 14, ROOF_BOT), Vector2(R - 30, ROOF_TOP), Vector2(L + 30, ROOF_TOP)]), Color("8a5226"))
			draw_line(Vector2(L - 14, ROOF_BOT), Vector2(R + 14, ROOF_BOT), Color("5a3216"), 3.0)
			var rr := L + 40.0
			while rr < R - 30.0:
				draw_line(Vector2(rr, ROOF_BOT - 1.0), Vector2(rr + 8.0, ROOF_TOP + 1.0), Color("6b3f1c"), 2.0)
				rr += 36.0
	# betume (cobre a parte de cima para baixo à medida que se pinta)
	for i in SECTIONS:
		var c: float = coat[i]
		if c <= 0.0:
			continue
		var x0 := _section_x0(i)
		var x1 := x0 + (R - L) / SECTIONS
		var yb := lerpf(WALL_TOP, BY, c)
		draw_colored_polygon(_hull_poly(x0, x1, WALL_TOP, yb), Color(0.16, 0.11, 0.07, 0.92))
		var gy2 := WALL_TOP + 16.0
		while gy2 < yb - 4.0:
			draw_line(Vector2(x0 + 14.0, gy2), Vector2(x1 - 14.0, gy2), Color(0.45, 0.36, 0.28, 0.35), 1.5)
			gy2 += 15.0
		draw_line(Vector2(x0 + 30.0, WALL_TOP + 20.0), Vector2(x1 - 60.0, WALL_TOP + 26.0), Color(1, 1, 1, 0.18), 3.0)  # brilho
		if c < 1.0:
			for k in 6:
				var dx := x0 + 30.0 + k * (x1 - x0 - 60.0) / 5.0
				draw_line(Vector2(dx, yb), Vector2(dx, yb + 5.0 + sin(t * 3.0 + k) * 3.0), Color(0.16, 0.11, 0.07, 0.9), 3.0)
	# porta ao lado (Gén 6:16) e rampa
	var dr := Rect2(DOOR_X - 30.0, DECKS[0] - 66.0, 60.0, 66.0)
	if wood >= 7:
		if door_done:
			draw_rect(dr, Color("2a1a0e"))
			draw_rect(Rect2(dr.position.x + 6, dr.position.y + 6, dr.size.x - 12, dr.size.y - 6), Color(1.0, 0.8, 0.45, 0.25))
			_draw_door_piece(Transform2D(0.0, Vector2(dr.end.x + 34.0, dr.end.y)))
			draw_colored_polygon(PackedVector2Array([Vector2(dr.position.x, dr.end.y), Vector2(dr.end.x, dr.end.y), Vector2(dr.end.x - 40.0, GY), Vector2(dr.position.x - 150.0, GY)]), Color("a86a35"))
			var kk := 0
			while kk < 8:
				var u := (kk + 0.5) / 8.0
				var a := Vector2(dr.position.x, dr.end.y).lerp(Vector2(dr.position.x - 150.0, GY), u)
				var b := Vector2(dr.end.x, dr.end.y).lerp(Vector2(dr.end.x - 40.0, GY), u)
				draw_line(a, b, Color("7a4a24"), 2.0)
				kk += 1
		elif phase() == 2:
			draw_rect(dr, Color(1, 1, 1, ghost_a), false, 3.0)
	# janela a um côvado do topo
	if window_done:
		draw_rect(Rect2(L + 10.0, ROOF_BOT, R - L - 20.0, WALL_TOP - ROOF_BOT), Color("2a1a0e"))
		draw_rect(Rect2(L + 10.0, ROOF_BOT + 2.0, R - L - 20.0, WALL_TOP - ROOF_BOT - 4.0), Color(1.0, 0.85, 0.5, 0.35))
		var wx := L + 20.0
		while wx < R - 10.0:
			draw_rect(Rect2(wx, ROOF_BOT, 4.0, WALL_TOP - ROOF_BOT), Color("6b3f1c"))
			wx += 22.0
	# parte que vem a seguir: contorno a piscar
	if state == "play" and wood < WOOD_GOAL:
		_draw_ghost(ghost_a)
	if build_pop > 0.0 and wood > 0:
		draw_circle(Vector2(_part_x(), BY - 120.0), 160.0 * (1.0 - build_pop) + 40.0, Color(1, 0.95, 0.6, 0.25 * build_pop), true, -1.0, true)

func _planks(poly: PackedVector2Array, ytop: float, ybot: float) -> void:
	draw_colored_polygon(poly, Color("b8783f"))
	var y := ytop + 13.0
	var row := 0
	while y < ybot - 2.0:
		var p := _hull_poly(AX0, AX1, y, y + 1.0)
		draw_line(p[3], p[2], Color("8a5226"), 2.0)
		var off := 0.0 if row % 2 == 0 else 60.0
		var sx := AX0 + 40.0 + off
		while sx < AX1 - 40.0:
			draw_line(Vector2(sx, y - 12.0), Vector2(sx, y), Color("9a6232"), 1.5)
			draw_circle(Vector2(sx + 8.0, y - 6.0), 1.8, Color("6b3f1c"))  # cavilha de madeira
			sx += 120.0
		y += 13.0
		row += 1
	var o := poly.duplicate()
	o.append(poly[0])
	draw_polyline(o, Color("4a2a12"), 3.0)

func _draw_ghost(a: float) -> void:
	var col := Color(1, 1, 0.75, a + 0.15)
	var L := AX0
	var R := AX1
	match wood:
		0: draw_rect(Rect2(L + RAKE, BY - 12.0, R - L - RAKE * 2.0, 14.0), col, false, 3.0)
		1, 2:
			var xs := L if wood == 1 else (L + R) * 0.5 + 40.0
			var xe := (L + R) * 0.5 if wood == 1 else R
			var rx := xs
			while rx <= xe:
				draw_line(Vector2(rx, WALL_TOP), Vector2(clampf(rx, L + RAKE, R - RAKE), BY), col, 3.0)
				rx += 160.0
		3, 4, 5:
			var y0: float = DECKS[wood - 3]
			var p := _hull_poly(L, R, y0 - 6.0, y0 + 2.0)
			p.append(p[0])
			draw_polyline(p, col, 3.0)
		6, 7:
			var p2 := _hull_poly(L, R, BY - 110.0 if wood == 6 else WALL_TOP, BY if wood == 6 else BY - 110.0)
			p2.append(p2[0])
			draw_polyline(p2, col, 3.0)

# andaimes de madeira amarrados com cordas (saem no fim)
func _draw_scaffold() -> void:
	if wood < 2:
		return
	var a := 1.0 - clampf(done_t / 1.5, 0.0, 1.0) if state != "play" else 1.0
	if a <= 0.0:
		return
	var pole := Color(0.48, 0.3, 0.15, a)
	var plank := Color(0.66, 0.44, 0.24, a)
	var rope := Color(0.85, 0.75, 0.55, a)
	var x := AX0 + 180.0
	while x < AX1 - 100.0:
		draw_line(Vector2(x, GY), Vector2(x, WALL_TOP - 30.0), pole, 6.0)
		draw_line(Vector2(x + 150, GY), Vector2(x + 150, WALL_TOP - 30.0), pole, 6.0)
		draw_line(Vector2(x, GY - 40), Vector2(x + 150, WALL_TOP + 40), pole, 4.0)
		for yy in [BY - 100.0, WALL_TOP + 6.0]:
			draw_rect(Rect2(x - 10, yy, 170, 7), plank)
			draw_line(Vector2(x - 4, yy - 3), Vector2(x + 4, yy + 9), rope, 2.0)
			draw_line(Vector2(x + 146, yy - 3), Vector2(x + 154, yy + 9), rope, 2.0)
		x += 600.0
	# escada para a janela
	if wood >= WOOD_GOAL and not window_done:
		var lx := LADDER_X
		draw_line(Vector2(lx - 40, GY), Vector2(lx - 8, ROOF_BOT - 6), pole, 5.0)
		draw_line(Vector2(lx + 4, GY), Vector2(lx + 36, ROOF_BOT - 6), pole, 5.0)
		var k := 0
		while k < 16:
			var u := (k + 0.5) / 16.0
			var p1 := Vector2(lx - 40, GY).lerp(Vector2(lx - 8, ROOF_BOT - 6), u)
			var p2 := Vector2(lx + 4, GY).lerp(Vector2(lx + 36, ROOF_BOT - 6), u)
			draw_line(p1, p2, plank, 3.0)
			k += 1
		if phase() == 2 and door_done:
			draw_rect(Rect2(AX0 + 10.0, ROOF_BOT, AX1 - AX0 - 20.0, WALL_TOP - ROOF_BOT), Color(1, 1, 0.75, 0.2 + 0.15 * sin(t * 4.0)), false, 3.0)

# ---- árvores de gofer (ciprestes) ----
func _draw_trees() -> void:
	for i in trees.size():
		var tr: Dictionary = trees[i]
		var x: float = tr["x"]
		var h: float = tr["h"]
		var hp: int = tr["hp"]
		var f: float = tr["fall"]
		# toco
		draw_rect(Rect2(x - 10, GY - 26, 20, 26), Color("7a4a24"))
		_ell(Vector2(x, GY - 26), 10.0, 3.5, Color("d9a56a") if hp <= 0 else Color("7a4a24"))
		if f >= 1.0:
			continue
		# aviso: onde a árvore vai cair (chão a vermelho)
		if f > 0.0:
			var za := float(tr["x"]) + float(tr["dir"]) * 40.0
			var zb := float(tr["x"]) + float(tr["dir"]) * h * 0.9
			var zr := Rect2(minf(za, zb), GY - 4.0, absf(zb - za), 10.0)
			draw_rect(zr, Color(1, 0.2, 0.15, 0.35 + 0.25 * sin(t * 20.0)))
			_label(Vector2((za + zb) * 0.5, GY - 40.0), "Cuidado!", Color("ff8a7a"))
		var ang := float(tr["dir"]) * (PI * 0.5) * f * f
		var sh := sin(t * 60.0) * 0.03 * float(tr["shake"]) / 0.3
		draw_set_transform_matrix(_world_xf() * Transform2D(ang + sh, Vector2(x, GY - 20.0)))
		draw_rect(Rect2(-8, -h * 0.4, 16, h * 0.4), Color("7a4a24"))
		draw_rect(Rect2(-8, -h * 0.4, 5, h * 0.4), Color("8f5a2c"))
		var green := Color("2f7a35")
		draw_colored_polygon(PackedVector2Array([Vector2(-h * 0.17, -h * 0.25), Vector2(-h * 0.13, -h * 0.65), Vector2(0, -h), Vector2(h * 0.13, -h * 0.65), Vector2(h * 0.17, -h * 0.25), Vector2(0, -h * 0.18)]), green)
		draw_colored_polygon(PackedVector2Array([Vector2(-h * 0.05, -h * 0.3), Vector2(-h * 0.06, -h * 0.7), Vector2(0, -h * 0.95), Vector2(h * 0.02, -h * 0.6)]), green.lightened(0.15))
		for k in 4:
			var yy := -h * (0.35 + k * 0.15)
			draw_line(Vector2(-h * 0.12 + k * 3.0, yy), Vector2(h * 0.1 - k * 3.0, yy - 10.0), green.darkened(0.25), 2.0)
		# marcas do machado
		if hp < 3:
			for k in 3 - hp:
				draw_line(Vector2(-8, -30 - k * 6.0), Vector2(0, -26 - k * 6.0), Color("e0b27a"), 3.0)
		draw_set_transform_matrix(_world_xf())

func _draw_log(xf: Transform2D) -> void:
	draw_set_transform_matrix(_world_xf() * xf)
	draw_rect(Rect2(-46, -18, 92, 18), Color("8f5a2c"))
	draw_rect(Rect2(-46, -18, 92, 5), Color("a86f3a"))
	draw_line(Vector2(-30, -8), Vector2(10, -8), Color("6b3f1c"), 2.0)
	_ell(Vector2(46, -9), 5.0, 9.0, Color("e0b27a"))
	_ell(Vector2(46, -9), 2.0, 4.0, Color("b07a45"))
	_ell(Vector2(-46, -9), 5.0, 9.0, Color("d9a56a"))
	draw_set_transform_matrix(_world_xf())

func _draw_bucket(xf: Transform2D) -> void:
	draw_set_transform_matrix(_world_xf() * xf)
	draw_colored_polygon(PackedVector2Array([Vector2(-14, -28), Vector2(14, -28), Vector2(11, 0), Vector2(-11, 0)]), Color("b0643a"))
	_ell(Vector2(0, -28), 14.0, 4.0, Color("1d140d"))
	draw_arc(Vector2(0, -28), 15.0, PI, TAU, 12, Color("6b3f1c"), 2.0)
	draw_set_transform_matrix(_world_xf())

func _draw_door_piece(xf: Transform2D) -> void:
	draw_set_transform_matrix(_world_xf() * xf)
	draw_rect(Rect2(-26, -64, 52, 64), Color("a86a35"))
	for k in 4:
		draw_line(Vector2(-26 + k * 13, -64), Vector2(-26 + k * 13, 0), Color("7a4a24"), 2.0)
	draw_rect(Rect2(-26, -50, 52, 6), Color("7a4a24"))
	draw_rect(Rect2(-26, -18, 52, 6), Color("7a4a24"))
	draw_rect(Rect2(-26, -64, 52, 64), Color("4a2a12"), false, 2.0)
	draw_set_transform_matrix(_world_xf())

func _draw_window_piece(xf: Transform2D) -> void:
	draw_set_transform_matrix(_world_xf() * xf)
	draw_rect(Rect2(-34, -18, 68, 18), Color("7a4a24"))
	for k in 6:
		draw_rect(Rect2(-30 + k * 12, -16, 4, 14), Color("c08a52"))
	draw_rect(Rect2(-34, -18, 68, 18), Color("4a2a12"), false, 2.0)
	draw_set_transform_matrix(_world_xf())

# ---- zombadores (não fazem mal: só riem) ----
func _draw_mocker(m: Dictionary, wxf: Transform2D) -> void:
	var ex: float = m["x"]
	var ph: float = m["ph"]
	var moving := absf(cos(t * 0.35 + ph)) > 0.25
	var walk_dir := signf(cos(t * 0.35 + ph))
	var fl := walk_dir if moving else (1.0 if pos.x >= ex else -1.0)
	_ell(Vector2(ex, GY), 20.0, 4.0, Color(0, 0, 0, 0.25))
	var xf := wxf * Transform2D(0.0, Vector2(fl, 1.0), 0.0, Vector2(ex, GY))
	CharacterArt.draw_person(self, xf, 92.0, t, int(m["look"]), {"moving": moving, "walk": t * 8.0 + ph, "ph": ph})
	draw_set_transform_matrix(wxf)
	var cyc := fposmod(t * 0.4 + ph, 3.4)
	if cyc < 1.9 and state != "win":
		var a := clampf(minf(cyc * 6.0, (1.9 - cyc) * 6.0), 0.0, 1.0)
		var line: String = MOCKS[int((t * 0.4 + ph) / 3.4 + ph * 7.0) % MOCKS.size()]
		_bubble(Vector2(ex, GY - 140.0 + sin(t * 3.0 + ph) * 3.0), line, a, Color(0.75, 0.18, 0.1) if line.begins_with("H") else Color(0.25, 0.14, 0.05))

func _bubble(p: Vector2, line: String, a: float, tc: Color) -> void:
	var fs := 15
	var tw := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 24.0
	var br := Rect2(p.x - tw * 0.5, p.y, tw, 30.0)
	draw_style_box(UiKit.sb(Color(1, 1, 1, 0.95 * a), 14, Color(0.25, 0.14, 0.05, a), 2), br)
	draw_colored_polygon(PackedVector2Array([Vector2(p.x - 8.0, br.end.y - 1.0), Vector2(p.x + 8.0, br.end.y - 1.0), Vector2(p.x, br.end.y + 10.0)]), Color(1, 1, 1, 0.95 * a))
	draw_string(font, Vector2(br.position.x, br.position.y + 21.0), line, HORIZONTAL_ALIGNMENT_CENTER, tw, fs, Color(tc.r, tc.g, tc.b, a))

# ---- Noé ----
func _draw_noe(wxf: Transform2D) -> void:
	_ell(Vector2(pos.x, GY), 16.0, 4.0, Color(0, 0, 0, 0.3))
	draw_circle(pos + Vector2(0, -40), 70.0, Color(1, 0.85, 0.5, 0.08))
	var xf := wxf * Transform2D(0.0, Vector2(face, 1.0), 0.0, pos)
	var nop := noe_anim.opts()
	if hurt_t > 0.0 and int(t * 14.0) % 2 == 0:
		nop["mod"] = Color(1, 0.45, 0.45, 0.5)
	CharacterArt.draw_noe(self, xf, NOE_DRAW_H, t, nop)
	draw_set_transform_matrix(wxf)
	# o que leva nas mãos (por cima da cabeça)
	var palm := CharacterArt.noe_palm(NOE_DRAW_H)
	palm.x *= face
	var hp := pos + palm + Vector2(0, 6.0)
	match carry:
		"log": _draw_log(Transform2D(sin(t * 6.0) * 0.03 * absf(vel.x) / 300.0, hp + Vector2(0, 4)))
		"pitch": _draw_bucket(Transform2D(0.0, hp + Vector2(0, 6)))
		"door": _draw_door_piece(Transform2D(PI * 0.5, hp + Vector2(-32, 8)))
		"window": _draw_window_piece(Transform2D(0.0, hp + Vector2(0, 4)))
	# machado (golpe) ou pincel do betume
	if swing_t > 0.0:
		var u := 1.0 - swing_t / (0.42 if swing_kind == "chop" else 0.3)
		var e := u * u * (3.0 - 2.0 * u)
		var hand := pos + Vector2(face * 20.0, -58.0)
		if swing_kind == "chop":
			var ang := lerpf(-2.4, 0.35, e)
			var dirv := Vector2(cos(ang) * face, sin(ang))
			var tip := hand + dirv * 46.0
			draw_line(hand, tip, Color("6b3f1c"), 5.0)
			var n := Vector2(-dirv.y, dirv.x)
			draw_colored_polygon(PackedVector2Array([tip - dirv * 4.0 + n * 3.0, tip + dirv * 4.0 + n * 3.0, tip + dirv * 8.0 - n * 12.0 * face, tip - dirv * 8.0 - n * 12.0 * face]), Color("b58a50"))  # lâmina de bronze
		else:
			var bp := hand + Vector2(face * (16.0 + sin(u * PI) * 10.0), -10.0 + u * 30.0)
			draw_line(hand, bp, Color("6b3f1c"), 4.0)
			draw_rect(Rect2(bp - Vector2(5, 5), Vector2(10, 10)), Color("1d140d"))
	# o Noé prega (2 Pedro 2:5)
	if preach_a > 0.0 and state == "play":
		_bubble(Vector2(pos.x, GY - 178.0), preach_msg, clampf(preach_a, 0.0, 1.0), Color("1d4f8a"))

# ---------------------------------------------------------------------
# AJUDA PARA A CRIANÇA: o que fazer agora, onde e com que botão
# ---------------------------------------------------------------------
# Passo atual (0..3) da fase em curso
func _step() -> int:
	var tg := _target()
	var k: String = tg.get("kind", "")
	match phase():
		0:
			if carry == "log":
				return 3
			if logs.size() > 0:
				return 2
			return 1 if k == "tree" else 0
		1:
			if carry != "pitch":
				return 1 if k == "pot" else 0
			return 3 if k == "section" else 2
		2:
			if carry == "":
				return 1 if k == "bench" else 0
			return 3 if (k == "door" or k == "window") else 2
	return 3

# O botão de ação: ícone, nome, se está ativo e a dica de para onde ir
func _action_info() -> Dictionary:
	var tg := _target()
	var k: String = tg.get("kind", "")
	match k:
		"tree": return {"icon": "axe", "label": "CORTAR", "on": true, "kind": k}
		"log": return {"icon": "hand", "label": "PEGAR", "on": true, "kind": k}
		"pot": return {"icon": "bucket", "label": "ENCHER", "on": true, "kind": k}
		"section": return {"icon": "brush", "label": "PINTAR", "on": true, "kind": k}
		"bench": return {"icon": "hand", "label": "PEGAR", "on": true, "kind": k}
		"door": return {"icon": "door", "label": "PÔR PORTA", "on": true, "kind": k}
		"window": return {"icon": "window", "label": "PÔR JANELA", "on": true, "kind": k}
	# nada para fazer aqui: botão apagado + dica
	match phase():
		0:
			if carry == "log":
				return {"icon": "log", "label": "LEVAR", "on": false, "hint": "Leva o tronco até à Arca →"}
			if logs.size() > 0:
				return {"icon": "hand", "label": "PEGAR", "on": false, "hint": "Anda até ao tronco"}
			return {"icon": "axe", "label": "CORTAR", "on": false, "hint": "Anda até uma árvore ←"}
		1:
			if carry != "pitch":
				return {"icon": "bucket", "label": "ENCHER", "on": false, "hint": "Anda até ao pote de betume"}
			return {"icon": "brush", "label": "PINTAR", "on": false, "hint": "Anda até uma parte clara da Arca"}
		2:
			if carry == "door":
				return {"icon": "door", "label": "PÔR PORTA", "on": false, "hint": "Leva a porta ao lado da Arca"}
			if carry == "window":
				return {"icon": "window", "label": "PÔR JANELA", "on": false, "hint": "Leva a janela até à escada"}
			return {"icon": "hand", "label": "PEGAR", "on": false, "hint": "Anda até à bancada"}
	return {"icon": "hand", "label": "", "on": false}

# Instrução em frase completa (aparece por baixo dos passos)
func _instruction() -> String:
	var tg := _target()
	var k: String = tg.get("kind", "")
	var btn := "CORTAR"
	match k:
		"tree":
			var tr: Dictionary = trees[int(tg["i"])]
			var left: int = tr["hp"]
			return "Carrega em CORTAR %d %s para a árvore cair!" % [left, "vez" if left == 1 else "vezes"]
		"log": return "Carrega em PEGAR para levantar o tronco."
		"pot": return "Carrega em ENCHER para encher o balde de betume."
		"section": return "Carrega em PINTAR (ou mantém carregado) até a barra encher."
		"bench": return "Carrega em PEGAR para levar a %s." % ("porta" if not door_done else "janela")
		"door": return "Carrega em PÔR PORTA!"
		"window": return "Carrega em PÔR JANELA!"
	match phase():
		0:
			if carry == "log":
				return "Leva o tronco até à zona amarela junto da Arca (→)."
			if logs.size() > 0:
				return "Anda até ao tronco que caiu."
			return "Anda até uma árvore (segue a seta amarela)."
		1:
			if carry != "pitch":
				return "Anda até ao pote de betume ao lume."
			return "Anda até uma parte clara da Arca para a pintar."
		2:
			if carry == "door":
				return "Leva a porta até ao contorno a piscar, ao lado da Arca."
			if carry == "window":
				return "Leva a janela até à escada (→)."
			return "Anda até à bancada de madeira."
	return btn

# setas e etiquetas no mundo
func _draw_hints(wxf: Transform2D) -> void:
	if state != "play":
		return
	var ph := phase()
	# zona de entrega dos troncos (brilha quando levas um)
	if ph == 0:
		var za := 0.25 + 0.2 * sin(t * 5.0) if carry == "log" else 0.12
		_ell(Vector2(PILE_X, GY + 4.0), 90.0, 14.0, Color(1, 0.85, 0.2, za))
		if carry == "log":
			_label(Vector2(PILE_X, GY - 96.0 + sin(t * 4.0) * 4.0), "Larga aqui!", Color("ffd23f"))
	# etiquetas por cima dos objetivos
	if ph == 0:
		for l in logs:
			_label(Vector2(float(l["x"]), GY - 46.0 + sin(t * 5.0) * 3.0), "Tronco", Color.WHITE)
		# golpes que faltam (por cima da árvore mais perto)
		var tg := _target()
		if String(tg.get("kind", "")) == "tree":
			var tr: Dictionary = trees[int(tg["i"])]
			var c := Vector2(float(tr["x"]), GY - 150.0)
			draw_style_box(UiKit.sb(Color(0.2, 0.11, 0.04, 0.85), 16, Color("c8913f"), 2), Rect2(c.x - 64, c.y - 18, 128, 36))
			for j in 3:
				var hit := j < 3 - int(tr["hp"])
				var pc := c + Vector2(-40 + j * 40, 0)
				draw_circle(pc, 12.0, Color("ffd23f") if hit else Color(1, 1, 1, 0.25), true, -1.0, true)
				if hit:
					draw_line(pc + Vector2(-6, 0), pc + Vector2(-1, 5), Color("3a2210"), 3.0)
					draw_line(pc + Vector2(-1, 5), pc + Vector2(7, -5), Color("3a2210"), 3.0)
				else:
					_icon("axe", pc, 18.0, Color(1, 1, 1, 0.7))
	elif ph == 1:
		if carry != "pitch":
			_label(Vector2(POT_X, GY - 112.0 + sin(t * 4.0) * 3.0), "Pote de betume", Color.WHITE)
		else:
			_label(Vector2(pos.x, GY - 196.0), "Balde: %d/%d" % [pitch_left, PITCH_USES], Color("ffd23f"))
		# barra de pintura de cada parte começada
		for i in SECTIONS:
			if coat[i] > 0.0 and coat[i] < 1.0 or (carry == "pitch" and _section_at(pos.x) == i and coat[i] < 1.0):
				var c2 := Vector2(_section_cx(i), WALL_TOP - 44.0)
				var br := Rect2(c2.x - 80, c2.y - 12, 160, 24)
				draw_style_box(UiKit.sb(Color(0.2, 0.11, 0.04, 0.9), 12, Color("c8913f"), 2), br)
				draw_style_box(UiKit.sb(Color("ffc21a"), 8), Rect2(br.position + Vector2(3, 3), Vector2((br.size.x - 6.0) * coat[i], br.size.y - 6.0)))
				_out(Vector2(br.position.x, br.position.y + 18.0), "%d%%" % int(coat[i] * 100.0), 15, Color.WHITE, br.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	elif ph == 2:
		if carry == "":
			_label(Vector2(BENCH_X, GY - 100.0 + sin(t * 4.0) * 3.0), "Bancada: " + ("porta" if not door_done else "janela"), Color.WHITE)
		elif carry == "door":
			_label(Vector2(DOOR_X, DECKS[0] - 96.0), "A porta vai aqui", Color("ffd23f"))
		elif carry == "window":
			_label(Vector2(LADDER_X, GY - 60.0), "Escada da janela", Color("ffd23f"))
	# seta amarela a saltar sobre o objetivo
	var gx := _goal_x()
	if gx >= 0.0 and absf(gx - pos.x) > 50.0:
		var bob := sin(t * 5.0) * 6.0
		var ay := GY - 150.0 + bob
		if ph == 1 and carry == "pitch":
			ay = BY - 260.0 + bob
		elif ph == 2 and carry == "window":
			ay = ROOF_BOT - 60.0 + bob
		elif ph == 0 and carry != "log" and logs.is_empty():
			ay = GY - 300.0 + bob
		var arrow := PackedVector2Array([Vector2(gx - 20, ay), Vector2(gx + 20, ay), Vector2(gx, ay + 28)])
		draw_colored_polygon(arrow, Color("ffd23f"))
		arrow.append(arrow[0])
		draw_polyline(arrow, Color("a5570a"), 3.0)

func _label(p: Vector2, s: String, col: Color) -> void:
	var fs := 17
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 26.0
	draw_style_box(UiKit.sb(Color(0.2, 0.11, 0.04, 0.85), 14, Color("c8913f"), 2), Rect2(p.x - w * 0.5, p.y - 16.0, w, 30.0))
	draw_string(font, Vector2(p.x - w * 0.5, p.y + 5.0), s, HORIZONTAL_ALIGNMENT_CENTER, w, fs, col)

# Ícones desenhados (machado, mão, balde, pincel, porta, janela, tronco)
func _icon(kind: String, c: Vector2, s: float, tint := Color.WHITE) -> void:
	var k := s / 40.0
	var wood := Color("8a5226") * tint
	match kind:
		"axe":
			draw_line(c + Vector2(-14, 16) * k, c + Vector2(10, -14) * k, wood, 6.0 * k)
			draw_colored_polygon(PackedVector2Array([c + Vector2(2, -20) * k, c + Vector2(20, -14) * k, c + Vector2(18, 2) * k, c + Vector2(6, -6) * k]), Color("c9a36a") * tint)
			draw_line(c + Vector2(20, -14) * k, c + Vector2(18, 2) * k, Color("f3dca8") * tint, 2.0 * k)
		"hand":
			var skin := Color("f2c79a") * tint
			draw_circle(c + Vector2(0, 6) * k, 13.0 * k, skin, true, -1.0, true)
			for j in 4:
				draw_line(c + Vector2(-9 + j * 6, 0) * k, c + Vector2(-10 + j * 6.5, -18 + absf(j - 1.5) * 3.0) * k, skin, 6.0 * k)
			draw_line(c + Vector2(10, 6) * k, c + Vector2(19, -3) * k, skin, 6.0 * k)
		"bucket":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-15, -12) * k, c + Vector2(15, -12) * k, c + Vector2(11, 18) * k, c + Vector2(-11, 18) * k]), Color("b0643a") * tint)
			draw_rect(Rect2(c + Vector2(-15, -14) * k, Vector2(30, 6) * k), Color("1d140d") * tint)
			draw_arc(c + Vector2(0, -12) * k, 16.0 * k, PI, TAU, 12, wood, 2.5 * k)
		"brush":
			draw_line(c + Vector2(-14, 18) * k, c + Vector2(6, -6) * k, wood, 6.0 * k)
			draw_colored_polygon(PackedVector2Array([c + Vector2(2, -10) * k, c + Vector2(12, 0) * k, c + Vector2(22, -14) * k, c + Vector2(14, -22) * k]), Color("1d140d") * tint)
			draw_circle(c + Vector2(20, -20) * k, 3.0 * k, Color("1d140d") * tint, true, -1.0, true)
		"door":
			draw_rect(Rect2(c + Vector2(-12, -18) * k, Vector2(24, 36) * k), Color("a86a35") * tint)
			for j in 3:
				draw_line(c + Vector2(-12 + j * 8, -18) * k, c + Vector2(-12 + j * 8, 18) * k, wood, 2.0 * k)
			draw_rect(Rect2(c + Vector2(-12, -18) * k, Vector2(24, 36) * k), Color("4a2a12") * tint, false, 2.0 * k)
		"window":
			draw_rect(Rect2(c + Vector2(-20, -10) * k, Vector2(40, 20) * k), Color("ffe9a8") * tint)
			for j in 4:
				draw_rect(Rect2(c + Vector2(-18 + j * 11, -10) * k, Vector2(3, 20) * k), wood)
			draw_rect(Rect2(c + Vector2(-20, -10) * k, Vector2(40, 20) * k), Color("4a2a12") * tint, false, 2.5 * k)
		"log":
			draw_rect(Rect2(c + Vector2(-20, -8) * k, Vector2(36, 16) * k), Color("8f5a2c") * tint)
			_ell(c + Vector2(16, 0) * k, 5.0 * k, 8.0 * k, Color("e0b27a") * tint)

# Botão de ação grande (canto inferior direito)
func _draw_action_button() -> void:
	if state != "play":
		return
	var info := _action_info()
	var on: bool = info["on"]
	var c := act_rect.get_center()
	var r := ACT_SIZE * 0.42 * (1.0 - act_press * 0.08)
	if on:
		# anéis a pulsar: "carrega aqui!"
		for j in 2:
			var u := fposmod(t * 1.2 + j * 0.5, 1.0)
			draw_arc(c, r + 6.0 + u * 26.0, 0.0, TAU, 48, Color(1, 0.85, 0.2, 0.6 * (1.0 - u)), 5.0, true)
	draw_circle(c + Vector2(0, 5), r, Color(0, 0, 0, 0.3), true, -1.0, true)
	draw_circle(c, r, Color("ffc21a") if on else Color(0.42, 0.33, 0.24, 0.8), true, -1.0, true)
	draw_circle(c + Vector2(0, -r * 0.25), r * 0.7, Color(1, 1, 1, 0.18 if on else 0.06), true, -1.0, true)
	draw_arc(c, r, 0.0, TAU, 48, Color("fff4dc") if on else Color(0.75, 0.68, 0.6, 0.8), 4.0, true)
	_icon(String(info["icon"]), c + Vector2(0, -8), r * 0.95, Color.WHITE if on else Color(1, 1, 1, 0.55))
	# nome da ação numa fita por baixo
	var label: String = info["label"]
	var fs := 19
	var lw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 24.0
	var lr := Rect2(c.x - lw * 0.5, c.y + r - 14.0, lw, 30.0)
	draw_style_box(UiKit.sb(Color("e8392f") if on else Color(0.3, 0.22, 0.15, 0.9), 14, Color("fff4dc") if on else Color(0.6, 0.5, 0.4), 2), lr)
	draw_string_outline(font, Vector2(lr.position.x, lr.position.y + 22.0), label, HORIZONTAL_ALIGNMENT_CENTER, lw, fs, 5, Color(0.3, 0.06, 0.03))
	draw_string(font, Vector2(lr.position.x, lr.position.y + 22.0), label, HORIZONTAL_ALIGNMENT_CENTER, lw, fs, Color.WHITE if on else Color(1, 1, 1, 0.7))
	# no PC: tecla E
	if not Game.touch_controls:
		var kr := Rect2(c.x + r - 22.0, c.y - r - 4.0, 34, 32)
		draw_style_box(UiKit.sb(Color("fff4dc"), 8, Color("5a3216"), 3), kr)
		draw_string(font, Vector2(kr.position.x, kr.position.y + 24.0), "E", HORIZONTAL_ALIGNMENT_CENTER, kr.size.x, 20, Color("3a2210"))
	# dedo a ensinar, da primeira vez que cada ação aparece
	if on and not taught.has(String(info["kind"])):
		var tap := absf(sin(t * 4.0))
		var fp := c + Vector2(r * 0.55, r * 0.55) + Vector2(18, 18) * tap
		draw_circle(c + Vector2(r * 0.3, r * 0.3), 10.0 + (1.0 - tap) * 8.0, Color(1, 1, 1, 0.5 * (1.0 - tap)), true, -1.0, true)
		draw_colored_polygon(PackedVector2Array([fp + Vector2(-12, -12), fp + Vector2(-4, -16), fp + Vector2(20, 8), fp + Vector2(14, 22), fp + Vector2(0, 22), fp + Vector2(-8, 8)]), Color("fff4dc"))
		draw_polyline(PackedVector2Array([fp + Vector2(-12, -12), fp + Vector2(-4, -16), fp + Vector2(20, 8), fp + Vector2(14, 22), fp + Vector2(0, 22), fp + Vector2(-8, 8), fp + Vector2(-12, -12)]), Color("5a3216"), 2.5, true)
		var tl := "Toca aqui!" if Game.touch_controls else "Carrega E!"
		_out(Vector2(c.x - 150.0, c.y - r - 22.0), tl, 20, Color("ffd23f"), 300.0, HORIZONTAL_ALIGNMENT_CENTER)
	elif not on and info.has("hint"):
		var hs: String = info["hint"]
		var hw := font.get_string_size(hs, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 24.0
		var hr := Rect2(minf(c.x - hw * 0.5, safe.end.x - hw - 8.0), c.y - r - 46.0, hw, 30.0)
		draw_style_box(UiKit.sb(Color(0.2, 0.11, 0.04, 0.85), 14, Color("c8913f"), 2), hr)
		draw_string(font, Vector2(hr.position.x, hr.position.y + 21.0), hs, HORIZONTAL_ALIGNMENT_CENTER, hw, 16, Color(1, 0.95, 0.8))

# Passos da fase (① → ② → ③ → ④) + instrução em frase
func _draw_steps(top: float) -> void:
	if state != "play":
		return
	var ph := mini(phase(), 2)
	var names: Array = STEPS[ph]
	var cur := _step()
	var fs := 15
	var ws: Array[float] = []
	var total := 0.0
	for s in names:
		var w := font.get_string_size(String(s), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 44.0
		ws.append(w)
		total += w + 22.0
	total -= 22.0
	var x := view_w * 0.5 - total * 0.5
	for i in names.size():
		var done := i < cur
		var now := i == cur
		var r := Rect2(x, top, ws[i], 32.0)
		var bg := Color("ffc21a") if now else (Color("3fa84a") if done else Color(0.2, 0.11, 0.04, 0.8))
		if now:
			draw_style_box(UiKit.sb(Color(1, 0.9, 0.3, 0.35 + 0.25 * sin(t * 6.0)), 18, Color.TRANSPARENT, 0), r.grow(5.0))
		draw_style_box(UiKit.sb(bg, 16, Color("fff4dc") if now else Color("c8913f"), 2), r)
		draw_circle(Vector2(r.position.x + 16, r.get_center().y), 11.0, Color(1, 1, 1, 0.9), true, -1.0, true)
		if done:
			draw_line(Vector2(r.position.x + 10, r.get_center().y), Vector2(r.position.x + 15, r.get_center().y + 5), Color("2a7a32"), 3.0)
			draw_line(Vector2(r.position.x + 15, r.get_center().y + 5), Vector2(r.position.x + 23, r.get_center().y - 5), Color("2a7a32"), 3.0)
		else:
			draw_string(font, Vector2(r.position.x + 5, r.get_center().y + 6), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 22, 15, Color("3a2210"))
		draw_string(font, Vector2(r.position.x + 30, r.get_center().y + 6), String(names[i]), HORIZONTAL_ALIGNMENT_CENTER, ws[i] - 36.0, fs, Color("3a2210") if now else Color.WHITE)
		if i < names.size() - 1:
			var ax := r.end.x + 5.0
			var ay := r.get_center().y
			draw_colored_polygon(PackedVector2Array([Vector2(ax, ay - 7), Vector2(ax + 12, ay), Vector2(ax, ay + 7)]), Color("ffd23f"))
		x += ws[i] + 22.0
	# instrução clara
	var ins := _instruction()
	_out(Vector2(0, top + 60.0), ins, 19, Color("fff4dc"), view_w, HORIZONTAL_ALIGNMENT_CENTER)

# ---- final: a luz de Deus sobre a Arca acabada + Génesis 6:22 ----
func _draw_final() -> void:
	var a := clampf((done_t - 1.0) / 1.5, 0.0, 1.0)
	if a <= 0.0:
		return
	var wxf := _world_xf()
	var c := wxf * Vector2((AX0 + AX1) * 0.5, ROOF_TOP)
	var src := Vector2(c.x, -40.0)
	for k in 5:
		var w := 160.0 + k * 90.0
		draw_colored_polygon(PackedVector2Array([src + Vector2(-30 - k * 10, 0), src + Vector2(30 + k * 10, 0), c + Vector2(w, 20), c + Vector2(-w, 20)]), Color(1, 0.96, 0.75, 0.07 * a))
	draw_circle(src + Vector2(0, 30), 90.0, Color(1, 0.97, 0.8, 0.35 * a), true, -1.0, true)
	var r := Rect2(view_w * 0.5 - 380.0, safe.position.y + 96.0, 760.0, 92.0)
	draw_style_box(UiKit.sb(Color(0.35, 0.2, 0.09, 0.92 * a), 24, Color(0.78, 0.57, 0.25, a), 3, 8), r)
	draw_string_outline(font, Vector2(r.position.x, r.position.y + 40.0), FINAL_TEXT, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 21, 6, Color(0.16, 0.08, 0.02, a))
	draw_string(font, Vector2(r.position.x, r.position.y + 40.0), FINAL_TEXT, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 21, Color(1, 0.95, 0.8, a))
	draw_string(font, Vector2(r.position.x, r.position.y + 74.0), "Génesis 6:22", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18, Color(1, 0.82, 0.3, a))

# =====================================================================
# HUD
# =====================================================================
func _wood(r: Rect2) -> void:
	draw_style_box(UiKit.sb(Color("2a1608", 0.45), 30, Color.TRANSPARENT, 0, 8), r.grow(3.0))
	draw_style_box(UiKit.sb(Color("5a3216"), 28, Color("c8913f"), 3), r)
	draw_rect(Rect2(r.position + Vector2(14, 5), Vector2(r.size.x - 28.0, 3.0)), Color(1, 0.85, 0.6, 0.18))

func _out(p: Vector2, s: String, fs: int, col: Color, w := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT, a := 1.0) -> void:
	draw_string_outline(font, p, s, align, w, fs, 6, Color(0.16, 0.08, 0.02, a))
	draw_string(font, p, s, align, w, fs, col)

func _draw_hud() -> void:
	var L := safe.position.x + 12.0
	var R := safe.end.x - 12.0
	var top := safe.position.y + 8.0
	# retrato + nível
	_wood(Rect2(L + 44.0, top + 10.0, 186.0, 58.0))
	_out(Vector2(L + 96.0, top + 35.0), "Nível 1", 22, Color("ffd54a"))
	_out(Vector2(L + 96.0, top + 59.0), "Construção", 17, Color.WHITE)
	draw_texture_rect(_tex(Game.noe_portrait()), Rect2(L, top, 84.0, 84.0), false)
	UiKit.draw_hearts(self, Vector2(L + 92.0, top + 72.0), lives, Game.LIVES, 22.0, t, lost_t)
	# tempo (direita, antes do botão de pausa)
	var tw := 124.0
	var tx0 := R - 64.0 - 8.0 - tw
	_wood(Rect2(tx0, top + 12.0, tw, 52.0))
	draw_texture_rect(_tex(REF % "clock"), Rect2(tx0 + 4.0, top + 16.0, 44.0, 44.0), false)
	_out(Vector2(tx0 + 54.0, top + 47.0), fmt(elapsed), 23, Color.WHITE)
	# fase e progresso (centro)
	var ph := mini(phase(), 2)
	var P: Dictionary = PHASES[ph]
	var val := wood if ph == 0 else (coated() if ph == 1 else int(door_done) + int(window_done))
	var goal: int = P["goal"]
	var lend := L + 240.0
	var pw := clampf(tx0 - 12.0 - lend, 260.0, 470.0)
	var px := (lend + tx0 - 12.0) * 0.5 - pw * 0.5
	_wood(Rect2(px, top + 6.0, pw, 66.0))
	_out(Vector2(px + 18.0, top + 30.0), "Fase %d/3 · %s" % [ph + 1, P["title"]], 17, Color.WHITE, pw - 36.0)
	var bar := Rect2(px + 18.0, top + 40.0, pw - 36.0 - 70.0, 18.0)
	draw_style_box(UiKit.sb(Color("2a1608"), 9, Color("c8913f"), 2), bar)
	var fr := float(val) / goal
	if ph == 1:
		var sumc := 0.0
		for c in coat:
			sumc += c
		fr = sumc / SECTIONS
	if fr > 0.0:
		draw_style_box(UiKit.sb(Color("ffc21a"), 7), Rect2(bar.position + Vector2(3, 3), Vector2((bar.size.x - 6.0) * clampf(fr, 0.0, 1.0), bar.size.y - 6.0)))
	_out(Vector2(bar.end.x + 8.0, top + 57.0), "%d/%d" % [val, goal], 20, Color("ffd54a"))
	# passos ① → ④ e instrução em frase, por baixo do HUD
	_draw_steps(top + 92.0)
	# seta na borda do ecrã quando o objetivo está fora de vista
	if state == "play":
		var gx := _goal_x()
		if gx >= 0.0:
			var sx := (_world_xf() * Vector2(gx, 0)).x
			var yy := view_h * 0.5
			if sx < 0.0 or sx > view_w:
				var left := sx < 0.0
				var ex := safe.position.x + 34.0 if left else safe.end.x - 34.0
				var d := -1.0 if left else 1.0
				var bob := sin(t * 6.0) * 5.0 * d
				var pts := PackedVector2Array([Vector2(ex + bob - d * 16, yy - 22), Vector2(ex + bob + d * 14, yy), Vector2(ex + bob - d * 16, yy + 22)])
				draw_colored_polygon(pts, Color("ffd23f"))
				pts.append(pts[0])
				draw_polyline(pts, Color("a5570a"), 3.0)
	# mensagem (placa de madeira em baixo)
	if mt > 0.0 and msg != "":
		var al := clampf(mt * 3.0, 0.0, 1.0)
		var w := minf(font.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 56.0, view_w - 300.0)
		var r := Rect2(view_w * 0.5 - w * 0.5, safe.end.y - (150.0 if Game.touch_controls else 72.0), w, 48.0)
		draw_style_box(UiKit.sb(Color(0.35, 0.2, 0.09, 0.94 * al), 24, Color(0.78, 0.57, 0.25, al), 3, 8), r)
		draw_string_outline(font, Vector2(r.position.x, r.position.y + 32.0), msg, HORIZONTAL_ALIGNMENT_CENTER, w, 18, 6, Color(0.16, 0.08, 0.02, al))
		draw_string(font, Vector2(r.position.x, r.position.y + 32.0), msg, HORIZONTAL_ALIGNMENT_CENTER, w, 18, Color(1, 0.95, 0.8, al))
