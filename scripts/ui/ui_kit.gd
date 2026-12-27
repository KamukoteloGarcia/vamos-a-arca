class_name UiKit
extends RefCounted
# =====================================================================
# Kit de interface partilhado por todas as cenas:
#  - paleta de cores, fontes e tema global
#  - ícones vetoriais (SVG gerado em runtime, nítidos em qualquer ecrã)
#  - botões com animação (hover / clique), painéis e janelas modais
# =====================================================================

# ---- paleta ----
const WOOD_DARK := Color("2b1a0e")
const WOOD := Color("6b3f1a")
const WOOD_LIGHT := Color("a56a33")
const GOLD := Color("ffc94a")
const GOLD_DARK := Color("c7861c")
const CREAM := Color("fff4dc")
const INK := Color("3b2312")
const SKY := Color("2f6fb5")
const LEAF := Color("3fa34d")
const DANGER := Color("d9534f")

static var _fonts := {}
static var _icons := {}
static var _theme: Theme

# ---------------------------------------------------------------------
# Fontes (fonte do sistema: Nunito/Segoe UI no PC, Roboto no Android)
# ---------------------------------------------------------------------
static func font(weight := 700) -> Font:
	if _fonts.has(weight):
		return _fonts[weight]
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Nunito", "Fredoka", "Segoe UI", "Roboto", "Noto Sans", "Helvetica", "Arial", "sans-serif"])
	f.font_weight = weight
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	_fonts[weight] = f
	return f

