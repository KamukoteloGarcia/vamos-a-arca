extends Node2D
# Arca de Noé - Godot 4.x. Nível 3: agrupar os animais por CATEGORIA (não por nome).
#   Fase 1: classes (mamíferos, aves, répteis, anfíbios, insetos)
#   Fase 2: o que comem (herbívoros, carnívoros, omnívoros)
#   Fase 3: grande desafio (as 5 classes, mais animais)
# Para as crianças: cada baia tem uma pista, ao pegar num animal aparece o porquê,
# ao errar explica-se a resposta e uma seta mostra a baia certa; conta certos e erros.
# Tudo é desenhado em _draw().

const PX := 30.0
const GY := 430.0
const CX := 480.0
const N_SPECIES := 48   # 0..41 do jogo + 42..47 (insetos e salamandra: tools/gerar_insetos.py)
# nome com artigo (para as frases)
const ART := ["A vaca","O cavalo","A ovelha","A cabra","O porco","A galinha","O leão","O elefante","A zebra","A girafa",
	"O tigre","O urso","O cão","O gato","O coelho","O pato","O peru","O boi","O lobo","O rinoceronte",
	"O hipopótamo","O macaco","O canguru","O crocodilo","O ganso","O pombo","O papagaio","A tartaruga","O hamster","A lama",
	"O camelo","O galo","O burro","A águia","A coruja","O flamingo","O pinguim","O pavão","A cobra","O lagarto",
	"O cisne","O sapo","A abelha","A borboleta","A joaninha","A formiga","O gafanhoto","A salamandra"]
# classe de cada espécie
const CLS := ["mam","mam","mam","mam","mam","ave","mam","mam","mam","mam",
	"mam","mam","mam","mam","mam","ave","ave","mam","mam","mam",
	"mam","mam","mam","rep","ave","ave","ave","rep","mam","mam",
	"mam","ave","mam","ave","ave","ave","ave","ave","rep","rep",
	"ave","anf","ins","ins","ins","ins","ins","anf"]
# alimentação de cada espécie
const DIET := ["herb","herb","herb","herb","omn","omn","carn","herb","herb","herb",
	"carn","omn","carn","carn","herb","omn","omn","herb","carn","herb",
	"herb","omn","herb","carn","herb","herb","herb","herb","omn","herb",
	"herb","omn","herb","carn","carn","omn","carn","omn","carn","carn",
	"herb","carn","herb","herb","carn","omn","herb","carn"]
# o que come (explicação para a criança)
const FOOD := ["come erva","come erva e feno","come erva","come erva e folhas","come de tudo: raízes, frutos e restos",
	"come grãos, minhocas e insetos","caça outros animais: come carne","come folhas, ervas e frutos","come erva","come as folhas das árvores altas",
	"caça outros animais: come carne","come peixe, mel e frutos: de tudo","come carne","come carne e peixe","come cenouras e erva",
	"come plantas, insetos e peixinhos","come grãos e insetos","come erva","caça outros animais: come carne","come erva e folhas",
	"come erva","come frutos, folhas e insetos","come erva e folhas","caça peixes e outros animais","come erva e plantas",
	"come sementes e grãos","come sementes e frutos","come folhas e flores","come sementes, frutos e insetos","come erva",
	"come erva e folhas","come grãos, minhocas e insetos","come erva e feno","caça peixes e pequenos animais","caça ratos à noite",
	"come algas e camarõezinhos","come peixe","come sementes, insetos e bagas","caça ratos e outros animais","come insetos",
	"come plantas da água","come insetos","bebe o néctar das flores","bebe o néctar das flores","come pulgões (insetos pequeninos)",
	"come de tudo: sementes, folhas e insetos","come folhas e erva","come minhocas e insetos"]
# categorias: nome da baia, pista curta, cor, porquê (frase para a criança)
const CATS := {
	"mam": {"name": "Mamíferos", "hint": "Têm pelo e dão leite às crias", "col": Color("a0683a"), "why": "tem pelo e as crias mamam leite"},
	"ave": {"name": "Aves", "hint": "Têm penas e bico", "col": Color("3d8fd6"), "why": "tem penas, bico e põe ovos"},
	"rep": {"name": "Répteis", "hint": "Têm escamas", "col": Color("4c9a3a"), "why": "tem escamas e põe ovos"},
	"anf": {"name": "Anfíbios", "hint": "Pele húmida: água e terra", "col": Color("1c9f95"), "why": "tem a pele húmida e vive na água e na terra"},
	"ins": {"name": "Insetos", "hint": "6 patas e antenas", "col": Color("d69a12"), "why": "tem 6 patas e antenas"},
	"herb": {"name": "Herbívoros", "hint": "Comem plantas", "col": Color("4aa83a"), "why": ""},
	"carn": {"name": "Carnívoros", "hint": "Comem carne", "col": Color("d2463a"), "why": ""},
	"omn": {"name": "Omnívoros", "hint": "Comem de tudo", "col": Color("e8861b"), "why": ""},
}
const STAR_COLS := [Color("ffd23f"), Color("ff7b54"), Color("6bd6ff"), Color("9be564"), Color("ff8ad8")]
var PHASES := [
	{"title": "Fase 1 · As classes dos animais", "kind": "cls", "time": 180.0,
	 "cats": ["mam", "ave", "rep", "anf", "ins"], "animals": [0, 5, 23, 47, 42, 6, 33, 38, 43, 3]},
	{"title": "Fase 2 · O que comem?", "kind": "diet", "time": 210.0,
	 "cats": ["herb", "carn", "omn"], "animals": [7, 10, 4, 9, 36, 21, 14, 34, 11, 2, 44, 28]},
	{"title": "Fase 3 · Grande desafio", "kind": "cls", "time": 270.0,
	 "cats": ["mam", "ave", "rep", "anf", "ins"], "animals": [1, 15, 27, 41, 45, 8, 26, 39, 46, 13, 37, 19, 40, 22, 31, 30]}]

var tex: Array[Texture2D] = []
var phase := 0
var ncols := 5            # número de baias (categorias) da fase
var nrows := 1
var PW := 180.0
var total := 10           # animais da fase
var pen_cat: Array = []   # categoria de cada baia
var pen_in: Array = []    # animais já arrumados em cada baia
var pen_need: Array = []  # quantos animais vão para cada baia
var q: Array = []
var cur := -1
var shake: Array = []
var pop: Array = []
var parts: Array = []
var score := 0            # certos
var errors := 0           # erros na fase
var tries := 0            # erros com o animal que o Noé leva agora
var help_pen := -1        # depois de um erro, a seta mostra esta baia
var msg := ""
var mt := 0.0
var t := 0.0
var pos := Vector2(CX, GY)
var vy := 0.0
var carry := -1
var font: Font = UiKit.font(800)
var ox := 0.0   # deslocamento para centrar o jogo (960x540) em ecrãs mais largos
var oy := 0.0
var touch_btns: Array = []
var noe := {}
var face := "front"
var last_fl := 1.0
var noe_anim := NoeAnimator.new()   # máquina de estados da animação do Noé
var ark_xf := Transform2D.IDENTITY
var hull_top := PackedVector2Array()
var hull_bot := PackedVector2Array()
var hull := PackedVector2Array()
var drops: Array = []
var splashes: Array = []
var flash := 0.0
var bolt := PackedVector2Array()
var state := "menu"
var pause_btn: BaseButton
var sign_t := 6.0
# Dilúvio: chuva forte, trovoadas e relâmpagos durante todo o nível.
# (Sem arco-íris: ainda não é a hora – só depois do dilúvio, Génesis 9:13.)
var storm := 1.0
var bolt_t := 2.0          # tempo até ao próximo relâmpago
var bolt_a := 0.0          # brilho do raio visível (0..1)
var branch := PackedVector2Array()
var thunder_t := -1.0      # o trovão chega um pouco depois do clarão
var cloud_seed: Array = []
const REF := "res://assets/ui/ref/%s.png"
var pause_ui: Control
var menu_ui: Control
var win_ui: Control
var lose_ui: Control
var lives := Game.LIVES           # 3 vidas: o tempo da fase a acabar tira uma
var lost_t := 0.0
var time_left := 60.0
var win_timer := -1.0
var fw_timer := 0.0
var touch_layer: CanvasLayer

