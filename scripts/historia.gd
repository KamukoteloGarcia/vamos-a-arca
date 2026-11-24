extends Control
# =====================================================================
# História de abertura (~1 minuto), com base em Génesis 6–9.
# Deus aparece como uma LUZ no céu; Noé olha para cima e responde.
# Cada fala mostra a passagem bíblica. O jogador pode PULAR a qualquer
# momento; um toque completa o texto e o seguinte avança.
# No fim (ou ao pular) vai para o menu principal.
# =====================================================================

const NEXT_SCENE := "res://cenas/main_menu.tscn"
const CPS := 34.0                 # letras por segundo (efeito de escrita)

# who: Narrador | Deus | Noé
# sky: 0 dia | 1 entardecer | 2 tempestade | 3 arco-íris   ark: 0..1 (construção)
const SCENES := [
	{"who": "Narrador", "text": "Há muito tempo, a terra encheu-se de maldade. Mas Noé era um homem justo, que andava com Deus.", "ref": "Génesis 6:9", "sky": 0, "ark": 0.0},
	{"who": "Deus", "text": "Noé! Vou mandar um grande dilúvio sobre a terra.", "ref": "Génesis 6:13,17", "sky": 1, "ark": 0.0, "god": true},
	{"who": "Deus", "text": "Faz uma arca de madeira, com compartimentos, e cobre-a de betume por dentro e por fora.", "ref": "Génesis 6:14", "sky": 1, "ark": 0.0, "god": true},
	{"who": "Deus", "text": "Entrarás na arca tu, a tua mulher, os teus filhos e as mulheres dos teus filhos.", "ref": "Génesis 6:18", "sky": 1, "ark": 0.15, "god": true},
	{"who": "Deus", "text": "E levarás contigo dois de cada espécie de animais, macho e fêmea, para os conservar vivos.", "ref": "Génesis 6:19-20", "sky": 1, "ark": 0.25, "god": true},
	{"who": "Noé", "text": "Farei tudo como o Senhor me ordenou!", "ref": "Génesis 6:22", "sky": 0, "ark": 0.55, "build": true},
	{"who": "Narrador", "text": "Muitos riam-se de Noé... mas, pela fé, ele continuou a construir a arca.", "ref": "Hebreus 11:7", "sky": 0, "ark": 0.95, "mock": true, "build": true},
	{"who": "Deus", "text": "Daqui a sete dias farei chover sobre a terra quarenta dias e quarenta noites.", "ref": "Génesis 7:4", "sky": 2, "ark": 1.0, "god": true, "rain": 0.4},
	{"who": "Narrador", "text": "Os animais vieram ter com Noé, dois a dois, e entraram na arca.", "ref": "Génesis 7:8-9", "sky": 2, "ark": 1.0, "rain": 0.7, "animals": true},
	{"who": "Deus", "text": "Ponho o meu arco nas nuvens: é o sinal da minha aliança convosco.", "ref": "Génesis 9:13", "sky": 3, "ark": 1.0, "god": true},
	{"who": "Narrador", "text": "Agora é a tua vez! Ajuda Noé a recolher os animais e a levá-los para a arca!", "ref": "", "sky": 3, "ark": 1.0, "animals": true},
]
const AUTO_WAIT := 3.3            # segundos depois de o texto acabar, antes de avançar
const VOICE_WAIT := 1.3           # com voz: pausa depois de a voz acabar
const VOICE_PATH := "res://assets/voz/historia_%02d"   # vozes (tools/gerar_vozes.py)

var idx := 0
var st := 0.0                     # tempo na cena atual
var t := 0.0
var sky_v := 0.0                  # céu (suavizado)
var ark_v := 0.0                  # construção da arca (suavizada)
var rain_v := 0.0
var god_v := 0.0
var look_v := 0.0                 # Noé a olhar para cima (suavizado)
var flash := 0.0
var done := false
var typed_at := -1.0              # momento em que o texto acabou de ser escrito
var has_voice := false            # a fala atual tem voz
var voice_end := -1.0             # momento em que a voz acabou
var voice_len := 0.0              # duração da voz (salvaguarda se o áudio não avançar)
var noe_tex: Texture2D
var people: Array = []
var animal_tex: Array = []

