extends Control
# =====================================================================
# Menu principal: cenário animado (Arca + desfile de animais) à direita,
# logótipo e botões à esquerda, com animações de entrada.
# =====================================================================

var help_ui: Control
var col: VBoxContainer

func _ready() -> void:
	Game.music("menu")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(Scenery.new())
	# véu escuro à esquerda para o texto se ler bem
	var veil := Control.new()
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.draw.connect(func():
		var w := veil.size.x * 0.55
		var h := veil.size.y
		var a := Color(0.04, 0.03, 0.08, 0.72)
		var b := Color(0.04, 0.03, 0.08, 0.0)
		veil.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]), PackedColorArray([a, b, b, a])))
	add_child(veil)

	col = VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	col.offset_left = 64
	col.offset_right = 64 + 440
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 14)
	add_child(col)

	var l1 := UiKit.label("VAMOS", 46, UiKit.CREAM, 900, 12)
	var l2 := UiKit.label("À ARCA", 104, UiKit.GOLD, 900, 20)
	l1.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l2.add_theme_constant_override("line_spacing", -20)
	col.add_child(l1)
	col.add_child(l2)
	var chip := PanelContainer.new()
	var csb := UiKit.sb(Color(0, 0, 0, 0.35), 20, Color(1, 1, 1, 0.25), 2)
	csb.content_margin_left = 16
	csb.content_margin_right = 16
	csb.content_margin_top = 4
	csb.content_margin_bottom = 6
	chip.add_theme_stylebox_override("panel", csb)
	chip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	chip.add_child(UiKit.label("Uma aventura com Noé", 20, UiKit.CREAM, 700))
	col.add_child(chip)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 18)
	col.add_child(gap)

	var buttons := [
		UiKit.button("JOGAR", func(): Game.go("res://cenas/select_level.tscn"), "primary", "play", Vector2(340, 74), 30),
		UiKit.button("Como jogar", _show_help, "secondary", "info", Vector2(340, 58), 22),
		UiKit.button("Opções", func(): Game.go("res://cenas/options_menu.tscn"), "secondary", "gear", Vector2(340, 58), 22),
	]
	if not OS.has_feature("web"):
		buttons.append(UiKit.button("Sair", func(): get_tree().quit(), "ghost", "power", Vector2(340, 52), 20))
	for b in buttons:
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		col.add_child(b)

	var ver := UiKit.label("v%s" % ProjectSettings.get_setting("application/config/version", "1.1.0"), 14, Color(1, 1, 1, 0.55), 600)
	ver.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	ver.position -= Vector2(16, 12)
	ver.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	ver.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(ver)

	help_ui = UiKit.modal("Como jogar",
		"NÍVEL 1 – A Floresta\nAnda com ← → (ou A/D) e salta com ESPAÇO. Toca nos animais para os resgatar, salta os obstáculos e foge de quem zomba. Resgata 15 animais e leva-os até à Arca antes do dilúvio! A meio há uma bandeira: se caíres, voltas lá. O tempo do nível escolhe-se em Opções.\n\nNÍVEL 2 – Dentro da Arca\nPega no animal da caixa com E, leva-o à baia certa e larga-o com E. Acaba as 3 fases antes do tempo acabar!\n\nNo telemóvel usa os botões no ecrã.",
		[UiKit.button("Entendi!", func(): help_ui.visible = false, "primary", "check", Vector2(260, 60), 24)], 0.6, 40)
	help_ui.visible = false
	add_child(help_ui)
	_intro_anim()

func _intro_anim() -> void:
	var i := 0
	for c in col.get_children():
		var cc := c as Control
		cc.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_interval(0.12 + i * 0.07)
		tw.tween_callback(func():
			var x := cc.position.x
			cc.position.x = x - 60.0
			var t2 := cc.create_tween().set_parallel(true)
			t2.tween_property(cc, "modulate:a", 1.0, 0.35)
			t2.tween_property(cc, "position:x", x, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT))
		i += 1

func _show_help() -> void:
	help_ui.visible = true

func on_back() -> void:
	if help_ui.visible:
		help_ui.visible = false
	else:
		get_tree().quit()