func _ready() -> void:
	Game.music("level2")
	scale = Vector2.ONE
	var w := get_window()
	w.content_scale_size = Vector2i(960, 540)
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	w.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	get_viewport().size_changed.connect(_layout)
	_add_action("move_left", [KEY_LEFT, KEY_A])
	_add_action("move_right", [KEY_RIGHT, KEY_D])
	_add_action("jump", [KEY_SPACE, KEY_UP, KEY_W])
	_add_action("interact", [KEY_E])
	_add_action("pause", [KEY_ESCAPE, KEY_P])
	for i in N_SPECIES:
		tex.append(load("res://assets/animals/%d.png" % i))
	for n in ["front", "left", "right", "back"]:
		noe[n] = load("res://assets/noe/%s.png" % n)
	for i in 25:
		var tt := i / 24.0
		var k := absf(2.0 * tt - 1.0)
		var x := lerpf(6.0, 954.0, tt)
		hull_top.append(Vector2(x, 118.0 - 40.0 * pow(k, 3.0)))
		hull_bot.append(Vector2(x, 492.0 - 45.0 * pow(k, 3.0)))
	hull = hull_top.duplicate()
	var rb := hull_bot.duplicate()
	rb.reverse()
	hull.append_array(rb)
	for i in 420:
		drops.append(Vector3(randf_range(-200.0, 1300.0), randf() * 540.0, randf_range(620.0, 980.0)))
	for i in 11:
		cloud_seed.append(Vector3(randf() * 1400.0, randf_range(-10.0, 70.0), randf_range(0.8, 1.5)))
	Game.ambient("rain", 1.0)
	tree_exiting.connect(func(): Game.ambient(""))
	_make_touch_buttons()
	_make_ui()
	_layout()
	setup_phase(0)
	set_state("play")  # começa logo a jogar (sem janela de introdução)

# Centra o tabuleiro e coloca os botões nos cantos da área segura.
func _layout() -> void:
	var vs := get_viewport_rect().size
	ox = maxf(0.0, (vs.x - 960.0) * 0.5)
	oy = maxf(0.0, (vs.y - 540.0) * 0.5)
	position = Vector2(ox, oy)
	var safe := Game.safe_rect(get_viewport())
	var m := 16.0
	if pause_btn != null:
		pause_btn.position = Vector2(safe.end.x - pause_btn.custom_minimum_size.x - m, safe.position.y + 10.0)
	for b in touch_btns:
		var bw: float = b.texture_normal.get_width()
		var by: float = safe.end.y - b.texture_normal.get_height() - m
		match String(b.name):
			"left": b.position = Vector2(safe.position.x + m, by)
			"right": b.position = Vector2(safe.position.x + m + bw + 14.0, by)
			"interact": b.position = Vector2(safe.end.x - bw - m, by)
			"jump": b.position = Vector2(safe.end.x - (bw + m) * 2.0, by)

func on_back() -> void:
	if state == "play" or state == "paused":
		set_state("play" if state == "paused" else "paused")
	else:
		_to_main_menu()

func _to_main_menu() -> void:
	Game.go(Game.MAIN_MENU)

func _add_action(n: String, keys: Array) -> void:
	if not InputMap.has_action(n):
		InputMap.add_action(n)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(n, e)

func _make_touch_buttons() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 8
	add_child(layer)
	touch_layer = layer
	var defs := [["left", "move_left", "left"], ["right", "move_right", "right"], ["jump", "jump", "jump"], ["interact", "interact", "grab"]]
	for d in defs:
		var b := TouchScreenButton.new()
		b.name = d[0]
		b.texture_normal = UiKit.touch_texture(d[2], false, 100)
		b.texture_pressed = UiKit.touch_texture(d[2], true, 100)
		b.action = d[1]
		b.passby_press = true
		layer.add_child(b)
		touch_btns.append(b)

# ---------- interface: janelas (UiKit) ----------
func _make_ui() -> void:
	var ui := CanvasLayer.new()
	ui.layer = 10
	add_child(ui)
	var big := Vector2(330, 64)
	var mid := Vector2(330, 54)
	menu_ui = UiKit.modal("Nível 3 · Dentro da Arca", "Arruma os animais por categoria: mamíferos, aves, répteis, anfíbios, insetos... e depois pelo que comem!\nE (ou o botão da mão) para pegar e largar.",
		[UiKit.button("Começar", _on_play, "primary", "play", big, 26), UiKit.button("Menu principal", _to_main_menu, "ghost", "home", mid, 20)], 0.55, 44)
	pause_ui = UiKit.modal("Pausa", "", [UiKit.button("Continuar", _on_continue, "primary", "play", big, 26),
		UiKit.button("Recomeçar", _on_new, "secondary", "restart", mid, 22), UiKit.button("Menu principal", _to_main_menu, "ghost", "home", mid, 20)], 0.6, 50)
	var pb := TextureButton.new()
	pb.texture_normal = load(REF % "pause")
	pb.ignore_texture_size = true
	pb.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	pb.custom_minimum_size = Vector2(58, 58)
	pb.size = Vector2(58, 58)
	pb.focus_mode = Control.FOCUS_NONE
	pb.pressed.connect(func():
		Game.sfx("click")
		set_state("paused"))
	pause_btn = pb
	win_ui = UiKit.modal("Parabéns!", "Completaste as 3 fases! Já sabes as classes dos animais e o que eles comem.",
		[UiKit.button("Jogar de novo", _on_new, "primary", "restart", big, 24), UiKit.button("Menu principal", _to_main_menu, "ghost", "home", mid, 20)], 0.35, 60)
	lose_ui = UiKit.modal("Game Over", "O tempo acabou e o Noé ficou sem vidas.",
		[UiKit.button("Tentar de novo", _on_retry, "primary", "restart", big, 24), UiKit.button("Menu principal", _to_main_menu, "ghost", "home", mid, 20)], 0.6, 60, Color("ff6b5a"))
	ui.add_child(menu_ui)
	ui.add_child(pause_ui)
	ui.add_child(win_ui)
	ui.add_child(lose_ui)
	ui.add_child(pause_btn)

func set_state(s: String) -> void:
	state = s
	pause_btn.visible = s == "play"
	win_ui.visible = s == "win"
	lose_ui.visible = s == "lose"
	pause_ui.visible = s == "paused"
	menu_ui.visible = s == "menu"
	touch_layer.visible = s == "play" and Game.touch_controls
	if s == "win":
		Game.sfx("win")
		Game.mark_complete(3)

func _on_play() -> void:
	lives = Game.LIVES
	setup_phase(0)
	set_state("play")

func _on_continue() -> void:
	set_state("play")

func _on_new() -> void:
	lives = Game.LIVES
	setup_phase(0)
	set_state("play")