# ---------------------------------------------------------------------
# StyleBoxes
# ---------------------------------------------------------------------
static func sb(bg: Color, radius := 16, border := Color.TRANSPARENT, bw := 0, shadow := 0, shadow_off := Vector2(0, 4)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.corner_detail = 10
	s.anti_aliasing = true
	if bw > 0:
		s.border_color = border
		s.set_border_width_all(bw)
	if shadow > 0:
		s.shadow_color = Color(0, 0, 0, 0.38)
		s.shadow_size = shadow
		s.shadow_offset = shadow_off
	return s

# Botão "3D": a borda de baixo mais grossa dá relevo; ao carregar, afunda.
static func _btn_box(bg: Color, edge: Color, pressed := false) -> StyleBoxFlat:
	var s := sb(bg, 30, edge, 3, 0 if pressed else 6, Vector2(0, 3))
	s.border_width_bottom = 3 if pressed else 7
	s.content_margin_left = 22
	s.content_margin_right = 22
	s.content_margin_top = 10 + (4 if pressed else 0)
	s.content_margin_bottom = 10
	return s

# Card de painel (madeira escura translúcida com moldura dourada)
static func card(radius := 24) -> StyleBoxFlat:
	var s := sb(Color(0.42, 0.25, 0.11, 0.97), radius, Color("c8913f"), 4, 22, Vector2(0, 10))
	s.content_margin_left = 36
	s.content_margin_right = 36
	s.content_margin_top = 28
	s.content_margin_bottom = 30
	return s

# ---------------------------------------------------------------------
# Tema global (aplicado à janela raiz pelo autoload Game)
# ---------------------------------------------------------------------
static func make_theme() -> Theme:
	if _theme != null:
		return _theme
	var th := Theme.new()
	th.default_font = font(700)
	th.default_font_size = 20
	th.set_color("font_color", "Label", CREAM)
	th.set_stylebox("panel", "PanelContainer", card())
	th.set_stylebox("panel", "Panel", card())
	# botão base (secundário)
	_apply_button_styles(th, "Button", "secondary")
	# slider
	var track := sb(Color(0, 0, 0, 0.45), 8)
	track.content_margin_top = 6
	track.content_margin_bottom = 6
	th.set_stylebox("slider", "HSlider", track)
	var fill := sb(GOLD, 8)
	fill.content_margin_top = 6
	fill.content_margin_bottom = 6
	th.set_stylebox("grabber_area", "HSlider", fill)
	th.set_stylebox("grabber_area_highlight", "HSlider", fill)
	th.set_icon("grabber", "HSlider", icon("knob", 30))
	th.set_icon("grabber_highlight", "HSlider", icon("knob", 34))
	# CheckButton (interruptor)
	th.set_icon("checked", "CheckButton", icon("toggle_on", 56))
	th.set_icon("unchecked", "CheckButton", icon("toggle_off", 56))
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		th.set_color(k, "CheckButton", CREAM)
	th.set_stylebox("normal", "CheckButton", StyleBoxEmpty.new())
	th.set_stylebox("hover", "CheckButton", StyleBoxEmpty.new())
	th.set_stylebox("pressed", "CheckButton", StyleBoxEmpty.new())
	th.set_stylebox("hover_pressed", "CheckButton", StyleBoxEmpty.new())
	th.set_stylebox("focus", "CheckButton", StyleBoxEmpty.new())
	_theme = th
	return th

static func _variant_colors(variant: String) -> Array:
	# [normal, hover, pressed, borda, texto] – cores dos botões da ilustração do menu
	match variant:
		"primary":
			return [Color("ffc21a"), Color("ffd54a"), Color("f0b000"), Color("b97700"), Color("4a2608")]
		"green":
			return [Color("4cb85a"), Color("62cc70"), Color("3fa34d"), Color("23692c"), Color.WHITE]
		"danger":
			return [Color("e8392f"), Color("f2554b"), Color("cf2c23"), Color("8e1c16"), Color.WHITE]
		"purple":
			return [Color("9b4bd6"), Color("ad62e6"), Color("8a3dc4"), Color("5a2488"), Color.WHITE]
		"orange":
			return [Color("ff9a1f"), Color("ffad45"), Color("f08a10"), Color("b45a00"), Color.WHITE]
		"ghost":
			return [Color("8a5226"), Color("a0612f"), Color("74431d"), Color("3e230f"), CREAM]
		_:  # secondary = azul
			return [Color("2f8ff0"), Color("49a3ff"), Color("2479d4"), Color("18539a"), Color.WHITE]

static func _apply_button_styles(target: Object, type_name: String, variant: String) -> void:
	var c := _variant_colors(variant)
	var boxes := {
		"normal": _btn_box(c[0], c[3]),
		"hover": _btn_box(c[1], c[3]),
		"pressed": _btn_box(c[2], c[3], true),
		"hover_pressed": _btn_box(c[2], c[3], true),
		"disabled": _btn_box(Color(0.4, 0.4, 0.4, 0.6), Color(0.2, 0.2, 0.2, 0.6)),
		"focus": StyleBoxEmpty.new(),
	}
	for k in boxes:
		if target is Theme:
			(target as Theme).set_stylebox(k, type_name, boxes[k])
		else:
			(target as Control).add_theme_stylebox_override(k, boxes[k])
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color",
			"icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color", "icon_hover_pressed_color"]:
		if target is Theme:
			(target as Theme).set_color(k, type_name, c[4])
		else:
			(target as Control).add_theme_color_override(k, c[4])

# ---------------------------------------------------------------------
# Widgets
# ---------------------------------------------------------------------
# Botão animado. variant: primary | secondary | green | danger | ghost
static func button(text: String, cb: Callable, variant := "secondary", icon_name := "", min_size := Vector2(300, 64), fs := 24) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE  # o ESPAÇO (salto) não volta a "clicar" no botão
	b.add_theme_font_override("font", font(800))
	b.add_theme_font_size_override("font_size", fs)
	_apply_button_styles(b, "Button", variant)
	if icon_name != "":
		b.icon = icon(icon_name, int(fs * 1.15))
		b.add_theme_constant_override("h_separation", 12)
	if variant == "primary":
		b.add_theme_color_override("font_outline_color", Color(1, 1, 1, 0.45))
		b.add_theme_constant_override("outline_size", 3)
	else:
		b.add_theme_color_override("font_outline_color", Color(0.12, 0.05, 0.02, 0.85))
		b.add_theme_constant_override("outline_size", 6)
	_animate_button(b)
	if min_size.x > min_size.y * 1.6 or min_size.x == 0:
		add_shine(b, 2.6, 26.0, 26.0)
	b.pressed.connect(func():
		Game.sfx("click")
		cb.call())
	return b

