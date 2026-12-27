extends Control
# =====================================================================
# Ecrã de abertura (splash) no estilo da ilustração oficial:
#  - fundo: a ilustração do menu desfocada, com luz suave
#  - o Noé oficial entra com um salto; o arco-íris cresce com o carregamento
#  - título numa placa de madeira; barra de madeira com uma pata de animal
# Carrega as cenas do jogo em segundo plano e depois passa ao menu.
# =====================================================================

const MIN_TIME := 2.8
const TO_LOAD := [
	"res://cenas/historia.tscn",
	"res://cenas/main_menu.tscn",
	"res://cenas/select_level.tscn",
	"res://cenas/options_menu.tscn",
	"res://cenas/levels/level_1.tscn",
	"res://cenas/levels/level_2.tscn",
	"res://cenas/levels/level_3.tscn",
	"res://cenas/levels/level_4.tscn",
]
const TIPS := [
	"Dica: corta as árvores com E (ou o botão da mão).",
	"Dica: no Nível 3, lê as pistas das baias: mamíferos, aves, répteis...",
	"Dica: os animais resgatados seguem o Noé até à Arca.",
	"Dica: o arco-íris é sinal da promessa de Deus!",
]

var t := 0.0
var shown := 0.0          # progresso mostrado (suavizado)
var done := false
var bg: Texture2D
var noe: Texture2D
var paw_tex: Texture2D
var title_box: Control
var pct: Label
var tip: Label
var noe_in := 0.0         # 0..1 entrada do Noé

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg = load("res://assets/banners/splash_bg.jpg")
	noe = load(Game.noe_big())
	paw_tex = load("res://assets/ui/ref/paw.png")
	for p in TO_LOAD:
		ResourceLoader.load_threaded_request(p)
	_build_ui()
	var tw := create_tween()
	tw.tween_interval(0.25)
	tw.tween_property(self, "noe_in", 1.0, 0.9).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

func _build_ui() -> void:
	# placa de madeira com o título
	title_box = PanelContainer.new()
	var sb := UiKit.sb(Color("6b3f1c"), 26, Color("c8913f"), 4, 18, Vector2(0, 10))
	sb.content_margin_left = 34
	sb.content_margin_right = 34
	sb.content_margin_top = 10
	sb.content_margin_bottom = 16
	title_box.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -8)
	title_box.add_child(v)
	v.add_child(UiKit.label("VAMOS", 46, Color.WHITE, 900, 12, Color("3a1e0a")))
	v.add_child(UiKit.label("À ARCA", 92, Color("ffcf3a"), 900, 16, Color("3a1e0a")))
	var sub := UiKit.label("★  Uma aventura com Noé  ★", 22, Color.WHITE, 800, 8, Color("3a1e0a"))
	v.add_child(sub)
	add_child(title_box)
	title_box.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_interval(0.1)
	tw.tween_callback(func():
		title_box.pivot_offset = title_box.size * 0.5
		title_box.scale = Vector2(0.5, 0.5)
		title_box.rotation = -0.08)
	tw.set_parallel(true)
	tw.tween_property(title_box, "modulate:a", 1.0, 0.4)
	tw.tween_property(title_box, "scale", Vector2.ONE, 0.8).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(title_box, "rotation", 0.0, 0.8).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	pct = UiKit.label("A carregar... 0%", 20, Color.WHITE, 800, 6, Color("3a1e0a"))
	add_child(pct)
	tip = UiKit.label(TIPS[randi() % TIPS.size()], 17, Color.WHITE, 700, 5, Color("3a1e0a"))
	add_child(tip)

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
	var k := H / 656.0
	# título à direita do Noé, a flutuar
	title_box.position = Vector2(W * 0.60 - title_box.size.x * 0.5, H * 0.10 + sin(t * 1.6) * 5.0 * k)
	pct.text = ("Pronto!" if shown >= 1.0 else "A carregar... %d%%" % int(shown * 100.0))
	pct.size = Vector2(W, 30)
	pct.position = Vector2(W * 0.60 - W * 0.5, H * 0.78)
	tip.size = Vector2(W, 26)
	tip.position = Vector2(0, H - 38.0 * k)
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
	Game.go("res://cenas/historia.tscn")  # história de abertura (pode ser pulada)

