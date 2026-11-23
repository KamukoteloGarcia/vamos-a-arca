extends Node2D
# =====================================================================
# NÍVEL 1 – "Vamos à Arca" – Godot 4.x   (versão 2)
# Resgata animais na floresta antes do dilúvio e entra na Arca.
#
# FILOSOFIA (a mesma do Nível 2):
#  - Uma única cena com um Node2D e ESTE script.
#  - O mundo é desenhado em _draw() (retângulos, círculos, polígonos, imagens).
#  - A interface (menus/botões) é criada por código com _panel/_btn/_label.
#  - Colisões: Rect2.intersects() (sem CharacterBody2D/Area2D).
#
# NOVIDADES DA V2:
#  - Ecrã cheio: o script configura o "stretch" da janela e usa o tamanho REAL
#    do ecrã (view_w / view_h) para HUD, botões, céu, chuva e câmara.
#  - Câmara centrada no Noé.
#  - Nova animação de morte (choque > cai de costas > estrelinhas) e de afogamento.
#  - Corrigido o erro do modal de derrota (Nil.text).
#  - Inimigo desenhado a partir de um spritesheet (4 frames numa imagem).
# =====================================================================

# =====================================================================
# 1) AJUSTES DO NÍVEL  –  MEXE AQUI PARA BALANCEAR O JOGO
# =====================================================================
const TIME_LIMIT := 60.0        # segundos totais até começar o dilúvio
const GOAL := 10                # animais necessários para salvar o nível
const DRIZZLE_START := 15.0     # segundo em que começa o sereno (chuvisco)
const RAIN_MIN := 0.08          # intensidade da chuva quando começa (0..1)
const MAX_DROPS := 400          # nº máximo de gotas (chuva forte)
const FLOOD_DURATION := 4.0     # segundos que a água demora a subir no dilúvio
const AUTO_RESTART_ON_DEATH := true  # true = morreu e reinicia logo; false = mostra "Game Over"
const DEATH_ANIM_TIME := 1.6    # duração da animação de morte
const CAPTURE_ANIM_TIME := 0.7  # duração do voo do animal até ao painel
const CAM_SMOOTH := 8.0         # suavidade da câmara (maior = cola mais ao Noé)
const PIXEL_ART := true         # true = imagens sem suavização (pixel art nítido)

# Noé (movimento)
const WALK_SPEED := 380.0       # velocidade a andar (px/s)
const JUMP_SPEED := -740.0      # força do salto (mais negativo = salta mais alto)
const GRAVITY := 1000.0
const COYOTE_TIME := 0.10       # tolerância para saltar logo depois de sair da borda
const JUMP_BUFFER := 0.10       # tolerância para carregar no salto um pouco antes de aterrar
const NOE_W := 34.0             # largura da caixa de colisão do Noé
const NOE_H := 80.0             # altura da caixa de colisão do Noé
const NOE_DRAW_H := 92.0        # altura com que a imagem do Noé é desenhada
const ARK_WALK_SPEED := 150.0   # velocidade de Noé/animais a entrar na Arca
const ARK_SPACING := 46.0       # distância entre os animais na fila para a Arca

# Mundo (resolução de DESIGN; o ecrã real pode ser mais largo/alto, ver _layout)
const SCREEN_W := 1166.0
const SCREEN_H := 656.0
const WORLD_W := 3600.0         # largura total do nível
const GY := 430.0               # altura do chão
const ARK_X := 3250.0           # posição (x) da Arca no fim do nível

# Imagens (opcionais – se não existirem, usa desenhos de reserva)
const ANIMAL_PATH := "res://assets/animals/%d.png"
const NOE_PATH := "res://assets/noe/%s.png"          # usa "left" e "right"

# Inimigo (spritesheet com os frames da animação do riso numa só imagem)
const ENEMY_DIRS := ["res://assets/enimies", "res://assets/enemies"]  # pastas a procurar
const ENEMY_SHEET := ""         # nome do ficheiro (ex.: "riso.png"). Vazio = usa o 1.º PNG da pasta
const ENEMY_COLS := 4           # nº de frames na horizontal
const ENEMY_ROWS := 1           # nº de frames na vertical (se for grelha 2x2: COLS=2, ROWS=2)
const ENEMY_FPS := 8.0          # velocidade da animação (frames por segundo)
const ENEMY_DRAW_H := 90.0      # altura com que o inimigo é desenhado
const ENEMY_FACES_RIGHT := true # true se a imagem original olha para a direita
const ENEMY_HIT_W := 34.0       # caixa de colisão do inimigo (largura)
const ENEMY_HIT_H := 76.0       # caixa de colisão do inimigo (altura)

# =====================================================================
# 2) DADOS DO NÍVEL (layout) – desenha o mapa aqui
# =====================================================================
# Troços de chão [x_inicio, x_fim]. Os espaços entre troços são BURACOS (água) – cair = morrer.
const GROUND_SEGS := [[0.0, 700.0], [840.0, 1500.0], [1640.0, 2300.0], [2440.0, WORLD_W]]

# Obstáculos no chão (pedras/troncos): Rect2(x, y, largura, altura). É preciso saltar por cima.
const BLOCKS := [
	Rect2(1000, GY - 45, 60, 45),
	Rect2(1900, GY - 60, 50, 60),
	Rect2(2750, GY - 50, 70, 50)]

# Plataformas no ar (só se pisa por cima): Rect2(x, y, largura, espessura).
const PLATFORMS := [
	Rect2(300, GY - 110, 140, 16),
	Rect2(1150, GY - 110, 150, 16),
	Rect2(1310, GY - 200, 130, 16),
	Rect2(2050, GY - 120, 150, 16),
	Rect2(2550, GY - 110, 140, 16)]

# Animais do nível: "sp" = índice da espécie (igual ao Nível 2), "x" e "y" = onde estão (y = pés).
const LEVEL_ANIMALS := [
	{"sp": 0, "x": 170.0, "y": GY},
	{"sp": 5, "x": 370.0, "y": GY - 110},
	{"sp": 14, "x": 650.0, "y": GY},
	{"sp": 4, "x": 930.0, "y": GY},
	{"sp": 13, "x": 1225.0, "y": GY - 110},
	{"sp": 26, "x": 1380.0, "y": GY - 200},
	{"sp": 2, "x": 2000.0, "y": GY},
	{"sp": 12, "x": 2125.0, "y": GY - 120},
	{"sp": 15, "x": 2220.0, "y": GY},
	{"sp": 3, "x": 2620.0, "y": GY - 110},
	{"sp": 16, "x": 2900.0, "y": GY},
	{"sp": 1, "x": 3100.0, "y": GY}]

# Comportamento de CADA espécie (substitui ter um .gd por animal):
#  "mode": "idle" (balança), "hop" (saltita), "walk" (passeia)
#  "h": altura em pixels   |   "range": distância do passeio (só "walk")
const ANIMAL_INFO := {
	0: {"mode": "idle", "h": 64.0},
	1: {"mode": "walk", "h": 80.0, "range": 25.0},
	2: {"mode": "idle", "h": 54.0},
	3: {"mode": "hop", "h": 56.0},
	4: {"mode": "walk", "h": 50.0, "range": 20.0},
	5: {"mode": "hop", "h": 40.0},
	12: {"mode": "walk", "h": 54.0, "range": 30.0},
	13: {"mode": "idle", "h": 44.0},
	14: {"mode": "hop", "h": 40.0},
	15: {"mode": "walk", "h": 40.0, "range": 15.0},
	16: {"mode": "idle", "h": 54.0},
	26: {"mode": "hop", "h": 40.0}}
const DEFAULT_INFO := {"mode": "idle", "h": 56.0, "range": 0.0}

# Inimigos (pessoas que riem). Patrulham de x0 a x1 à velocidade "spd". Tocar = Noé morre.
const ENEMY_DEFS := [
	{"x0": 430.0, "x1": 590.0, "y": GY, "spd": 70.0},
	{"x0": 1100.0, "x1": 1250.0, "y": GY, "spd": 80.0},
	{"x0": 1680.0, "x1": 1850.0, "y": GY, "spd": 75.0},
	{"x0": 2480.0, "x1": 2680.0, "y": GY, "spd": 85.0},
	{"x0": 2950.0, "x1": 3050.0, "y": GY, "spd": 70.0}]

const STAR_COLS := [Color("ffd23f"), Color("ff7b54"), Color("6bd6ff"), Color("9be564"), Color("ff8ad8")]
const NAMES := ["Vacas","Cavalos","Ovelhas","Cabras","Porcos","Galinhas","Leões","Elefantes","Zebras","Girafas","Tigres","Ursos","Cães","Gatos","Coelhos","Patos","Perus","Bois","Lobos","Rinocerontes","Hipopótamos","Macacos","Cangurus","Crocodilos","Gansos","Pombos","Papagaios","Tartarugas","Hamsters","Lamas","Camelos","Galos","Burros","Águias","Corujas","Flamingos","Pinguins","Pavões","Cobras","Lagartos","Cisnes","Sapos"]