var box: PanelContainer
var who_lbl: Label
var txt_lbl: Label
var ref_lbl: Label
var hint: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Game.music("menu")
	noe_tex = load(Game.noe_big())
	for i in 3:
		var p = ActorFrames.person(i)
		if p != null:
			people.append(p)
	for sp in [7, 7, 9, 9, 0, 0, 14, 14]:
		animal_tex.append([sp, load("res://assets/animals/%d.png" % sp)])
	_build_ui()
	_show(0)

func _build_ui() -> void:
	box = PanelContainer.new()
	var sb := UiKit.sb(Color(0.30, 0.17, 0.07, 0.95), 24, Color("c8913f"), 4, 16, Vector2(0, 8))
	sb.content_margin_left = 26
	sb.content_margin_right = 26
	sb.content_margin_top = 14
	sb.content_margin_bottom = 16
	box.add_theme_stylebox_override("panel", sb)
	box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	box.offset_left = 40
	box.offset_right = -40
	box.offset_top = -170
	box.offset_bottom = -18
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(v)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(head)
	who_lbl = UiKit.label("", 24, Color("ffcf3a"), 900, 8, Color("2a1406"))
	who_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	who_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(who_lbl)
	ref_lbl = UiKit.label("", 17, Color(1, 0.92, 0.75, 0.9), 700, 4, Color("2a1406"))
	ref_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(ref_lbl)
	txt_lbl = UiKit.label("", 23, Color.WHITE, 700, 6, Color("2a1406"))
	txt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	txt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	txt_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(txt_lbl)
	hint = UiKit.label("Toca para continuar ▸", 15, Color(1, 1, 1, 0.75), 700, 4, Color("2a1406"))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(hint)

	var skip := UiKit.button("Pular", _finish, "orange", "next", Vector2(150, 54), 22)
	skip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	skip.position = Vector2(-170, 18)
	skip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_child(skip)
	resized.connect(func(): skip.position = Vector2(size.x - 170, 18))

func _show(i: int) -> void:
	idx = i
	st = 0.0
	typed_at = -1.0
	var s: Dictionary = SCENES[i]
	who_lbl.text = String(s["who"])
	who_lbl.add_theme_color_override("font_color", Color("fff2a8") if s["who"] == "Deus" else (Color("ffcf3a") if s["who"] == "Noé" else Color("bfe6ff")))
	txt_lbl.text = String(s["text"])
	txt_lbl.visible_characters = 0
	ref_lbl.text = String(s.get("ref", ""))
	if s.get("build", false):
		Game.sfx("click", 0.6)
	if s.get("rain", 0.0) > 0.0 and i > 0 and SCENES[i - 1].get("rain", 0.0) == 0.0:
		flash = 0.4
		Game.sfx("thunder")
	if s["who"] == "Deus":
		Game.sfx("pickup", 0.7)
	# voz da fala (narradora, Deus com eco, Noé)
	voice_len = Game.voice(VOICE_PATH % i, String(s["who"]))
	has_voice = voice_len > 0.0
	voice_end = -1.0
	UiKit.pop_in(box)

func _gui_input(e: InputEvent) -> void:
	if (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed):
		_advance()

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_RIGHT]:
		_advance()
	elif e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		_finish()

func _text_len() -> int:
	return txt_lbl.get_total_character_count()

func _advance() -> void:
	if done:
		return
	if txt_lbl.visible_characters != -1 and txt_lbl.visible_characters < _text_len():
		txt_lbl.visible_characters = -1   # 1.º toque: mostra o texto todo
		return
	if idx + 1 < SCENES.size():
		Game.sfx("click")
		_show(idx + 1)
	else:
		_finish()