func _on_retry() -> void:
	# depois do Game Over recomeça o nível do início, com as 3 vidas
	if lives <= 0:
		lives = Game.LIVES
		setup_phase(0)
	else:
		setup_phase(phase)
	set_state("play")

func fmt(sec: float) -> String:
	var n := int(ceil(sec))
	return "%d:%02d" % [n / 60, n % 60]

func _on_menu() -> void:
	_to_main_menu()

func _on_quit() -> void:
	get_tree().quit()

func setup_phase(p: int) -> void:
	phase = p
	var P: Dictionary = PHASES[p]
	pen_cat = (P["cats"] as Array).duplicate()
	ncols = pen_cat.size()
	nrows = 1
	PW = 900.0 / ncols
	pen_in = []
	pen_need = []
	shake = []
	pop = []
	for c in pen_cat:
		pen_in.append([])
		var n := 0
		for sp in P["animals"]:
			if cat_of(sp) == c:
				n += 1
		pen_need.append(n)
		shake.append(0.0)
		pop.append(0.0)
	total = (P["animals"] as Array).size()
	q = (P["animals"] as Array).duplicate()
	q.shuffle()
	cur = q.pop_front()
	parts.clear()
	score = 0
	errors = 0
	tries = 0
	help_pen = -1
	time_left = P["time"]
	win_timer = -1.0
	carry = -1
	pos = Vector2(CX, GY)
	if P["kind"] == "cls":
		msg = "%s: leva cada animal à baia da sua classe. Lê as pistas nas placas!" % P["title"]
	else:
		msg = "%s: herbívoros comem plantas, carnívoros comem carne, omnívoros comem de tudo." % P["title"]
	mt = 6.0

# categoria do animal na fase atual (classe ou alimentação)
func cat_of(sp: int) -> String:
	return CLS[sp] if PHASES[phase]["kind"] == "cls" else DIET[sp]

func is_fem(sp: int) -> bool:
	return String(ART[sp]).begins_with("A ")

# "é um mamífero", "é uma ave", "é herbívora"...
func cat_phrase(sp: int, c: String) -> String:
	var f := is_fem(sp)
	match c:
		"mam": return "é um mamífero"
		"ave": return "é uma ave"
		"rep": return "é um réptil"
		"anf": return "é um anfíbio"
		"ins": return "é um inseto"
		"herb": return "é herbívora" if f else "é herbívoro"
		"carn": return "é carnívora" if f else "é carnívoro"
		"omn": return "é omnívora" if f else "é omnívoro"
	return ""

func not_phrase(sp: int, c: String) -> String:
	return cat_phrase(sp, c).replace("é ", "não é ")

# o porquê (para a criança perceber)
func reason(sp: int) -> String:
	if PHASES[phase]["kind"] == "cls":
		return "%s %s" % [ART[sp], CATS[CLS[sp]]["why"]]
	return "%s %s" % [ART[sp], FOOD[sp]]

func burst(c: Vector2, n: int) -> void:
	for i in n:
		var a := randf() * TAU
		var sp := randf_range(80.0, 260.0)
		parts.append({"p": c, "v": Vector2(cos(a), sin(a) - 0.6) * sp, "l": 1.0, "c": STAR_COLS[randi() % 5], "s": randf_range(4.0, 8.0), "g": 500.0})

# ---------- geometria das baias (uma por categoria) ----------
const PEN_Y := 176.0
const PEN_H := 150.0

func slot_under() -> int:
	if pos.x < PX or pos.x >= PX + ncols * PW:
		return -1
	return clampi(int((pos.x - PX) / PW), 0, ncols - 1)

func slot_center(s: int) -> Vector2:
	return Vector2(PX + s * PW + PW / 2.0, PEN_Y + PEN_H / 2.0)

# posição (pés) e altura de cada animal dentro da baia, em grelha
func pen_cell(s: int, k: int, n: int) -> Array:
	var maxc := 3 if PW < 220.0 else 4
	var cols := clampi(n, 1, maxc)
	var rows := int(ceil(float(n) / cols))
	var cw := (PW - 16.0) / cols
	var ch := (PEN_H - 22.0) / rows
	var r := k / cols
	var cc := k % cols
	var in_row := mini(cols, n - r * cols)
	var x0 := PX + s * PW + 8.0 + (PW - 16.0 - in_row * cw) * 0.5
	var foot := Vector2(x0 + cw * (cc + 0.5), PEN_Y + 14.0 + ch * (r + 1) - 4.0)
	return [foot, minf(ch * 0.82, 74.0), cw]

func firework(c: Vector2) -> void:
	var col: Color = STAR_COLS[randi() % 5]
	for i in 32:
		var a := i / 32.0 * TAU
		var sp := randf_range(90.0, 190.0)
		parts.append({"p": c, "v": Vector2(cos(a), sin(a)) * sp, "l": 1.6, "c": col, "s": randf_range(3.0, 5.5), "g": 110.0})

func act() -> void:
	if score == total:
		if phase < 2:
			setup_phase(phase + 1)
		return
	if carry == -1:
		if cur != -1 and absf(pos.x - CX) < 55.0 and pos.y >= GY:
			carry = cur
			cur = -1
			tries = 0
			help_pen = -1
			noe_anim.collect()
			Game.sfx("click", 1.3)
		return
	var s := slot_under()
	if s == -1:
		return
	var right_cat := cat_of(carry)
	if pen_cat[s] == right_cat:
		pen_in[s].append(carry)
		pop[s] = 0.7
		score += 1
		var sp := carry
		carry = -1
		tries = 0
		help_pen = -1
		cur = q.pop_front() if not q.is_empty() else -1
		burst(slot_center(s), 16)
		noe_anim.collect()
		Game.sfx("pickup", 1.0 + score * 0.02)
		if score == total:
			if phase == 2:
				win_timer = 2.2
			msg = "Parabéns! Completaste as 3 fases!" if phase == 2 else "Fase %d completa! Prima E para a próxima fase." % (phase + 1)
		else:
			msg = "Muito bem! %s %s." % [ART[sp], cat_phrase(sp, right_cat)]
	else:
		# errado: explica porquê e mostra a baia certa (o Noé continua com o animal)
		shake[s] = 0.45
		errors += 1
		tries += 1
		help_pen = pen_cat.find(right_cat)
		Game.sfx("wrong")
		msg = "Ops! %s %s. %s: %s!" % [ART[carry], not_phrase(carry, pen_cat[s]), reason(carry), cat_phrase(carry, right_cat)]
	mt = 5.0

# estrelas da fase: 3 sem erros (ou 1), 2 até 3 erros, 1 com mais
func phase_stars() -> int:
	if errors <= 1:
		return 3
	return 2 if errors <= 3 else 1