# =====================================================================
# 3) VARIÁVEIS DE ESTADO
# =====================================================================
var state := "intro"        # intro | play | paused | dying | flood | ark | win | lose
var pause_prev := "play"
var t := 0.0                # relógio global das animações
var font: Font = ThemeDB.fallback_font
var tex_cache: Dictionary = {}
var enemy_sheet: Texture2D = null

# tamanho REAL visível do ecrã (em coordenadas lógicas). Actualizado em _layout().
var view_w := SCREEN_W
var view_h := SCREEN_H
var off_y := 0.0            # se o ecrã for mais alto que 540, o mundo desce para ficar colado ao fundo

# mundo
var ground: Array[Rect2] = []
var solids: Array[Rect2] = []    # chão + blocos (sólidos por todos os lados)
var platforms: Array[Rect2] = [] # só se pisa por cima
var pits: Array[Vector2] = []    # buracos (x_inicio, x_fim)

# Noé
var pos := Vector2(120, GY)      # posição dos PÉS
var vel := Vector2.ZERO
var face := 1.0                  # 1 = direita, -1 = esquerda
var on_ground := false
var coyote := 0.0
var jump_buf := 0.0
var noe_walking := false

# entidades
var animals: Array = []
var enemies: Array = []
var fly: Array = []              # animais a voar para o painel
var got: Array[int] = []         # espécie em cada casa do painel (-1 = vazia)
var slot_pop: Array[float] = []  # animação de "pop" de cada casa
var counted := 0                 # animais já contados no painel
var parts: Array = []            # partículas no mundo
var hud_parts: Array = []        # partículas no ecrã
var floaters: Array = []         # textos "+1"

# progresso
var time_left := TIME_LIMIT
var goal_done := false
var ark_open := false
var door_closed := false
var ark_t := 0.0
var ark_start_x := 0.0
var ark_list: Array = []
var ark_done_t := 0.0
var flood_t := 0.0
var dying_t := 0.0
var dying_pos := Vector2.ZERO
var death_kind := "hit"          # "hit" (inimigo) ou "water" (caiu no buraco)
var death_msg := ""
var warn_stage := 0
var msg := ""
var mt := 0.0

# chuva / efeitos
var drops: Array = []
var rain_fade := 1.0
var flash := 0.0
var bolt := PackedVector2Array()
var fw_timer := 0.0
var cam_x := 0.0
var cur_base := Transform2D.IDENTITY

# UI
var ui_layer: CanvasLayer
var touch_layer: CanvasLayer
var touch_btns: Array = []
var pause_btn: Button
var pause_ui: Control
var intro_ui: Control
var win_ui: Control
var lose_ui: Control

# =====================================================================
# 4) INICIALIZAÇÃO
# =====================================================================
func _ready() -> void:
	# --- garante que o jogo ocupa o ecrã todo ---
	position = Vector2.ZERO          # um Node2D deslocado no editor desloca o desenho todo
	scale = Vector2.ONE
	rotation = 0.0
	for c in get_children():
		if c is Camera2D:
			(c as Camera2D).enabled = false  # uma Camera2D na cena estragaria o enquadramento
	if PIXEL_ART:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Escala o jogo (960x540) para a janela, mantendo proporção e ESTICANDO o excedente.
	# (O ideal é também pores isto em Project Settings > Display > Window > Stretch)
	var w := get_window()
	w.content_scale_size = Vector2i(int(SCREEN_W), int(SCREEN_H))
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	w.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	get_viewport().size_changed.connect(_layout)

	_add_action("move_left", [KEY_LEFT, KEY_A])
	_add_action("move_right", [KEY_RIGHT, KEY_D])
	_add_action("jump", [KEY_SPACE, KEY_UP, KEY_W])
	_add_action("pause", [KEY_ESCAPE, KEY_P])
	for i in MAX_DROPS:
		drops.append(Vector3(randf() * 1100.0, randf() * SCREEN_H, randf_range(520.0, 800.0)))
	_load_enemy_sheet()
	_build_level()
	_make_touch_buttons()
	_make_ui()
	_layout()
	_start_level()
	set_state("intro")

func _add_action(n: String, keys: Array) -> void:
	if not InputMap.has_action(n):
		InputMap.add_action(n)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(n, e)

# Procura o spritesheet do inimigo nas pastas ENEMY_DIRS.
# Se ENEMY_SHEET estiver vazio, usa o primeiro PNG/WEBP/JPG encontrado.
func _load_enemy_sheet() -> void:
	enemy_sheet = null
	for dir_path in ENEMY_DIRS:
		if ENEMY_SHEET != "":
			var wanted: String = dir_path + "/" + ENEMY_SHEET
			if ResourceLoader.exists(wanted):
				enemy_sheet = load(wanted)
				return
		var d := DirAccess.open(dir_path)
		if d == null:
			continue
		var files := d.get_files()
		files.sort()
		for f in files:
			var n := f.trim_suffix(".import")  # em builds exportadas a lista traz ".import"
			if n.get_extension().to_lower() in ["png", "webp", "jpg", "jpeg"]:
				var p: String = dir_path + "/" + n
				if ResourceLoader.exists(p):
					enemy_sheet = load(p)
					print("[Nível 1] Spritesheet do inimigo: ", p)
					return
	print("[Nível 1] Spritesheet do inimigo NÃO encontrado – a usar desenho de reserva")

# Reposiciona tudo o que depende do tamanho do ecrã (botões, HUD).
func _layout() -> void:
	var vs := get_viewport_rect().size
	view_w = vs.x
	view_h = vs.y
	off_y = maxf(0.0, view_h - SCREEN_H)
	if pause_btn != null:
		pause_btn.position = Vector2(view_w - 68.0, 12.0)  # canto superior direito
	for b in touch_btns:
		var bw: float = b.texture_normal.get_width() * b.scale.x
		var bh: float = b.texture_normal.get_height() * b.scale.y
		match String(b.name):
			"left": b.position = Vector2(14.0, view_h - bh - 12.0)             # canto inferior esquerdo
			"right": b.position = Vector2(14.0 + bw + 14.0, view_h - bh - 12.0)
			"jump": b.position = Vector2(view_w - bw - 14.0, view_h - bh - 12.0) # canto inferior direito

# Converte as constantes do layout em listas usadas pela física.
func _build_level() -> void:
	ground.clear()
	solids.clear()
	platforms.clear()
	pits.clear()
	for s in GROUND_SEGS:
		var r := Rect2(s[0], GY, s[1] - s[0], 300.0)
		ground.append(r)
		solids.append(r)
	for i in GROUND_SEGS.size() - 1:
		pits.append(Vector2(GROUND_SEGS[i][1], GROUND_SEGS[i + 1][0]))
	for b in BLOCKS:
		solids.append(b)
	for p in PLATFORMS:
		platforms.append(p)

# (Re)inicia o nível do zero. Chamado ao começar, ao morrer e nos botões "Reiniciar".
func _start_level() -> void:
	time_left = TIME_LIMIT
	counted = 0
	got = []
	slot_pop = []
	for i in GOAL:
		got.append(-1)
		slot_pop.append(0.0)
	fly.clear()
	parts.clear()
	hud_parts.clear()
	floaters.clear()
	animals.clear()
	for d in LEVEL_ANIMALS:
		animals.append({"sp": d["sp"], "bx": d["x"], "x": d["x"], "y": d["y"], "ph": randf() * 6.0, "face": 1.0, "hop": 0.0, "caught": false})
	enemies.clear()
	for d in ENEMY_DEFS:
		var e: Dictionary = d.duplicate()
		e["x"] = d["x0"]
		e["dir"] = 1.0
		e["ph"] = randf() * 6.0
		enemies.append(e)
	pos = Vector2(120, GY)
	vel = Vector2.ZERO
	face = 1.0
	on_ground = false
	noe_walking = false
	goal_done = false
	ark_open = false
	door_closed = false
	flood_t = 0.0
	rain_fade = 1.0
	warn_stage = 0
	flash = 0.0
	cam_x = clampf(pos.x - view_w * 0.5, 0.0, maxf(0.0, WORLD_W - view_w))
	say("Resgata %d animais em %s! Cuidado com quem ri de ti." % [GOAL, fmt(TIME_LIMIT)], 5.0)

func say(s: String, secs: float) -> void:
	msg = s
	mt = secs

func fmt(sec: float) -> String:
	var n := int(ceil(sec))
	return "%d:%02d" % [n / 60, n % 60]