# Botão redondo só com ícone (pausa, voltar...)
static func icon_button(icon_name: String, cb: Callable, variant := "secondary", px := 60) -> Button:
	var b := button("", cb, variant, "", Vector2(px, px), 22)
	b.icon = icon(icon_name, int(px * 0.5))
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for k in ["normal", "hover", "pressed", "hover_pressed"]:
		var s := b.get_theme_stylebox(k).duplicate() as StyleBoxFlat
		s.set_corner_radius_all(int(px / 2.0))
		s.content_margin_left = 8
		s.content_margin_right = 8
		b.add_theme_stylebox_override(k, s)
	return b

# Brilho que atravessa o controlo de vez em quando (botões e cards).
static func add_shine(c: Control, every := 2.6, width := 26.0, margin := 0.0) -> void:
	c.clip_contents = true
	var sh := ColorRect.new()
	sh.color = Color(1, 1, 1, 0.30)
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sh.size = Vector2(width, 400)
	sh.rotation = 0.4
	sh.position = Vector2(-200, -150)
	c.add_child(sh)
	c.tree_entered.connect(func():
		if c.has_meta("shine_on"):
			return
		c.set_meta("shine_on", true)
		var tw := sh.create_tween().set_loops()
		tw.tween_interval(randf_range(0.2, every))
		tw.tween_callback(func(): sh.position = Vector2(margin - (120.0 if margin == 0.0 else 0.0), -150))
		tw.tween_property(sh, "position:x", maxf(c.size.x, c.custom_minimum_size.x) - margin - width + (80.0 if margin == 0.0 else -60.0), 0.75).set_trans(Tween.TRANS_SINE)
		tw.tween_interval(every))

static func _animate_button(b: Button) -> void:
	b.resized.connect(func(): b.pivot_offset = b.size * 0.5)
	var to := func(sc: float, d: float):
		if not b.is_inside_tree():
			return
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2(sc, sc), d).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	b.mouse_entered.connect(func(): to.call(1.05, 0.18))
	b.mouse_exited.connect(func(): to.call(1.0, 0.18))
	b.button_down.connect(func(): to.call(0.94, 0.08))
	b.button_up.connect(func(): to.call(1.0, 0.2))

static func label(text: String, fs := 20, col := CREAM, weight := 700, outline := 0, outline_col := WOOD_DARK) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", font(weight))
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	if outline > 0:
		l.add_theme_color_override("font_outline_color", outline_col)
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
		l.add_theme_constant_override("shadow_offset_x", 0)
		l.add_theme_constant_override("shadow_offset_y", int(outline * 0.6) + 2)
	return l

# Janela modal centrada: fundo escurecido + card com título, subtítulo e botões.
# O Label do subtítulo fica em root.get_meta("sub") para poder ser alterado depois.
static func modal(title: String, sub: String, buttons: Array, dim_a := 0.6, tfs := 44, title_col := GOLD) -> Control:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.08, dim_a)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(cc)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", card())
	cc.add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(v)
	v.add_child(label(title, tfs, title_col, 900, 10))
	var sep := ColorRect.new()
	sep.color = Color(GOLD_DARK, 0.6)
	sep.custom_minimum_size = Vector2(0, 3)
	v.add_child(sep)
	var sl := label(sub, 18, CREAM, 600)
	sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sl.custom_minimum_size = Vector2(380, 0)
	sl.visible = sub != ""
	v.add_child(sl)
	root.set_meta("sub", sl)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 4)
	v.add_child(gap)
	for b in buttons:
		v.add_child(b)
	# animação de entrada sempre que fica visível
	root.visibility_changed.connect(func():
		if root.visible and root.is_inside_tree():
			pop_in(box, dim))
	return root

