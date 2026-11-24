extends Control
# =====================================================================
# Opções em duas colunas:
#   SOM  – volume, música on/off, efeitos sonoros on/off
#   JOGO – tempo do Nível 2, ecrã cheio (só PC), botões de toque
# Tudo guardado em user://save.cfg através do autoload Game.
# =====================================================================

var vol_label: Label

func _ready() -> void:
	Game.music("menu")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(Backdrop.new())

	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var box := PanelContainer.new()
	cc.add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	box.add_child(v)
	v.add_child(UiKit.label("OPÇÕES", 48, Color("ffcf3a"), 900, 14, Color("3a1e0a")))

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 40)
	v.add_child(cols)

	# ---------------- coluna SOM ----------------
	var som := _column("Som", "volume")
	cols.add_child(som)
	var vrow := HBoxContainer.new()
	var vt := UiKit.label("Volume", 20, UiKit.CREAM, 800)
	vt.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	vt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vrow.add_child(vt)
	vol_label = UiKit.label("", 20, UiKit.GOLD, 800)
	vrow.add_child(vol_label)
	som.add_child(vrow)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = Game.volume
	slider.custom_minimum_size = Vector2(0, 34)
	slider.focus_mode = Control.FOCUS_NONE
	slider.value_changed.connect(func(val: float):
		Game.volume = val
		Game.apply_settings()
		_update_vol()
		Game.sfx("click"))
	som.add_child(slider)
	_update_vol()
	som.add_child(_toggle("Música", Game.music_on, func(on: bool):
		Game.music_on = on
		Game.apply_settings()
		if on:
			Game.music("menu")))
	som.add_child(_toggle("Efeitos sonoros", Game.sound_on, func(on: bool):
		Game.sound_on = on))

	# ---------------- coluna JOGO ----------------
	var jogo := _column("Jogo", "gear")
	cols.add_child(jogo)
	var tl := UiKit.label("Tempo do Nível 2", 20, UiKit.CREAM, 800)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	jogo.add_child(tl)
	jogo.add_child(UiKit.stepper(Game.LEVEL1_TIMES, Game.level1_time, UiKit.fmt_time, func(val):
		Game.level1_time = int(val)))
	if not OS.has_feature("mobile") and not OS.has_feature("web"):
		jogo.add_child(_toggle("Ecrã cheio", Game.fullscreen, func(on: bool):
			Game.fullscreen = on
			Game.apply_settings()))
	jogo.add_child(_toggle("Botões de toque", Game.touch_controls, func(on: bool):
		Game.touch_controls = on))
	# traje do Noé (ecrã próprio)
	var tb := UiKit.button("Trocar traje do Noé", func():
		Game.save_settings()
		Game.go("res://cenas/traje.tscn"), "purple", "star", Vector2(0, 54), 20)
	jogo.add_child(tb)
	som.add_child(UiKit.button("Ver a história", func():
		Game.save_settings()
		Game.go("res://cenas/historia.tscn"), "secondary", "play", Vector2(0, 54), 20))

	var back := UiKit.button("Guardar e voltar", _back, "primary", "check", Vector2(0, 62), 24)
	v.add_child(back)
	UiKit.pop_in(box)

func _column(title: String, icon_name: String) -> VBoxContainer:
	var c := VBoxContainer.new()
	c.custom_minimum_size = Vector2(320, 0)
	c.add_theme_constant_override("separation", 12)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var ic := TextureRect.new()
	ic.texture = UiKit.icon(icon_name, 26)
	ic.modulate = UiKit.GOLD
	ic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	h.add_child(ic)
	h.add_child(UiKit.label(title.to_upper(), 22, UiKit.GOLD, 900))
	c.add_child(h)
	var sep := ColorRect.new()
	sep.color = Color(UiKit.GOLD_DARK, 0.5)
	sep.custom_minimum_size = Vector2(0, 2)
	c.add_child(sep)
	return c

func _toggle(text: String, on: bool, cb: Callable) -> CheckButton:
	var c := CheckButton.new()
	c.text = text
	c.button_pressed = on
	c.focus_mode = Control.FOCUS_NONE
	c.add_theme_font_override("font", UiKit.font(800))
	c.add_theme_font_size_override("font_size", 20)
	c.toggled.connect(func(v: bool):
		cb.call(v)
		Game.sfx("click"))
	return c

func _update_vol() -> void:
	vol_label.text = "%d%%" % int(round(Game.volume * 100.0))

func _back() -> void:
	Game.save_settings()
	Game.go(Game.MAIN_MENU)

func on_back() -> void:
	_back()