func goal_reached() -> bool:
	return counted + fly.size() >= GOAL

# =====================================================================
# 5) INTERFACE (igual ao Nível 2: _style / _btn / _label / _panel)
# =====================================================================
func _style(c: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.border_color = border
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb

func _btn(text: String, cb: Callable, w := 360.0, fs := 22) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(w, 52)
	# FOCUS_NONE: o botão não "agarra" o teclado, senão o ESPAÇO (salto) voltava a clicá-lo
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", fs)
	b.add_theme_stylebox_override("normal", _style(Color("8a5a2a"), Color("3a2210")))
	b.add_theme_stylebox_override("hover", _style(Color("c8782a"), Color("3a2210")))
	b.add_theme_stylebox_override("pressed", _style(Color("6b3f1a"), Color("3a2210")))
	b.add_theme_stylebox_override("focus", _style(Color("c8782a"), Color("ffd23f")))
	for cn in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(cn, Color("fff3d6"))
	b.pressed.connect(cb)
	return b

func _label(text: String, fs: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	return l

# Painel modal central (título, subtítulo, botões). O subtítulo fica guardado em
# root.get_meta("sub") para poder ser alterado depois (ex.: texto do Game Over).
# O subtítulo é SEMPRE criado (mesmo vazio) para o meta existir.
func _panel(title: String, sub: String, buttons: Array, dim_a := 0.6, tfs := 40) -> Control:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0.02, 0.1, dim_a)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(cc)
	var box := PanelContainer.new()
	var sb := _style(Color("5b3418"), Color("2a180a"))
	sb.content_margin_left = 36
	sb.content_margin_right = 36
	sb.content_margin_top = 26
	sb.content_margin_bottom = 30
	box.add_theme_stylebox_override("panel", sb)
	cc.add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	box.add_child(v)
	v.add_child(_label(title, tfs, Color("ffd23f")))
	var sl := _label(sub, 16, Color("fff3d6"))
	sl.visible = sub != ""
	v.add_child(sl)
	root.set_meta("sub", sl)
	for b in buttons:
		v.add_child(b)
	return root

# Altera o subtítulo de um painel criado com _panel (com segurança).
func _set_sub(panel: Control, s: String) -> void:
	if panel != null and panel.has_meta("sub"):
		var l := panel.get_meta("sub") as Label
		if l != null:
			l.text = s
			l.visible = s != ""

func _make_ui() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 10
	add_child(ui_layer)
	intro_ui = _panel("Nível 1", "Resgata %d animais em %d segundos antes do dilúvio.\nSalta os obstáculos e foge de quem ri de ti!" % [GOAL, int(TIME_LIMIT)], [_btn("Começar", _on_play)], 0.7, 48)
	pause_ui = _panel("Jogo pausado", "", [_btn("Continuar", _toggle_pause), _btn("Reiniciar Nível", _on_retry), _btn("Novo Jogo", _on_new), _btn("Menu Principal", _on_menu)])
	win_ui = _panel("Parabéns!", "Noé e os animais estão a salvo na Arca!", [_btn("Próximo Nível", _on_next_level), _btn("Jogar de novo", _on_retry), _btn("Menu Principal", _on_menu)], 0.35, 60)
	lose_ui = _panel("O dilúvio chegou!", "", [_btn("Tentar de novo", _on_retry), _btn("Menu Principal", _on_menu)], 0.5, 48)
	pause_btn = _btn("II", _toggle_pause, 56.0, 24)
	pause_btn.custom_minimum_size = Vector2(56, 38)
	ui_layer.add_child(intro_ui)
	ui_layer.add_child(pause_ui)
	ui_layer.add_child(win_ui)
	ui_layer.add_child(lose_ui)
	ui_layer.add_child(pause_btn)

func _make_touch_buttons() -> void:
	touch_layer = CanvasLayer.new()
	touch_layer.layer = 8
	add_child(touch_layer)
	var defs := [["left", "move_left"], ["right", "move_right"], ["jump", "jump"]]
	for d in defs:
		if not ResourceLoader.exists("res://assets/ui/%s.png" % d[0]):
			continue
		var b := TouchScreenButton.new()
		b.name = d[0]
		b.texture_normal = load("res://assets/ui/%s.png" % d[0])
		b.action = d[1]
		b.scale = Vector2(0.8, 0.8)
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		touch_layer.add_child(b)
		touch_btns.append(b)

func set_state(s: String) -> void:
	state = s
	pause_btn.visible = s in ["play", "flood", "ark"]
	intro_ui.visible = s == "intro"
	pause_ui.visible = s == "paused"
	win_ui.visible = s == "win"
	lose_ui.visible = s == "lose"
	touch_layer.visible = s in ["play", "flood"]
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_viewport().gui_release_focus()

func _toggle_pause() -> void:
	if state == "paused":
		set_state(pause_prev)
	elif state in ["play", "flood", "ark"]:
		pause_prev = state
		set_state("paused")

func _on_play() -> void:
	_start_level()
	set_state("play")

func _on_retry() -> void:
	print("[Nível 1] Reiniciar nível")
	_start_level()
	set_state("play")

# "Novo Jogo": recomeça do zero e volta ao ecrã de introdução do Nível 1.
func _on_new() -> void:
	print("[Nível 1] Novo jogo")
	_start_level()
	set_state("intro")

func _on_next_level() -> void:
	if ResourceLoader.exists("res://scenes/level_2.tscn"):
		get_tree().change_scene_to_file("res://scenes/level_2.tscn")
	else:
		_on_retry()

func _on_menu() -> void:
	if ResourceLoader.exists("res://main_menu.tscn"):
		get_tree().change_scene_to_file("res://main_menu.tscn")
	elif ResourceLoader.exists("res://scenes/menu.tscn"):
		get_tree().change_scene_to_file("res://scenes/menu.tscn")
	else:
		_start_level()
		set_state("intro")

# =====================================================================
# 6) LOOP PRINCIPAL
# =====================================================================
func _process(delta: float) -> void:
	delta = minf(delta, 0.033)  # evita saltos grandes se o jogo "engasgar"
	if get_viewport_rect().size != Vector2(view_w, view_h):
		_layout()
	if Input.is_action_just_pressed("pause"):
		_toggle_pause()
	if state != "paused":
		t += delta
	match state:
		"play": _update_play(delta)
		"dying": _update_dying(delta)
		"flood": _update_flood(delta)
		"ark": _update_ark(delta)
	_update_effects(delta)
	# Câmara: Noé fica sempre no CENTRO do ecrã (vês tanto à frente como atrás)
	var target := clampf(pos.x - view_w * 0.5, 0.0, maxf(0.0, WORLD_W - view_w))
	if state == "intro":
		cam_x = target
	else:
		cam_x = lerpf(cam_x, target, 1.0 - exp(-CAM_SMOOTH * delta))
	queue_redraw()

# ---- estado "play": jogo normal ----
func _update_play(delta: float) -> void:
	# 1) Relógio: pára quando já resgataste os animais necessários
	if not goal_reached():
		time_left -= delta
		var elapsed := TIME_LIMIT - time_left
		if warn_stage == 0 and elapsed >= DRIZZLE_START:
			warn_stage = 1
			say("Começou a chuviscar... Despacha-te!", 3.0)
		elif warn_stage == 1 and rain_level() >= 0.5:
			warn_stage = 2
			say("A chuva está a ficar forte!", 3.0)
		elif warn_stage == 2 and rain_level() >= 0.85:
			warn_stage = 3
			say("O dilúvio está quase a começar!", 3.0)
		if time_left <= 0.0:
			time_left = 0.0
			_start_flood()
			return
	# 2) Noé, animais, inimigos
	_move_player(delta)
	_update_animals()
	_check_pickups()
	_update_enemies(delta)
	# 3) Mortes
	for e in enemies:
		var er := Rect2(float(e["x"]) - ENEMY_HIT_W / 2.0, float(e["y"]) - ENEMY_HIT_H, ENEMY_HIT_W, ENEMY_HIT_H)
		if _noe_rect().grow(-4.0).intersects(er):
			_die("Os zombeteiros apanharam o Noé!", "hit")
			return
	if pos.y > GY + 40.0:  # os pés tocaram na água do buraco
		_die("Noé caiu na água!", "water")
		return
	# 4) Chegou à Arca com os animais?
	if goal_done and pos.x >= ARK_X - 30.0:
		_start_ark()

func _noe_rect() -> Rect2:
	return Rect2(pos.x - NOE_W / 2.0, pos.y - NOE_H, NOE_W, NOE_H)

# Física própria: move em X e resolve colisões, depois move em Y e resolve.
func _move_player(delta: float) -> void:
	var dir := Input.get_axis("move_left", "move_right")
	vel.x = dir * WALK_SPEED
	if dir < 0.0:
		face = -1.0
	elif dir > 0.0:
		face = 1.0
	# salto com "coyote time" e "jump buffer" (salto mais perdoador)
	coyote = COYOTE_TIME if on_ground else coyote - delta
	if Input.is_action_just_pressed("jump"):
		jump_buf = JUMP_BUFFER
	else:
		jump_buf -= delta
	if jump_buf > 0.0 and coyote > 0.0:
		vel.y = JUMP_SPEED
		jump_buf = 0.0
		coyote = 0.0
		on_ground = false
	if Input.is_action_just_released("jump") and vel.y < -200.0:
		vel.y *= 0.5  # largar o botão cedo = salto mais curto
	vel.y = minf(vel.y + GRAVITY * delta, 1100.0)
	# --- eixo X ---
	pos.x = clampf(pos.x + vel.x * delta, NOE_W / 2.0, WORLD_W - NOE_W / 2.0)
	var r := _noe_rect()
	for s in solids:
		if r.intersects(s):
			if vel.x > 0.0:
				pos.x = s.position.x - NOE_W / 2.0
			elif vel.x < 0.0:
				pos.x = s.end.x + NOE_W / 2.0
			r = _noe_rect()
	# --- eixo Y ---
	var prev_y := pos.y
	pos.y += vel.y * delta
	on_ground = false
	r = _noe_rect()
	for s in solids:
		if r.intersects(s):
			if vel.y >= 0.0:
				pos.y = s.position.y
				on_ground = true
			else:
				pos.y = s.end.y + NOE_H
			vel.y = 0.0
			r = _noe_rect()
	if vel.y >= 0.0:
		for p in platforms:
			if prev_y <= p.position.y + 0.5 and pos.y >= p.position.y and pos.x + NOE_W / 2.0 > p.position.x and pos.x - NOE_W / 2.0 < p.end.x:
				pos.y = p.position.y
				vel.y = 0.0
				on_ground = true
	noe_walking = dir != 0.0 and on_ground

func info(sp: int) -> Dictionary:
	return ANIMAL_INFO.get(sp, DEFAULT_INFO)

# Anima os animais conforme o "mode" da espécie.
func _update_animals() -> void:
	for a in animals:
		if a["caught"]:
			continue
		var inf := info(a["sp"])
		var mode: String = inf["mode"]
		var rng: float = inf.get("range", 0.0)
		var a_t: float = t + float(a["ph"])
		match mode:
			"walk":
				a["x"] = float(a["bx"]) + sin(a_t * 0.8) * rng
				a["face"] = 1.0 if cos(a_t * 0.8) >= 0.0 else -1.0
			"hop":
				a["hop"] = maxf(0.0, sin(a_t * 4.0))

# Se Noé tocar num animal -> captura.
func _check_pickups() -> void:
	if goal_reached():
		return
	var r := _noe_rect().grow(8.0)
	for a in animals:
		if a["caught"]:
			continue
		var h: float = info(a["sp"])["h"]
		var ax: float = a["x"]
		var ay: float = a["y"]
		if r.intersects(Rect2(ax - 22.0, ay - h, 44.0, h)):
			_capture(a)

# Captura: marca o animal, lança o voo até ao painel, partículas e "+1".
func _capture(a: Dictionary) -> void:
	a["caught"] = true
	var sp: int = a["sp"]
	var h: float = info(sp)["h"]
	var wp := Vector2(float(a["x"]), float(a["y"]) - h * 0.5)
	# posição no ECRÃ de onde o animal parte (mundo -> ecrã)
	fly.append({"sp": sp, "from": wp - Vector2(cam_x, -off_y), "t": 0.0, "slot": counted + fly.size(), "h": h})
	burst(parts, wp, 18)
	floaters.append({"p": wp + Vector2(0, -h * 0.6), "l": 1.0, "txt": "+1"})
	say("Certo! %s a caminho da Arca!" % NAMES[sp], 2.5)

func _update_enemies(delta: float) -> void:
	for e in enemies:
		var x: float = e["x"]
		var dir: float = e["dir"]
		x += dir * float(e["spd"]) * delta
		if x >= float(e["x1"]):
			x = float(e["x1"])
			dir = -1.0
		elif x <= float(e["x0"]):
			x = float(e["x0"])
			dir = 1.0
		e["x"] = x
		e["dir"] = dir

# ---- morte ----
func _die(why: String, kind := "hit") -> void:
	death_msg = why
	death_kind = kind
	dying_t = 0.0
	dying_pos = pos
	if kind == "water":
		burst(parts, Vector2(pos.x, GY + 30.0), 16, Color("9fd4ff"))
	set_state("dying")

func _update_dying(delta: float) -> void:
	dying_t += delta
	if dying_t >= DEATH_ANIM_TIME:
		if AUTO_RESTART_ON_DEATH:
			var why := death_msg
			_start_level()
			set_state("play")
			say("%s Tenta outra vez!" % why, 3.0)
		else:
			_set_sub(lose_ui, death_msg)
			set_state("lose")

# ---- dilúvio (tempo esgotado sem os animais necessários) ----
func _start_flood() -> void:
	flood_t = 0.0
	say("O dilúvio começou!", 8.0)
	set_state("flood")

func _update_flood(delta: float) -> void:
	_move_player(delta)
	_update_animals()
	_update_enemies(delta)
	flood_t += delta
	if flood_t >= FLOOD_DURATION:
		_set_sub(lose_ui, "O dilúvio começou! Resgataste %d de %d animais." % [counted, GOAL])
		set_state("lose")

# ---- objetivo cumprido: abre a Arca ----
func _on_goal() -> void:
	goal_done = true
	ark_open = true
	say("%d animais! Corre para a Arca no fim do nível!" % GOAL, 6.0)

# ---- cutscene: Noé e os animais entram na Arca ----
func _start_ark() -> void:
	ark_t = 0.0
	ark_done_t = 0.0
	ark_start_x = pos.x
	ark_list = got.filter(func(v): return v >= 0)
	vel = Vector2.ZERO
	set_state("ark")
	say("Todos a bordo!", 6.0)

func _update_ark(delta: float) -> void:
	ark_t += delta
	pos.x = ark_start_x + ARK_WALK_SPEED * ark_t
	pos.y = GY
	face = 1.0
	noe_walking = true
	rain_fade = maxf(0.0, rain_fade - 0.35 * delta)  # a chuva vai parando
	var n := ark_list.size()
	var last_x := ark_start_x - ARK_SPACING * n + ARK_WALK_SPEED * ark_t if n > 0 else pos.x
	if last_x > ARK_X + 60.0:
		ark_done_t += delta
		if ark_done_t > 1.0:
			door_closed = true
			fw_timer = 0.0
			set_state("win")

# =====================================================================
# 7) EFEITOS (chuva, relâmpagos, partículas, voo dos animais)
# =====================================================================
# Intensidade da chuva 0..1:
#  antes de DRIZZLE_START = 0; depois sobe de RAIN_MIN até 1 ao chegar a TIME_LIMIT.
func rain_level() -> float:
	var elapsed := TIME_LIMIT - time_left
	if elapsed < DRIZZLE_START:
		return 0.0
	var u := clampf((elapsed - DRIZZLE_START) / (TIME_LIMIT - DRIZZLE_START), 0.0, 1.0)
	return lerpf(RAIN_MIN, 1.0, u)

func _update_effects(delta: float) -> void:
	if state == "paused":
		return
	var lv := rain_level() * rain_fade
	# gotas
	var spd_f := lerpf(0.55, 1.0, lv)
	for k in drops.size():
		var d: Vector3 = drops[k]
		d.y += d.z * spd_f * delta
		d.x -= lerpf(30.0, 140.0, lv) * delta
		if d.y > view_h or d.x < -20.0:
			d = Vector3(randf() * (view_w + 200.0), -randf() * 60.0, randf_range(520.0, 800.0))
		drops[k] = d
	# relâmpagos (só com chuva forte)
	flash = maxf(0.0, flash - delta)
	if lv > 0.55 and flash <= 0.0 and randf() < 0.004 * lv * 60.0 * delta:
		flash = 0.3
		bolt = PackedVector2Array()
		var bx := randf_range(80.0, view_w - 80.0)
		var by := 60.0
		while by < 300.0:
			bolt.append(Vector2(bx, by))
			bx += randf_range(-25.0, 25.0)
			by += randf_range(25.0, 45.0)
	# voo dos animais capturados até ao painel
	for k in range(fly.size() - 1, -1, -1):
		fly[k]["t"] += delta
		if fly[k]["t"] >= CAPTURE_ANIM_TIME:
			_arrive(k)
	for i in slot_pop.size():
		slot_pop[i] = maxf(0.0, slot_pop[i] - delta)
	_tick_parts(parts, delta)
	_tick_parts(hud_parts, delta)
	for k in range(floaters.size() - 1, -1, -1):
		var f: Dictionary = floaters[k]
		f["p"] = Vector2(f["p"]) + Vector2(0, -45.0 * delta)
		f["l"] = float(f["l"]) - delta * 0.9
		if f["l"] <= 0.0:
			floaters.remove_at(k)
	if state in ["play", "flood", "ark"]:
		mt -= delta
	if state == "win":
		fw_timer -= delta
		if fw_timer <= 0.0:
			fw_timer = randf_range(0.2, 0.5)
			firework(hud_parts, Vector2(randf_range(100.0, view_w - 100.0), randf_range(90.0, 260.0)))

# O animal chegou ao painel: conta-o, "pop" na casa e faíscas.
func _arrive(k: int) -> void:
	var f: Dictionary = fly[k]
	var slot: int = f["slot"]
	got[slot] = f["sp"]
	counted += 1
	slot_pop[slot] = 0.6
	burst(hud_parts, slot_pos(slot), 14)
	fly.remove_at(k)
	if counted >= GOAL and not goal_done:
		_on_goal()

# Posição (x do painel) – o painel de contagem fica centrado no ecrã.
func panel_x() -> float:
	return view_w * 0.5 - 254.0

func slot_pos(i: int) -> Vector2:
	return Vector2(panel_x() + 192.0 + i * 34.0, 42.0)  # centro da casa i

func burst(arr: Array, c: Vector2, n: int, fixed := Color(0, 0, 0, 0)) -> void:
	for i in n:
		var a := randf() * TAU
		var sp := randf_range(80.0, 260.0)
		var col: Color
		if fixed.a > 0.0:
			col = fixed
		else:
			col = STAR_COLS[randi() % 5]
		arr.append({"p": c, "v": Vector2(cos(a), sin(a) - 0.6) * sp, "l": 1.0, "c": col, "s": randf_range(4.0, 8.0), "g": 500.0})

func firework(arr: Array, c: Vector2) -> void:
	var col: Color = STAR_COLS[randi() % 5]
	for i in 32:
		var a := i / 32.0 * TAU
		var sp := randf_range(90.0, 190.0)
		arr.append({"p": c, "v": Vector2(cos(a), sin(a)) * sp, "l": 1.6, "c": col, "s": randf_range(3.0, 5.5), "g": 110.0})

func _tick_parts(arr: Array, delta: float) -> void:
	for k in range(arr.size() - 1, -1, -1):
		var p: Dictionary = arr[k]
		var v: Vector2 = p["v"]
		v.y += float(p["g"]) * delta
		p["v"] = v
		p["p"] = Vector2(p["p"]) + v * delta
		p["l"] = float(p["l"]) - delta * 1.1
		if p["l"] <= 0.0:
			arr.remove_at(k)

# =====================================================================
# 8) HELPERS DE DESENHO
# =====================================================================
func _tex(path: String) -> Texture2D:
	if tex_cache.has(path):
		return tex_cache[path]
	var res: Texture2D = null
	if ResourceLoader.exists(path):
		res = load(path)
	tex_cache[path] = res
	return res

func _h(n: int) -> float:  # número pseudo-aleatório fixo (0..1) para posicionar árvores
	return fposmod(sin(float(n) * 12.9898) * 43758.5453, 1.0)

# Muda a "camada" de desenho (mundo com câmara, parallax, ecrã...).
func set_layer(xf: Transform2D) -> void:
	cur_base = xf
	draw_set_transform_matrix(xf)

func make_xf(o: Vector2, rot: float, sx: float, sy: float, flip: float) -> Transform2D:
	var c := cos(rot)
	var s := sin(rot)
	return Transform2D(Vector2(c * sx * flip, s * sx * flip), Vector2(-s * sy, c * sy), o)

func txt(s: String, cx: float, y: float, size: int, col := Color.WHITE) -> void:
	draw_string(font, Vector2(cx - 300.0, y), s, HORIZONTAL_ALIGNMENT_CENTER, 600.0, size, col)

func box(r: Rect2, fill: Color, border: Color) -> void:
	draw_rect(r, fill)
	draw_rect(r, border, false, 3.0)

func ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 16:
		var a := i / 16.0 * TAU
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)