func _finish() -> void:
	if done:
		return
	done = true
	Game.stop_voice()
	Game.go(NEXT_SCENE)

func on_back() -> void:
	_finish()

func _process(delta: float) -> void:
	t += delta
	st += delta
	var s: Dictionary = SCENES[idx]
	# escrita do texto + avanço automático
	var n := int(st * CPS)
	if txt_lbl.visible_characters != -1:
		txt_lbl.visible_characters = mini(n, _text_len())
	var typed := txt_lbl.visible_characters == -1 or txt_lbl.visible_characters >= _text_len()
	hint.modulate.a = (0.5 + 0.5 * sin(t * 5.0)) if typed else 0.0
	if typed and typed_at < 0.0:
		typed_at = st
	if has_voice:
		# com voz: avança quando a voz acaba (e o texto já está todo escrito)
		if voice_end < 0.0 and (not Game.voice_playing() or st > voice_len + 0.8):
			voice_end = st
		if typed_at >= 0.0 and voice_end >= 0.0 and st - maxf(voice_end, typed_at) > VOICE_WAIT and not done:
			_advance()
	elif typed_at >= 0.0 and st - typed_at > AUTO_WAIT and not done:
		_advance()
	# transições suaves do cenário
	var k := 1.0 - exp(-2.2 * delta)
	sky_v = lerpf(sky_v, float(s["sky"]), k)
	ark_v = lerpf(ark_v, float(s["ark"]), 1.0 - exp(-1.2 * delta))
	rain_v = lerpf(rain_v, float(s.get("rain", 0.0)), k)
	god_v = lerpf(god_v, 1.0 if s.get("god", false) else 0.0, 1.0 - exp(-1.6 * delta))
	look_v = lerpf(look_v, 1.0 if s["who"] == "Deus" else 0.0, 1.0 - exp(-3.0 * delta))
	flash = maxf(0.0, flash - delta)
	if rain_v > 0.5 and randf() < 0.004:
		flash = 0.3
		Game.sfx("thunder", randf_range(0.8, 1.1))
	queue_redraw()

# ---------------------------------------------------------------------
# desenho
# ---------------------------------------------------------------------
func _sky_cols(v: float) -> Array:
	var pal := [
		[Color("3f8fe8"), Color("bfe6ff")],   # dia
		[Color("e8895a"), Color("ffd9a0")],   # entardecer (Deus fala)
		[Color("27303f"), Color("5a6476")],   # tempestade
		[Color("5aa8f0"), Color("e0f4ff")],   # depois da chuva (arco-íris)
	]
	var i := clampi(int(floor(v)), 0, 2)
	var f := v - i
	return [pal[i][0].lerp(pal[i + 1][0], f), pal[i][1].lerp(pal[i + 1][1], f)]