func _draw() -> void:
	var W := size.x
	var H := size.y
	var k := H / 656.0
	# fundo: ilustração desfocada a cobrir o ecrã, com um zoom lento
	var ts := bg.get_size()
	var s := maxf(W / ts.x, H / ts.y) * (1.06 + sin(t * 0.3) * 0.02)
	var bsz := ts * s
	draw_texture_rect(bg, Rect2((Vector2(W, H) - bsz) * 0.5, bsz), false)
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(W, 0), Vector2(W, H), Vector2(0, H)]),
		PackedColorArray([Color(0.05, 0.12, 0.35, 0.35), Color(0.05, 0.12, 0.35, 0.35), Color(0.12, 0.06, 0.02, 0.45), Color(0.12, 0.06, 0.02, 0.45)]))
	# raios de luz a girar
	var c := Vector2(W * 0.30, H * 0.52)
	for i in 16:
		var a := t * 0.12 + i * TAU / 16.0
		draw_colored_polygon(PackedVector2Array([c + Vector2(cos(a - 0.06), sin(a - 0.06)) * 40.0 * k, c + Vector2(cos(a), sin(a)) * 900.0 * k, c + Vector2(cos(a + 0.06), sin(a + 0.06)) * 40.0 * k]), Color(1, 0.95, 0.7, 0.06))
	# arco-íris atrás do Noé, cresce com o progresso
	var cols := [Color("ff5a5a"), Color("ffa23a"), Color("ffe14d"), Color("5fd068"), Color("4aa3ff"), Color("9b6bff")]
	var ang := PI + PI * shown
	for i in cols.size():
		var cc: Color = cols[i]
		cc.a = 0.85
		draw_arc(Vector2(W * 0.30, H * 0.80), (250.0 - i * 15.0) * k, PI, ang, 80, cc, 15.0 * k, true)
	draw_circle(Vector2(W * 0.30, H * 0.80), 140.0 * k, Color(1, 0.95, 0.75, 0.10), true, -1.0, true)
	# Noé oficial (entra com um salto e respira)
	if noe != null:
		var nh := 400.0 * k
		var nsz := Vector2(noe.get_width() * nh / noe.get_height(), nh)
		var feet := Vector2(W * 0.30, H * 0.93)
		var e := noe_in
		var hop := absf(sin(t * 2.4)) * 6.0 * k
		var breathe := 1.0 + sin(t * 2.2) * 0.012
		draw_set_transform(feet + Vector2(0, (1.0 - e) * 300.0 * k - hop), sin(t * 1.3) * 0.03, Vector2(e, e * breathe))
		draw_texture_rect(noe, Rect2(-nsz.x * 0.5, -nsz.y, nsz.x, nsz.y), false)
		draw_set_transform_matrix(Transform2D.IDENTITY)
	# pombas a voar
	for i in 3:
		var dx := fposmod(t * (70.0 + i * 15.0) + i * 400.0, W + 200.0) - 100.0
		var dy := (90.0 + i * 50.0 + sin(t * 2.0 + i) * 10.0) * k
		var fl := sin(t * 9.0 + i) * 9.0 * k
		draw_colored_polygon(PackedVector2Array([Vector2(dx - 18 * k, dy - fl), Vector2(dx, dy), Vector2(dx + 18 * k, dy - fl), Vector2(dx, dy + 5 * k)]), Color.WHITE)
		draw_circle(Vector2(dx + 5 * k, dy), 5.0 * k, Color.WHITE, true, -1.0, true)
	# barra de madeira com uma pata de animal
	var bw := minf(460.0 * k, W * 0.42)
	var br := Rect2(W * 0.60 - bw * 0.5, H * 0.70, bw, 30.0 * k)
	draw_style_box(UiKit.sb(Color(0.1, 0.05, 0.02, 0.5), 20, Color.TRANSPARENT, 0, 10), br.grow(4.0))
	draw_style_box(UiKit.sb(Color("5a3216"), 18, Color("c8913f"), 3), br)
	var inner := br.grow(-6.0)
	if shown > 0.01:
		var fr := Rect2(inner.position, Vector2(inner.size.x * shown, inner.size.y))
		draw_style_box(UiKit.sb(Color("ffc21a"), 12), fr)
		draw_rect(Rect2(fr.position + Vector2(6, 3), Vector2(maxf(0.0, fr.size.x - 12.0), 4.0 * k)), Color(1, 1, 1, 0.45))
	if paw_tex != null:
		var cs := 46.0 * k
		var cx := inner.position.x + inner.size.x * shown
		var hop := absf(sin(t * 6.0)) * 6.0 * k   # a pata dá passinhos
		draw_texture_rect(paw_tex, Rect2(cx - cs * 0.5, br.get_center().y - cs * 0.5 - hop, cs, cs), false)
	# brilhos
	for i in 22:
		var px := fposmod(sin(i * 12.9898) * 43758.5453, 1.0) * W
		var py := fposmod(fposmod(sin(i * 7.31) * 9241.13, 1.0) * H - t * (16.0 + i), H)
		draw_circle(Vector2(px, py), 2.6 * k, Color(1, 0.97, 0.75, 0.35 + 0.3 * sin(t * 3.0 + i)), true, -1.0, true)
