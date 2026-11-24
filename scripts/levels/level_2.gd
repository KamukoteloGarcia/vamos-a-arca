extends Node2D
# =====================================================================
# NÍVEL 1 – "Vamos à Arca" – Godot 4.x   (versão 2)
# Resgata animais na floresta antes do dilúvio e entra na Arca.
#
# FILOSOFIA (a mesma do Nível 3):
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
var time_limit := 120.0         # segundos até ao dilúvio (escolhido pelo jogador: Game.level1_time)
const GOAL := 15                # animais necessários para salvar o nível
var drizzle_start := 30.0       # segundo em que começa o sereno (25% do tempo)
const RAIN_MIN := 0.08          # intensidade da chuva quando começa (0..1)
const MAX_DROPS := 400          # nº máximo de gotas (chuva forte)
const FLOOD_DURATION := 4.0     # segundos que a água demora a subir no dilúvio
const AUTO_RESTART_ON_DEATH := true  # true = morreu e reinicia logo; false = mostra "Game Over"
const DEATH_ANIM_TIME := 1.6    # duração da animação de morte
const CAPTURE_ANIM_TIME := 0.7  # duração do voo do animal até ao painel
const CAM_SMOOTH := 8.0         # suavidade da câmara (maior = cola mais ao Noé)
const PIXEL_ART := false        # true = imagens sem suavização (pixel art nítido)

# Noé (movimento)
const WALK_SPEED := 300.0       # velocidade a andar (px/s)
const RUN_SPEED := 430.0        # velocidade a correr (depois de manter a direção RUN_AFTER s)
const RUN_AFTER := 0.5
const JUMP_SPEED := -740.0      # força do salto (mais negativo = salta mais alto)
const GRAVITY := 1000.0
const COYOTE_TIME := 0.10       # tolerância para saltar logo depois de sair da borda
const JUMP_BUFFER := 0.10       # tolerância para carregar no salto um pouco antes de aterrar
const NOE_W := 34.0             # largura da caixa de colisão do Noé
const NOE_H := 80.0             # altura da caixa de colisão do Noé
const NOE_DRAW_H := 104.0       # altura com que o Noé é desenhado
const ARK_WALK_SPEED := 150.0   # velocidade de Noé/animais a entrar na Arca
const ARK_SPACING := 46.0       # distância entre os animais na fila para a Arca

# Mundo (resolução de DESIGN; o ecrã real pode ser mais largo/alto, ver _layout)
const SCREEN_W := 1166.0
const SCREEN_H := 656.0
const WORLD_W := 7600.0         # largura total do nível
const GY := 430.0               # altura do chão
const ARK_X := 7200.0           # posição (x) da Arca no fim do nível
const CHECKPOINT_X := 3980.0    # bandeira a meio do nível (ao morrer, recomeças aqui)

# Imagens (opcionais – se não existirem, usa desenhos de reserva)
const ANIMAL_PATH := "res://assets/animals/%d.png"

# Inimigo (zombadores desenhados por CharacterArt.draw_person)
const ENEMY_DRAW_H := 92.0      # altura com que o inimigo é desenhado
const ENEMY_HIT_W := 34.0       # caixa de colisão do inimigo (largura)
const ENEMY_HIT_H := 76.0       # caixa de colisão do inimigo (altura)

# =====================================================================
# 2) DADOS DO NÍVEL (layout) – desenha o mapa aqui
# =====================================================================
# Troços de chão [x_inicio, x_fim]. Os espaços entre troços são BURACOS (água) – cair = morrer.
const GROUND_SEGS := [[0.0, 700.0], [840.0, 1500.0], [1640.0, 2300.0], [2440.0, 3400.0],
	[3900.0, 5000.0], [5150.0, 6000.0], [6500.0, WORLD_W]]

# Obstáculos no chão (pedras/troncos): Rect2(x, y, largura, altura). É preciso saltar por cima.
const BLOCKS := [
	Rect2(1000, GY - 45, 60, 45),
	Rect2(1900, GY - 60, 50, 60),
	Rect2(2750, GY - 50, 70, 50),
	Rect2(3220, GY - 55, 55, 55),
	Rect2(4440, GY - 50, 55, 50),
	Rect2(4290, GY - 64, 60, 64),
	Rect2(5560, GY - 58, 60, 58),
	Rect2(6820, GY - 50, 60, 50)]

# Plataformas no ar (só se pisa por cima): Rect2(x, y, largura, espessura).
const PLATFORMS := [
	Rect2(300, GY - 110, 140, 16),
	Rect2(1150, GY - 110, 150, 16),
	Rect2(1310, GY - 200, 130, 16),
	Rect2(2050, GY - 120, 150, 16),
	Rect2(2550, GY - 110, 140, 16),
	Rect2(2860, GY - 120, 140, 16),
	Rect2(3040, GY - 230, 130, 16),
	Rect2(4060, GY - 110, 140, 16),
	Rect2(4400, GY - 210, 130, 16),
	Rect2(4580, GY - 310, 130, 16),
	Rect2(4760, GY - 160, 140, 16),
	Rect2(5300, GY - 120, 150, 16),
	Rect2(5500, GY - 230, 140, 16),
	Rect2(6650, GY - 120, 140, 16),
	Rect2(6880, GY - 220, 130, 16)]

# Plataformas que se movem (sobre os buracos grandes): vão de x0 a x1 (posição da esquerda).
const MOVERS := [
	{"x0": 3420.0, "x1": 3770.0, "y": GY - 30.0, "w": 120.0, "spd": 120.0},
	{"x0": 6020.0, "x1": 6220.0, "y": GY - 60.0, "w": 110.0, "spd": 95.0},
	{"x0": 6260.0, "x1": 6390.0, "y": GY - 150.0, "w": 110.0, "spd": 80.0}]

# Animais do nível: "sp" = índice da espécie (igual ao Nível 3), "x" e "y" = onde estão (y = pés).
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
	{"sp": 1, "x": 3100.0, "y": GY},
	{"sp": 17, "x": 2660.0, "y": GY},
	{"sp": 24, "x": 3100.0, "y": GY - 230},
	{"sp": 25, "x": 4640.0, "y": GY - 310},
	{"sp": 28, "x": 4900.0, "y": GY},
	{"sp": 29, "x": 5570.0, "y": GY - 230},
	{"sp": 30, "x": 5850.0, "y": GY},
	{"sp": 31, "x": 6720.0, "y": GY - 120},
	{"sp": 32, "x": 7050.0, "y": GY}]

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
	26: {"mode": "hop", "h": 40.0},
	17: {"mode": "walk", "h": 68.0, "range": 20.0},
	24: {"mode": "walk", "h": 44.0, "range": 14.0},
	25: {"mode": "hop", "h": 34.0},
	28: {"mode": "hop", "h": 28.0},
	29: {"mode": "idle", "h": 72.0},
	30: {"mode": "walk", "h": 84.0, "range": 22.0},
	31: {"mode": "hop", "h": 44.0},
	32: {"mode": "idle", "h": 64.0}}
const DEFAULT_INFO := {"mode": "idle", "h": 56.0, "range": 0.0}