static func pop_in(box: Control, dim: CanvasItem = null) -> void:
	box.modulate.a = 0.0
	var tw := box.create_tween()
	tw.tween_callback(func():
		box.pivot_offset = box.size * 0.5
		box.scale = Vector2(0.86, 0.86))
	tw.set_parallel(true)
	tw.tween_property(box, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(box, "modulate:a", 1.0, 0.2)
	if dim != null:
		dim.modulate.a = 0.0
		tw.tween_property(dim, "modulate:a", 1.0, 0.25)

# ---------------------------------------------------------------------
# Ícones SVG (viewBox 24x24, desenhados a branco e tingidos pelo tema)
# ---------------------------------------------------------------------
const _S := "fill='none' stroke='#fff' stroke-width='2.8' stroke-linecap='round' stroke-linejoin='round'"
const ICONS := {
	"play": "<path d='M8 4.8v14.4c0 .8.9 1.3 1.6.8l11-7.2c.6-.4.6-1.2 0-1.6l-11-7.2C8.9 3.5 8 4 8 4.8z' fill='#fff'/>",
	"pause": "<rect x='5.5' y='4.5' width='4.6' height='15' rx='1.4' fill='#fff'/><rect x='13.9' y='4.5' width='4.6' height='15' rx='1.4' fill='#fff'/>",
	"grid": "<rect x='3.5' y='3.5' width='7' height='7' rx='2' fill='#fff'/><rect x='13.5' y='3.5' width='7' height='7' rx='2' fill='#fff'/><rect x='3.5' y='13.5' width='7' height='7' rx='2' fill='#fff'/><rect x='13.5' y='13.5' width='7' height='7' rx='2' fill='#fff'/>",
	"gear": "<circle cx='12' cy='12' r='3.2' S/><path d='M12 2.8v2.6M12 18.6v2.6M2.8 12h2.6M18.6 12h2.6M5.5 5.5l1.9 1.9M16.6 16.6l1.9 1.9M5.5 18.5l1.9-1.9M16.6 7.4l1.9-1.9' S/><circle cx='12' cy='12' r='6.6' S/>",
	"power": "<path d='M12 3v8' S/><path d='M6.6 6.6a7.6 7.6 0 1 0 10.8 0' S/>",
	"back": "<path d='M15 4.5L7.5 12 15 19.5' S/>",
	"restart": "<path d='M4.5 12a7.5 7.5 0 1 0 2.4-5.5' S/><path d='M4.5 3.5v5h5' S/>",
	"home": "<path d='M3.5 11.5L12 4l8.5 7.5' S/><path d='M6 10v10h4.5v-5.5h3V20H18V10' S/>",
	"next": "<path d='M5 12h13M12.5 5.5L19 12l-6.5 6.5' S/>",
	"star": "<path d='M12 2.6l2.9 6 6.5.9-4.7 4.6 1.1 6.5L12 17.5l-5.8 3.1 1.1-6.5L2.6 9.5l6.5-.9z' fill='#fff'/>",
	"lock": "<rect x='4.5' y='10.5' width='15' height='10.5' rx='2.5' fill='#fff'/><path d='M8 10.5V7.5a4 4 0 0 1 8 0v3' S/>",
	"check": "<path d='M5 12.5l4.5 4.5L19.5 7' S/>",
	"info": "<circle cx='12' cy='12' r='9' S/><path d='M12 11v6' S/><circle cx='12' cy='7.4' r='1.6' fill='#fff'/>",
	"volume": "<path d='M4 9.5h3.5L12.5 5v14l-5-4.5H4z' fill='#fff'/><path d='M16 8.5a5 5 0 0 1 0 7M18.8 6a8.6 8.6 0 0 1 0 12' S/>",
	"clock": "<circle cx='12' cy='12' r='8.6' S/><path d='M12 7.2V12l3.4 2.2' S/>",
	"paw": "<ellipse cx='12' cy='15.5' rx='5' ry='4.2' fill='#fff'/><circle cx='6' cy='10' r='2.2' fill='#fff'/><circle cx='9.6' cy='6.4' r='2.2' fill='#fff'/><circle cx='14.4' cy='6.4' r='2.2' fill='#fff'/><circle cx='18' cy='10' r='2.2' fill='#fff'/>",
	"left": "<path d='M14.5 5L7.5 12l7 7' fill='none' stroke='#fff' stroke-width='3.6' stroke-linecap='round' stroke-linejoin='round'/>",
	"right": "<path d='M9.5 5l7 7-7 7' fill='none' stroke='#fff' stroke-width='3.6' stroke-linecap='round' stroke-linejoin='round'/>",
	"jump": "<path d='M5 15l7-7 7 7' fill='none' stroke='#fff' stroke-width='3.6' stroke-linecap='round' stroke-linejoin='round'/>",
	"grab": "<path d='M12 3.5v10M7.5 9.5l4.5 4.5 4.5-4.5' S/><path d='M4.5 19.5h15' S/>",
	"pin": "<path d='M12 22s-7-6.6-7-11.6a7 7 0 0 1 14 0C19 15.4 12 22 12 22z' fill='#fff'/><circle cx='12' cy='10.2' r='2.6' fill='#5a3418'/>",
	"knob":"<circle cx='12' cy='12' r='9' fill='#fff4dc' stroke='#c7861c' stroke-width='2.4'/>",
	"toggle_on": "<rect x='1' y='6' width='22' height='12' rx='6' fill='#4cb85a'/><circle cx='17' cy='12' r='4.6' fill='#fff'/>",
	"toggle_off": "<rect x='1' y='6' width='22' height='12' rx='6' fill='#5a4a3c'/><circle cx='7' cy='12' r='4.6' fill='#d8cbb8'/>",
}

# Corações das vidas: cheios (vidas que restam) e vazios (perdidas).
# lost_t > 0 faz o último coração perdido "partir-se" (animação).
static func draw_hearts(ci: CanvasItem, pos: Vector2, lives: int, total: int, sz := 22.0, t := 0.0, lost_t := 0.0) -> void:
	for i in total:
		var c := pos + Vector2(i * (sz + 6.0) + sz * 0.5, sz * 0.5)
		var full := i < lives
		var sc := 1.0
		if full and i == lives - 1 and lives == 1:
			sc = 1.0 + 0.12 * absf(sin(t * 6.0))      # última vida: o coração bate
		if not full and i == lives and lost_t > 0.0:
			sc = 1.0 + lost_t * 0.8
		_heart(ci, c, sz * sc, Color("e8392f") if full else Color(0.2, 0.1, 0.05, 0.55), Color("fff4dc") if full else Color(0.85, 0.7, 0.55, 0.7))
		if full:
			ci.draw_circle(c + Vector2(-sz * 0.2, -sz * 0.12), sz * 0.1, Color(1, 1, 1, 0.7), true, -1.0, true)

static func _heart(ci: CanvasItem, c: Vector2, sz: float, fill: Color, line: Color) -> void:
	var pts := PackedVector2Array()
	for k in 32:
		var a := k / 32.0 * TAU
		# curva de coração clássica
		var x := 16.0 * pow(sin(a), 3.0)
		var y := -(13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a))
		pts.append(c + Vector2(x, y) * (sz / 34.0))
	ci.draw_colored_polygon(pts, fill)
	pts.append(pts[0])
	ci.draw_polyline(pts, line, maxf(1.5, sz * 0.09), true)