func _draw() -> void:
	var W := size.x
	var H := size.y
	var k := H / 656.0
	var gy := H * 0.74
	var hole := Vector2(W * 0.38, H * 0.11)          # abertura de luz nas nuvens (Deus)
	var feet := Vector2(W * 0.22, gy + 10 * k)        # pés do Noé
	var sc: Array = _sky_cols(sky_v)
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(W, 0), Vector2(W, gy), Vector2(0, gy)]), PackedColorArray([sc[0], sc[0], sc[1], sc[1]]))
	# arco-íris (aliança)
	var rb := clampf(sky_v - 2.0, 0.0, 1.0)
	if rb > 0.01:
		var cols := [Color("ff5a5a"), Color("ffa23a"), Color("ffe14d"), Color("5fd068"), Color("4aa3ff"), Color("9b6bff")]
		for i in cols.size():
			var c: Color = cols[i]
			c.a = 0.75 * rb
			draw_arc(Vector2(W * 0.55, gy + 40 * k), (420.0 - i * 17.0) * k, PI, TAU, 96, c, 17.0 * k, true)
	# nuvens (escurecem na tempestade)
	var storm := clampf(sky_v - 1.0, 0.0, 1.0) * (1.0 - rb)
	var cc := Color(1, 1, 1, 0.9).lerp(Color(0.22, 0.25, 0.32, 0.97), storm)
	for i in 5 + int(storm * 5.0):
		var cx := fposmod(t * (10.0 + i * 3.0) + i * 260.0, W + 300.0) - 150.0
		var cy := (50.0 + (i % 4) * 32.0) * k
		for o in [Vector2(-34, 8), Vector2(-10, -10), Vector2(18, -6), Vector2(38, 8), Vector2(2, 10)]:
			draw_circle(Vector2(cx, cy) + o * k, (26.0 + storm * 12.0) * k, cc, true, -1.0, true)
	# Deus: uma abertura de luz nas nuvens
	_draw_god_hole(hole, k, cc)
	# colinas e chão
	_hill(H * 0.62, 26.0 * k, Color("8fd06a").lerp(Color("39463a"), storm))
	_hill(H * 0.68, 20.0 * k, Color("62b848").lerp(Color("2c3a2c"), storm))
	draw_rect(Rect2(0, gy, W, H - gy), Color("4cae3c").lerp(Color("2a3a28"), storm))
	draw_rect(Rect2(0, gy - 3 * k, W, 6 * k), Color("8fe05a").lerp(Color("3a4a36"), storm))
	# feixe de luz que desce até ao Noé
	_draw_god_beam(hole, feet, k)
	# arca a ser construída
	_draw_ark(Vector2(W * 0.74, gy), k, ark_v)
	var s: Dictionary = SCENES[idx]
	# zombadores
	if s.get("mock", false) and people.size() > 0:
		for i in people.size():
			var px := W * (0.40 + i * 0.07)
			var sh := absf(sin(t * 12.0 + i)) * 4.0 * k
			var fr: Texture2D = people[i]["idle"][0]
			var hh := 150.0 * k
			ActorFrames.draw(self, Transform2D(0.0, Vector2(-1, 1), 0.0, Vector2(px, gy + 4 * k - sh)), hh, fr)
			draw_set_transform_matrix(Transform2D.IDENTITY)
			var f := UiKit.font(900)
			var p := Vector2(px - 50 * k, gy - 175 * k - sh)
			draw_string_outline(f, p, "HA HA!", HORIZONTAL_ALIGNMENT_CENTER, 100 * k, int(18 * k), 6, Color("2a1406"))
			draw_string(f, p, "HA HA!", HORIZONTAL_ALIGNMENT_CENTER, 100 * k, int(18 * k), Color("ffe08a"))
	# animais a entrar dois a dois
	if s.get("animals", false):
		var door := W * 0.74 - 150.0 * k
		for i in animal_tex.size():
			var pair := i / 2
			var x := door - 60.0 * k - pair * 120.0 * k + fposmod(st * 60.0 * k, 120.0 * k) + (i % 2) * 34.0 * k
			if x > door:
				continue
			var sp: int = animal_tex[i][0]
			var tx: Texture2D = animal_tex[i][1]
			var hh := (90.0 if sp == 9 else (70.0 if sp == 7 else (50.0 if sp == 0 else 32.0))) * k
			AnimalArt.draw(self, Transform2D(0.0, Vector2(x, gy + (i % 2) * 8 * k)), tx, hh, t, sp, true, i * 1.3)
			draw_set_transform_matrix(Transform2D.IDENTITY)
	# Noé (olha para cima quando Deus fala)
	if noe_tex != null:
		var nh := 300.0 * k
		var nsz := Vector2(noe_tex.get_width() * nh / noe_tex.get_height(), nh)
		var look_up := -0.09 * look_v   # inclina-se para trás, a olhar para a luz
		var talk := absf(sin(t * 9.0)) * 5.0 * k if (s["who"] == "Noé" and st * CPS < float(_text_len())) else 0.0
		var hammer := absf(sin(t * 7.0)) * 6.0 * k if s.get("build", false) else 0.0
		var breathe := 1.0 + sin(t * 2.2) * 0.012
		draw_set_transform(feet - Vector2(0, talk + hammer), look_up + sin(t * 1.3) * 0.012, Vector2(1.0, breathe))
		draw_texture_rect(noe_tex, Rect2(-nsz.x * 0.5, -nsz.y, nsz.x, nsz.y), false)
		draw_set_transform_matrix(Transform2D.IDENTITY)
		# o Noé fica envolvido pela luz
		if god_v > 0.02:
			for r in [1.0, 0.75, 0.5]:
				_ellipse(feet + Vector2(0, -nh * 0.5), nsz.x * 0.75 * r, nh * 0.62 * r, Color(1, 0.97, 0.78, 0.07 * god_v))
	# chuva e relâmpago
	if rain_v > 0.02:
		for i in int(220 * rain_v):
			var rx := fposmod(i * 97.13 - t * 120.0, W)
			var ry := fposmod(i * 53.71 + t * 760.0, H)
			draw_line(Vector2(rx, ry), Vector2(rx + 3, ry - 16 * k), Color(0.75, 0.85, 1, 0.45), 1.5, true)
		draw_rect(Rect2(0, 0, W, H), Color(0, 0.02, 0.1, 0.2 * rain_v))
	if flash > 0.0:
		draw_rect(Rect2(0, 0, W, H), Color(1, 1, 1, flash))