func _process(delta: float) -> void:
	t += delta
	lost_t = maxf(0.0, lost_t - delta * 1.5)
	if Input.is_action_just_pressed("pause") and (state == "play" or state == "paused"):
		set_state("play" if state == "paused" else "paused")
	var playing := state == "play"
	var mv := Input.get_axis("move_left", "move_right") if playing else 0.0
	pos.x = clampf(pos.x + mv * 204.0 * delta, 20.0, 940.0)
	if playing and Input.is_action_just_pressed("jump") and pos.y >= GY:
		vy = -660.0
		Game.sfx("jump")
	if playing:
		vy += 2160.0 * delta
		pos.y += vy * delta
	if pos.y >= GY:
		pos.y = GY
		vy = 0.0
	if playing and Input.is_action_just_pressed("interact"):
		act()
	noe_anim.update(delta, {
		"speed": 204.0 * absf(mv) if pos.y >= GY else 0.0,
		"on_ground": pos.y >= GY,
		"vy": vy,
		"carry": carry != -1,
		"win": state == "win",
	})
	if mv < 0.0:
		face = "left"
	elif mv > 0.0:
		face = "right"
	elif playing and pos.y >= GY:
		face = "back" if carry != -1 else "front"
	for i in ncols:
		shake[i] = maxf(0.0, shake[i] - delta)
		pop[i] = maxf(0.0, pop[i] - delta)
	if score == total and phase == 2 and win_timer != -1.0 and randf() < 0.5:
		parts.append({"p": Vector2(randf() * 960.0, 40.0), "v": Vector2(randf_range(-40, 40), randf_range(40, 120)), "l": 2.5, "c": STAR_COLS[randi() % 5], "s": 5.0, "g": 60.0})
	for k in range(parts.size() - 1, -1, -1):
		var p: Dictionary = parts[k]
		p["v"].y += p["g"] * delta
		p["p"] += p["v"] * delta
		p["l"] -= delta * 1.1
		if p["l"] <= 0.0:
			parts.remove_at(k)
	# ---- tempestade ----
	storm = 1.0   # o dilúvio continua até ao fim do nível
	Game.ambient("rain", storm)
	var wind := 150.0 + sin(t * 0.4) * 60.0
	for k in drops.size():
		var d: Vector3 = drops[k]
		d.y += d.z * delta
		d.x -= wind * delta * (d.z / 800.0)
		if d.y > 540.0 + oy or (d.y > 470.0 and randf() < 0.03):
			if storm > 0.2 and d.y > 470.0 and randf() < 0.6:
				splashes.append({"p": Vector2(d.x, clampf(d.y, 478.0, 535.0)), "l": 0.35})
			d = Vector3(randf_range(-ox - 60.0, 960.0 + ox + 260.0), -oy - randf() * 80.0, randf_range(620.0, 980.0))
		drops[k] = d
	for k in range(splashes.size() - 1, -1, -1):
		splashes[k]["l"] -= delta
		if splashes[k]["l"] <= 0.0:
			splashes.remove_at(k)
	flash = maxf(0.0, flash - delta * 1.6)
	bolt_a = maxf(0.0, bolt_a - delta * 2.4)
	bolt_t -= delta
	if bolt_t <= 0.0 and storm > 0.6:
		bolt_t = randf_range(3.5, 8.0)
		_lightning()
	if thunder_t > 0.0:
		thunder_t -= delta
		if thunder_t <= 0.0:
			Game.sfx("thunder", randf_range(0.75, 1.05))
	if playing:
		mt -= delta
		sign_t = maxf(0.0, sign_t - delta)
	if playing and score < total:
		time_left -= delta
		if time_left <= 0.0:
			time_left = 0.0
			carry = -1
			lives -= 1
			lost_t = 1.0
			if lives <= 0:
				lives = 0
				Game.sfx("wrong")
				set_state("lose")
			else:
				Game.sfx("hit")
				setup_phase(phase)
				msg = "O tempo acabou! Perdeste uma vida (restam %d). Tenta a fase outra vez!" % lives
				mt = 4.0
	if playing and win_timer > 0.0:
		win_timer -= delta
		if win_timer <= 0.0:
			set_state("win")
			fw_timer = 0.0
	if state == "win":
		face = "front"
		pos.x = CX
		pos.y = GY - absf(sin(t * 4.0)) * 34.0
		fw_timer -= delta
		if fw_timer <= 0.0:
			fw_timer = randf_range(0.2, 0.5)
			firework(Vector2(randf_range(100.0, 860.0), randf_range(70.0, 250.0)))
	queue_redraw()

# Relâmpago: raio em zigue-zague com um ramo, clarão no ecrã e trovão logo a seguir.
func _lightning() -> void:
	flash = 1.0
	bolt_a = 1.0
	thunder_t = randf_range(0.15, 0.7)
	var bx: float
	if ox > 70.0 and randf() < 0.6:   # ecrã largo: muitas vezes nas laterais (céu à vista)
		bx = randf_range(-ox + 20.0, -20.0) if randf() < 0.5 else randf_range(980.0, 940.0 + ox)
	else:
		bx = randf_range(40.0, 920.0)
	var by := -oy - 10.0
	var end_y := randf_range(330.0, 460.0)
	bolt = PackedVector2Array()
	branch = PackedVector2Array()
	var bi := randi_range(3, 6)
	var n := 0
	while by < end_y:
		bolt.append(Vector2(bx, by))
		if n == bi:
			var rx := bx
			var ry := by
			var dir := -1.0 if randf() < 0.5 else 1.0
			for j in 5:
				branch.append(Vector2(rx, ry))
				rx += dir * randf_range(10.0, 26.0)
				ry += randf_range(18.0, 34.0)
		bx += randf_range(-28.0, 28.0)
		by += randf_range(22.0, 44.0)
		n += 1
	bolt.append(Vector2(bx, end_y))

# pingos de chuva como riscos inclinados (desenha drops[start], drops[start+step], ...)
func _rain(start: int, step: int, alpha: float) -> void:
	if storm <= 0.01:
		return
	var wind := 150.0 + sin(t * 0.4) * 60.0
	var lines := PackedVector2Array()
	for k in range(start, drops.size(), step):
		var d: Vector3 = drops[k]
		var dir := Vector2(-wind * (d.z / 800.0), d.z).normalized()
		var ln := 10.0 + (d.z - 620.0) * 0.04
		lines.append(Vector2(d.x, d.y))
		lines.append(Vector2(d.x, d.y) - dir * ln)
	draw_multiline(lines, Color(0.78, 0.86, 1.0, alpha * storm), 1.4)

# nuvem grande e pesada (vários círculos); lit = luz do relâmpago
func _cloud(c: Vector2, s: float, dark: Color, top: Color, lit: float) -> void:
	for o in [Vector2(-60, 18), Vector2(-22, 24), Vector2(22, 24), Vector2(62, 18)]:
		draw_circle(c + o * s, 34.0 * s, dark, true, -1.0, true)
	for o in [Vector2(-48, 4), Vector2(-14, -14), Vector2(24, -8), Vector2(54, 6)]:
		draw_circle(c + o * s, 32.0 * s, top, true, -1.0, true)
	if lit > 0.01:
		for o in [Vector2(-14, -14), Vector2(24, -8)]:
			draw_circle(c + o * s, 26.0 * s, Color(0.85, 0.9, 1.0, 0.35 * lit), true, -1.0, true)

# ---------- helpers de desenho ----------
func txt(s: String, cx: float, y: float, size: int, col := Color.WHITE) -> void:
	draw_string(font, Vector2(cx - 300.0, y), s, HORIZONTAL_ALIGNMENT_CENTER, 600.0, size, col)

func plate(s: String, px: float, py: float, w: float, col: Color, h := 30.0, fs := 16) -> void:
	var r := Rect2(px, py, w, h)
	draw_style_box(_sb(col, int(minf(h * 0.5, 14.0)), col.darkened(0.45), 2), r)
	draw_rect(Rect2(px + 8.0, py + 3.0, maxf(0.0, w - 16.0), 2.0), Color(1, 1, 1, 0.25))
	var p := Vector2(px, py + h * 0.5 + fs * 0.36)
	draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_CENTER, w, fs, maxi(3, fs / 4), Color("2a1406"))
	draw_string(font, p, s, HORIZONTAL_ALIGNMENT_CENTER, w, fs, Color.WHITE)

