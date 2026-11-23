extends Node2D
func _ready():
	var layer = CanvasLayer.new()
	add_child(layer)
	var panel = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-180,-170)
	panel.custom_minimum_size = Vector2(360,340)
	var s = StyleBoxFlat.new()
	s.bg_color = Color(0.36,0.22,0.12)
	s.border_color = Color(0.6,0.4,0.22)
	s.set_border_width_all(5); s.set_corner_radius_all(14)
	s.content_margin_left=30; s.content_margin_right=30
	s.content_margin_top=25; s.content_margin_bottom=25
	panel.add_theme_stylebox_override("panel", s)
	layer.add_child(panel)
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 15)
	panel.add_child(vbox)
	
	var t = Label.new()
	t.text="OPÇÕES"; t.add_theme_font_size_override("font_size",28)
	t.add_theme_color_override("font_color", Color(1,0.95,0.85))
	t.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(t)

	var vol_label = Label.new(); vol_label.text="Volume"
	vbox.add_child(vol_label)
	var slider = HSlider.new()
	slider.min_value=0; slider.max_value=1; slider.step=0.01
	slider.value = AudioServer.get_bus_volume_db(0)
	# converte simples
	slider.value = 0.8
	vbox.add_child(slider)
	slider.value_changed.connect(func(v):
		AudioServer.set_bus_volume_db(0, linear_to_db(v))
	)

	var check = CheckBox.new(); check.text="Tela Cheia"
	vbox.add_child(check)
	check.toggled.connect(func(on):
		if on: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		else: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	)

	var btn = Button.new(); btn.text="Voltar"; btn.custom_minimum_size=Vector2(200,50)
	vbox.add_child(btn)
	btn.pressed.connect(func(): get_tree().change_scene_to_file("res://main_menu.tscn"))