# Abertura nas nuvens por onde passa a luz de Deus (não é um sol):
# um anel de nuvens com as bordas iluminadas e um "olho" de luz brilhante.
func _draw_god_hole(c: Vector2, k: float, cloud: Color) -> void:
	var g := god_v
	if g < 0.01:
		return
	var open := 0.25 + 0.75 * g
	var sh := 0.85 + 0.15 * sin(t * 2.3) + 0.05 * sin(t * 7.1)
	# anel de nuvens à volta da abertura
	for i in 16:
		var a := i / 16.0 * TAU + sin(t * 0.3) * 0.05
		var p := c + Vector2(cos(a) * 165.0, sin(a) * 66.0) * k * open
		var r := (44.0 + (i % 3) * 12.0) * k
		var col := cloud.darkened(0.08)
		col.a *= g
		draw_circle(p, r, col, true, -1.0, true)
	# bordas das nuvens iluminadas por dentro
	for i in 16:
		var a := i / 16.0 * TAU
		var p := c + Vector2(cos(a) * 138.0, sin(a) * 52.0) * k * open
		draw_circle(p, 30.0 * k, Color(1, 0.96, 0.8, 0.35 * g), true, -1.0, true)
	# o "olho" de luz
	for e in [[150.0, 64.0, 0.22], [118.0, 50.0, 0.35], [88.0, 37.0, 0.55], [58.0, 24.0, 0.8]]:
		_ellipse(c, e[0] * k * open, e[1] * k * open, Color(1, 0.98, 0.86, e[2] * g * sh))
	_ellipse(c, 32.0 * k * open, 12.0 * k * open, Color(1, 1, 1, g))

# Feixe de luz da abertura até ao Noé, com raios finos e partículas a descer.
func _draw_god_beam(c: Vector2, feet: Vector2, k: float) -> void:
	var g := god_v
	if g < 0.01:
		return
	var top_w := 110.0 * k
	for layer in [[1.0, 0.07], [0.7, 0.08], [0.42, 0.10]]:
		var w0: float = top_w * layer[0]
		var w1: float = 340.0 * k * layer[0]
		draw_colored_polygon(PackedVector2Array([c + Vector2(-w0, 10 * k), c + Vector2(w0, 10 * k), feet + Vector2(w1, 0), feet + Vector2(-w1, 0)]), Color(1, 0.97, 0.78, layer[1] * g))
	for i in 7:
		var u := (i + 0.5) / 7.0 - 0.5
		var shimmer := 0.5 + 0.5 * sin(t * 2.0 + i * 1.7)
		var a := c + Vector2(u * top_w * 1.4, 10 * k)
		var b := feet + Vector2(u * 560.0 * k, 0)
		draw_line(a, b, Color(1, 1, 0.9, 0.10 * g * shimmer), 6.0 * k, true)
	for i in 26:
		var u := fposmod(i * 0.618 + t * 0.07, 1.0)
		var side := fposmod(i * 0.377, 1.0) - 0.5
		var p := c.lerp(feet, u) + Vector2(side * lerpf(top_w, 600.0 * k, u), 0)
		draw_circle(p, (1.5 + 1.5 * fposmod(i * 0.31, 1.0)) * k, Color(1, 1, 0.85, 0.7 * g * sin(u * PI)), true, -1.0, true)