func star(p: Vector2, s: float, col: Color) -> void:
	var r := s * 0.35
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -s), p + Vector2(r, -r), p + Vector2(s, 0), p + Vector2(r, r), p + Vector2(0, s), p + Vector2(-r, r), p + Vector2(-s, 0), p + Vector2(-r, -r)]), col)

func wave_poly(x0: float, x1: float, y0: float, amp: float, fq: float, sp: float, col: Color) -> void:
	var pts := PackedVector2Array()
	var n := int(ceil((x1 - x0) / 20.0)) + 1
	for i in n:
		var x := minf(x0 + i * 20.0, x1)
		pts.append(Vector2(x, y0 + sin(x * fq + t * sp) * amp))
	var poly := pts.duplicate()
	poly.append(Vector2(x1, SCREEN_H + 40.0))
	poly.append(Vector2(x0, SCREEN_H + 40.0))
	draw_colored_polygon(poly, col)
	draw_polyline(pts, Color(1, 1, 1, 0.45), 3.0)

# Desenha um animal (origem = pés). Usa a imagem se existir, senão um bichinho de reserva.
func draw_animal(i: int, xf: Transform2D, h: float, mod := Color.WHITE) -> void:
	draw_set_transform_matrix(cur_base * xf)
	var tx := _tex(ANIMAL_PATH % i)
	if tx != null:
		var ts := tx.get_size()
		var sc := h / ts.y
		var w := ts.x * sc
		draw_texture_rect(tx, Rect2(-w / 2.0, -h, w, h), false, mod)
	else:
		var col := Color.from_hsv(fposmod(i * 0.137, 1.0), 0.55, 0.95)
		col.a = mod.a
		draw_circle(Vector2(0, -h * 0.42), h * 0.40, col)
		draw_circle(Vector2(h * 0.30, -h * 0.72), h * 0.21, col)
		draw_circle(Vector2(h * 0.36, -h * 0.76), h * 0.04, Color(0, 0, 0, mod.a))
		draw_rect(Rect2(-h * 0.25, -h * 0.10, h * 0.10, h * 0.10), col.darkened(0.3))
		draw_rect(Rect2(h * 0.10, -h * 0.10, h * 0.10, h * 0.10), col.darkened(0.3))
	draw_set_transform_matrix(cur_base)

