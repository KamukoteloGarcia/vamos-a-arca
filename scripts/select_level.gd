extends Control
# =====================================================================
# Escolha de nível: cards ilustrados (miniatura animada desenhada por
# código), descrição, etiquetas e selo de "Concluído".
# =====================================================================

const LEVELS := [
	{"n": 1, "title": "A Floresta", "path": "res://cenas/levels/level_1.tscn",
	 "desc": "Uma longa jornada: resgata 15 animais antes do dilúvio e foge de quem zomba de ti.",
	 "chips": [["clock", "Tempo à escolha"], ["paw", "15 animais"], ["star", "Fácil"]]},
	{"n": 2, "title": "Dentro da Arca", "path": "res://cenas/levels/level_2.tscn",
	 "desc": "Leva cada animal à sua baia. Três fases, cada vez mais animais!",
	 "chips": [["clock", "3 fases"], ["paw", "42 espécies"], ["star", "Médio"]]},
]

var t := 0.0
var thumbs: Array[Control] = []
var tex := {}

func _ready() -> void:
	Game.music("menu")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := Scenery.new()
	bg.dim = 0.45
	bg.show_noe = false
	add_child(bg)
	for sp in [0, 2, 5, 7, 9, 14, 6, 4]:
		tex[sp] = load("res://assets/animals/%d.png" % sp)

	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_theme_constant_override("separation", 26)
	add_child(root)

	var title := UiKit.label("ESCOLHE O NÍVEL", 52, UiKit.GOLD, 900, 14)
	root.add_child(title)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 40)
	root.add_child(row)
	var i := 0
	for L in LEVELS:
		var c := _card(L)
		row.add_child(c)
		c.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_interval(0.1 + i * 0.12)
		tw.tween_callback(func(): UiKit.pop_in(c))
		i += 1

	var back := UiKit.icon_button("back", func(): Game.go(Game.MAIN_MENU), "secondary", 64)
	back.position = Vector2(24, 20)
	add_child(back)

func _card(L: Dictionary) -> Control:
	var card := PanelContainer.new()
	var st := UiKit.card(26)
	st.content_margin_left = 18
	st.content_margin_right = 18
	st.content_margin_top = 18
	st.content_margin_bottom = 20
	card.add_theme_stylebox_override("panel", st)
	card.custom_minimum_size = Vector2(410, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)

	var thumb := Control.new()
	thumb.custom_minimum_size = Vector2(374, 176)
	thumb.clip_contents = true
	var n: int = L["n"]
	thumb.draw.connect(func(): _draw_thumb(thumb, n))
	thumbs.append(thumb)
	v.add_child(thumb)
	if Game.is_complete(n):
		var badge := PanelContainer.new()
		var bsb := UiKit.sb(UiKit.LEAF, 14, Color.WHITE, 2, 6)
		bsb.content_margin_left = 10
		bsb.content_margin_right = 12
		bsb.content_margin_top = 2
		bsb.content_margin_bottom = 4
		badge.add_theme_stylebox_override("panel", bsb)
		var bh := HBoxContainer.new()
		var ic := TextureRect.new()
		ic.texture = UiKit.icon("check", 20)
		ic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		bh.add_child(ic)
		bh.add_child(UiKit.label("Concluído", 16, Color.WHITE, 800))
		badge.add_child(bh)
		badge.position = Vector2(250, 10)
		thumb.add_child(badge)

	var head := UiKit.label("NÍVEL %d" % n, 16, UiKit.GOLD, 800)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	v.add_child(head)
	var tl := UiKit.label(L["title"], 32, UiKit.CREAM, 900, 6)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	v.add_child(tl)
	var d := UiKit.label(L["desc"], 17, Color(1, 0.96, 0.88, 0.85), 600)
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(374, 48)
	v.add_child(d)

	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 8)
	for ch in L["chips"]:
		var p := PanelContainer.new()
		var cs := UiKit.sb(Color(1, 1, 1, 0.08), 14, Color(1, 1, 1, 0.18), 1)
		cs.content_margin_left = 10
		cs.content_margin_right = 12
		cs.content_margin_top = 3
		cs.content_margin_bottom = 5
		p.add_theme_stylebox_override("panel", cs)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		var ic2 := TextureRect.new()
		ic2.texture = UiKit.icon(ch[0], 18)
		ic2.modulate = UiKit.GOLD
		ic2.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		h.add_child(ic2)
		h.add_child(UiKit.label(ch[1], 15, UiKit.CREAM, 700))
		p.add_child(h)
		chips.add_child(p)
	v.add_child(chips)

	var path: String = L["path"]
	var b := UiKit.button("JOGAR", func(): Game.go(path), "primary", "play", Vector2(374, 62), 26)
	v.add_child(b)
	return card