func _ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 32:
		var a := i / 32.0 * TAU
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)

func _hill(base: float, amp: float, col: Color) -> void:
	var pts := PackedVector2Array()
	var x := 0.0
	while x <= size.x + 30.0:
		pts.append(Vector2(x, base + sin(x * 0.004) * amp + sin(x * 0.011 + 1.0) * amp * 0.4))
		x += 24.0
	pts.append(Vector2(size.x + 30.0, size.y))
	pts.append(Vector2(0, size.y))
	draw_colored_polygon(pts, col)

func _draw_ark(base: Vector2, k: float, b: float) -> void:
	if b <= 0.01:
		return
	var o := Color("2a180a")
	var x0 := base.x
	var y0 := base.y
	var hw := 210.0 * k
	# andaime enquanto está a ser construída
	if b < 0.99:
		for i in 5:
			var sx := x0 - hw + i * hw * 0.5
			draw_line(Vector2(sx, y0), Vector2(sx, y0 - 230 * k), Color("8a6a40"), 4 * k, true)
		draw_line(Vector2(x0 - hw, y0 - 120 * k), Vector2(x0 + hw, y0 - 120 * k), Color("8a6a40"), 4 * k, true)
	# a arca "cresce" de baixo para cima
	draw_set_transform(Vector2(0, y0 * (1.0 - b)), 0.0, Vector2(1.0, b))
	var hull := PackedVector2Array([Vector2(x0 - hw - 20 * k, y0 - 110 * k), Vector2(x0 + hw + 20 * k, y0 - 110 * k), Vector2(x0 + hw - 10 * k, y0), Vector2(x0 - hw + 10 * k, y0)])
	draw_colored_polygon(hull, Color("b07038"))
	for j in range(1, 5):
		var yy := y0 - 110 * k + j * 22 * k
		draw_line(Vector2(x0 - hw - 15 * k + j * 5 * k, yy), Vector2(x0 + hw + 15 * k - j * 5 * k, yy), Color("8a5226"), 2.0 * k, true)
	var hl := hull.duplicate()
	hl.append(hull[0])
	draw_polyline(hl, o, 4.0 * k, true)
	draw_rect(Rect2(x0 - 110 * k, y0 - 190 * k, 220 * k, 80 * k), Color("c08045"))
	draw_rect(Rect2(x0 - 110 * k, y0 - 190 * k, 220 * k, 80 * k), o, false, 3.0 * k, true)
	for wi in 4:
		draw_rect(Rect2(x0 - 92 * k + wi * 50 * k, y0 - 172 * k, 26 * k, 22 * k), Color("ffd36b"))
	var roof := PackedVector2Array([Vector2(x0 - 132 * k, y0 - 186 * k), Vector2(x0 - 90 * k, y0 - 232 * k), Vector2(x0 + 90 * k, y0 - 232 * k), Vector2(x0 + 132 * k, y0 - 186 * k)])
	draw_colored_polygon(roof, Color("8a4a22"))
	var rl := roof.duplicate()
	rl.append(roof[0])
	draw_polyline(rl, o, 4.0 * k, true)
	draw_rect(Rect2(x0 - 160 * k, y0 - 80 * k, 44 * k, 70 * k), Color("1a0e05"))
	draw_set_transform_matrix(Transform2D.IDENTITY)
