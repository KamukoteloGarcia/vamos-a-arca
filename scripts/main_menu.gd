extends Node2D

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

	for txt in ["Jogar", "Opções", "Sair"]:
		var b = Button.new()
		b.text = txt
		b.custom_minimum_size = Vector2(240,55)
		b.add_theme_font_size_override("font_size", 22)
		vbox.add_child(b)
		if txt=="Jogar":
			b.pressed.connect(func(): get_tree().change_scene_to_file("res://cenas/select_level.tscn"))
		elif txt=="Opções":
			b.pressed.connect(func(): get_tree().change_scene_to_file("res://cenas/options_menu.tscn"))
		else:
			b.pressed.connect(func(): get_tree().quit())
