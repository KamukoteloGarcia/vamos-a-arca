extends Control
# =====================================================================
# "Escolha o Traje do Noé": o jogador escolhe livremente o traje.
# Esquerda: o Noé grande (pré-visualização animada). Direita: cartões
# com cada traje (o escolhido tem moldura dourada e um visto verde).
# Confirmar guarda o traje (Game.costume) e volta às Opções.
# =====================================================================

var sel := ""
var t := 0.0
var pop := 0.0                   # animação de "salto" ao trocar
var preview: Control
var big_tex: Texture2D
var cards := {}
var sparks: Array = []

func _ready() -> void:
	Game.music("menu")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sel = Game.costume
	big_tex = load(Game.noe_big(sel))
	add_child(Backdrop.new())

	# pré-visualização (desenhada por código)
	preview = Control.new()
	preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.draw.connect(_draw_preview)
	add_child(preview)

	# placa com o título
	var plank := PanelContainer.new()
	var psb := UiKit.sb(Color("8a5226"), 22, Color("4a2a12"), 4, 14, Vector2(0, 8))
	psb.content_margin_left = 34
	psb.content_margin_right = 34
	psb.content_margin_top = 6
	psb.content_margin_bottom = 10
	plank.add_theme_stylebox_override("panel", psb)
	plank.add_child(UiKit.label("Escolha o Traje do Noé", 38, Color("fff4dc"), 900, 12, Color("3a1e0a")))
	plank.position = Vector2(96, 18)
	add_child(plank)

	# painel dos trajes (direita)
	var panel := PanelContainer.new()
	var ps := UiKit.sb(Color("fdf1d6"), 28, Color("f2b632"), 6, 18, Vector2(0, 8))
	ps.content_margin_left = 14
	ps.content_margin_right = 14
	ps.content_margin_top = 14
	ps.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", ps)
	panel.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	panel.offset_left = -330
	panel.offset_right = -26
	panel.offset_top = 22
	panel.offset_bottom = -22
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	for c in Game.COSTUMES:
		var card := _card(c)
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(card)
	var ok := UiKit.button("Confirmar", _confirm, "green", "check", Vector2(0, 64), 26)
	v.add_child(ok)
	_refresh()

	var back := UiKit.icon_button("back", func(): Game.go("res://cenas/options_menu.tscn"), "orange", 60)
	back.position = Vector2(20, 22)
	add_child(back)

func _card(c: Dictionary) -> Button:
	var id: String = c["id"]
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 96)
	b.text = "  " + String(c["name"])
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override("font", UiKit.font(900))
	b.add_theme_font_size_override("font_size", 24)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, Color("5a3216"))
	var spr = ActorFrames.get_actor(Game.noe_frames_dir(id))
	if spr != null:
		b.icon = spr["idle"][0]
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 104)
	var check := TextureRect.new()
	check.texture = _check_tex()
	check.position = Vector2(220, 6)
	check.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(check)
	b.set_meta("check", check)
	b.resized.connect(func(): check.position = Vector2(b.size.x - 44, 6))
	b.pressed.connect(func(): _pick(id))
	cards[id] = b
	return b

func _check_tex() -> Texture2D:
	var svg := "<svg xmlns='http://www.w3.org/2000/svg' width='40' height='40' viewBox='0 0 40 40'><circle cx='20' cy='20' r='18' fill='#3fae3f' stroke='#ffffff' stroke-width='3'/><path d='M11 20.5l6 6L29.5 13' fill='none' stroke='#ffffff' stroke-width='4.5' stroke-linecap='round' stroke-linejoin='round'/></svg>"
	var img := Image.new()
	img.load_svg_from_string(svg, 1.0)
	return ImageTexture.create_from_image(img)