# Inimigos (pessoas que riem). Patrulham de x0 a x1 à velocidade "spd". Tocar = Noé morre.
const ENEMY_DEFS := [
	{"x0": 430.0, "x1": 590.0, "y": GY, "spd": 70.0},
	{"x0": 1100.0, "x1": 1250.0, "y": GY, "spd": 80.0},
	{"x0": 1680.0, "x1": 1850.0, "y": GY, "spd": 75.0},
	{"x0": 2480.0, "x1": 2680.0, "y": GY, "spd": 85.0},
	{"x0": 2950.0, "x1": 3150.0, "y": GY, "spd": 70.0},
	{"x0": 4080.0, "x1": 4260.0, "y": GY, "spd": 80.0},
	{"x0": 4560.0, "x1": 4950.0, "y": GY, "spd": 95.0},
	{"x0": 5200.0, "x1": 5480.0, "y": GY, "spd": 85.0},
	{"x0": 5680.0, "x1": 5950.0, "y": GY, "spd": 100.0},
	{"x0": 6540.0, "x1": 6780.0, "y": GY, "spd": 90.0},
	{"x0": 6900.0, "x1": 7120.0, "y": GY, "spd": 105.0}]

const STAR_COLS := [Color("ffd23f"), Color("ff7b54"), Color("6bd6ff"), Color("9be564"), Color("ff8ad8")]
const NAMES := ["Vacas","Cavalos","Ovelhas","Cabras","Porcos","Galinhas","Leões","Elefantes","Zebras","Girafas","Tigres","Ursos","Cães","Gatos","Coelhos","Patos","Perus","Bois","Lobos","Rinocerontes","Hipopótamos","Macacos","Cangurus","Crocodilos","Gansos","Pombos","Papagaios","Tartarugas","Hamsters","Lamas","Camelos","Galos","Burros","Águias","Corujas","Flamingos","Pinguins","Pavões","Cobras","Lagartos","Cisnes","Sapos"]

# =====================================================================
# 3) VARIÁVEIS DE ESTADO
# =====================================================================
var state := "intro"        # intro | play | paused | dying | flood | ark | win | lose
var pause_prev := "play"
var t := 0.0                # relógio global das animações
var font: Font = UiKit.font(800)
var tex_cache: Dictionary = {}
var safe := Rect2(0, 0, SCREEN_W, SCREEN_H)  # área segura (notch / cantos arredondados)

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
var time_left := time_limit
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
var movers: Array = []            # plataformas móveis (posição atual)
var checkpoint_on := false
var cp_t := 0.0                   # animação da bandeira a subir
var invuln := 0.0                 # invencível por instantes depois de renascer
var lives := Game.LIVES           # 3 vidas: cair, ser apanhado ou o dilúvio tiram uma
var lost_t := 0.0                 # animação do coração a partir
var coins: Array = []             # moedas no mundo {"p": Vector2, "got": bool}
var coin_count := 0
var sign_t := 0.0                 # placa "Ajuda Noé..." no início
var trail: Array = []             # caminho do Noé (os animais resgatados seguem-no)
var idle_t := 0.0                 # tempo parado (depois de 5 s, o Noé adormece)
var run_hold := 0.0               # há quanto tempo mantém a direção (para começar a correr)
var noe_anim := NoeAnimator.new() # máquina de estados da animação do Noé
const MOCKS := ["HA HA HA!", "Um barco sem mar?!", "Chuva? Que piada!", "Olha o velho Noé!", "Onde está a água?", "HI HI HI!"]
const REF := "res://assets/ui/ref/%s.png"   # peças recortadas da ilustração oficial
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
var pause_btn: BaseButton
var pause_ui: Control
var intro_ui: Control
var win_ui: Control
var lose_ui: Control

# =====================================================================
# 4) INICIALIZAÇÃO
# =====================================================================
func _ready() -> void:
	Game.music("level1")
	# --- garante que o jogo ocupa o ecrã todo ---
	position = Vector2.ZERO          # um Node2D deslocado no editor desloca o desenho todo
	scale = Vector2.ONE
	rotation = 0.0
	# uma Camera2D na cena (mesmo dentro do Player antigo) estragaria o enquadramento
	for c in find_children("*", "Camera2D", true, false):
		(c as Camera2D).enabled = false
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
	_build_level()
	_make_touch_buttons()
	_make_ui()
	_layout()
	_start_level()
	set_state("play")  # começa logo a jogar (sem janela de introdução)

func _add_action(n: String, keys: Array) -> void:
	if not InputMap.has_action(n):
		InputMap.add_action(n)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(n, e)

# Reposiciona tudo o que depende do tamanho do ecrã (botões, HUD), respeitando
# a área segura do telemóvel (notch / cantos arredondados).
func _layout() -> void:
	var vs := get_viewport_rect().size
	view_w = vs.x
	view_h = vs.y
	off_y = maxf(0.0, view_h - SCREEN_H)
	safe = Game.safe_rect(get_viewport())
	var m := 18.0
	if pause_btn != null:
		pause_btn.position = Vector2(safe.end.x - pause_btn.custom_minimum_size.x - m, safe.position.y + 10.0)
	for b in touch_btns:
		var bw: float = b.texture_normal.get_width() * b.scale.x
		var bh: float = b.texture_normal.get_height() * b.scale.y
		var by := safe.end.y - bh - m
		match String(b.name):
			"left": b.position = Vector2(safe.position.x + m + 6.0, by)                  # canto inferior esquerdo
			"right": b.position = Vector2(safe.position.x + m + 6.0 + bw + 20.0, by)
			"jump": b.position = Vector2(safe.end.x - bw - m - 6.0, by)                  # canto inferior direito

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
	# ponte de madeira sobre o primeiro rio (como na ilustração)
	platforms.append(Rect2(GROUND_SEGS[0][1], GY, GROUND_SEGS[1][0] - GROUND_SEGS[0][1], 14.0))

# (Re)inicia o nível do zero. Chamado ao começar, ao morrer e nos botões "Reiniciar".
# Moedas: arcos sobre os buracos, filas por cima das plataformas e algumas no chão.
func _make_coins() -> void:
	coins.clear()
	for i in range(1, GROUND_SEGS.size()):
		var a: float = GROUND_SEGS[i - 1][1]
		var b: float = GROUND_SEGS[i][0]
		for k in 5:
			var u := k / 4.0
			coins.append({"p": Vector2(lerpf(a - 20.0, b + 20.0, u), GY - 70.0 - sin(u * PI) * 110.0), "got": false})
	for p in PLATFORMS:
		var r: Rect2 = p
		for k in 3:
			coins.append({"p": Vector2(r.position.x + r.size.x * (0.25 + k * 0.25), r.position.y - 40.0), "got": false})
	var x := 250.0
	while x < ARK_X - 200.0:
		var on_ground := false
		for g in GROUND_SEGS:
			if x > float(g[0]) + 30.0 and x < float(g[1]) - 30.0:
				on_ground = true
		if on_ground:
			coins.append({"p": Vector2(x, GY - 40.0), "got": false})
		x += 430.0

func _start_level() -> void:
	noe_anim.reset()
	run_hold = 0.0
	_make_coins()
	coin_count = 0
	sign_t = 6.0
	trail.clear()
	time_limit = float(Game.level1_time)
	drizzle_start = time_limit * 0.25
	time_left = time_limit
	checkpoint_on = false
	cp_t = 0.0
	invuln = 0.0
	movers.clear()
	for m in MOVERS:
		var mm: Dictionary = m.duplicate()
		mm["x"] = m["x0"]
		mm["dir"] = 1.0
		mm["dx"] = 0.0
		movers.append(mm)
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
		e["look"] = enemies.size()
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
	mt = 0.0  # a placa "Ajuda Noé a recolher os animais!" faz a introdução

func say(s: String, secs: float) -> void:
	msg = s
	mt = secs