static func icon(name: String, px := 28) -> Texture2D:
	var key := "%s@%d" % [name, px]
	if _icons.has(key):
		return _icons[key]
	var body: String = String(ICONS.get(name, ICONS["star"])).replace(" S/>", " " + _S + "/>")
	var svg := "<svg xmlns='http://www.w3.org/2000/svg' width='24' height='24' viewBox='0 0 24 24'>%s</svg>" % body
	var img := Image.new()
	var tex: Texture2D = null
	if img.load_svg_from_string(svg, px / 24.0) == OK:
		tex = ImageTexture.create_from_image(img)
	else:
		push_warning("Ícone SVG inválido: " + name)
		var blank := Image.create(px, px, false, Image.FORMAT_RGBA8)
		tex = ImageTexture.create_from_image(blank)
	_icons[key] = tex
	return tex

# Textura para os botões de toque (círculo translúcido + ícone)
static func touch_texture(icon_name: String, pressed := false, px := 132) -> Texture2D:
	var key := "touch_%s_%s_%d" % [icon_name, pressed, px]
	if _icons.has(key):
		return _icons[key]
	# Estilo da ilustração oficial: círculo castanho translúcido, aro creme e
	# seta amarela "gorda" com degradê e contorno laranja.
	# (o renderizador SVG não aceita rgba(): usar fill-opacity / stroke-opacity)
	var rot: int = {"right": 0, "left": 180, "jump": -90, "grab": 90}.get(icon_name, 0)
	var bg := "fill='#5a3418' fill-opacity='%s'" % ("0.8" if pressed else "0.55")
	var arrow := "<path d='M30 50 H60 V30 L94 60 L60 90 V70 H30 Z' fill='url(#ay)' stroke='#a5570a' stroke-width='5' stroke-linejoin='round'/>" \
		+ "<path d='M36 54 H64 V42' fill='none' stroke='#fff7c2' stroke-opacity='0.7' stroke-width='3' stroke-linecap='round'/>"
	var svg := "<svg xmlns='http://www.w3.org/2000/svg' width='120' height='120' viewBox='0 0 120 120'>" \
		+ "<defs><linearGradient id='ay' x1='0' y1='0' x2='0' y2='1'><stop offset='0' stop-color='%s'/><stop offset='1' stop-color='%s'/></linearGradient></defs>" % (["#fff07a", "#ffb800"] if pressed else ["#ffe14a", "#f59f00"]) \
		+ "<circle cx='60' cy='63' r='54' fill='#000' fill-opacity='0.25'/>" \
		+ "<circle cx='60' cy='60' r='53' %s stroke='#f6ecd8' stroke-width='6'/>" % bg \
		+ "<circle cx='60' cy='60' r='47' fill='none' stroke='#2a1608' stroke-opacity='0.35' stroke-width='3'/>" \
		+ "<g transform='rotate(%d 60 60)%s'>%s</g></svg>" % [rot, " translate(0 2)" if pressed else "", arrow]
	var img := Image.new()
	var tex: Texture2D = null
	if img.load_svg_from_string(svg, px / 120.0) == OK:
		tex = ImageTexture.create_from_image(img)
	else:
		tex = load("res://assets/ui/%s.png" % icon_name) if ResourceLoader.exists("res://assets/ui/%s.png" % icon_name) else null
	_icons[key] = tex
	return tex