func wave(y0: float, amp: float, fq: float, sp: float, col: Color) -> void:
	var pts := PackedVector2Array()
	var x0 := int(-ox) - 20
	var x1 := int(960.0 + ox) + 20
	for x in range(x0, x1 + 1, 20):
		pts.append(Vector2(x, y0 + sin(x * fq + t * sp) * amp))
	draw_polyline(pts, Color(1, 1, 1, 0.45), 3.0, true)
	pts.append(Vector2(x1, 540.0 + oy + 40.0))
	pts.append(Vector2(x0, 540.0 + oy + 40.0))
	draw_colored_polygon(pts, col)

# animação própria de cada espécie; devolve a transformação local (origem = pés)
func anim_xf(i: int, o: Vector2, ph: float, flip: float, pp: float) -> Transform2D:
	var a := t + ph
	var dx := 0.0
	var dy := 0.0
	var rot := 0.0
	var sx := 1.0
	var sy := 1.0
	match i:
		0, 1, 2:
			sy = 1.0 + sin(a * 2.0) * 0.03
			sx = 1.0 - sin(a * 2.0) * 0.02
		3:
			var h := maxf(0.0, sin(a * 3.0))
			dy = -h * 10.0
			sy = 1.0 + h * 0.06
		4:
			rot = sin(a * 6.0) * 0.08
		5:
			rot = maxf(0.0, sin(a * 5.0)) * 0.25
		6:
			sy = 1.0 + sin(a * 1.5) * 0.04
			rot = sin(a * 0.7) * 0.03
		7:
			rot = sin(a * 1.2) * 0.05
			dx = sin(a * 1.2) * 1.5
		8:
			dy = -maxf(0.0, sin(a * 2.5)) * 4.0
			rot = sin(a * 2.5) * 0.02
		9:
			rot = sin(a * 1.3) * 0.06
		10:
			dx = sin(a * 1.8) * 6.0
			flip *= 1.0 if cos(a * 1.8) >= 0.0 else -1.0
		11:
			rot = sin(a * 2.0) * 0.05
			sy = 1.0 + sin(a * 2.0 + 1.0) * 0.03
		12:
			rot = sin(a * 7.0) * 0.05
			dy = -maxf(0.0, sin(a * 3.5)) * 4.0
		13:
			sy = 1.0 + sin(a * 1.6) * 0.05
			rot = sin(a * 0.8) * 0.04
		14:
			var h2 := maxf(0.0, sin(a * 4.0))
			dy = -h2 * 9.0
			sy = 1.0 + h2 * 0.08
		15:
			rot = sin(a * 4.0) * 0.10
		16:
			rot = maxf(0.0, sin(a * 4.0)) * 0.2
		17:
			sy = 1.0 + sin(a * 1.8) * 0.03
			dx = sin(a * 0.9) * 1.5
		18:
			dx = sin(a * 1.2) * 5.0
			flip *= 1.0 if cos(a * 1.2) >= 0.0 else -1.0
		19:
			rot = sin(a * 1.4) * 0.04
			dx = sin(a * 1.4) * 1.5
		20:
			sy = 1.0 + sin(a * 1.2) * 0.05
			sx = 1.0 - sin(a * 1.2) * 0.03
		21:
			dy = -maxf(0.0, sin(a * 3.0)) * 12.0
			rot = sin(a * 3.0) * 0.08
		22:
			var h3 := maxf(0.0, sin(a * 2.0))
			dy = -h3 * 16.0
			sy = 1.0 + h3 * 0.05
		23:
			dx = sin(a * 1.5) * 3.0
			rot = sin(a * 3.0) * 0.02
		24:
			rot = sin(a * 4.0) * 0.10
		25:
			dy = -maxf(0.0, sin(a * 5.0)) * 6.0
		26:
			rot = sin(a * 3.0) * 0.10
			dy = -absf(sin(a * 3.0)) * 3.0
		27:
			dx = sin(a * 0.8) * 4.0
			sy = 1.0 + sin(a * 2.0) * 0.03
		28:
			rot = sin(a * 10.0) * 0.05
			dy = -maxf(0.0, sin(a * 4.0)) * 5.0
		29:
			rot = sin(a * 1.3) * 0.04
			sy = 1.0 + sin(a * 1.6) * 0.03
		30:
			rot = sin(a * 1.2) * 0.05
			dx = sin(a * 1.2) * 2.0
		31:
			rot = maxf(0.0, sin(a * 4.0)) * 0.22
		32:
			rot = sin(a * 2.0) * 0.06
			dy = -maxf(0.0, sin(a * 3.0)) * 4.0
		33:
			dy = -maxf(0.0, sin(a * 2.0)) * 8.0
			sx = 1.0 + maxf(0.0, sin(a * 2.0)) * 0.08
		34:
			rot = sin(a * 1.5) * 0.08
		35:
			rot = sin(a * 1.6) * 0.05
			dy = sin(a * 1.6) * 1.5
		36:
			rot = sin(a * 5.0) * 0.12
		37:
			sx = 1.0 + sin(a * 2.0) * 0.05
			sy = 1.0 + sin(a * 2.0) * 0.03
		38:
			dx = sin(a * 2.0) * 4.0
			sx = 1.0 + sin(a * 4.0) * 0.04
		39:
			dx = sin(a * 3.0) * 2.0
			rot = sin(a * 3.0) * 0.03
		40:
			rot = sin(a * 1.2) * 0.05
			dy = sin(a) * 1.5
		41:
			var h4 := maxf(0.0, sin(a * 2.5))
			dy = -h4 * 14.0
			sy = 1.0 + h4 * 0.08
	if pp > 0.0:
		dy -= sin(pp * PI) * 22.0
		sy += sin(pp * PI) * 0.15
	if nrows == 2:
		dx *= 0.6
		dy *= 0.6
	rot *= flip
	var c := cos(rot)
	var s := sin(rot)
	return Transform2D(Vector2(c * sx * flip, s * sx * flip), Vector2(-s * sy, c * sy), o + Vector2(dx, dy))

func draw_animal(i: int, xf: Transform2D, sc: float, moving := false) -> void:
	var ts := tex[i].get_size() * sc
	AnimalArt.draw(self, ark_xf * xf, tex[i], ts.y, t, i, moving, float(i) * 1.3)
	draw_set_transform_matrix(ark_xf)

# Texturas guardadas em cache: carregar com load() dentro do _draw() faz a imagem
# ser libertada e recriada a cada frame, e no renderizador Compatibility aparece BRANCA.
var _tex_cache := {}
func _tex(path: String) -> Texture2D:
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path)
	return _tex_cache[path]

func star(p: Vector2, s: float, col: Color) -> void:
	var r := s * 0.35
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -s), p + Vector2(r, -r), p + Vector2(s, 0), p + Vector2(r, r), p + Vector2(0, s), p + Vector2(-r, r), p + Vector2(-s, 0), p + Vector2(-r, -r)]), col)