func fmt(sec: float) -> String:
	var n := int(ceil(sec))
	return "%d:%02d" % [n / 60, n % 60]

func goal_reached() -> bool:
	return counted + fly.size() >= GOAL

# =====================================================================
# 5) INTERFACE (UiKit: botões, janelas e ícones partilhados por todo o jogo)
# =====================================================================
# Altera o subtítulo de um painel criado com UiKit.modal (com segurança).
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
	var big := Vector2(330, 66)
	var mid := Vector2(330, 56)
	# o tempo do nível define-se só em Opções (Game.level1_time)
	intro_ui = UiKit.modal("Nível 2 · A Floresta", _intro_text(),
		[UiKit.button("Começar", _on_play, "primary", "play", big, 28), UiKit.button("Menu principal", _on_menu, "ghost", "home", mid, 20)], 0.55, 46)
	pause_ui = UiKit.modal("Pausa", "", [UiKit.button("Continuar", _toggle_pause, "primary", "play", big, 26),
		UiKit.button("Reiniciar nível", _on_retry, "secondary", "restart", mid, 22), UiKit.button("Menu principal", _on_menu, "ghost", "home", mid, 20)], 0.6, 50)
	win_ui = UiKit.modal("Parabéns!", "Noé e os animais estão a salvo na Arca!", [UiKit.button("Próximo nível", _on_next_level, "primary", "next", big, 26),
		UiKit.button("Jogar de novo", _on_retry, "secondary", "restart", mid, 22), UiKit.button("Menu principal", _on_menu, "ghost", "home", mid, 20)], 0.35, 60)
	lose_ui = UiKit.modal("Game Over", "", [UiKit.button("Tentar de novo", _on_retry, "primary", "restart", big, 26),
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
	ui_layer.add_child(intro_ui)
	ui_layer.add_child(pause_ui)
	ui_layer.add_child(win_ui)
	ui_layer.add_child(lose_ui)
	ui_layer.add_child(pause_btn)

func _intro_text() -> String:
	return "Resgata %d animais em %s antes do dilúvio.\nSalta os obstáculos e foge de quem zomba de ti!\nA meio do caminho há uma bandeira: se caíres, voltas lá." % [GOAL, fmt(float(Game.level1_time))]

func _make_touch_buttons() -> void:
	touch_layer = CanvasLayer.new()
	touch_layer.layer = 8
	add_child(touch_layer)
	for d in [["left", "move_left"], ["right", "move_right"], ["jump", "jump"]]:
		var b := TouchScreenButton.new()
		b.name = d[0]
		b.texture_normal = UiKit.touch_texture(d[0], false, 128)
		b.texture_pressed = UiKit.touch_texture(d[0], true, 128)
		b.action = d[1]
		b.passby_press = true  # deslizar o dedo de um botão para o outro
		touch_layer.add_child(b)
		touch_btns.append(b)

func set_state(s: String) -> void:
	state = s
	pause_btn.visible = s in ["play", "flood", "ark"]
	intro_ui.visible = s == "intro"
	pause_ui.visible = s == "paused"
	win_ui.visible = s == "win"
	lose_ui.visible = s == "lose"
	touch_layer.visible = s in ["play", "flood"] and Game.touch_controls
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_viewport().gui_release_focus()

func _toggle_pause() -> void:
	if state == "paused":
		set_state(pause_prev)
	elif state in ["play", "flood", "ark"]:
		pause_prev = state
		set_state("paused")

func _on_play() -> void:
	lives = Game.LIVES
	_start_level()
	set_state("play")

func _on_retry() -> void:
	lives = Game.LIVES
	_start_level()
	set_state("play")

# "Novo Jogo": recomeça o Nível 2 do zero.
func _on_new() -> void:
	lives = Game.LIVES
	_start_level()
	set_state("play")

func _on_next_level() -> void:
	Game.go("res://cenas/levels/level_3.tscn")

func _on_menu() -> void:
	Game.go(Game.MAIN_MENU)

# Botão "voltar" do Android
func on_back() -> void:
	if state in ["play", "flood", "ark", "paused"]:
		_toggle_pause()
	else:
		_on_menu()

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
	_update_noe_anim(delta)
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
		var elapsed := time_limit - time_left
		if warn_stage == 0 and elapsed >= drizzle_start:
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
	# 2) Plataformas móveis (levam o Noé com elas), Noé, animais, inimigos
	_update_movers(delta)
	invuln = maxf(0.0, invuln - delta)
	_move_player(delta)
	if Input.get_axis("move_left", "move_right") != 0.0 or not on_ground or Input.is_action_pressed("jump"):
		idle_t = 0.0
	else:
		idle_t += delta
	trail.push_front({"p": pos, "f": face})
	if trail.size() > 260:
		trail.pop_back()
	var nc := pos + Vector2(0, -NOE_H * 0.5)
	for c in coins:
		if not c["got"] and nc.distance_to(c["p"]) < 42.0:
			c["got"] = true
			coin_count += 1
			Game.sfx("pickup", 1.6)
			noe_anim.collect()
			floaters.append({"p": c["p"] + Vector2(0, -20), "l": 1.0, "txt": "+1"})
			burst(parts, c["p"], 8, Color("ffd23f"))
	if not checkpoint_on and pos.x >= CHECKPOINT_X:
		checkpoint_on = true
		Game.sfx("win", 1.5)
		burst(parts, Vector2(CHECKPOINT_X, GY - 120.0), 24)
		say("Bandeira alcançada! Se caíres, recomeças aqui.", 3.5)
	_update_animals()
	_check_pickups()
	_update_enemies(delta)
	# 3) Mortes
	for e in enemies:
		var er := Rect2(float(e["x"]) - ENEMY_HIT_W / 2.0, float(e["y"]) - ENEMY_HIT_H, ENEMY_HIT_W, ENEMY_HIT_H)
		if invuln <= 0.0 and _noe_rect().grow(-4.0).intersects(er):
			_die("Os zombeteiros apanharam o Noé!", "hit")
			return
	if pos.y > GY + 40.0:  # os pés tocaram na água do buraco
		_die("Noé caiu na água!", "water")
		return
	# 4) Chegou à Arca com os animais?
	if goal_done and pos.x >= ARK_X - 30.0:
		_start_ark()

# Estado de animação do Noé (andar, correr, saltar, recolher, morrer...)
func _update_noe_anim(delta: float) -> void:
	if state == "paused":
		return
	var spd := absf(vel.x) if state in ["play", "flood"] else 0.0
	if state == "ark":
		spd = ARK_WALK_SPEED
	noe_anim.update(delta, {
		"speed": spd,
		"on_ground": on_ground or state in ["ark", "win", "dying", "intro"],
		"vy": vel.y,
		"dead": state == "dying",
		"win": state == "win",
	})

func _noe_rect() -> Rect2:
	return Rect2(pos.x - NOE_W / 2.0, pos.y - NOE_H, NOE_W, NOE_H)

# Física própria: move em X e resolve colisões, depois move em Y e resolve.
func _move_player(delta: float) -> void:
	var dir := Input.get_axis("move_left", "move_right")
	run_hold = run_hold + delta if dir != 0.0 else 0.0
	vel.x = dir * lerpf(WALK_SPEED, RUN_SPEED, clampf((run_hold - RUN_AFTER) / 0.3, 0.0, 1.0))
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
		Game.sfx("jump")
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
		for p in _all_platforms():
			if prev_y <= p.position.y + 0.5 and pos.y >= p.position.y and pos.x + NOE_W / 2.0 > p.position.x and pos.x - NOE_W / 2.0 < p.end.x:
				pos.y = p.position.y
				vel.y = 0.0
				on_ground = true
	noe_walking = dir != 0.0 and on_ground

# Plataformas fixas + móveis (na posição atual)
func _all_platforms() -> Array:
	var all: Array = platforms.duplicate()
	for m in movers:
		all.append(Rect2(float(m["x"]), float(m["y"]), float(m["w"]), 16.0))
	return all

func _update_movers(delta: float) -> void:
	for m in movers:
		var x: float = m["x"]
		var old := x
		x += float(m["dir"]) * float(m["spd"]) * delta
		if x >= float(m["x1"]):
			x = float(m["x1"])
			m["dir"] = -1.0
		elif x <= float(m["x0"]):
			x = float(m["x0"])
			m["dir"] = 1.0
		m["x"] = x
		m["dx"] = x - old
		# se o Noé está em cima, anda com a plataforma
		if on_ground and absf(pos.y - float(m["y"])) < 1.5 and pos.x + NOE_W / 2.0 > old and pos.x - NOE_W / 2.0 < old + float(m["w"]):
			pos.x += x - old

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
	noe_anim.collect()
	Game.sfx("pickup", 1.0 + counted * 0.04)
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
	lives -= 1
	lost_t = 1.0
	Game.sfx("hit" if kind == "hit" else "wrong")
	dying_t = 0.0
	dying_pos = pos
	if kind == "water":
		burst(parts, Vector2(pos.x, GY + 30.0), 16, Color("9fd4ff"))
	set_state("dying")

# Renasce na bandeira: mantém os animais resgatados e o tempo que resta.
func _respawn() -> void:
	trail.clear()
	pos = Vector2(CHECKPOINT_X + 20.0, GY)
	vel = Vector2.ZERO
	face = 1.0
	on_ground = false
	invuln = 1.6

func _update_dying(delta: float) -> void:
	dying_t += delta
	if dying_t >= DEATH_ANIM_TIME:
		if lives <= 0:
			lives = 0
			_set_sub(lose_ui, "%s
O Noé ficou sem vidas." % death_msg)
			set_state("lose")
			return
		if AUTO_RESTART_ON_DEATH:
			var why := death_msg + " Restam %d %s." % [lives, "vida" if lives == 1 else "vidas"]
			if checkpoint_on:
				_respawn()
				say("%s Voltas à bandeira!" % why, 3.0)
			else:
				_start_level()
				say("%s Tenta outra vez!" % why, 3.0)
			set_state("play")
		else:
			_set_sub(lose_ui, death_msg)
			set_state("lose")

# ---- dilúvio (tempo esgotado sem os animais necessários) ----
func _start_flood() -> void:
	flood_t = 0.0
	say("O dilúvio começou!", 8.0)
	set_state("flood")

func _update_flood(delta: float) -> void:
	_update_movers(delta)
	_move_player(delta)
	_update_animals()
	_update_enemies(delta)
	flood_t += delta
	if flood_t >= FLOOD_DURATION:
		lives -= 1
		lost_t = 1.0
		if lives <= 0:
			lives = 0
			_set_sub(lose_ui, "O dilúvio começou! Resgataste %d de %d animais.
O Noé ficou sem vidas." % [counted, GOAL])
			set_state("lose")
		else:
			_start_level()
			say("O dilúvio chegou antes de tempo! Restam %d %s. Tenta outra vez!" % [lives, "vida" if lives == 1 else "vidas"], 4.0)
			set_state("play")

# ---- objetivo cumprido: abre a Arca ----
func _on_goal() -> void:
	goal_done = true
	ark_open = true
	Game.sfx("win", 1.25)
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
			Game.sfx("win")
			Game.mark_complete(2)
			set_state("win")

# =====================================================================
# 7) EFEITOS (chuva, relâmpagos, partículas, voo dos animais)
# =====================================================================
# Intensidade da chuva 0..1:
#  antes de drizzle_start = 0; depois sobe de RAIN_MIN até 1 ao chegar a time_limit.
func rain_level() -> float:
	var elapsed := time_limit - time_left
	if elapsed < drizzle_start:
		return 0.0
	var u := clampf((elapsed - drizzle_start) / (time_limit - drizzle_start), 0.0, 1.0)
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
		Game.sfx("thunder", randf_range(0.8, 1.1))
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
	if checkpoint_on:
		cp_t = minf(1.0, cp_t + delta * 1.5)
	if state == "play" and sign_t > 0.0:
		sign_t -= delta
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
var _slot_x0 := 400.0
func panel_x() -> float:
	return view_w * 0.5 - 303.0

func slot_pos(i: int) -> Vector2:
	return Vector2(_slot_x0 + i * 27.0, safe.position.y + 46.0)  # centro da casa i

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
	lost_t = maxf(0.0, lost_t - delta * 0.5)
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
func draw_animal(i: int, xf: Transform2D, h: float, mod := Color.WHITE, moving := false, animate := false, ph := 0.0) -> void:
	draw_set_transform_matrix(cur_base * xf)
	var tx := _tex(ANIMAL_PATH % i)
	if tx != null and (animate or moving):
		AnimalArt.draw(self, cur_base * xf, tx, h, t, i, moving, ph, mod)
	elif tx != null:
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
	draw_mountains(0.08, lv)
	# (sem arco-íris: só aparece depois do dilúvio, Génesis 9:13)
	draw_hills(0.18, 300.0, Color("93d66b").lerp(Color("2c3646"), lv))
	draw_waterfall(0.3, lv)
	draw_hills(0.3, 345.0, Color("70c24c").lerp(Color("223038"), lv))
	draw_trees(0.4, GY - 4.0, Color("52ad3f").lerp(Color("1b2a28"), lv), 160.0, 120.0, 11)
	draw_trees(0.70, GY + 6.0, Color("3f9a35").lerp(Color("132320"), lv), 200.0, 160.0, 47)
	# mundo (câmara + deslocamento vertical se o ecrã for mais alto que 540)
	set_layer(Transform2D(0.0, Vector2(-cam_x, off_y)))
	draw_ground()
	draw_platforms()
	draw_blocks()
	draw_movers()
	draw_checkpoint()
	draw_coins()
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
	# dia de sol que vai escurecendo à medida que a tempestade chega
	var top := Color("2a8af0").lerp(Color("121827"), lv)
	var bot := Color("bfe9ff").lerp(Color("39445a"), lv)
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(view_w, 0), Vector2(view_w, view_h), Vector2(0, view_h)]), PackedColorArray([top, top, bot, bot]))
	var sa := clampf(1.0 - lv * 1.6, 0.0, 1.0)
	var sp := Vector2(view_w - 190.0, 120.0)
	if sa > 0.0:
		for r in [130.0, 86.0, 58.0]:
			draw_circle(sp, r, Color(1, 0.93, 0.6, 0.10 * sa), true, -1.0, true)
		draw_circle(sp, 42.0, Color(1.0, 0.95, 0.65, sa), true, -1.0, true)
		draw_circle(sp, 36.0, Color(1.0, 0.86, 0.4, sa), true, -1.0, true)
	# nuvens: brancas e fofas -> cinzentas e carregadas (e mais numerosas)
	var cc := Color(1, 1, 1, 0.94).lerp(Color(0.24, 0.27, 0.34, 0.97), lv)
	var cs := Color(0.76, 0.83, 0.93, 0.9).lerp(Color(0.12, 0.14, 0.2, 0.97), lv)
	var nc := 5 + int(lv * 6.0)
	for k in nc:
		var cx := fposmod(t * (8.0 + k * 3.0) - cam_x * 0.05 + k * 230.0, view_w + 240.0) - 120.0
		var cy := 48.0 + (k % 5) * 30.0
		var sz := 22.0 + lv * 12.0 + (k % 3) * 4.0
		for o in [Vector2(-30, 14), Vector2(0, 16), Vector2(30, 14)]:
			draw_circle(Vector2(cx, cy) + o, sz, cs, true, -1.0, true)
		for o in [Vector2(-30, 6), Vector2(-8, -10), Vector2(18, -6), Vector2(34, 6), Vector2(2, 8)]:
			draw_circle(Vector2(cx, cy) + o, sz, cc, true, -1.0, true)

# Montanhas azuladas com neve no topo (muito ao longe)
func draw_mountains(factor: float, lv: float) -> void:
	set_layer(Transform2D(0.0, Vector2(-cam_x * factor, off_y)))
	var x0 := cam_x * factor
	var col := Color("7f9be0").lerp(Color("2a3344"), lv)
	var snow := Color("f4f8ff").lerp(Color("5a6274"), lv)
	var k0 := int(x0 / 380.0) - 1
	for k in range(k0, k0 + int(view_w / 380.0) + 3):
		var cx := k * 380.0 + _h(k + 5) * 120.0
		var hgt := 170.0 + _h(k + 9) * 90.0
		var base := GY - 30.0
		var w := 230.0 + _h(k) * 80.0
		var peak := Vector2(cx, base - hgt)
		draw_colored_polygon(PackedVector2Array([Vector2(cx - w, base), peak + Vector2(-14, 6), peak, peak + Vector2(16, 8), Vector2(cx + w, base)]), col)
		draw_colored_polygon(PackedVector2Array([peak + Vector2(18, 10), Vector2(cx + w, base), Vector2(cx + w * 0.2, base)]), col.darkened(0.12))
		draw_colored_polygon(PackedVector2Array([peak + Vector2(-14, 6), peak, peak + Vector2(16, 8), peak + Vector2(42, 48), peak + Vector2(20, 40), peak + Vector2(4, 52), peak + Vector2(-14, 40), peak + Vector2(-40, 50)]), snow)

# Arco-íris ao longe (desaparece com a tempestade)
func draw_rainbow(factor: float, lv: float) -> void:
	var a := clampf(0.75 - lv * 1.6, 0.0, 0.75)
	if a <= 0.0:
		return
	set_layer(Transform2D(0.0, Vector2(-cam_x * factor, off_y)))
	var cols := [Color("ff5a5a"), Color("ffa23a"), Color("ffe14d"), Color("5fd068"), Color("4aa3ff"), Color("9b6bff")]
	for cx in [760.0, 1350.0]:
		for i in cols.size():
			var c: Color = cols[i]
			c.a = a * 0.75
			draw_arc(Vector2(cx, GY + 40.0), 300.0 - i * 12.0, PI, TAU, 64, c, 12.0, true)

# Cascata junto ao início do nível
func draw_waterfall(factor: float, lv: float) -> void:
	set_layer(Transform2D(0.0, Vector2(-cam_x * factor, off_y)))
	var x := 40.0
	if x - cam_x * factor > view_w + 200.0 or x - cam_x * factor < -260.0:
		return
	var rock := Color("8d8a86").lerp(Color("2f3238"), lv)
	draw_colored_polygon(PackedVector2Array([Vector2(x - 120, GY + 10), Vector2(x - 110, GY - 230), Vector2(x - 40, GY - 260), Vector2(x + 20, GY - 240), Vector2(x + 130, GY - 250), Vector2(x + 170, GY - 200), Vector2(x + 190, GY + 10)]), rock)
	for k in 6:
		draw_circle(Vector2(x - 90 + k * 50, GY - 230 + (k % 2) * 30), 26.0, rock.darkened(0.1 + (k % 3) * 0.05), true, -1.0, true)
	for k in 5:
		draw_circle(Vector2(x - 100 + k * 60, GY - 250), 22.0, Color("5fb840").lerp(Color("1b2a28"), lv), true, -1.0, true)
	var wcol := Color("9fdcff").lerp(Color("4a5a70"), lv)
	draw_rect(Rect2(x - 10, GY - 235, 70, 245), wcol)
	for k in 7:
		var lx := x - 4 + k * 10.0
		var off := fposmod(t * 220.0 + k * 37.0, 60.0)
		var y := GY - 235.0 + off
		while y < GY:
			draw_line(Vector2(lx, y), Vector2(lx, minf(y + 24.0, GY)), Color(1, 1, 1, 0.7), 2.0, true)
			y += 60.0
	for k in 6:
		draw_circle(Vector2(x + k * 12.0 - 6.0, GY - 2.0 + sin(t * 6.0 + k) * 2.0), 10.0, Color(1, 1, 1, 0.75), true, -1.0, true)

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
		if r1 > 0.86:  # pinheiro: 3 triângulos empilhados
			for j in 3:
				var w := (1.0 - j * 0.25) * th * 0.32
				var by := base_y - th * 0.25 - j * th * 0.24
				draw_colored_polygon(PackedVector2Array([Vector2(x - w, by), Vector2(x + w, by), Vector2(x, by - th * 0.34)]), col)
		else:  # árvore redonda
			draw_circle(Vector2(x, base_y - th * 0.6), th * 0.30, col, true, -1.0, true)
			draw_circle(Vector2(x - th * 0.18, base_y - th * 0.48), th * 0.22, col, true, -1.0, true)
			draw_circle(Vector2(x + th * 0.18, base_y - th * 0.48), th * 0.22, col, true, -1.0, true)
			draw_circle(Vector2(x - th * 0.08, base_y - th * 0.68), th * 0.13, col.lightened(0.12), true, -1.0, true)

func draw_ground() -> void:
	var xl := cam_x - 40.0
	var xr := cam_x + view_w + 40.0
	# buracos: parede escura + água com ondas
	for p in pits:
		if p.y < xl or p.x > xr:
			continue
		draw_rect(Rect2(p.x, GY, p.y - p.x, SCREEN_H), Color("6a4122"))
		wave_poly(p.x, p.y, GY + 34.0, 4.0, 0.05, 2.0, Color("2fb0ff"))
		for k in int((p.y - p.x) / 70.0):
			var rx := p.x + 30.0 + k * 70.0 + _h(k + int(p.x)) * 20.0
			draw_circle(Vector2(rx, GY + 52.0), 12.0, Color("9a9aa2"), true, -1.0, true)
			draw_circle(Vector2(rx - 3.0, GY + 48.0), 6.0, Color("c4c4cc"), true, -1.0, true)
	for g in ground:
		if g.end.x < xl or g.position.x > xr:
			continue
		draw_rect(Rect2(g.position.x, GY, g.size.x, SCREEN_H), Color("a26a38"))
		draw_rect(Rect2(g.position.x, GY + 70.0, g.size.x, SCREEN_H), Color("8f5b2f"))
		draw_rect(Rect2(g.position.x, GY + 150.0, g.size.x, SCREEN_H), Color("7a4c27"))
		for row in 3:
			var yy := GY + 48.0 + row * 46.0
			draw_line(Vector2(g.position.x, yy), Vector2(g.end.x, yy + 4.0), Color("7a4a24"), 3.0)
		var sx := maxf(g.position.x, floorf(xl / 64.0) * 64.0)
		while sx < minf(g.end.x - 10.0, xr):
			var r1 := _h(int(sx) + 3)
			draw_line(Vector2(sx + r1 * 40.0, GY + 30.0), Vector2(sx + r1 * 40.0 + 4.0, GY + 30.0 + 40.0 + r1 * 50.0), Color("b47c47"), 4.0)
			sx += 64.0
		draw_rect(Rect2(g.position.x, GY - 2.0, g.size.x, 20.0), Color("6fcf3f"))
		var bx := maxf(g.position.x + 8.0, floorf(xl / 16.0) * 16.0)
		while bx < minf(g.end.x - 6.0, xr):
			draw_circle(Vector2(bx, GY + 18.0), 8.0, Color("4aa834"), true, -1.0, true)
			draw_circle(Vector2(bx + 8.0, GY + 14.0), 8.0, Color("6fcf3f"), true, -1.0, true)
			bx += 16.0
		draw_rect(Rect2(g.position.x, GY - 2.0, g.size.x, 4.0), Color("a8ec6c"))
		var fx := maxf(g.position.x + 20.0, floorf(xl / 90.0) * 90.0)
		while fx < minf(g.end.x - 20.0, xr):
			var r2 := _h(int(fx) + 11)
			if r2 > 0.45:
				var fcol: Color = [Color.WHITE, Color("ff8a2a"), Color("ff6fa8"), Color("ffe14a")][int(r2 * 40.0) % 4]
				var fp := Vector2(fx + r2 * 50.0, GY - 6.0)
				for pk in 5:
					draw_circle(fp + Vector2(cos(pk * TAU / 5.0), sin(pk * TAU / 5.0)) * 4.5, 3.6, fcol, true, -1.0, true)
				draw_circle(fp, 2.6, Color("ffcc33"), true, -1.0, true)
			fx += 90.0
		draw_rect(Rect2(g.position.x, GY, 4.0, SCREEN_H), Color(0, 0, 0, 0.25))
		draw_rect(Rect2(g.end.x - 4.0, GY, 4.0, SCREEN_H), Color(0, 0, 0, 0.25))
		var x := maxf(g.position.x, floorf(xl / 24.0) * 24.0)
		while x < minf(g.end.x, xr):
			var hh := 5.0 + _h(int(x)) * 6.0
			draw_line(Vector2(x, GY), Vector2(x + 3.0 + sin(t * 2.0 + x) * 1.5, GY - hh), Color("66bb5a"), 2.0, true)
			x += 24.0

func draw_platforms() -> void:
	for p in platforms:
		if p.end.x < cam_x - 40.0 or p.position.x > cam_x + view_w + 40.0:
			continue
		if p.position.y >= GY - 0.5:  # ponte
			draw_rect(Rect2(p.position.x - 6.0, GY, p.size.x + 12.0, 14.0), Color("b9773e"))
			var n := int(p.size.x / 18.0)
			for i in n + 1:
				draw_line(Vector2(p.position.x + i * 18.0, GY), Vector2(p.position.x + i * 18.0, GY + 14.0), Color("7a4a24"), 2.0)
			draw_rect(Rect2(p.position.x - 6.0, GY, p.size.x + 12.0, 14.0), Color("5a3418"), false, 2.0)
			for k in 4:
				var px := p.position.x + k * p.size.x / 3.0
				draw_rect(Rect2(px - 4.0, GY - 34.0, 8.0, 50.0), Color("a0612f"))
				draw_rect(Rect2(px - 4.0, GY - 34.0, 8.0, 50.0), Color("5a3418"), false, 2.0)
			draw_line(Vector2(p.position.x - 4.0, GY - 30.0), Vector2(p.end.x + 4.0, GY - 30.0), Color("b9773e"), 6.0)
			draw_line(Vector2(p.position.x - 4.0, GY - 16.0), Vector2(p.end.x + 4.0, GY - 16.0), Color("a0612f"), 4.0)
			continue
		var body := PackedVector2Array([p.position + Vector2(-4, 4), Vector2(p.end.x + 4.0, p.position.y + 4.0), Vector2(p.end.x - 10.0, p.position.y + 30.0), Vector2(p.get_center().x + 10.0, p.position.y + 40.0), Vector2(p.position.x + 10.0, p.position.y + 30.0)])
		draw_colored_polygon(body, Color("a26a38"))
		draw_line(Vector2(p.position.x + 4.0, p.position.y + 20.0), Vector2(p.end.x - 4.0, p.position.y + 22.0), Color("7a4a24"), 2.0)
		draw_rect(Rect2(p.position.x - 6.0, p.position.y - 4.0, p.size.x + 12.0, 12.0), Color("6fcf3f"))
		var bx := p.position.x - 2.0
		while bx < p.end.x + 4.0:
			draw_circle(Vector2(bx, p.position.y + 8.0), 6.0, Color("4aa834"), true, -1.0, true)
			bx += 13.0
		draw_rect(Rect2(p.position.x - 6.0, p.position.y - 4.0, p.size.x + 12.0, 3.0), Color("a8ec6c"))

func draw_coins() -> void:
	var tx: Texture2D = _tex(REF % "coin")
	for c in coins:
		if c["got"]:
			continue
		var cp: Vector2 = c["p"]
		if cp.x < cam_x - 40.0 or cp.x > cam_x + view_w + 40.0:
			continue
		var bob := sin(t * 3.0 + cp.x * 0.01) * 4.0
		var sx := maxf(0.25, absf(cos(t * 2.6 + cp.x * 0.02)))
		var r := 17.0
		if tx != null:
			draw_texture_rect(tx, Rect2(cp.x - r * sx, cp.y - r + bob, r * 2.0 * sx, r * 2.0), false)
		else:
			draw_circle(cp + Vector2(0, bob), r, UiKit.GOLD, true, -1.0, true)

func draw_movers() -> void:
	for m in movers:
		var r := Rect2(float(m["x"]), float(m["y"]), float(m["w"]), 16.0)
		if r.end.x < cam_x - 40.0 or r.position.x > cam_x + view_w + 40.0:
			continue
		# jangada de troncos
		draw_rect(Rect2(r.position + Vector2(0, 6), r.size), Color(0, 0, 0, 0.25))
		var n := int(r.size.x / 22.0)
		for i in n:
			var lx := r.position.x + i * (r.size.x / n)
			var lr := Rect2(lx, r.position.y, r.size.x / n - 2.0, r.size.y)
			draw_rect(lr, Color("a0683a"))
			draw_rect(lr, Color("3a2210"), false, 2.0)
			draw_circle(Vector2(lr.end.x - 4.0, lr.get_center().y), 4.0, Color("c8985a"), true, -1.0, true)
		draw_line(r.position + Vector2(4, 5), Vector2(r.end.x - 4.0, r.position.y + 5.0), Color("5b3418"), 3.0)
		draw_line(r.position + Vector2(4, 12), Vector2(r.end.x - 4.0, r.position.y + 12.0), Color("5b3418"), 3.0)
		# setas a indicar o movimento
		var ay := r.position.y - 10.0
		var al := 0.35 + 0.25 * sin(t * 4.0)
		draw_colored_polygon(PackedVector2Array([Vector2(r.position.x - 4.0, ay), Vector2(r.position.x + 6.0, ay - 6.0), Vector2(r.position.x + 6.0, ay + 6.0)]), Color(1, 0.85, 0.3, al))
		draw_colored_polygon(PackedVector2Array([Vector2(r.end.x + 4.0, ay), Vector2(r.end.x - 6.0, ay - 6.0), Vector2(r.end.x - 6.0, ay + 6.0)]), Color(1, 0.85, 0.3, al))

func draw_checkpoint() -> void:
	var x := CHECKPOINT_X
	if absf(x - (cam_x + view_w * 0.5)) > view_w:
		return
	draw_rect(Rect2(x - 4.0, GY - 150.0, 8.0, 150.0), Color("e8dcc0"))
	draw_rect(Rect2(x - 4.0, GY - 150.0, 8.0, 150.0), Color("3a2210"), false, 2.0)
	draw_circle(Vector2(x, GY - 152.0), 7.0, UiKit.GOLD, true, -1.0, true)
	var e := 1.0 - pow(1.0 - cp_t, 3.0)
	var fy := lerpf(GY - 40.0, GY - 145.0, e)
	var col := Color("d9534f").lerp(Color("4cb85a"), e)
	var wv := sin(t * 6.0) * 4.0
	draw_colored_polygon(PackedVector2Array([Vector2(x + 4.0, fy), Vector2(x + 58.0, fy + 12.0 + wv), Vector2(x + 4.0, fy + 30.0)]), col)
	draw_polyline(PackedVector2Array([Vector2(x + 4.0, fy), Vector2(x + 58.0, fy + 12.0 + wv), Vector2(x + 4.0, fy + 30.0)]), Color("2a180a"), 2.0, true)
	if checkpoint_on:
		draw_circle(Vector2(x, GY - 90.0), 60.0, Color(0.4, 1.0, 0.5, 0.07 + 0.04 * sin(t * 3.0)), true, -1.0, true)

func draw_blocks() -> void:
	var crate: Texture2D = _tex(REF % "crate")
	for i in BLOCKS.size():
		var b: Rect2 = BLOCKS[i]
		if b.end.x < cam_x - 40.0 or b.position.x > cam_x + view_w + 40.0:
			continue
		ellipse(Vector2(b.get_center().x, b.end.y), b.size.x * 0.55, 5.0, Color(0, 0, 0, 0.25))
		if crate != null:
			draw_texture_rect(crate, b.grow(2.0), false)
		else:
			draw_rect(b, Color("b9773e"))
			draw_rect(b, Color("5a3418"), false, 3.0)

# ---- Arca (fim do nível) ----
func draw_ark() -> void:
	var x0 := ARK_X
	if x0 > cam_x + view_w + 400.0:
		return
	var roof := PackedVector2Array([Vector2(x0 + 60, GY - 130), Vector2(x0 + 110, GY - 200), Vector2(x0 + 290, GY - 200), Vector2(x0 + 330, GY - 130)])
	draw_colored_polygon(roof, Color("a0612f"))
	draw_polyline(roof, Color("2a180a"), 4.0)
	draw_rect(Rect2(x0 + 190, GY - 185, 40, 26), Color("2a180a"))
	draw_rect(Rect2(x0 + 194, GY - 181, 32, 18), Color("f3c266"))
	var hull := PackedVector2Array([Vector2(x0, GY - 130), Vector2(x0 + 360, GY - 130), Vector2(x0 + 330, GY), Vector2(x0 + 10, GY)])
	draw_colored_polygon(hull, Color("bb7a3e"))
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
		var walking: bool = info(sp)["mode"] == "walk"
		draw_animal(sp, make_xf(Vector2(ax, ay - hop * 10.0), 0.0, 1.0, 1.0 + hop * 0.08, float(a["face"])), h, Color.WHITE, walking, true, float(a["ph"]))

# Pessoa que zomba (inimigo), desenhada por CharacterArt. Olha sempre para o Noé.
func draw_laugher(e: Dictionary) -> void:
	var ex: float = e["x"]
	var ey: float = e["y"]
	var ph: float = e["ph"]
	var fl := 1.0 if pos.x >= ex else -1.0  # vira-se para o Noé
	ellipse(Vector2(ex, ey), 20.0, 4.0, Color(0, 0, 0, 0.3))
	# os aldeões (arte ilustrada) olham para a direita: viram-se de frente para o Noé
	var pf := fl
	var xf := cur_base * Transform2D(0.0, Vector2(pf, 1.0), 0.0, Vector2(ex, ey))
	CharacterArt.draw_person(self, xf, ENEMY_DRAW_H, t, int(e.get("look", 0)), {"moving": state == "play", "walk": t * 8.0 + ph, "ph": ph})
	draw_set_transform_matrix(cur_base)
	# balão de fala a gozar com o Noé (frases variadas)
	var cyc := fposmod(t * 0.45 + ph, 3.2)
	if cyc < 1.8:
		var a := clampf(minf(cyc * 6.0, (1.8 - cyc) * 6.0), 0.0, 1.0)
		var line: String = MOCKS[int((t * 0.45 + ph) / 3.2 + ph * 7.0) % MOCKS.size()]
		var fs := 15
		var tw := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 22.0
		var by := ey - ENEMY_DRAW_H - 46.0 + sin(t * 3.0 + ph) * 3.0
		var br := Rect2(ex - tw * 0.5, by, tw, 30.0)
		draw_style_box(UiKit.sb(Color(1, 1, 1, 0.95 * a), 14, Color(0.25, 0.14, 0.05, a), 2), br)  # alfa animado: sem cache
		draw_colored_polygon(PackedVector2Array([Vector2(ex - 8.0, br.end.y - 1.0), Vector2(ex + 8.0, br.end.y - 1.0), Vector2(ex + fl * 4.0, br.end.y + 10.0)]), Color(1, 1, 1, 0.95 * a))
		var tc := Color(0.75, 0.18, 0.1, a) if line.begins_with("H") else Color(0.25, 0.14, 0.05, a)
		draw_string(font, Vector2(br.position.x, br.position.y + 21.0), line, HORIZONTAL_ALIGNMENT_CENTER, tw, fs, tc)

# Animais já resgatados a seguir o Noé até à Arca
func draw_followers() -> void:
	if state in ["play", "flood", "dying", "paused"]:
		var mine: Array = got.filter(func(v): return v >= 0)
		mine.reverse()
		for i in mini(mine.size(), 6):
			var idx := (i + 1) * 16
			if idx >= trail.size():
				break
			var tp: Dictionary = trail[idx]
			var fp: Vector2 = tp["p"]
			var sp: int = mine[i]
			var hh: float = info(sp)["h"] * 0.85
			ellipse(Vector2(fp.x, minf(fp.y, GY)), hh * 0.3, 3.5, Color(0, 0, 0, 0.25))
			draw_animal(sp, make_xf(fp, 0.0, 1.0, 1.0, float(tp["f"])), hh, Color.WHITE, noe_walking, true, i * 1.7)
		return
	if state != "ark" and state != "win":
		return
	for i in ark_list.size():
		var x := ark_start_x - ARK_SPACING * (i + 1) + ARK_WALK_SPEED * ark_t
		if x > ARK_X + 60.0:
			continue
		var h: float = info(ark_list[i])["h"]
		var a := clampf(1.0 - (x - ARK_X) / 60.0, 0.0, 1.0)
		draw_animal(ark_list[i], make_xf(Vector2(x, GY), 0.0, 1.0, 1.0, 1.0), h, Color(1, 1, 1, a), true, true, i * 1.3)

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
		ellipse(Vector2(pos.x, GY if on_ground else pos.y), 16.0, 4.0, Color(0, 0, 0, 0.3))
	if invuln > 0.0 and state == "play" and int(t * 14.0) % 2 == 0:
		alpha *= 0.35  # a piscar depois de renascer
	if alpha <= 0.0:
		return
	draw_circle(o + Vector2(0, -40), 70.0, Color(1, 0.85, 0.5, 0.08 * alpha))
	var xf := cur_base * make_xf(o, rot, 1.0, 1.0, 1.0) * Transform2D(0.0, Vector2(flip, 1.0), 0.0, Vector2.ZERO)
	var opts := noe_anim.opts()
	opts["mod"] = Color(tint.r, tint.g, tint.b, alpha)
	CharacterArt.draw_noe(self, xf, NOE_DRAW_H, t, opts)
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

# ---- HUD: nível (esq.), painel de animais (centro), tempo (dir.), mensagem ----
var _sb_cache := {}
func _sb(bg: Color, radius: int, border: Color, bw: int, shadow := 0) -> StyleBoxFlat:
	var key := "%s|%d|%s|%d|%d" % [bg.to_html(), radius, border.to_html(), bw, shadow]
	if not _sb_cache.has(key):
		_sb_cache[key] = UiKit.sb(bg, radius, border, bw, shadow)
	return _sb_cache[key]

func _wood(r: Rect2) -> void:
	draw_style_box(_sb(Color("2a1608", 0.45), 30, Color.TRANSPARENT, 0, 8), r.grow(3.0))
	draw_style_box(_sb(Color("5a3216"), 28, Color("c8913f"), 3), r)
	draw_rect(Rect2(r.position + Vector2(14, 5), Vector2(r.size.x - 28.0, 3.0)), Color(1, 0.85, 0.6, 0.18))

func _out(p: Vector2, s: String, fs: int, col: Color, w := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string_outline(font, p, s, align, w, fs, 6, Color("2a1406"))
	draw_string(font, p, s, align, w, fs, col)

func draw_hud() -> void:
	if state == "intro":
		return
	var L := safe.position.x + 12.0
	var R := safe.end.x - 12.0
	var top := safe.position.y + 8.0
	# ---- retrato + "Nível 2 · Floresta" ----
	_wood(Rect2(L + 44.0, top + 10.0, 168.0, 58.0))
	_out(Vector2(L + 96.0, top + 35.0), "Nível 2", 22, Color("ffd54a"))
	draw_texture_rect(UiKit.icon("pin", 18), Rect2(L + 94.0, top + 42.0, 16.0, 18.0), false, Color.WHITE)
	_out(Vector2(L + 114.0, top + 59.0), "Floresta", 17, Color.WHITE)
	draw_texture_rect(_tex(Game.noe_portrait()), Rect2(L, top, 84.0, 84.0), false)
	UiKit.draw_hearts(self, Vector2(L + 92.0, top + 72.0), lives, Game.LIVES, 22.0, t, lost_t)
	# ---- tempo, moedas (direita) ----
	var pw := 64.0
	var cw := 112.0
	var tw := 124.0
	var cx := R - pw - 8.0 - cw
	var tx0 := cx - 8.0 - tw
	var low := time_left < 10.0 and not goal_reached()
	var blink := low and fmod(t, 1.0) < 0.5
	_wood(Rect2(tx0, top + 12.0, tw, 52.0))
	draw_texture_rect(_tex(REF % "clock"), Rect2(tx0 + 4.0, top + 16.0, 44.0, 44.0), false)
	_out(Vector2(tx0 + 54.0, top + 47.0), fmt(time_left), 23, Color("ff8a8a") if blink else Color.WHITE)
	_wood(Rect2(cx, top + 12.0, cw, 52.0))
	draw_texture_rect(_tex(REF % "coin_hud"), Rect2(cx + 4.0, top + 16.0, 44.0, 44.0), false)
	_out(Vector2(cx + 52.0, top + 47.0), str(coin_count), 23, Color.WHITE, cw - 60.0, HORIZONTAL_ALIGNMENT_CENTER)
	# ---- painel dos animais (centro) ----
	var aw := 74.0 + 82.0 + GOAL * 27.0 + 14.0
	var lend := L + 220.0
	var px := clampf((lend + tx0) * 0.5 - aw * 0.5, lend, maxf(lend, tx0 - 8.0 - aw))
	_wood(Rect2(px, top + 8.0, aw, 60.0))
	draw_texture_rect(_tex(REF % "paw"), Rect2(px - 4.0, top + 2.0, 72.0, 72.0), false)
	_out(Vector2(px + 72.0, top + 32.0), "Animais", 16, Color.WHITE)
	_out(Vector2(px + 72.0, top + 60.0), "%d/%d" % [counted, GOAL], 26, Color("ffd54a"))
	var slot_tex: Texture2D = _tex(REF % "slot")
	for i in GOAL:
		var c := slot_pos(i)
		var pp := 1.0 + slot_pop[i] * 0.6
		draw_texture_rect(slot_tex, Rect2(c.x - 13.0, c.y - 13.0, 26.0, 26.0), false)
		if got[i] >= 0:
			draw_circle(c, 12.0, Color("f6e7c8"), true, -1.0, true)
			draw_animal(got[i], make_xf(Vector2(c.x, c.y + 9.0), 0.0, 1.0, 1.0, 1.0), 19.0 * pp)
	_slot_x0 = px + 166.0
	# animais a voar para o painel
	for f in fly:
		var u := clampf(float(f["t"]) / CAPTURE_ANIM_TIME, 0.0, 1.0)
		var e := u * u * (3.0 - 2.0 * u)
		var from: Vector2 = f["from"]
		var to := slot_pos(int(f["slot"]))
		var p := from.lerp(to, e) + Vector2(0, -sin(u * PI) * 90.0)
		draw_animal(int(f["sp"]), make_xf(p + Vector2(0, float(f["h"]) * 0.2), u * 0.8, 1.0, 1.0, 1.0), lerpf(float(f["h"]), 19.0, e))
	for p in hud_parts:
		var a: float = clampf(p["l"], 0.0, 1.0)
		var col: Color = p["c"]
		col.a = a
		star(p["p"], float(p["s"]) * (0.5 + a * 0.5), col)
	# ---- placa de madeira no início ----
	if sign_t > 0.0 and state == "play":
		var st := _tex(REF % "sign")
		var a2 := clampf(minf(sign_t, 6.0 - sign_t) * 3.0, 0.0, 1.0)
		var slide := (1.0 - a2) * -40.0
		draw_texture_rect(st, Rect2(L + slide, top + 96.0, 250.0, 89.0), false, Color(1, 1, 1, a2))
	# ---- mensagens (placa de madeira em baixo) ----
	if state != "win" and mt > 0.0:
		var al := clampf(mt * 3.0, 0.0, 1.0)
		var w := minf(font.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 56.0, view_w - 340.0)
		var r := Rect2(view_w * 0.5 - w * 0.5, safe.end.y - 70.0, w, 48.0)
		var sbm := UiKit.sb(Color(0.35, 0.2, 0.09, 0.94 * al), 24, Color(0.78, 0.57, 0.25, al), 3, 8)
		draw_style_box(sbm, r)
		draw_string_outline(font, Vector2(r.position.x, r.position.y + 32.0), msg, HORIZONTAL_ALIGNMENT_CENTER, w, 18, 6, Color(0.16, 0.08, 0.02, al))
		draw_string(font, Vector2(r.position.x, r.position.y + 32.0), msg, HORIZONTAL_ALIGNMENT_CENTER, w, 18, Color(1, 0.95, 0.8, al))