# =====================================================================
# 9) DESENHO PRINCIPAL – ordem: céu > fundo (parallax) > mundo > chuva > água > HUD
# =====================================================================
func _draw() -> void:
	var lv := rain_level() * rain_fade
	draw_sky(lv)
	# fundo com parallax (move-se mais devagar que a câmara = profundidade)
	draw_hills(0.25, 330.0, Color("14283f").lerp(Color("0a1220"), lv))
	draw_trees(0.35, GY - 10.0, Color("0f2d2d").lerp(Color("08171a"), lv), 150.0, 110.0, 11)
	draw_trees(0.70, GY + 6.0, Color("14402f").lerp(Color("0b2219"), lv), 190.0, 150.0, 47)
	# mundo (câmara + deslocamento vertical se o ecrã for mais alto que 540)
	set_layer(Transform2D(0.0, Vector2(-cam_x, off_y)))
	draw_ground()
	draw_platforms()
	draw_blocks()
	draw_ark()
	draw_animals_world()
	for e in enemies:
		if absf(float(e["x"]) - (cam_x + view_w * 0.5)) < view_w * 0.5 + 140.0:
			draw_laugher(e)
	draw_followers()
	draw_noe()
	for p in parts:
		var a: float = clampf(p["l"], 0.0, 1.0)
		var col: Color = p["c"]
		col.a = a
		star(p["p"], float(p["s"]) * (0.5 + a * 0.5), col)
	for f in floaters:
		var fa: float = clampf(f["l"], 0.0, 1.0)
		var fp: Vector2 = f["p"]
		txt(f["txt"], fp.x, fp.y, 26, Color(1.0, 0.85, 0.25, fa))
	# ecrã
	set_layer(Transform2D.IDENTITY)
	draw_rain(lv)
	draw_flood()
	draw_hud()