func _process(delta: float) -> void:
	t += delta
	for th in thumbs:
		th.queue_redraw()

func _draw_thumb(c: Control, n: int) -> void:
	var r := Rect2(Vector2.ZERO, c.size)
	var w := r.size.x
	var h := r.size.y
	if n == 1:
		c.draw_style_box(_grad_box(Color("6fb3e8")), r)
		c.draw_rect(Rect2(0, h * 0.35, w, h * 0.65), Color("a8d8f0"))
		for i in 3:
			var cx := fposmod(t * 14.0 + i * 140.0, w + 80.0) - 40.0
			for o in [Vector2(-16, 4), Vector2(0, -6), Vector2(16, 4)]:
				c.draw_circle(Vector2(cx, 30 + i * 12) + o, 14.0, Color(1, 1, 1, 0.9), true, -1.0, true)
		for i in 7:
			var tx := 20.0 + i * 58.0
			c.draw_circle(Vector2(tx, h * 0.58), 26.0, Color("3f8a52"), true, -1.0, true)
			c.draw_rect(Rect2(tx - 4, h * 0.6, 8, 20), Color("5b3a1e"))
		c.draw_rect(Rect2(0, h * 0.74, w, h * 0.26), Color("5a8f3a"))
		c.draw_rect(Rect2(0, h * 0.74, w, 6), Color("7ccf6a"))
		c.draw_rect(Rect2(0, h * 0.78, w, h * 0.22), Color("6b4423"))
		var gy := h * 0.75
		_mini_animal(c, 7, Vector2(w * 0.72, gy), 48.0)
		_mini_animal(c, 5, Vector2(w * 0.86, gy), 26.0)
		var x := fposmod(t * 70.0, w + 80.0) - 40.0
		CharacterArt.draw_noe(c, Transform2D(0.0, Vector2(x, gy)), 64.0, t, {"moving": true, "walk": t * 11.0})
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		for i in 26:
			var dx := fposmod(i * 37.0 - t * 40.0, w)
			var dy := fposmod(i * 23.0 + t * 260.0, h)
			c.draw_line(Vector2(dx, dy), Vector2(dx + 2, dy - 10), Color(0.8, 0.9, 1.0, 0.45), 1.2, true)
	else:
		c.draw_style_box(_grad_box(Color("3a2210")), r)
		for i in range(0, int(w), 28):
			c.draw_line(Vector2(i, 0), Vector2(i, h), Color("2f1b0d"), 2.0)
		for r2 in [90.0, 60.0, 36.0]:
			c.draw_circle(Vector2(w * 0.5, 24), r2, Color(1, 0.75, 0.3, 0.07), true, -1.0, true)
		c.draw_rect(Rect2(w * 0.5 - 6, 16, 12, 16), Color("ffcf5a"))
		var pw := (w - 24.0) / 4.0
		var sps := [0, 2, 9, 6]
		for i in 4:
			var px := 12.0 + i * pw
			c.draw_rect(Rect2(px + 3, 46, pw - 6, 82), Color("4a2f17"))
			c.draw_rect(Rect2(px + 3, 118, pw - 6, 10), Color("d9a441"))
			c.draw_rect(Rect2(px, 40, 4, 92), Color("7a4a24"))
			_mini_animal(c, sps[i], Vector2(px + pw * 0.5, 120 - absf(sin(t * 3.0 + i)) * 4.0), 44.0)
		c.draw_rect(Rect2(0, 132, w, h - 132), Color("5b3418"))
		var nx := w * 0.5 + sin(t * 1.2) * w * 0.3
		var fl := -1.0 if cos(t * 1.2) < 0.0 else 1.0
		CharacterArt.draw_noe(c, Transform2D(0.0, Vector2(fl, 1.0), 0.0, Vector2(nx, h - 6)), 62.0, t, {"moving": true, "walk": t * 11.0, "carry": true})
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		_mini_animal(c, 14, Vector2(nx, h - 66), 26.0)
	c.draw_style_box(UiKit.sb(Color(0, 0, 0, 0), 16, Color(1, 1, 1, 0.25), 2), r)

func _grad_box(col: Color) -> StyleBoxFlat:
	return UiKit.sb(col, 16)

func _mini_animal(c: Control, sp: int, feet: Vector2, hh: float) -> void:
	if not tex.has(sp):
		return
	var tx: Texture2D = tex[sp]
	var ts := tx.get_size()
	var ww := ts.x * hh / ts.y
	c.draw_texture_rect(tx, Rect2(feet.x - ww / 2.0, feet.y - hh, ww, hh), false)

func on_back() -> void:
	Game.go(Game.MAIN_MENU)
