extends Control
# =====================================================================
# Escolha de nível no estilo da ilustração oficial: fundo ilustrado,
# título em placa de madeira, cards de madeira com moldura dourada,
# miniaturas ilustradas, brilhos e animações.
# =====================================================================

const LEVELS := [
	{"n": 1, "title": "A Floresta", "path": "res://cenas/levels/level_1.tscn", "thumb": "res://assets/banners/level1_thumb.jpg",
	 "desc": "Uma longa jornada: resgata 15 animais antes do dilúvio e foge de quem zomba de ti.",
	 "chips": [["clock", "Tempo à escolha"], ["paw", "15 animais"], ["star", "Fácil"]]},
	{"n": 2, "title": "Dentro da Arca", "path": "res://cenas/levels/level_2.tscn", "thumb": "res://assets/banners/level2_thumb.jpg",
	 "desc": "Leva cada animal à sua baia. Três fases, cada vez mais animais!",
	 "chips": [["clock", "3 fases"], ["paw", "42 espécies"], ["star", "Médio"]]},
]

var t := 0.0
var thumbs: Array[Control] = []

func _ready() -> void:
	Game.music("menu")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(Backdrop.new())

	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_theme_constant_override("separation", 22)
	add_child(root)

	# título numa placa de madeira
	var plank := PanelContainer.new()
	var psb := UiKit.sb(Color("6b3f1c"), 24, Color("c8913f"), 4, 16, Vector2(0, 8))
	psb.content_margin_left = 40
	psb.content_margin_right = 40
	psb.content_margin_top = 6
	psb.content_margin_bottom = 10
	plank.add_theme_stylebox_override("panel", psb)
	plank.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	plank.add_child(UiKit.label("ESCOLHE O NÍVEL", 46, Color("ffcf3a"), 900, 14, Color("3a1e0a")))
	root.add_child(plank)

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
		tw.tween_interval(0.1 + i * 0.15)
		tw.tween_callback(func(): UiKit.pop_in(c))
		i += 1

	var back := UiKit.icon_button("back", func(): Game.go(Game.MAIN_MENU), "orange", 64)
	back.position = Vector2(24, 20)
	add_child(back)

func _card(L: Dictionary) -> Control:
	var card := PanelContainer.new()
	var st := UiKit.card(28)
	st.content_margin_left = 16
	st.content_margin_right = 16
	st.content_margin_top = 16
	st.content_margin_bottom = 18
	card.add_theme_stylebox_override("panel", st)
	card.custom_minimum_size = Vector2(420, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 9)
	card.add_child(v)

	# miniatura ilustrada (com moldura dourada e brilho)
	var n: int = L["n"]
	var tex: Texture2D = load(L["thumb"])
	var thumb := Control.new()
	thumb.custom_minimum_size = Vector2(388, 182)
	thumb.clip_contents = true
	thumb.draw.connect(func(): _draw_thumb(thumb, tex, n))
	thumbs.append(thumb)
	v.add_child(thumb)
	UiKit.add_shine(thumb, 3.2, 40.0)
	if Game.is_complete(n):
		var badge := PanelContainer.new()
		var bsb := UiKit.sb(UiKit.LEAF, 16, Color.WHITE, 3, 6)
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
		bh.add_child(UiKit.label("Concluído", 16, Color.WHITE, 800, 4, Color("1d5e26")))
		badge.add_child(bh)
		badge.position = Vector2(252, 10)
		thumb.add_child(badge)

	var tl := UiKit.label(L["title"], 32, Color.WHITE, 900, 10, Color("3a1e0a"))
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	v.add_child(tl)
	var d := UiKit.label(L["desc"], 17, Color(1, 0.96, 0.88), 700, 4, Color("3a1e0a"))
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(388, 48)
	v.add_child(d)

	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 8)
	for ch in L["chips"]:
		var p := PanelContainer.new()
		var cs := UiKit.sb(Color("4a2a12"), 16, Color("c8913f"), 2)
		cs.content_margin_left = 10
		cs.content_margin_right = 12
		cs.content_margin_top = 3
		cs.content_margin_bottom = 5
		p.add_theme_stylebox_override("panel", cs)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		var ic2 := TextureRect.new()
		ic2.texture = UiKit.icon(ch[0], 18)
		ic2.modulate = Color("ffcf3a")
		ic2.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		h.add_child(ic2)
		h.add_child(UiKit.label(ch[1], 15, Color.WHITE, 800))
		p.add_child(h)
		chips.add_child(p)
	v.add_child(chips)

	var path: String = L["path"]
	v.add_child(UiKit.button("JOGAR", func(): Game.go(path), "primary", "play", Vector2(388, 64), 28))

	# cresce um pouco ao passar o rato
	card.resized.connect(func(): card.pivot_offset = card.size * 0.5)
	card.mouse_entered.connect(func():
		var tw := card.create_tween()
		tw.tween_property(card, "scale", Vector2(1.03, 1.03), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	card.mouse_exited.connect(func():
		var tw := card.create_tween()
		tw.tween_property(card, "scale", Vector2.ONE, 0.18))
	return card

func _process(delta: float) -> void:
	t += delta
	for th in thumbs:
		th.queue_redraw()

func _draw_thumb(c: Control, tex: Texture2D, n: int) -> void:
	var r := Rect2(Vector2.ZERO, c.size)
	# imagem a cobrir a miniatura, com zoom lento
	var ts := tex.get_size()
	var s := maxf(r.size.x / ts.x, r.size.y / ts.y) * (1.04 + sin(t * 0.5 + n) * 0.03)
	var sz := ts * s
	c.draw_texture_rect(tex, Rect2((r.size - sz) * 0.5, sz), false)
	# fita com o número do nível
	var rib := Rect2(0, 12, 120, 34)
	c.draw_style_box(UiKit.sb(Color("e8392f"), 0, Color("8e1c16"), 0), rib)
	c.draw_colored_polygon(PackedVector2Array([Vector2(rib.end.x, rib.position.y), Vector2(rib.end.x + 16, rib.position.y), Vector2(rib.end.x, rib.get_center().y), Vector2(rib.end.x + 16, rib.end.y), Vector2(rib.end.x, rib.end.y)]), Color("e8392f"))
	var f := UiKit.font(900)
	c.draw_string_outline(f, Vector2(14, 37), "NÍVEL %d" % n, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 6, Color("5a0f0a"))
	c.draw_string(f, Vector2(14, 37), "NÍVEL %d" % n, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
	# moldura dourada
	c.draw_style_box(UiKit.sb(Color(0, 0, 0, 0), 14, Color("ffcf3a"), 4), r)
	# brilhos
	for i in 6:
		var px := fposmod(sin((i + n * 7) * 12.9898) * 43758.5453, 1.0) * r.size.x
		var py := fposmod(fposmod(sin((i + n) * 7.31) * 9241.13, 1.0) * r.size.y - t * 18.0, r.size.y)
		c.draw_circle(Vector2(px, py), 2.6, Color(1, 1, 0.8, 0.5 + 0.4 * sin(t * 4.0 + i)), true, -1.0, true)

func on_back() -> void:
	Game.go(Game.MAIN_MENU)