# Botão de toque redondo com DESENHO (correr, chamar, luz, pegar), no mesmo
# estilo das setas de touch_texture(). primary = amarelo (ação principal,
# igual ao botão de ação do Nível 1); senão castanho com o desenho amarelo.
const TOUCH_ICONS := {
	# boneco a correr + riscos de velocidade
	"run": "<g stroke-linecap='round' stroke-linejoin='round' fill='none'>" \
		+ "<path d='M20 50 H38 M14 64 H34 M22 78 H36' stroke='OUT' stroke-width='13'/>" \
		+ "<path d='M64 44 L56 72 M62 50 L80 62 M62 50 L46 56 M56 72 L74 84 L72 100 M56 72 L44 88 L28 88' stroke='OUT' stroke-width='17'/>" \
		+ "<path d='M20 50 H38 M14 64 H34 M22 78 H36' stroke='FILL' stroke-width='7'/>" \
		+ "<path d='M64 44 L56 72 M62 50 L80 62 M62 50 L46 56 M56 72 L74 84 L72 100 M56 72 L44 88 L28 88' stroke='FILL' stroke-width='10'/></g>" \
		+ "<circle cx='72' cy='29' r='12' fill='FILL' stroke='OUT' stroke-width='4'/>",
	# boca a chamar: balão de fala com ondas de som
	"call": "<path d='M26 38 Q26 26 40 26 H76 Q90 26 90 38 V62 Q90 74 76 74 H54 L38 90 L42 74 H40 Q26 74 26 62 Z' fill='FILL' stroke='OUT' stroke-width='5' stroke-linejoin='round'/>" \
		+ "<circle cx='44' cy='50' r='6' fill='OUT'/><circle cx='58' cy='50' r='6' fill='OUT'/><circle cx='72' cy='50' r='6' fill='OUT'/>" \
		+ "<path d='M98 36 Q106 50 98 64' fill='none' stroke='FILL' stroke-width='6' stroke-linecap='round'/>",
	# lamparina (candeeiro com chama)
	"lamp": "<path d='M46 34 Q60 14 74 34' fill='none' stroke='OUT' stroke-width='6' stroke-linecap='round'/>" \
		+ "<rect x='38' y='34' width='44' height='10' rx='4' fill='FILL' stroke='OUT' stroke-width='4'/>" \
		+ "<rect x='42' y='44' width='36' height='38' rx='6' fill='#fff7d0' stroke='OUT' stroke-width='5'/>" \
		+ "<path d='M60 50 Q70 62 60 76 Q50 62 60 50 Z' fill='#ff8a00' stroke='#c24a00' stroke-width='2'/>" \
		+ "<rect x='36' y='82' width='48' height='10' rx='4' fill='FILL' stroke='OUT' stroke-width='4'/>",
	# mão a apanhar uma folha
	"pick": "<path d='M40 30 Q72 20 86 44 Q60 58 40 30 Z' fill='#7cd36b' stroke='#2f6b25' stroke-width='4' stroke-linejoin='round'/>" \
		+ "<path d='M44 32 Q66 36 82 44' fill='none' stroke='#2f6b25' stroke-width='3'/>" \
		+ "<path d='M34 66 Q34 56 44 58 L48 60 V52 Q48 46 54 46 Q60 46 60 52 V58 Q62 52 68 54 Q72 56 72 62 Q76 58 80 62 Q84 66 82 74 L78 88 Q74 98 62 98 H50 Q40 98 36 88 Z' fill='FILL' stroke='OUT' stroke-width='5' stroke-linejoin='round'/>",
}

