extends Control
# =====================================================================
# Opções: volume, ecrã cheio (só PC), botões de toque. Guardado em
# user://save.cfg através do autoload Game.
# =====================================================================

var vol_label: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := Scenery.new()
	bg.dim = 0.5
	add_child(bg)

	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(520, 0)
	cc.add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	box.add_child(v)
	v.add_child(UiKit.label("OPÇÕES", 46, UiKit.GOLD, 900, 12))

	# --- volume ---
	var vrow := HBoxContainer.new()
	vrow.add_theme_constant_override("separation", 12)
	var vic := TextureRect.new()
	vic.texture = UiKit.icon("volume", 30)
	vic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	vrow.add_child(vic)
	var vt := UiKit.label("Volume", 22, UiKit.CREAM, 800)
	vt.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	vt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vrow.add_child(vt)
	vol_label = UiKit.label("", 22, UiKit.GOLD, 800)
	vrow.add_child(vol_label)
	v.add_child(vrow)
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
	v.add_child(slider)
	_update_vol()

	# --- interruptores ---
	if not OS.has_feature("mobile") and not OS.has_feature("web"):
		v.add_child(_toggle("Ecrã cheio", Game.fullscreen, func(on: bool):
			Game.fullscreen = on
			Game.apply_settings()))
	v.add_child(_toggle("Botões de toque no ecrã", Game.touch_controls, func(on: bool):
		Game.touch_controls = on))

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	v.add_child(gap)
	var back := UiKit.button("Guardar e voltar", _back, "primary", "check", Vector2(0, 62), 24)
	v.add_child(back)
	UiKit.pop_in(box)

func _toggle(text: String, on: bool, cb: Callable) -> CheckButton:
	var c := CheckButton.new()
	c.text = text
	c.button_pressed = on
	c.focus_mode = Control.FOCUS_NONE
	c.add_theme_font_override("font", UiKit.font(800))
	c.add_theme_font_size_override("font_size", 22)
	c.toggled.connect(func(v: bool):
		Game.sfx("click")
		cb.call(v))
	return c

func _update_vol() -> void:
	vol_label.text = "%d%%" % int(round(Game.volume * 100.0))

func _back() -> void:
	Game.save_settings()
	Game.go(Game.MAIN_MENU)

func on_back() -> void:
	_back()
