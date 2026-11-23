extends Control
# =====================================================================
# Ecrã de abertura (splash) com carregamento REAL das cenas do jogo.
# A Arca balança no mar, chove, e o arco-íris vai-se formando
# à medida que o carregamento avança. No fim, passa ao menu principal.
# =====================================================================

const MIN_TIME := 2.6
const TO_LOAD := [
	"res://cenas/main_menu.tscn",
	"res://cenas/select_level.tscn",
	"res://cenas/options_menu.tscn",
	"res://cenas/levels/level_1.tscn",
	"res://cenas/levels/level_2.tscn",
]
const TIPS := [
	"Dica: salta sobre as rochas e os troncos!",
	"Dica: cuidado com quem zomba de ti...",
	"Dica: organiza os animais por espécie dentro da Arca.",
	"Dica: o arco-íris é sinal de esperança!",
]

var t := 0.0
var shown := 0.0          # progresso mostrado (suavizado)
var done := false
var drops: Array = []
var title: Label
var subtitle: Label
var pct: Label
var tip: Label
var logo_box: Control

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for p in TO_LOAD:
		ResourceLoader.load_threaded_request(p)
	for i in 140:
		drops.append(Vector3(randf(), randf(), randf_range(0.6, 1.0)))
	_build_ui()

func _build_ui() -> void:
	logo_box = VBoxContainer.new()
	logo_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	logo_box.add_theme_constant_override("separation", 0)
	add_child(logo_box)
	var small := UiKit.label("VAMOS", 40, UiKit.CREAM, 900, 10)
	title = UiKit.label("À ARCA", 96, UiKit.GOLD, 900, 18)
	subtitle = UiKit.label("Uma aventura com Noé", 22, UiKit.CREAM, 700, 6)
	logo_box.add_child(small)
	logo_box.add_child(title)
	logo_box.add_child(subtitle)
	pct = UiKit.label("A carregar... 0%", 18, UiKit.CREAM, 700, 4)
	add_child(pct)
	tip = UiKit.label(TIPS[randi() % TIPS.size()], 16, Color(1, 1, 1, 0.7), 600)
	add_child(tip)
	# animação de entrada do logótipo
	logo_box.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_interval(0.15)
	tw.tween_callback(func():
		logo_box.pivot_offset = logo_box.size * 0.5
		logo_box.scale = Vector2(0.6, 0.6))
	tw.set_parallel(true)
	tw.tween_property(logo_box, "modulate:a", 1.0, 0.5)
	tw.tween_property(logo_box, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

func _progress() -> float:
	var sum := 0.0
	for p in TO_LOAD:
		var arr := []
		var st := ResourceLoader.load_threaded_get_status(p, arr)
		if st == ResourceLoader.THREAD_LOAD_LOADED or st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			sum += 1.0
		elif arr.size() > 0:
			sum += float(arr[0])
	return sum / TO_LOAD.size()

func _process(delta: float) -> void:
	t += delta
	var real := _progress()
	var cap := clampf(t / MIN_TIME, 0.0, 1.0)  # garante que o splash é visto
	shown = move_toward(shown, minf(real, cap), delta * 0.9)
	var W := size.x
	var H := size.y
	logo_box.position = Vector2((W - logo_box.size.x) * 0.5, H * 0.05 + sin(t * 1.6) * 5.0)
	pct.text = ("Pronto!" if shown >= 1.0 else "A carregar... %d%%" % int(shown * 100.0))
	pct.size = Vector2(W, 30)
	pct.position = Vector2(0, H * 0.835 + 20.0 * H / 656.0)
	tip.size = Vector2(W, 24)
	tip.position = Vector2(0, H - 34.0 * H / 656.0)
	if shown >= 1.0 and not done:
		done = true
		_finish()
	queue_redraw()

func _finish() -> void:
	for p in TO_LOAD:
		var res = ResourceLoader.load_threaded_get(p)
		if res != null:
			Game.preloaded[p] = res
	Game.sfx("win")
	await get_tree().create_timer(0.5).timeout
	Game.go(Game.MAIN_MENU)

func _draw() -> void:
	var W := size.x
	var H := size.y
	var k := H / 656.0
	# céu noturno com gradiente
	var top := Color("0b1430")
	var bot := Color("1f4f7a").lerp(Color("3d7fb0"), shown)
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(W, 0), Vector2(W, H), Vector2(0, H)]), PackedColorArray([top, top, bot, bot]))
	# estrelas
	for i in 50:
		var a := (0.35 + 0.35 * sin(t * 2.0 + i)) * (1.0 - shown * 0.6)
		draw_circle(Vector2(fposmod(i * 97.3, W), fposmod(i * 53.7, H * 0.5)), 1.5 * k, Color(1, 1, 0.9, a), true, -1.0, true)
	# arco-íris que cresce com o progresso
	var sea := H * 0.70
	var rc := Vector2(W * 0.5, sea + 10.0 * k)
	var cols := [Color("ff5a5a"), Color("ffa23a"), Color("ffe14d"), Color("5fd068"), Color("4aa3ff"), Color("9b6bff")]
	var ang := PI + PI * shown
	for i in cols.size():
		var c: Color = cols[i]
		c.a = 0.30 + 0.25 * shown
		draw_arc(rc, (330.0 - i * 15.0) * k, PI, ang, 96, c, 15.0 * k, true)
	# mar + Arca a balançar
	_wave(sea, 8.0 * k, 0.012 / k, 1.4, Color("16406b"))
	var bob := sin(t * 1.6) * 5.0 * k
	var rot := sin(t * 1.1) * 0.03
	draw_set_transform(Vector2(W * 0.5, sea - 4.0 * k + bob), rot, Vector2(k, k) * 0.85)
	_ark_silhouette()
	draw_set_transform_matrix(Transform2D.IDENTITY)
	_wave(sea + 22.0 * k, 10.0 * k, 0.016 / k, -2.0, Color("0e2f57"))
	# chuva (diminui com o progresso)
	var n := int(drops.size() * (1.0 - shown))
	for i in n:
		var d: Vector3 = drops[i]
		var x := fposmod(d.x * W - t * 120.0 * d.z, W)
		var y := fposmod(d.y * H + t * 700.0 * d.z, H)
		draw_line(Vector2(x, y), Vector2(x + 3.0, y - 16.0 * d.z), Color(0.7, 0.8, 1.0, 0.35), 1.5, true)
	# barra de progresso (sobre o mar)
	var bw := minf(480.0 * k, W * 0.7)
	var br := Rect2((W - bw) * 0.5, H * 0.835, bw, 16.0 * k)
	draw_style_box(UiKit.sb(Color(0, 0, 0, 0.5), 12, Color(1, 1, 1, 0.3), 2), br.grow(4.0))
	if shown > 0.01:
		var fr := Rect2(br.position, Vector2(br.size.x * shown, br.size.y))
		draw_style_box(UiKit.sb(UiKit.GOLD, 10), fr)
		draw_rect(Rect2(fr.position + Vector2(6, 3), Vector2(maxf(0.0, fr.size.x - 12.0), 3.0 * k)), Color(1, 1, 1, 0.35))
		var sx := fr.position.x + fposmod(t * 260.0, maxf(fr.size.x, 1.0))
		draw_circle(Vector2(sx, br.get_center().y), 7.0 * k, Color(1, 1, 1, 0.25), true, -1.0, true)