func draw_sky(lv: float) -> void:
	var top := Color("1b2a5c").lerp(Color("070b14"), lv)
	var bot := Color("5a78b0").lerp(Color("1c2740"), lv)
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(view_w, 0), Vector2(view_w, view_h), Vector2(0, view_h)]), PackedColorArray([top, top, bot, bot]))
	var sa := 1.0 - lv
	for k in 40:
		var s2 := (0.45 + 0.45 * sin(t * 2.0 + k)) * sa
		draw_circle(Vector2(fposmod(k * 97.3, view_w), fposmod(k * 53.7, 240.0) + 8.0), 1.4, Color(1, 1, 0.9, s2))
	var mx := view_w - 120.0
	draw_circle(Vector2(mx, 110), 30.0, Color(0.96, 0.95, 0.82, sa))
	draw_circle(Vector2(mx + 12.0, 102), 27.0, top.lerp(bot, 0.2) * Color(1, 1, 1, sa))
	var cc := Color(0.5, 0.58, 0.75, 0.9).lerp(Color(0.12, 0.14, 0.22, 0.97), lv)
	for k in 5:
		var cx := fposmod(t * (8.0 + k * 3.0) + k * 260.0, view_w + 240.0) - 120.0
		var cy := 55.0 + k * 35.0
		var sz := 24.0 + lv * 10.0
		for o in [Vector2(-30, 6), Vector2(0, -6), Vector2(30, 6), Vector2(0, 10)]:
			draw_circle(Vector2(cx, cy) + o, sz, cc)

func draw_hills(factor: float, base_y: float, col: Color) -> void:
	set_layer(Transform2D(0.0, Vector2(-cam_x * factor, off_y)))
	var x0 := cam_x * factor
	var pts := PackedVector2Array()
	var x := x0 - 30.0
	while x <= x0 + view_w + 60.0:
		pts.append(Vector2(x, base_y + sin(x * 0.004) * 35.0 + sin(x * 0.013) * 14.0))
		x += 30.0
	pts.append(Vector2(x0 + view_w + 60.0, SCREEN_H))
	pts.append(Vector2(x0 - 30.0, SCREEN_H))
	draw_colored_polygon(pts, col)

func draw_trees(factor: float, base_y: float, col: Color, spacing: float, hmin: float, seed_off: int) -> void:
	set_layer(Transform2D(0.0, Vector2(-cam_x * factor, off_y)))
	var k0 := int(cam_x * factor / spacing) - 1
	var n := int(view_w / spacing) + 3
	for k in range(k0, k0 + n):
		var r1 := _h(k * 7 + seed_off)
		var r2 := _h(k * 13 + seed_off + 3)
		var x := k * spacing + r1 * spacing * 0.6
		var th := hmin + r2 * hmin * 0.8
		draw_rect(Rect2(x - 6.0, base_y - th * 0.35, 12.0, th * 0.35), col.darkened(0.3))
		if r1 > 0.5:  # pinheiro: 3 triângulos empilhados
			for j in 3:
				var w := (1.0 - j * 0.25) * th * 0.32
				var by := base_y - th * 0.25 - j * th * 0.24
				draw_colored_polygon(PackedVector2Array([Vector2(x - w, by), Vector2(x + w, by), Vector2(x, by - th * 0.34)]), col)
		else:  # árvore redonda
			draw_circle(Vector2(x, base_y - th * 0.6), th * 0.30, col)
			draw_circle(Vector2(x - th * 0.18, base_y - th * 0.48), th * 0.22, col)
			draw_circle(Vector2(x + th * 0.18, base_y - th * 0.48), th * 0.22, col)

func draw_ground() -> void:
	var xl := cam_x - 40.0
	var xr := cam_x + view_w + 40.0
	# buracos: parede escura + água com ondas
	for p in pits:
		if p.y < xl or p.x > xr:
			continue
		draw_rect(Rect2(p.x, GY, p.y - p.x, SCREEN_H), Color("1a1008"))
		wave_poly(p.x, p.y, GY + 36.0, 4.0, 0.05, 2.0, Color("16406b"))
	for g in ground:
		if g.end.x < xl or g.position.x > xr:
			continue
		draw_rect(Rect2(g.position.x, GY, g.size.x, SCREEN_H), Color("4a3018"))
		draw_rect(Rect2(g.position.x, GY, g.size.x, 12.0), Color("3e8e3a"))
		draw_rect(Rect2(g.position.x, GY + 12.0, g.size.x, 4.0), Color("2c6a2a"))
		var x := maxf(g.position.x, floorf(xl / 24.0) * 24.0)
		while x < minf(g.end.x, xr):
			var hh := 5.0 + _h(int(x)) * 6.0
			draw_line(Vector2(x, GY), Vector2(x + 3.0, GY - hh), Color("52a84a"), 2.0)
			x += 24.0

func draw_platforms() -> void:
	for p in platforms:
		if p.end.x < cam_x - 40.0 or p.position.x > cam_x + view_w + 40.0:
			continue
		draw_rect(Rect2(p.position.x + 10.0, p.end.y, 8.0, GY - p.end.y), Color("3a2210"))
		draw_rect(Rect2(p.end.x - 18.0, p.end.y, 8.0, GY - p.end.y), Color("3a2210"))
		draw_rect(p, Color("8a5a2a"))
		draw_rect(p, Color("3a2210"), false, 2.0)
		draw_rect(Rect2(p.position.x, p.position.y - 4.0, p.size.x, 6.0), Color("3e8e3a"))

func draw_blocks() -> void:
	for i in BLOCKS.size():
		var b: Rect2 = BLOCKS[i]
		if b.end.x < cam_x - 40.0 or b.position.x > cam_x + view_w + 40.0:
			continue
		if i % 2 == 0:  # rocha
			draw_colored_polygon(PackedVector2Array([Vector2(b.position.x, b.end.y), Vector2(b.position.x + 4.0, b.position.y + b.size.y * 0.4), Vector2(b.position.x + b.size.x * 0.3, b.position.y), Vector2(b.position.x + b.size.x * 0.75, b.position.y + 2.0), Vector2(b.end.x, b.position.y + b.size.y * 0.45), Vector2(b.end.x, b.end.y)]), Color("6e7480"))
			draw_polyline(PackedVector2Array([Vector2(b.position.x + 8.0, b.position.y + b.size.y * 0.5), Vector2(b.position.x + b.size.x * 0.3, b.position.y + 6.0), Vector2(b.position.x + b.size.x * 0.7, b.position.y + 8.0)]), Color("9aa0ab"), 3.0)
			draw_rect(Rect2(b.position.x + b.size.x * 0.3, b.position.y - 2.0, b.size.x * 0.4, 5.0), Color("3e8e3a"))
		else:  # tronco
			draw_rect(b, Color("6b4423"))
			draw_rect(b, Color("2a180a"), false, 3.0)
			for j in 3:
				draw_line(Vector2(b.position.x + 4.0, b.position.y + 10.0 + j * 14.0), Vector2(b.end.x - 14.0, b.position.y + 10.0 + j * 14.0), Color("4e3018"), 2.0)
			draw_circle(Vector2(b.end.x - 8.0, b.position.y + b.size.y / 2.0), b.size.y / 2.0 - 2.0, Color("c8985a"))
			draw_arc(Vector2(b.end.x - 8.0, b.position.y + b.size.y / 2.0), b.size.y / 4.0, 0.0, TAU, 16, Color("8a5a2a"), 2.0)

# ---- Arca (fim do nível) ----
func draw_ark() -> void:
	var x0 := ARK_X
	if x0 > cam_x + view_w + 400.0:
		return
	var roof := PackedVector2Array([Vector2(x0 + 60, GY - 130), Vector2(x0 + 110, GY - 200), Vector2(x0 + 290, GY - 200), Vector2(x0 + 330, GY - 130)])
	draw_colored_polygon(roof, Color("8b5a2b"))
	draw_polyline(roof, Color("2a180a"), 4.0)
	draw_rect(Rect2(x0 + 190, GY - 185, 40, 26), Color("2a180a"))
	draw_rect(Rect2(x0 + 194, GY - 181, 32, 18), Color("f3c266"))
	var hull := PackedVector2Array([Vector2(x0, GY - 130), Vector2(x0 + 360, GY - 130), Vector2(x0 + 330, GY), Vector2(x0 + 10, GY)])
	draw_colored_polygon(hull, Color("7a4a24"))
	for k in range(1, 5):
		draw_line(Vector2(x0 + 4.0 + k * 2.0, GY - 130.0 + k * 26.0), Vector2(x0 + 356.0 - k * 6.0, GY - 130.0 + k * 26.0), Color("5b3418"), 2.0)
	draw_polyline(PackedVector2Array([hull[0], hull[1], hull[2], hull[3], hull[0]]), Color("2a180a"), 5.0)
	draw_rect(Rect2(x0, GY - 134.0, 360.0, 8.0), Color("b07a3f"))
	# porta (aberta = escura + luz; fechada = tábuas)
	var door := Rect2(x0 + 12.0, GY - 92.0, 60.0, 92.0)
	if door_closed or not ark_open:
		draw_rect(door, Color("5b3418"))
		for k in 3:
			draw_line(Vector2(door.position.x + 15.0 + k * 15.0, door.position.y), Vector2(door.position.x + 15.0 + k * 15.0, GY), Color("3a2210"), 2.0)
	else:
		draw_rect(door, Color("120a04"))
		draw_circle(door.get_center(), 70.0, Color(1, 0.8, 0.4, 0.12 + 0.05 * sin(t * 4.0)))
	draw_rect(door, Color("2a180a"), false, 3.0)
	# placa "ARCA"
	draw_rect(Rect2(x0 + 100.0, GY - 118.0, 90.0, 26.0), Color("8a5a2a"))
	draw_rect(Rect2(x0 + 100.0, GY - 118.0, 90.0, 26.0), Color("2a180a"), false, 2.0)
	txt("ARCA", x0 + 145.0, GY - 99.0, 18, Color("fff3d6"))
	# seta a saltitar quando a Arca está aberta
	if ark_open and not door_closed:
		var ay := GY - 120.0 + sin(t * 6.0) * 6.0
		draw_colored_polygon(PackedVector2Array([Vector2(x0 - 70, ay - 14), Vector2(x0 - 30, ay), Vector2(x0 - 70, ay + 14)]), Color("ffd23f"))