func _draw() -> void:
	# céu de tempestade (cobre o ecrã inteiro, mesmo fora dos 960x540).
	# Sem sol nem arco-íris: ainda é o dilúvio (o arco-íris só vem depois, Génesis 9:13).
	var vs := get_viewport_rect().size
	var fk := flash * (0.55 + 0.45 * absf(sin(flash * 40.0)))   # clarão a tremeluzir
	var sky_top := Color("151c2c").lerp(Color("aebbd6"), fk * 0.6)
	var sky_bot := Color("4b5a70").lerp(Color("dfe6f5"), fk * 0.6)
	draw_polygon(PackedVector2Array([Vector2(-ox, -oy), Vector2(vs.x - ox, -oy), Vector2(vs.x - ox, 470), Vector2(-ox, 470)]), PackedColorArray([sky_top, sky_top, sky_bot, sky_bot]))
	# raio (atrás das nuvens baixas e da arca)
	if bolt_a > 0.01 and bolt.size() > 1:
		var ba := bolt_a * (0.6 + 0.4 * absf(sin(bolt_a * 30.0)))
		draw_polyline(bolt, Color(0.7, 0.8, 1.0, 0.25 * ba), 16.0, true)
		draw_polyline(bolt, Color(0.85, 0.9, 1.0, 0.6 * ba), 6.0, true)
		draw_polyline(bolt, Color(1, 1, 1, ba), 2.5, true)
		if branch.size() > 1:
			draw_polyline(branch, Color(0.85, 0.9, 1.0, 0.5 * ba), 4.0, true)
			draw_polyline(branch, Color(1, 1, 1, 0.9 * ba), 1.5, true)
	# nuvens pesadas e escuras
	var span := 1400.0 + ox * 2.0
	for k in cloud_seed.size():
		var cs: Vector3 = cloud_seed[k]
		var cx := fposmod(cs.x + t * (14.0 + k * 2.5) * 1.4, span) - 160.0 - ox
		var cy := cs.y - oy * 0.3
		_cloud(Vector2(cx, cy), cs.z * 1.25, Color("2a3242", 0.97), Color("3c4659", 0.97), fk)
	# chuva ao fundo (atrás da arca)
	_rain(0, 2, 0.65)
	wave(452.0, 5.0 + storm * 7.0, 0.02, 1.5 + storm * 1.5, Color("38b6ff").lerp(Color("2b5d86"), storm).lerp(Color("6f9cc4"), fk * 0.4))
	# ---- arca (balança nas ondas; mais na tempestade) ----
	var bob := sin(t * 1.3) * (3.0 + storm * 4.0)
	ark_xf = Transform2D(sin(t * 0.9) * 0.008 * (1.0 + storm * 1.5), Vector2(480, 300 + bob)) * Transform2D(0.0, Vector2(-480, -300))
	draw_set_transform_matrix(ark_xf)
	var roof := PackedVector2Array([Vector2(290, 124), Vector2(345, 62), Vector2(615, 62), Vector2(670, 124)])
	draw_colored_polygon(roof, Color("a0612f"))
	for ry in [78, 94, 110]:
		draw_line(Vector2(300 + (110 - ry) * 0.5, ry), Vector2(660 - (110 - ry) * 0.5, ry), Color("7a4523"), 2.0)
	draw_polyline(roof, Color("2a180a"), 4.0)
	# janela da Arca (Génesis 6:16): lá fora vê-se a tempestade
	var win := Rect2(392, 76, 176, 36)
	draw_rect(win.grow(4.0), Color("2a180a"))
	draw_polygon(PackedVector2Array([win.position, Vector2(win.end.x, win.position.y), win.end, Vector2(win.position.x, win.end.y)]),
		PackedColorArray([Color("1a2234").lerp(Color("c8d4ee"), fk), Color("1a2234").lerp(Color("c8d4ee"), fk), Color("3a475c").lerp(Color("e4ebf8"), fk), Color("3a475c").lerp(Color("e4ebf8"), fk)]))
	for j in 22:
		var rx := win.position.x + fposmod(j * 37.0 - t * 160.0, win.size.x)
		var ry := win.position.y + fposmod(j * 23.0 + t * 420.0, win.size.y)
		var re := Vector2(rx - 3.0, minf(ry + 10.0, win.end.y))
		draw_line(Vector2(rx, ry), re, Color(0.8, 0.88, 1.0, 0.7), 1.3)
	for bx in [win.position.x + win.size.x / 3.0, win.position.x + win.size.x * 2.0 / 3.0]:
		draw_rect(Rect2(bx - 2.5, win.position.y, 5, win.size.y), Color("5a3216"))
	draw_rect(Rect2(win.position.x, win.end.y - 3.0, win.size.x, 4.0), Color(0.75, 0.85, 1.0, 0.5))  # água a escorrer no parapeito
	draw_colored_polygon(hull, Color("bb7a3e"))
	var outline := hull.duplicate()
	outline.append(hull[0])
	draw_polyline(outline, Color("2a180a"), 5.0)
	draw_rect(Rect2(15, 130, 930, 302), Color("9a5f2e"))
	for vx in range(45, 945, 40):
		draw_line(Vector2(vx, 130), Vector2(vx, 432), Color("84501f"), 2.0)
	draw_rect(Rect2(15, 432, 930, 30), Color("c08045"))
	for sx2 in range(60, 945, 60):
		draw_line(Vector2(sx2, 432), Vector2(sx2, 462), Color("8a5226"), 2.0)
	for kk in range(1, 5):
		var pl := PackedVector2Array()
		for i in range(6, 19):
			pl.append(hull_bot[i] + Vector2(0, -kk * 11.0))
		draw_polyline(pl, Color("8f5a2c"), 2.0)
	draw_polyline(hull_top, Color("e0a660"), 5.0)
	draw_circle(Vector2(480, 97), 45.0, Color(1, 0.8, 0.4, 0.12))
	# estrutura das baias (uma por categoria)
	draw_rect(Rect2(PX - 4, PEN_Y - 8, ncols * PW + 8, 8), Color("6b3d1c"))
	for i in ncols + 1:
		draw_rect(Rect2(PX + i * PW - 2, PEN_Y - 8, 4, PEN_H + 10), Color("6b3d1c"))
	plate(String(PHASES[phase]["title"]), 480.0 - 170.0, 134, 340, Color("7a4a24"), 32.0, 17)
	var under := slot_under() if carry != -1 else -1
	for s in ncols:
		var info: Dictionary = CATS[pen_cat[s]]
		var ccol: Color = info["col"]
		var ox2 := sin(shake[s] * 60.0) * 6.0 if shake[s] > 0.0 else 0.0
		var px: float = PX + float(s) * PW + ox2
		var bot := PEN_Y + PEN_H
		var bg := Color("c84a3a") if shake[s] > 0.0 else Color("6e4420").lerp(ccol, 0.22)
		draw_rect(Rect2(px + 3, PEN_Y, PW - 6, PEN_H), bg)
		draw_rect(Rect2(px + 3, PEN_Y, PW - 6, 5), ccol)
		draw_rect(Rect2(px + 3, bot - 12, PW - 6, 12), Color("d9a441"))
		for j in int((PW - 16.0) / 8.0):
			draw_line(Vector2(px + 8 + j * 8, bot - 10), Vector2(px + 11 + j * 8, bot - 17), Color("f0c65a"), 2.0)
		if s == under:
			draw_rect(Rect2(px + 3, PEN_Y, PW - 6, PEN_H), Color(1, 0.9, 0.3, 0.22))
			draw_rect(Rect2(px + 3, PEN_Y, PW - 6, PEN_H), Color("ffd23f"), false, 3.0)
		# animais já arrumados nesta baia
		var lst: Array = pen_in[s]
		var nshow := maxi(lst.size(), 1)
		for k in lst.size():
			var sp: int = lst[k]
			var cell := pen_cell(s, k, maxi(nshow, int(pen_need[s])))
			var foot: Vector2 = cell[0]
			foot.x += ox2
			var th: float = tex[sp].get_size().y
			var tw: float = tex[sp].get_size().x
			var hgt: float = minf(cell[1], float(cell[2]) * 0.92 * th / tw)
			var pp: float = (pop[s] / 0.7) if k == lst.size() - 1 else 0.0
			draw_animal(sp, anim_xf(sp, foot, float(k) * 1.3, 1.0 if k % 2 == 0 else -1.0, pp), hgt / th)
		if lst.is_empty():
			txt("?", px + PW / 2.0, PEN_Y + PEN_H * 0.6, 34, Color(1, 1, 1, 0.22))
		# placa: nome + pista + contagem
		var fs := 16 if PW < 220.0 else 19
		plate(String(info["name"]), px + 3, bot + 4, PW - 6, ccol, 30.0, fs)
		var hint: String = info["hint"]
		draw_string_outline(font, Vector2(px + 3, bot + 50), hint, HORIZONTAL_ALIGNMENT_CENTER, PW - 6, 12 if PW < 220.0 else 14, 4, Color("2a1406"))
		draw_string(font, Vector2(px + 3, bot + 50), hint, HORIZONTAL_ALIGNMENT_CENTER, PW - 6, 12 if PW < 220.0 else 14, Color(1, 0.95, 0.82))
		var cnt := "%d/%d" % [lst.size(), int(pen_need[s])]
		var full := lst.size() >= int(pen_need[s])
		var cr := Rect2(px + PW - 52, PEN_Y + 8, 44, 24)
		draw_style_box(_sb(Color("3fa84a") if full else Color(0.16, 0.09, 0.03, 0.75), 12, Color("ffd23f") if full else Color("c8913f"), 2), cr)
		draw_string(font, Vector2(cr.position.x, cr.position.y + 18), cnt, HORIZONTAL_ALIGNMENT_CENTER, cr.size.x, 15, Color.WHITE)
		# seta de ajuda (depois de um erro)
		if s == help_pen and carry != -1:
			var ay := PEN_Y - 30.0 + absf(sin(t * 5.0)) * 10.0
			var ac := px + PW / 2.0
			draw_colored_polygon(PackedVector2Array([Vector2(ac - 18, ay - 22), Vector2(ac + 18, ay - 22), Vector2(ac + 18, ay - 4), Vector2(ac + 30, ay - 4), Vector2(ac, ay + 24), Vector2(ac - 30, ay - 4), Vector2(ac - 18, ay - 4)]), Color("ffd23f"))
			draw_polyline(PackedVector2Array([Vector2(ac - 18, ay - 22), Vector2(ac + 18, ay - 22), Vector2(ac + 18, ay - 4), Vector2(ac + 30, ay - 4), Vector2(ac, ay + 24), Vector2(ac - 30, ay - 4), Vector2(ac - 18, ay - 4), Vector2(ac - 18, ay - 22)]), Color("7a3d0a"), 3.0)
			draw_rect(Rect2(px + 3, PEN_Y, PW - 6, PEN_H), Color(1, 0.9, 0.3, 0.15 + 0.12 * sin(t * 6.0)))
	# caixa com o próximo animal
	var crate: Texture2D = _tex(REF % "crate")
	draw_texture_rect(crate, Rect2(CX - 32, GY - 34, 64, 36), false)
	if cur != -1:
		var hop := absf(sin(t * 3.0))
		var sq := 1.0 - (1.0 - hop) * 0.08
		var lx := Transform2D(Vector2(1.0 / sq, 0), Vector2(0, sq), Vector2(CX, GY - 30 - hop * 14.0))
		draw_animal(cur, lx, 0.7)
		if carry == -1 and absf(pos.x - CX) < 55.0:
			draw_style_box(_sb(Color("ffd23f"), 12, Color("a5570a"), 2), Rect2(CX - 16, GY - 124, 32, 28))
			txt("E", CX, GY - 103, 18, Color("3a2210"))
	# Noé
	var moving := state == "play" and Input.get_axis("move_left", "move_right") != 0.0 and pos.y >= GY
	var nb := absf(sin(t * 11.0)) * 3.0 if moving else 0.0
	var ell := PackedVector2Array()
	for k in 16:
		ell.append(Vector2(pos.x, GY) + Vector2(cos(k / 16.0 * TAU) * 18.0, sin(k / 16.0 * TAU) * 4.0))
	draw_colored_polygon(ell, Color(0, 0, 0, 0.3))
	draw_circle(pos + Vector2(0, -40), 70.0, Color(1, 0.85, 0.5, 0.10))
	var ns := Vector2(44, 92)
	var fl := -1.0 if face == "left" else 1.0
	if face == "left" or face == "right":
		last_fl = fl
	var nxf := ark_xf * Transform2D(0.0, Vector2(last_fl, 1.0), 0.0, pos - Vector2(0, nb * 0.3))
	CharacterArt.draw_noe(self, nxf, 92.0, t, noe_anim.opts())
	draw_set_transform_matrix(ark_xf)
	if carry != -1:
		var sw := sin(t * 10.0) * 0.15 if moving else sin(t * 2.0) * 0.05
		var c := cos(sw)
		var s2 := sin(sw)
		# o animal vai na palma da mão do Noé (braço levantado)
		var palm := CharacterArt.noe_palm(92.0)
		palm.x *= last_fl
		draw_animal(carry, Transform2D(Vector2(c, s2) * last_fl, Vector2(-s2, c), pos - Vector2(0, nb * 0.3) + palm + Vector2(0, 4)), 0.45, moving)
	for p in parts:
		var a: float = clampf(p["l"], 0.0, 1.0)
		var col: Color = p["c"]
		col.a = a
		star(p["p"], p["s"] * (0.5 + a * 0.5), col)
	# ---- fora da arca ----
	draw_set_transform_matrix(Transform2D.IDENTITY)
	wave(478.0, 7.0 + storm * 9.0, 0.03, -2.0 - storm * 1.6, Color("1f8fe0").lerp(Color("1b4568"), storm).lerp(Color("5a86b0"), fk * 0.4))
	# espuma nas cristas da tempestade
	if storm > 0.05:
		for x in range(int(-ox) - 20, int(960.0 + ox) + 20, 46):
			var wy := 478.0 + sin(x * 0.03 + t * (-2.0 - storm * 1.6)) * (7.0 + storm * 9.0)
			draw_circle(Vector2(x + sin(t + x) * 6.0, wy - 1.0), 3.0 + storm * 2.0, Color(1, 1, 1, 0.35 * storm), true, -1.0, true)
	# salpicos dos pingos na água
	for sp2 in splashes:
		var la: float = sp2["l"] / 0.35
		var pp: Vector2 = sp2["p"]
		var rr := (1.0 - la) * 9.0 + 2.0
		draw_arc(pp, rr, PI + 0.3, TAU - 0.3, 8, Color(0.85, 0.92, 1.0, 0.6 * la * storm), 1.5, true)
		draw_line(pp, pp + Vector2(-2, -6.0 * la), Color(0.85, 0.92, 1.0, 0.7 * la * storm), 1.5)
	# chuva à frente (mais leve, para não tapar o jogo)
	_rain(1, 2, 0.28)
	# escurece um pouco a cena na tempestade; o relâmpago ilumina tudo
	var full := Rect2(-ox, -oy, vs.x, vs.y)
	if storm > 0.01:
		draw_rect(full, Color(0.04, 0.07, 0.16, 0.22 * storm))
	if fk > 0.01:
		draw_rect(full, Color(0.88, 0.92, 1.0, 0.42 * fk))
	# HUD (peças da ilustração oficial)
	if state != "menu":
		var top := 6.0
		_wood(Rect2(42, top + 8, 150, 50))
		_out(Vector2(82, top + 31), "Nível 3", 19, Color("ffd54a"))
		draw_texture_rect(UiKit.icon("pin", 16), Rect2(80, top + 37, 14, 16), false)
		_out(Vector2(97, top + 52), "Arca", 15, Color.WHITE)
		draw_texture_rect(_tex(Game.noe_portrait()), Rect2(4, top, 72, 72), false)
		UiKit.draw_hearts(self, Vector2(80, top + 60), lives, Game.LIVES, 18.0, t, lost_t)
		_wood(Rect2(214, top + 8, 286, 50))
		draw_texture_rect(_tex(REF % "paw"), Rect2(206, top + 1, 64, 64), false)
		_out(Vector2(268, top + 29), "Animais", 14, Color.WHITE)
		_out(Vector2(268, top + 53), "%d/%d" % [score, total], 22, Color("ffd54a"))
		draw_texture_rect(UiKit.icon("check", 18), Rect2(340, top + 14, 18, 18), false, Color("9be564"))
		_out(Vector2(362, top + 30), "Certos %d" % score, 15, Color("c9f7a0"))
		draw_texture_rect(UiKit.icon("restart", 18), Rect2(340, top + 36, 18, 18), false, Color("ff9a8a"))
		_out(Vector2(362, top + 52), "Erros %d" % errors, 15, Color("ffb4a8"))
		_out(Vector2(440, top + 42), "%d/3" % (phase + 1), 17, Color.WHITE)
		var low := time_left < 10.0 and score < total
		var blink := low and fmod(t, 1.0) < 0.5
		_wood(Rect2(514, top + 10, 120, 46))
		draw_texture_rect(_tex(REF % "clock"), Rect2(516, top + 13, 40, 40), false)
		_out(Vector2(562, top + 42), fmt(time_left), 21, Color("ff8a8a") if blink else Color.WHITE)
		if sign_t > 0.0 and state == "play":
			var a2 := clampf(minf(sign_t, 6.0 - sign_t) * 3.0, 0.0, 1.0)
			draw_texture_rect(_tex(REF % "sign"), Rect2(6 - (1.0 - a2) * 40.0, 84, 220, 78), false, Color(1, 1, 1, a2))
		# cartão de ajuda: que animal o Noé leva e porquê (para a criança decidir a baia)
		if state == "play" and carry != -1:
			var kind: String = PHASES[phase]["kind"]
			var q1 := "Para onde vai %s?" % String(ART[carry]).to_lower()
			var q2 := ("Pista: " + reason(carry) + ".") if (kind == "diet" or tries > 0 or phase < 2) else "Pensa bem: olha para o corpo do animal!"
			var hw := maxf(font.get_string_size(q2, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x, font.get_string_size(q1, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x) + 110.0
			hw = minf(hw, 620.0)
			var hr := Rect2(650.0 - hw * 0.5 + 0.0, top + 70.0, hw, 54.0)
			hr.position.x = clampf(hr.position.x, 236.0, 950.0 - hw)
			draw_style_box(_sb(Color(0.99, 0.95, 0.84, 0.97), 18, Color("c8913f"), 3), hr)
			var at: Texture2D = tex[carry]
			var ah := 42.0
			var aw := at.get_size().x * ah / at.get_size().y
			draw_texture_rect(at, Rect2(hr.position.x + 12, hr.position.y + 6, minf(aw, 70.0), ah), false)
			draw_string(font, Vector2(hr.position.x + 92, hr.position.y + 23), q1, HORIZONTAL_ALIGNMENT_LEFT, hw - 100, 17, Color("5a3216"))
			draw_string(font, Vector2(hr.position.x + 92, hr.position.y + 44), q2, HORIZONTAL_ALIGNMENT_LEFT, hw - 100, 14, Color("7a4a24"))
		# fim da fase: resumo com estrelas e contagem
		if score == total and state == "play":
			var sr := Rect2(480 - 190, 180, 380, 150)
			draw_style_box(_sb(Color(0.2, 0.11, 0.04, 0.4), 30, Color.TRANSPARENT, 0), sr.grow(6))
			draw_style_box(_sb(Color("5a3216"), 26, Color("ffcf3a"), 4), sr)
			draw_string_outline(font, Vector2(sr.position.x, sr.position.y + 38), "Fase %d completa!" % (phase + 1), HORIZONTAL_ALIGNMENT_CENTER, sr.size.x, 26, 6, Color("2a1406"))
			draw_string(font, Vector2(sr.position.x, sr.position.y + 38), "Fase %d completa!" % (phase + 1), HORIZONTAL_ALIGNMENT_CENTER, sr.size.x, 26, Color("ffd54a"))
			var nstars := phase_stars()
			for k in 3:
				var sc2 := 1.0 + (0.15 * sin(t * 6.0 + k) if k < nstars else 0.0)
				var c2 := Vector2(sr.get_center().x + (k - 1) * 52.0, sr.position.y + 76)
				star(c2, 22.0 * sc2, Color("2a1406"))
				star(c2, 18.0 * sc2, Color("ffd23f") if k < nstars else Color(1, 1, 1, 0.2))
			var line2 := "Certos: %d   ·   Erros: %d" % [score, errors]
			draw_string(font, Vector2(sr.position.x, sr.position.y + 118), line2, HORIZONTAL_ALIGNMENT_CENTER, sr.size.x, 17, Color.WHITE)
			if phase < 2:
				draw_string(font, Vector2(sr.position.x, sr.position.y + 140), "Prima E para continuar", HORIZONTAL_ALIGNMENT_CENTER, sr.size.x, 14, Color(1, 0.9, 0.7, 0.6 + 0.4 * sin(t * 4.0)))
		if state != "win" and (mt > 0.0 or score == total):
			# mensagens longas (explicações) passam a duas linhas
			var one := font.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
			var w := minf(one + 52.0, 820.0)
			var two := one + 52.0 > 820.0
			var r := Rect2(480.0 - w * 0.5, 470 if two else 486, w, 62 if two else 42)
			draw_style_box(_sb(Color(0.35, 0.2, 0.09, 0.95), 21, Color(0.78, 0.57, 0.25), 3), r)
			var tp := Vector2(r.position.x + 22.0, r.position.y + 25.0)
			draw_multiline_string_outline(font, tp, msg, HORIZONTAL_ALIGNMENT_CENTER, w - 44.0, 15, 2, 5, Color("2a1406"))
			draw_multiline_string(font, tp, msg, HORIZONTAL_ALIGNMENT_CENTER, w - 44.0, 15, 2, Color(1, 0.95, 0.8))

func _wood(r: Rect2) -> void:
	draw_style_box(_sb(Color(0.16, 0.09, 0.03, 0.45), 28, Color.TRANSPARENT, 0), r.grow(3.0))
	draw_style_box(_sb(Color("5a3216"), 26, Color("c8913f"), 3), r)
	draw_rect(Rect2(r.position + Vector2(14, 5), Vector2(r.size.x - 28.0, 3.0)), Color(1, 0.85, 0.6, 0.18))

func _out(p: Vector2, s: String, fs: int, col: Color) -> void:
	draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color("2a1406"))
	draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)

var _sb_cache := {}
func _sb(bg: Color, radius: int, border: Color, bw: int) -> StyleBoxFlat:
	var key := "%s|%d|%s|%d" % [bg.to_html(), radius, border.to_html(), bw]
	if not _sb_cache.has(key):
		_sb_cache[key] = UiKit.sb(bg, radius, border, bw)
	return _sb_cache[key]
