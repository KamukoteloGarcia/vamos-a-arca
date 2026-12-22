extends Control
# =====================================================================
# Escolha de nível no estilo da ilustração oficial: fundo ilustrado,
# título em placa de madeira, cards de madeira com moldura dourada,
# miniaturas ilustradas, brilhos e animações.
# =====================================================================

const LEVELS := [
	{"n": 1, "title": "A Construção", "path": "res://cenas/levels/level_1.tscn", "thumb": "",
	 "desc": "Constrói a Arca como Deus mandou: madeira de gofer, três andares e betume.",
	 "chips": [["star", "Génesis 6"], ["clock", "3 fases"], ["star", "Fácil"]]},
	{"n": 2, "title": "A Floresta", "path": "res://cenas/levels/level_2.tscn", "thumb": "res://assets/banners/level1_thumb.jpg",
	 "desc": "Uma longa jornada: resgata 15 animais antes do dilúvio e foge de quem zomba de ti.",
	 "chips": [["clock", "Tempo à escolha"], ["paw", "15 animais"]]},
	{"n": 3, "title": "Dentro da Arca", "path": "res://cenas/levels/level_3.tscn", "thumb": "res://assets/banners/level2_thumb.jpg",
	 "desc": "Lá fora chove sem parar. Leva cada animal à sua baia, em três fases!",
	 "chips": [["clock", "3 fases"], ["paw", "42 espécies"]]},
	{"n": 4, "title": "Vai, Pomba", "path": "res://cenas/levels/level_4.tscn", "thumb": "",
	 "desc": "Procura o corvo e a pomba na Arca e ajuda a pomba a encontrar terra verde.",
	 "chips": [["star", "Génesis 8"], ["clock", "2 partes"], ["star", "Aventura"]]},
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
	row.add_theme_constant_override("separation", 22)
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
	card.custom_minimum_size = Vector2(350, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 9)
	card.add_child(v)

	# miniatura ilustrada (com moldura dourada e brilho)
	var n: int = L["n"]
	var tex: Texture2D = load(L["thumb"]) if String(L["thumb"]) != "" else null
	var thumb := Control.new()
	thumb.custom_minimum_size = Vector2(318, 150)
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
		badge.position = Vector2(184, 10)
		thumb.add_child(badge)

	var tl := UiKit.label(L["title"], 28, Color.WHITE, 900, 10, Color("3a1e0a"))
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	v.add_child(tl)
	var d := UiKit.label(L["desc"], 15, Color(1, 0.96, 0.88), 700, 4, Color("3a1e0a"))
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(318, 58)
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
	if Game.is_unlocked(n):
		v.add_child(UiKit.button("JOGAR", func(): Game.go(path), "primary", "play", Vector2(318, 60), 26))
	else:
		# bloqueado: só abre depois de passar o nível anterior
		var lb := UiKit.button("BLOQUEADO", func(): pass, "ghost", "lock", Vector2(318, 60), 24)
		lb.disabled = true
		lb.tooltip_text = "Passa o Nível %d para abrir" % (n - 1)
		v.add_child(lb)

	# cresce um pouco ao passar o rato
	card.resized.connect(func(): card.pivot_offset = card.size * 0.5)
	if not Game.is_unlocked(n):
		card.modulate = Color(0.85, 0.85, 0.85)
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
	if tex != null:
		var ts := tex.get_size()
		var s := maxf(r.size.x / ts.x, r.size.y / ts.y) * (1.04 + sin(t * 0.5 + n) * 0.03)
		var sz := ts * s
		c.draw_texture_rect(tex, Rect2((r.size - sz) * 0.5, sz), false)
	else:
		_draw_build_thumb(c, r)
	# nível bloqueado: imagem escura com cadeado
	if not Game.is_unlocked(n):
		c.draw_rect(r, Color(0.05, 0.03, 0.02, 0.62))
		var lc := r.get_center() + Vector2(0, -6)
		var lk := UiKit.icon("lock", 64)
		c.draw_circle(lc, 46.0, Color(0.2, 0.11, 0.04, 0.85), true, -1.0, true)
		c.draw_arc(lc, 46.0, 0.0, TAU, 48, Color("c8913f"), 3.0, true)
		c.draw_texture_rect(lk, Rect2(lc - Vector2(32, 32), Vector2(64, 64)), false, Color("ffcf3a"))
		var f0 := UiKit.font(900)
		var msg := "Passa o Nível %d" % (n - 1)
		c.draw_string_outline(f0, Vector2(0, r.end.y - 14.0), msg, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18, 6, Color("2a1406"))
		c.draw_string(f0, Vector2(0, r.end.y - 14.0), msg, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18, Color("fff4dc"))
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

# Miniatura do Nível 1 (desenhada): a Arca em construção no estaleiro
func _draw_build_thumb(c: Control, r: Rect2) -> void:
	var W := r.size.x
	var H := r.size.y
	c.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(W, 0), Vector2(W, H), Vector2(0, H)]), PackedColorArray([Color("3d93e8"), Color("3d93e8"), Color("cdeeff"), Color("cdeeff")]))
	c.draw_circle(Vector2(W - 40, 34), 18.0, Color("ffe07a"), true, -1.0, true)
	for k in 2:
		var cx := fposmod(t * 10.0 + k * 170.0, W + 80.0) - 40.0
		for o in [Vector2(-16, 4), Vector2(0, -4), Vector2(16, 4)]:
			c.draw_circle(Vector2(cx, 30 + k * 18) + o, 12.0, Color(1, 1, 1, 0.95), true, -1.0, true)
	var gy := H - 26.0
	c.draw_colored_polygon(PackedVector2Array([Vector2(0, gy - 20), Vector2(W * 0.4, gy - 34), Vector2(W, gy - 16), Vector2(W, gy), Vector2(0, gy)]), Color("8fc77a"))
	c.draw_rect(Rect2(0, gy, W, H - gy), Color("a26a38"))
	c.draw_rect(Rect2(0, gy - 2, W, 6), Color("6fbf3f"))
	# ciprestes (madeira de gofer)
	for x in [18.0, 44.0, 70.0]:
		c.draw_rect(Rect2(x - 3, gy - 20, 6, 20), Color("7a4a24"))
		c.draw_colored_polygon(PackedVector2Array([Vector2(x - 12, gy - 14), Vector2(x, gy - 80), Vector2(x + 12, gy - 14)]), Color("2f7a35"))
	# a Arca em obra: casco a meio, cavernas, andares e andaime
	var L := 96.0
	var R := W - 14.0
	var by := gy - 10.0
	var top := by - 64.0
	c.draw_colored_polygon(PackedVector2Array([Vector2(L, by - 34), Vector2(R, by - 34), Vector2(R - 8, by), Vector2(L + 8, by)]), Color("b8783f"))
	for k in 3:
		c.draw_line(Vector2(L + 4, by - 8 - k * 9), Vector2(R - 4, by - 8 - k * 9), Color("8a5226"), 1.5)
	var x := L
	while x <= R:
		c.draw_line(Vector2(x, top), Vector2(clampf(x, L + 8, R - 8), by - 34), Color("8a5a2b"), 4.0)
		x += 26.0
	c.draw_line(Vector2(L, top), Vector2(R, top), Color("7a4a24"), 4.0)
	c.draw_line(Vector2(L, by - 56), Vector2(R, by - 56), Color("a86a35"), 3.0)
	c.draw_line(Vector2(L + 40, gy), Vector2(L + 40, top - 10), Color("7a4c27"), 3.0)
	c.draw_line(Vector2(L + 110, gy), Vector2(L + 110, top - 10), Color("7a4c27"), 3.0)
	c.draw_rect(Rect2(L + 34, by - 46, 82, 4), Color("a8744a"))
	# o Noé a martelar (silhueta simples) e lascas a saltar
	var hx := L + 76.0
	var sw := sin(t * 8.0)
	c.draw_circle(Vector2(hx, by - 60), 5.0, Color("f2c79a"), true, -1.0, true)
	c.draw_rect(Rect2(hx - 5, by - 55, 10, 9), Color("c0392b"))
	c.draw_line(Vector2(hx + 4, by - 53), Vector2(hx + 12, by - 60 + sw * 5.0), Color("6b3f1c"), 2.5)
	for k in 3:
		var u := fposmod(t * 1.6 + k * 0.33, 1.0)
		c.draw_circle(Vector2(hx + 12 + u * 14.0 * (k - 1), by - 62 - u * 18.0 + u * u * 26.0), 1.6, Color(0.9, 0.7, 0.45, 1.0 - u), true, -1.0, true)

func on_back() -> void:
	Game.go(Game.MAIN_MENU)