func draw_animals_world() -> void:
	for a in animals:
		if a["caught"]:
			continue
		var ax: float = a["x"]
		if ax < cam_x - 80.0 or ax > cam_x + view_w + 80.0:
			continue
		var ay: float = a["y"]
		var sp: int = a["sp"]
		var h: float = info(sp)["h"]
		var hop: float = a["hop"]
		var a_t: float = t + float(a["ph"])
		ellipse(Vector2(ax, ay), h * 0.35, 4.0, Color(0, 0, 0, 0.3))
		draw_circle(Vector2(ax, ay - h * 0.5), h * 0.8, Color(1, 0.9, 0.4, 0.08 + 0.05 * sin(t * 3.0)))  # brilho
		draw_animal(sp, make_xf(Vector2(ax, ay - hop * 10.0), sin(a_t * 2.0) * 0.03, 1.0, 1.0 + hop * 0.08, float(a["face"])), h)

# Pessoa que ri (inimigo). Usa o spritesheet (frames em grelha ENEMY_COLS x ENEMY_ROWS);
# se não existir, desenha uma pessoa por código. Olha sempre na direção do Noé.
func draw_laugher(e: Dictionary) -> void:
	var ex: float = e["x"]
	var ey: float = e["y"]
	var ph: float = e["ph"]
	var fl := 1.0 if pos.x >= ex else -1.0  # vira-se para o Noé
	ellipse(Vector2(ex, ey), 20.0, 4.0, Color(0, 0, 0, 0.3))
	if enemy_sheet != null:
		var fw := float(enemy_sheet.get_width()) / ENEMY_COLS
		var fh := float(enemy_sheet.get_height()) / ENEMY_ROWS
		var nf := ENEMY_COLS * ENEMY_ROWS
		var fi := int(t * ENEMY_FPS + ph * 4.0) % nf  # frame atual (desfasado por inimigo)
		var src := Rect2(float(fi % ENEMY_COLS) * fw, float(int(fi / ENEMY_COLS)) * fh, fw, fh)
		var sc := ENEMY_DRAW_H / fh
		var flip := fl if ENEMY_FACES_RIGHT else -fl
		draw_set_transform_matrix(cur_base * make_xf(Vector2(ex, ey), 0.0, 1.0, 1.0, flip))
		draw_texture_rect_region(enemy_sheet, Rect2(-fw * sc / 2.0, -ENEMY_DRAW_H, fw * sc, ENEMY_DRAW_H), src)
		draw_set_transform_matrix(cur_base)
		return
	# --- desenho de reserva ---
	var k := t * 8.0 + ph
	var b := absf(sin(k)) * 3.0  # treme a rir
	var pal := [Color("c0392b"), Color("2e86c1"), Color("8e44ad"), Color("d68910")]
	var col: Color = pal[int(ph * 10.0) % 4]
	var lx := sin(t * 10.0 + ph) * 4.0
	draw_rect(Rect2(ex - 11.0 + lx, ey - 16.0, 8.0, 16.0), Color("2c2c3a"))
	draw_rect(Rect2(ex + 3.0 - lx, ey - 16.0, 8.0, 16.0), Color("2c2c3a"))
	draw_rect(Rect2(ex - 14.0, ey - 50.0 - b, 28.0, 36.0), col)
	draw_line(Vector2(ex + fl * 10.0, ey - 44.0 - b), Vector2(ex + fl * 30.0, ey - 52.0 - b + sin(k * 2.0) * 6.0), Color("e8b887"), 5.0)
	draw_line(Vector2(ex - fl * 10.0, ey - 44.0 - b), Vector2(ex - fl * 4.0, ey - 30.0 - b), Color("e8b887"), 5.0)
	draw_circle(Vector2(ex, ey - 64.0 - b), 15.0, Color("e8b887"))
	draw_arc(Vector2(ex, ey - 66.0 - b), 15.0, PI, TAU, 12, Color("3a2210"), 5.0)
	draw_arc(Vector2(ex - 6.0, ey - 66.0 - b), 3.5, PI, TAU, 6, Color.BLACK, 2.0)
	draw_arc(Vector2(ex + 6.0, ey - 66.0 - b), 3.5, PI, TAU, 6, Color.BLACK, 2.0)
	draw_circle(Vector2(ex + fl * 2.0, ey - 56.0 - b), 5.0 + 2.0 * absf(sin(k)), Color("5a0f0f"))
	draw_circle(Vector2(ex - 9.0, ey - 60.0 - b + fposmod(k, 1.0) * 6.0), 2.0, Color("6bd6ff"))
	draw_circle(Vector2(ex + 9.0, ey - 60.0 - b + fposmod(k + 0.5, 1.0) * 6.0), 2.0, Color("6bd6ff"))
	txt("HA HA HA!", ex, ey - 94.0 - b, 14, Color("ffe9a8"))

# Animais já resgatados a seguir o Noé até à Arca
func draw_followers() -> void:
	if state != "ark" and state != "win":
		return
	for i in ark_list.size():
		var x := ark_start_x - ARK_SPACING * (i + 1) + ARK_WALK_SPEED * ark_t
		if x > ARK_X + 60.0:
			continue
		var h: float = info(ark_list[i])["h"]
		var a := clampf(1.0 - (x - ARK_X) / 60.0, 0.0, 1.0)
		var hp := absf(sin(t * 10.0 + i)) * 5.0
		draw_animal(ark_list[i], make_xf(Vector2(x, GY - hp), 0.0, 1.0, 1.0, 1.0), h, Color(1, 1, 1, a))

