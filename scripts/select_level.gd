extends Node2D

var menu_ui: Control
var state := "menu"
var pause_btn: Button
var pause_ui: Control
var win_ui: Control
var lose_ui: Control
var time_left := 60.0
var win_timer := -1.0
var fw_timer := 0.0
var touch_layer: CanvasLayer

func _ready():
	var layer = CanvasLayer.new()
	add_child(layer)
	
	# Fundo da tela completa (céu)
	#var bg_full = ColorRect.new()
	#bg_full.color = Color(0.1, 0.15, 0.25)
	#bg_full.set_anchors_preset(Control.PRESET_FULL_RECT)
	#layer.add_child(bg_full)

	# Painel central cor de madeira
	var panel = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-180, -200)
	panel.custom_minimum_size = Vector2(360, 400)
	var s = StyleBoxFlat.new()
	s.bg_color = Color(0.36, 0.22, 0.12)
	s.border_color = Color(0.6, 0.4, 0.22)
	s.set_border_width_all(6)
	s.set_corner_radius_all(16)
	s.content_margin_left=40; s.content_margin_right=40
	s.content_margin_top=30; s.content_margin_bottom=30
	panel.add_theme_stylebox_override("panel", s)
	layer.add_child(panel)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 20)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(vbox)

	var title = Label.new()
	title.text = "ARCA DE NOÉ"
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color(1,0.95,0.8))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	for txt in ["Nível 1", "Nível 2", "Sair"]:
		var b = Button.new()
		b.text = txt
		b.custom_minimum_size = Vector2(240,55)
		b.add_theme_font_size_override("font_size", 22)
		vbox.add_child(b)
		if txt=="Nível 1":
			b.pressed.connect(func(): get_tree().change_scene_to_file("res://cenas/levels/level_1.tscn"))
		elif txt=="Nível 2":
			b.pressed.connect(func(): get_tree().change_scene_to_file("res://cenas/levels/level_2.tscn"))
		else:
			b.pressed.connect(func(): get_tree().quit())

func _make_ui() -> void:
	var ui := CanvasLayer.new()
	ui.layer = 10
	add_child(ui)
	menu_ui = _panel("Arca de Noé", "Organize os animais por espécie", [_btn("Jogar", _on_play)] + ([] if OS.has_feature("web") else [_btn("Sair", _on_quit)]))
	pause_ui = _panel("Jogo pausado", "", [_btn("Continuar", _on_continue), _btn("Novo jogo", _on_new), _btn("Voltar ao menu principal", _on_menu)])
	pause_btn = _btn("II", func(): set_state("paused"), 56.0, 24)
	pause_btn.custom_minimum_size = Vector2(56, 38)
	pause_btn.position = Vector2(892, 12)
	win_ui = _panel("Parabéns!", "Você completou as 3 fases e colocou todos os animais na arca!", [_btn("Jogar de novo", _on_new), _btn("Voltar ao menu principal", _on_menu)], 0.35, 60)
	lose_ui = _panel("Tempo esgotado!", "Não deu tempo de organizar todos os animais.", [_btn("Tentar de novo", _on_retry), _btn("Voltar ao menu principal", _on_menu)], 0.5, 48)
	ui.add_child(menu_ui)
	ui.add_child(pause_ui)
	ui.add_child(win_ui)
	ui.add_child(lose_ui)
	ui.add_child(pause_btn)

func _btn(text: String, cb: Callable, w := 360.0, fs := 22) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(w, 52)
	b.add_theme_font_size_override("font_size", fs)
	b.add_theme_stylebox_override("normal", _style(Color("8a5a2a"), Color("3a2210")))
	b.add_theme_stylebox_override("hover", _style(Color("c8782a"), Color("3a2210")))
	b.add_theme_stylebox_override("pressed", _style(Color("6b3f1a"), Color("3a2210")))
	b.add_theme_stylebox_override("focus", _style(Color("c8782a"), Color("ffd23f")))
	for cn in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(cn, Color("fff3d6"))
	b.pressed.connect(cb)
	return b

func set_state(s: String) -> void:
	state = s
	pause_btn.visible = s == "play"
	win_ui.visible = s == "win"
	lose_ui.visible = s == "lose"
	pause_ui.visible = s == "paused"
	menu_ui.visible = s == "menu"
	touch_layer.visible = s == "play"

func _on_play() -> void:
	#setup_phase(0)
	set_state("play")

func _on_continue() -> void:
	set_state("play")

func _on_new() -> void:
	#setup_phase(0)
	set_state("play")

func _on_retry() -> void:
	#setup_phase(phase)
	set_state("play")

func fmt(sec: float) -> String:
	var n := int(ceil(sec))
	return "%d:%02d" % [n / 60, n % 60]

func _on_menu() -> void:
	set_state("menu")

func _on_quit() -> void:
	get_tree().quit()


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
	if sub != "":
		v.add_child(_label(sub, 16, Color("fff3d6")))
	for b in buttons:
		v.add_child(b)
	return root

func _label(text: String, fs: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	return l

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