static func touch_icon_texture(icon_name: String, pressed := false, px := 132, primary := false) -> Texture2D:
	var key := "touchi_%s_%s_%d_%s" % [icon_name, pressed, px, primary]
	if _icons.has(key):
		return _icons[key]
	var bg: String
	var fill: String
	var out: String
	if primary:
		bg = "fill='%s'" % ("#ffd23a" if pressed else "#ffc21a")
		fill = "#ffffff"
		out = "#a5570a"
	else:
		bg = "fill='#5a3418' fill-opacity='%s'" % ("0.8" if pressed else "0.55")
		fill = "url(#ay)"
		out = "#a5570a"
	var body: String = String(TOUCH_ICONS.get(icon_name, TOUCH_ICONS["call"])).replace("FILL", fill).replace("OUT", out)
	var svg := "<svg xmlns='http://www.w3.org/2000/svg' width='120' height='120' viewBox='0 0 120 120'>" \
		+ "<defs><linearGradient id='ay' x1='0' y1='0' x2='0' y2='1'><stop offset='0' stop-color='%s'/><stop offset='1' stop-color='%s'/></linearGradient></defs>" % (["#fff07a", "#ffb800"] if pressed else ["#ffe14a", "#f59f00"]) \
		+ "<circle cx='60' cy='63' r='54' fill='#000' fill-opacity='0.25'/>" \
		+ "<circle cx='60' cy='60' r='53' %s stroke='#f6ecd8' stroke-width='6'/>" % bg \
		+ "<circle cx='60' cy='60' r='47' fill='none' stroke='#2a1608' stroke-opacity='0.35' stroke-width='3'/>" \
		+ ("<ellipse cx='60' cy='42' rx='36' ry='22' fill='#fff' fill-opacity='0.18'/>" if primary else "") \
		+ "<g%s>%s</g></svg>" % [" transform='translate(0 2)'" if pressed else "", body]
	var img := Image.new()
	var tex: Texture2D = null
	if img.load_svg_from_string(svg, px / 120.0) == OK:
		tex = ImageTexture.create_from_image(img)
	else:
		push_warning("Botão SVG inválido: " + icon_name)
		tex = touch_texture("grab", pressed, px)
	_icons[key] = tex
	return tex

# ---------------------------------------------------------------------
# Seletor  ‹ valor ›  (ex.: tempo do nível). fmt converte o valor em texto.
# ---------------------------------------------------------------------
static func stepper(values: Array, current, fmt: Callable, on_change: Callable, width := 150.0) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	var idx := maxi(0, values.find(current))
	var lbl := label(fmt.call(values[idx]), 26, GOLD, 900, 6)
	lbl.custom_minimum_size = Vector2(width, 0)
	var state := {"i": idx}
	var step := func(d: int):
		state["i"] = clampi(state["i"] + d, 0, values.size() - 1)
		lbl.text = fmt.call(values[state["i"]])
		on_change.call(values[state["i"]])
	h.add_child(icon_button("left", func(): step.call(-1), "secondary", 50))
	h.add_child(lbl)
	h.add_child(icon_button("right", func(): step.call(1), "secondary", 50))
	return h

static func fmt_time(sec) -> String:
	var n := int(sec)
	return "%d:%02d" % [n / 60, n % 60]