func _wave(y0: float, amp: float, fq: float, sp: float, col: Color) -> void:
	var pts := PackedVector2Array()
	var x := 0.0
	while x <= size.x + 20.0:
		pts.append(Vector2(x, y0 + sin(x * fq + t * sp) * amp))
		x += 16.0
	var poly := pts.duplicate()
	poly.append(Vector2(size.x + 20.0, size.y))
	poly.append(Vector2(0, size.y))
	draw_colored_polygon(poly, col)
	draw_polyline(pts, Color(1, 1, 1, 0.35), 2.5, true)

func _ark_silhouette() -> void:
	var o := Color("2a180a")
	var hull := PackedVector2Array([Vector2(-190, -70), Vector2(190, -70), Vector2(160, 10), Vector2(-160, 10)])
	draw_colored_polygon(hull, Color("7a4a24"))
	for j in range(1, 4):
		draw_line(Vector2(-186 + j * 8, -70 + j * 20), Vector2(186 - j * 8, -70 + j * 20), Color("5b3418"), 2.0, true)
	var hl := hull.duplicate()
	hl.append(hull[0])
	draw_polyline(hl, o, 4.0, true)
	draw_rect(Rect2(-100, -130, 200, 60), Color("9a6234"))
	draw_rect(Rect2(-100, -130, 200, 60), o, false, 3.0, true)
	for i in 4:
		var wx := -84 + i * 46
		draw_rect(Rect2(wx, -116, 24, 18), Color("ffd36b"))
		draw_circle(Vector2(wx + 12, -107), 26.0, Color(1, 0.85, 0.4, 0.08), true, -1.0, true)
	var roof := PackedVector2Array([Vector2(-122, -126), Vector2(-80, -166), Vector2(80, -166), Vector2(122, -126)])
	draw_colored_polygon(roof, Color("6e3a1a"))
	var rl := roof.duplicate()
	rl.append(roof[0])
	draw_polyline(rl, o, 4.0, true)