# Noé (de lado). Usa left.png/right.png se existirem; senão um desenho de reserva.
# MORTE "hit": 1) choque (pisca vermelho e treme) 2) salta e cai DE COSTAS, deslizando
#              3) fica deitado com estrelinhas a girar e desvanece.
# MORTE "water": afunda devagar com bolhas e desvanece.
func draw_noe() -> void:
	var alpha := 1.0
	var o := pos
	var rot := 0.0
	var flip := face
	var tint := Color.WHITE
	var stars := false
	if state == "ark" or state == "win":
		alpha = clampf(1.0 - (pos.x - ARK_X) / 60.0, 0.0, 1.0)
	if state == "dying":
		var u := clampf(dying_t / DEATH_ANIM_TIME, 0.0, 1.0)
		o = dying_pos
		if death_kind == "water":
			o.y += u * 50.0
			alpha = 1.0 - u * 0.85
		else:
			var shock := clampf(u / 0.15, 0.0, 1.0)         # 0..1 durante o choque
			var fall := clampf((u - 0.15) / 0.40, 0.0, 1.0)  # 0..1 durante a queda
			var e := 1.0 - pow(1.0 - fall, 3.0)              # suaviza o fim da queda
			rot = -face * (PI * 0.5) * e                     # tomba para trás
			o.x += sin(t * 70.0) * 3.0 * (1.0 - shock) - face * 34.0 * e
			o.y -= sin(fall * PI) * 30.0 + sin(absf(rot)) * 14.0
			if u < 0.5 and int(t * 18.0) % 2 == 0:
				tint = Color(1.0, 0.35, 0.35)
			alpha = 1.0 - clampf((u - 0.75) / 0.25, 0.0, 1.0)
			stars = fall >= 1.0
	else:
		o.y -= absf(sin(t * 12.0)) * 3.0 if noe_walking else 0.0
		ellipse(Vector2(pos.x, GY if on_ground else pos.y), 16.0, 4.0, Color(0, 0, 0, 0.3))
	if alpha <= 0.0:
		return
	draw_circle(o + Vector2(0, -40), 70.0, Color(1, 0.85, 0.5, 0.08 * alpha))
	var sy := 1.0
	if not on_ground and state != "dying":
		sy = 1.0 + clampf(-vel.y / 3500.0, -0.06, 0.08)  # estica no salto
	var tx := _tex(NOE_PATH % ("right" if face > 0.0 else "left"))
	if tx != null:
		var ts := tx.get_size()
		var sc := NOE_DRAW_H / ts.y
		draw_set_transform_matrix(cur_base * make_xf(o, rot, 1.0, sy, 1.0))
		draw_texture_rect(tx, Rect2(-ts.x * sc / 2.0, -NOE_DRAW_H, ts.x * sc, NOE_DRAW_H), false, Color(tint.r, tint.g, tint.b, alpha))
	else:
		draw_set_transform_matrix(cur_base * make_xf(o, rot, 1.0, sy, flip))
		var k := sin(t * 12.0) if noe_walking else 0.0
		draw_rect(Rect2(-9.0 + k * 5.0, -16.0, 8.0, 16.0), Color(0.36, 0.2, 0.09, alpha))
		draw_rect(Rect2(1.0 - k * 5.0, -16.0, 8.0, 16.0), Color(0.36, 0.2, 0.09, alpha))
		draw_colored_polygon(PackedVector2Array([Vector2(-14, -16), Vector2(14, -16), Vector2(11, -58), Vector2(-11, -58)]), Color(tint.r * 0.24 + 0.0, 0.44 * tint.g, 0.71 * tint.b, alpha))
		draw_rect(Rect2(-13.0, -40.0, 26.0, 5.0), Color(1, 0.82, 0.25, alpha))
		draw_circle(Vector2(0, -68), 13.0, Color(0.91, 0.72, 0.53, alpha))
		draw_colored_polygon(PackedVector2Array([Vector2(-9, -64), Vector2(9, -64), Vector2(0, -42)]), Color(0.92, 0.92, 0.92, alpha))
		draw_arc(Vector2(0, -70), 14.0, PI, TAU, 12, Color(0.92, 0.92, 0.92, alpha), 5.0)
		draw_circle(Vector2(5, -70), 1.8, Color(0, 0, 0, alpha))
	draw_set_transform_matrix(cur_base)
	# estrelinhas a girar sobre a cabeça do Noé caído
	if stars:
		var head := o + Vector2(-face * 80.0, -34.0)
		for j in 3:
			var a := t * 6.0 + j * TAU / 3.0
			star(head + Vector2(cos(a) * 24.0, sin(a) * 8.0), 6.0, Color(1.0, 0.85, 0.25, alpha))
	# água por cima do Noé quando se afoga + bolhas
	if state == "dying" and death_kind == "water":
		for p in pits:
			if dying_pos.x > p.x and dying_pos.x < p.y:
				wave_poly(p.x, p.y, GY + 36.0, 4.0, 0.05, 2.0, Color(0.09, 0.25, 0.42, 0.75))
		var u2 := clampf(dying_t / DEATH_ANIM_TIME, 0.0, 1.0)
		for j in 5:
			var by := GY + 70.0 - fposmod(u2 * 60.0 + j * 14.0, 60.0)
			draw_circle(Vector2(dying_pos.x + sin(t * 5.0 + j) * 12.0, by), 2.0 + j % 3, Color(1, 1, 1, 0.5))

# ---- ecrã: chuva, relâmpago, escurecimento, dilúvio ----
func draw_rain(lv: float) -> void:
	if lv > 0.0:
		var n := mini(int(MAX_DROPS * lv), drops.size())
		var ln := lerpf(6.0, 16.0, lv)
		var al := lerpf(0.25, 0.55, lv)
		var w := 1.0 if lv < 0.5 else 1.5
		for k in n:
			var d: Vector3 = drops[k]
			draw_line(Vector2(d.x, d.y), Vector2(d.x + ln * 0.17, d.y - ln), Color(0.7, 0.8, 1.0, al), w)
		draw_rect(Rect2(0, 0, view_w, view_h), Color(0, 0.02, 0.1, lv * 0.35))
	if flash > 0.0:
		draw_rect(Rect2(0, 0, view_w, view_h), Color(0.75, 0.8, 1.0, flash * 1.0))
		if bolt.size() > 1:
			draw_polyline(bolt, Color(1, 1, 0.85), 3.0)

func draw_flood() -> void:
	if flood_t <= 0.0:
		return
	var u := clampf(flood_t / FLOOD_DURATION, 0.0, 1.0)
	var wy := view_h - u * (view_h + 40.0)
	var pts := PackedVector2Array()
	for x in range(0, int(view_w) + 21, 20):
		pts.append(Vector2(x, wy + sin(x * 0.03 + t * 3.0) * 8.0))
	var poly := pts.duplicate()
	poly.append(Vector2(view_w, view_h))
	poly.append(Vector2(0, view_h))
	draw_colored_polygon(poly, Color(0.09, 0.25, 0.42, 0.85))
	draw_polyline(pts, Color(1, 1, 1, 0.5), 3.0)

# ---- HUD: nível (canto esq.), painel de contagem (centro), tempo (canto dir.), mensagem ----
func draw_hud() -> void:
	if state == "intro":
		return
	# nível – canto superior esquerdo
	box(Rect2(12, 10, 190, 40), Color(0, 0, 0, 0.5), Color("ffd23f"))
	draw_string(font, Vector2(24, 37), "NÍVEL 1", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("ffd23f"))
	# PAINEL DE CONTAGEM DE ANIMAIS – centrado
	var px := panel_x()
	box(Rect2(px, 10, 534, 64), Color("6b3f1a"), Color("2a180a"))
	draw_string(font, Vector2(px + 14, 34), "Animais resgatados", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("fff3d6"))
	draw_string(font, Vector2(px + 14, 64), "%d / %d" % [counted, GOAL], HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("ffd23f"))
	for i in GOAL:
		var c := slot_pos(i)
		var filled := got[i] >= 0
		box(Rect2(c.x - 14.0, c.y - 14.0, 28.0, 28.0), Color(0, 0, 0, 0.35), Color("ffd23f") if filled else Color("3a2210"))
		if filled:
			var pp := 1.0 + slot_pop[i] * 0.7
			draw_animal(got[i], make_xf(Vector2(c.x, c.y + 12.0), 0.0, 1.0, 1.0, 1.0), 24.0 * pp)
		else:
			txt("?", c.x, c.y + 6.0, 16, Color(1, 1, 1, 0.25))
	# animais a voar para o painel
	for f in fly:
		var u := clampf(float(f["t"]) / CAPTURE_ANIM_TIME, 0.0, 1.0)
		var e := u * u * (3.0 - 2.0 * u)
		var from: Vector2 = f["from"]
		var to := slot_pos(int(f["slot"]))
		var p := from.lerp(to, e) + Vector2(0, -sin(u * PI) * 90.0)
		draw_animal(int(f["sp"]), make_xf(p + Vector2(0, float(f["h"]) * 0.2), u * 0.8, 1.0, 1.0, 1.0), lerpf(float(f["h"]), 24.0, e))
	for p in hud_parts:
		var a: float = clampf(p["l"], 0.0, 1.0)
		var col: Color = p["c"]
		col.a = a
		star(p["p"], float(p["s"]) * (0.5 + a * 0.5), col)
	# tempo – canto superior direito (à esquerda do botão de pausa)
	var tx0 := view_w - 188.0
	var low := time_left < 10.0 and not goal_reached()
	box(Rect2(tx0, 10, 110, 36), Color("7a1f1f") if low else Color("0d3552"), Color.WHITE)
	draw_string(font, Vector2(tx0 + 12, 35), "Tempo " + fmt(time_left), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("ff8a8a") if (low and fmod(t, 1.0) < 0.5) else Color.WHITE)
	var fr := clampf(time_left / TIME_LIMIT, 0.0, 1.0)
	draw_rect(Rect2(tx0, 50, 110, 8), Color(0, 0, 0, 0.5))
	draw_rect(Rect2(tx0, 50, 110.0 * fr, 8), Color("6bd6ff").lerp(Color("ff5a5a"), 1.0 - fr))
	var tick := tx0 + 110.0 * ((TIME_LIMIT - DRIZZLE_START) / TIME_LIMIT)  # marca onde começa o sereno
	draw_line(Vector2(tick, 48), Vector2(tick, 60), Color.WHITE, 2.0)
	# mensagem – centro, em baixo
	if state != "win" and mt > 0.0:
		draw_rect(Rect2(view_w * 0.5 - 296.0, view_h - 50.0, 592, 38), Color(0.05, 0.2, 0.32, 0.87))
		txt(msg, view_w * 0.5, view_h - 26.0, 14)