func _pick(id: String) -> void:
	if id == sel:
		return
	sel = id
	big_tex = load(Game.noe_big(sel))
	pop = 1.0
	Game.sfx("pickup", 1.2)
	var c := _noe_center()
	for i in 22:
		var a := randf() * TAU
		sparks.append({"p": c + Vector2(cos(a), sin(a)) * randf_range(20, 90), "v": Vector2(cos(a), sin(a) - 0.6) * randf_range(90, 260), "l": 1.0, "c": UiKit.GOLD.lerp(Color.WHITE, randf() * 0.5)})
	_refresh()

func _refresh() -> void:
	for id in cards:
		var b: Button = cards[id]
		var on: bool = id == sel
		var bg := Color("fff4c2") if on else Color("f6e3c0")
		var br := Color("ffc21a") if on else Color("e8cfa0")
		for k in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			var st := UiKit.sb(bg.lightened(0.05) if k == "hover" else bg, 20, br, 5 if on else 3)
			st.content_margin_left = 8
			b.add_theme_stylebox_override(k, st)
		(b.get_meta("check") as TextureRect).visible = on

func _confirm() -> void:
	Game.costume = sel
	Game.save_settings()
	Game.sfx("win")
	Game.go("res://cenas/options_menu.tscn")

func _process(delta: float) -> void:
	t += delta
	pop = maxf(0.0, pop - delta * 2.2)
	for k in range(sparks.size() - 1, -1, -1):
		var s: Dictionary = sparks[k]
		s["v"] = Vector2(s["v"]) + Vector2(0, 420.0 * delta)
		s["p"] = Vector2(s["p"]) + Vector2(s["v"]) * delta
		s["l"] = float(s["l"]) - delta * 1.2
		if s["l"] <= 0.0:
			sparks.remove_at(k)
	preview.queue_redraw()

func _noe_center() -> Vector2:
	var area_w := size.x - 340.0
	return Vector2(area_w * 0.5, size.y * 0.55)

func _draw_preview() -> void:
	var area_w := size.x - 340.0
	var H := size.y
	var feet := Vector2(area_w * 0.5, H - 46.0)
	# monte de relva
	var pts := PackedVector2Array()
	for i in 24:
		var a := PI + i / 23.0 * PI
		pts.append(feet + Vector2(cos(a) * 230.0, sin(a) * 34.0 + 10.0))
	pts.append(feet + Vector2(230, 60))
	pts.append(feet + Vector2(-230, 60))
	preview.draw_colored_polygon(pts, Color("7a5230"))
	var top := PackedVector2Array()
	for i in 24:
		var a := PI + i / 23.0 * PI
		top.append(feet + Vector2(cos(a) * 230.0, sin(a) * 34.0))
	top.append(feet + Vector2(230, 8))
	top.append(feet + Vector2(-230, 8))
	preview.draw_colored_polygon(top, Color("5fb840"))
	# luz atrás
	for r in [240.0, 170.0, 110.0]:
		preview.draw_circle(feet + Vector2(0, -230), r, Color(1, 0.95, 0.7, 0.08), true, -1.0, true)
	# Noé grande (respira e salta ao trocar de traje)
	if big_tex != null:
		var nh := minf(H - 130.0, 520.0)
		var nsz := Vector2(big_tex.get_width() * nh / big_tex.get_height(), nh)
		var hop := sin(pop * PI) * 40.0
		var sq := 1.0 + sin(t * 2.2) * 0.012 + pop * 0.06
		preview.draw_set_transform(feet + Vector2(0, -hop), sin(t * 1.3) * 0.015, Vector2(1.0 / sq, sq))
		preview.draw_texture_rect(big_tex, Rect2(-nsz.x * 0.5, -nsz.y, nsz.x, nsz.y), false)
		preview.draw_set_transform_matrix(Transform2D.IDENTITY)
	for s in sparks:
		var col: Color = s["c"]
		col.a = clampf(float(s["l"]), 0.0, 1.0)
		preview.draw_circle(s["p"], 5.0 * col.a + 1.0, col, true, -1.0, true)

func on_back() -> void:
	Game.go("res://cenas/options_menu.tscn")
