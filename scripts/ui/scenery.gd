class_name Scenery
extends Control
# =====================================================================
# Cenário animado dos menus: céu ao entardecer, sol, nuvens, colinas,
# a Arca numa colina e os animais a entrar dois a dois. Noé acena.
# Tudo desenhado em _draw() e adaptado ao tamanho do ecrã.
# =====================================================================

@export var parade := true
@export var show_noe := true
@export var dim := 0.0          # escurece o cenário (0..1) para destacar a UI

const PARADE := [7, 9, 0, 1, 6, 2, 5, 14, 4, 3, 13, 12, 8, 10, 15, 16]
const PARADE_H := {7: 82.0, 9: 110.0, 0: 64.0, 1: 74.0, 6: 62.0, 2: 52.0, 5: 38.0, 14: 36.0, 4: 48.0, 3: 54.0, 13: 40.0, 12: 50.0, 8: 70.0, 10: 58.0, 15: 38.0, 16: 50.0}

var t := 0.0
var tex: Dictionary = {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for sp in PARADE:
		var p := "res://assets/animals/%d.png" % sp
		if ResourceLoader.exists(p):
			tex[sp] = load(p)

func _process(delta: float) -> void:
	t += delta
	queue_redraw()

func _h(n: int) -> float:
	return fposmod(sin(float(n) * 12.9898) * 43758.5453, 1.0)

func _draw() -> void:
	var W := size.x
	var H := size.y
	var k := H / 656.0
	var gy := H * 0.80
	# ---- céu (gradiente em 3 faixas) ----
	var c0 := Color("2d5a9e")
	var c1 := Color("7fa9d9")
	var c2 := Color("ffd9a0")
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(W, 0), Vector2(W, H * 0.4), Vector2(0, H * 0.4)]), PackedColorArray([c0, c0, c1, c1]))
	draw_polygon(PackedVector2Array([Vector2(0, H * 0.4), Vector2(W, H * 0.4), Vector2(W, gy), Vector2(0, gy)]), PackedColorArray([c1, c1, c2, c2]))
	# ---- sol com raios a girar ----
	var sun := Vector2(W * 0.80, H * 0.30)
	for i in 14:
		var a := t * 0.08 + i * TAU / 14.0
		var p1 := sun + Vector2(cos(a - 0.07), sin(a - 0.07)) * 60.0 * k
		var p2 := sun + Vector2(cos(a + 0.07), sin(a + 0.07)) * 60.0 * k
		var p3 := sun + Vector2(cos(a), sin(a)) * 520.0 * k
		draw_colored_polygon(PackedVector2Array([p1, p3, p2]), Color(1, 0.95, 0.7, 0.07))
	for r in [150.0, 105.0, 75.0]:
		draw_circle(sun, r * k, Color(1, 0.9, 0.55, 0.10), true, -1.0, true)
	draw_circle(sun, 52.0 * k, Color("fff2b8"), true, -1.0, true)
	draw_circle(sun, 44.0 * k, Color("ffe07a"), true, -1.0, true)
	# ---- arco-íris suave ----
	var rc := Vector2(W * 0.62, gy + 40.0 * k)
	var rcols := [Color(1, 0.3, 0.3, 0.16), Color(1, 0.65, 0.2, 0.16), Color(1, 0.95, 0.3, 0.16), Color(0.4, 0.9, 0.4, 0.16), Color(0.3, 0.6, 1, 0.16), Color(0.6, 0.4, 1, 0.16)]
	for i in rcols.size():
		draw_arc(rc, (430.0 - i * 13.0) * k, PI, TAU, 64, rcols[i], 13.0 * k, true)
	# ---- nuvens ----
	for i in 6:
		var cx := fposmod(t * (10.0 + i * 4.0) + i * 330.0, W + 400.0) - 200.0
		var cy := (60.0 + _h(i) * 150.0) * k
		var s := (0.7 + _h(i + 9) * 0.6) * k
		_cloud(Vector2(cx, cy), s)
	# ---- pássaros ----
	for i in 5:
		var bx := fposmod(t * 45.0 + i * 170.0, W + 200.0) - 100.0
		var by := (120.0 + _h(i + 3) * 80.0 + sin(t * 2.0 + i) * 8.0) * k
		var fl := sin(t * 9.0 + i) * 5.0 * k
		draw_polyline(PackedVector2Array([Vector2(bx - 9 * k, by - fl), Vector2(bx, by), Vector2(bx + 9 * k, by - fl)]), Color(0.2, 0.15, 0.2, 0.6), 2.0 * k, true)
	# ---- colinas ----
	_hills(H * 0.62, 30.0 * k, 0.0035 / k, Color("8fbf9f"), 0.0)
	_hills(H * 0.70, 26.0 * k, 0.005 / k, Color("5fa36a"), 2.0)
	# árvores distantes
	for i in 14:
		var tx := (i * 97.0 + _h(i) * 60.0) * k * 1.4
		if tx > W:
			continue
		var ty := H * 0.70 + sin(tx * 0.005 / k + 2.0) * 26.0 * k - 6.0 * k
		draw_circle(Vector2(tx, ty - 22.0 * k), 18.0 * k, Color("3f8a52"), true, -1.0, true)
		draw_rect(Rect2(tx - 3.0 * k, ty - 8.0 * k, 6.0 * k, 12.0 * k), Color("5b3a1e"))
	# ---- chão ----
	draw_polygon(PackedVector2Array([Vector2(0, gy), Vector2(W, gy), Vector2(W, H), Vector2(0, H)]), PackedColorArray([Color("4caf50"), Color("4caf50"), Color("2e7d32"), Color("2e7d32")]))
	draw_rect(Rect2(0, gy - 3.0 * k, W, 6.0 * k), Color("7ccf6a"))
	# ---- Arca ----
	var ax := W * 0.73
	_ark(Vector2(ax, gy), k)
	# ---- desfile de animais ----
	var ramp_bot := ax - 245.0 * k
	var ramp_top := ax - 160.0 * k
	if parade:
		var spacing := 120.0 * k
		var span := spacing * PARADE.size() / 2.0
		for i in PARADE.size():
			var pair := i / 2
			var sp: int = PARADE[i]
			if not tex.has(sp):
				continue
			var x := fposmod(t * 42.0 * k + pair * spacing, span) - span + ramp_top
			x += (i % 2) * 34.0 * k
			var climb := clampf((x - ramp_bot) / (ramp_top - ramp_bot), 0.0, 1.0)
			var y := gy + (i % 2) * 10.0 * k * (1.0 - climb) - climb * 64.0 * k
			var a := clampf((ramp_top + 20.0 * k - x) / (30.0 * k), 0.0, 1.0)
			if a <= 0.0:
				continue
			var hh: float = PARADE_H.get(sp, 56.0) * k
			var hop := absf(sin(t * 8.0 + i)) * 4.0 * k
			_shadow(Vector2(x, y), hh * 0.35, k)
			var tx: Texture2D = tex[sp]
			var ts := tx.get_size()
			var w := ts.x * hh / ts.y
			draw_texture_rect(tx, Rect2(x - w / 2.0, y - hh - hop, w, hh), false, Color(1, 1, 1, a))
	if show_noe:
		var np := Vector2(ramp_bot - 60.0 * k, gy + 16.0 * k)
		_shadow(np, 18.0 * k, k)
		CharacterArt.draw_noe(self, Transform2D(0.0, Vector2(-1, 1), 0.0, np), 112.0 * k, t, {"wave": true})
		draw_set_transform_matrix(Transform2D.IDENTITY)
	# ---- erva e flores em primeiro plano ----
	var n := int(W / (26.0 * k)) + 2
	for i in n:
		var gx := i * 26.0 * k + _h(i) * 10.0
		var gh := (10.0 + _h(i + 50) * 14.0) * k
		var sway := sin(t * 2.0 + i * 0.7) * 3.0 * k
		draw_line(Vector2(gx, H), Vector2(gx + sway, H - gh), Color("3d8b40"), 3.0 * k, true)
		if _h(i + 77) > 0.82:
			var fc: Color = [Color("ff6b6b"), Color("ffd93d"), Color("ffffff"), Color("c77dff")][i % 4]
			draw_circle(Vector2(gx + sway, H - gh), 5.0 * k, fc, true, -1.0, true)
			draw_circle(Vector2(gx + sway, H - gh), 2.0 * k, Color("fff3b0"), true, -1.0, true)
	# ---- brilhos no ar ----
	for i in 18:
		var px := fposmod(_h(i) * W + sin(t * 0.5 + i) * 30.0, W)
		var py := fposmod(_h(i + 30) * H - t * (12.0 + _h(i) * 10.0), H * 0.8)
		var al := 0.25 + 0.25 * sin(t * 3.0 + i)
		draw_circle(Vector2(px, py), 2.2 * k, Color(1, 0.95, 0.7, al), true, -1.0, true)
	if dim > 0.0:
		draw_rect(Rect2(0, 0, W, H), Color(0.02, 0.03, 0.08, dim))

func _cloud(c: Vector2, s: float) -> void:
	var col := Color(1, 1, 1, 0.85)
	draw_circle(c + Vector2(0, 8) * s, 30.0 * s, Color(0.75, 0.8, 0.9, 0.5), true, -1.0, true)
	for o in [Vector2(-34, 8), Vector2(-12, -10), Vector2(16, -16), Vector2(40, 4), Vector2(6, 8)]:
		draw_circle(c + o * s, 26.0 * s, col, true, -1.0, true)

func _hills(base: float, amp: float, fq: float, col: Color, off: float) -> void:
	var pts := PackedVector2Array()
	var x := 0.0
	while x <= size.x + 30.0:
		pts.append(Vector2(x, base + sin(x * fq + off) * amp + sin(x * fq * 3.1 + off) * amp * 0.3))
		x += 24.0
	pts.append(Vector2(size.x + 30.0, size.y))
	pts.append(Vector2(0, size.y))
	draw_colored_polygon(pts, col)

func _shadow(p: Vector2, rx: float, k: float) -> void:
	var pts := PackedVector2Array()
	for i in 16:
		var a := i / 16.0 * TAU
		pts.append(p + Vector2(cos(a) * rx, sin(a) * 4.0 * k))
	draw_colored_polygon(pts, Color(0, 0, 0, 0.22))

func _ark(base: Vector2, k: float) -> void:
	var o := Color("2a180a")
	var bob := 0.0
	var x0 := base.x
	var y0 := base.y - 34.0 * k + bob
	var hw := 230.0 * k
	# casco curvo
	var hull := PackedVector2Array()
	hull.append(Vector2(x0 - hw - 20.0 * k, y0 - 120.0 * k))
	hull.append(Vector2(x0 + hw + 20.0 * k, y0 - 120.0 * k))
	for i in 13:
		var u := i / 12.0
		var xx := lerpf(x0 + hw, x0 - hw, u)
		var curve := sin(u * PI)
		hull.append(Vector2(xx, y0 - 8.0 * k + curve * 26.0 * k - (1.0 - curve) * 30.0 * k))
	draw_colored_polygon(hull, Color("8a5328"))
	for j in range(1, 5):
		var yy := y0 - 120.0 * k + j * 24.0 * k
		draw_line(Vector2(x0 - hw - 10.0 * k + j * 6.0 * k, yy), Vector2(x0 + hw + 10.0 * k - j * 6.0 * k, yy), Color("6b3d1c"), 2.0 * k, true)
	var hl := hull.duplicate()
	hl.append(hull[0])
	draw_polyline(hl, o, 4.0 * k, true)
	draw_rect(Rect2(x0 - hw - 22.0 * k, y0 - 126.0 * k, (hw + 22.0 * k) * 2.0, 9.0 * k), Color("c08a4a"))
	# casa + telhado
	var hx := x0 - 120.0 * k
	draw_rect(Rect2(hx, y0 - 205.0 * k, 260.0 * k, 85.0 * k), Color("a0683a"))
	draw_rect(Rect2(hx, y0 - 205.0 * k, 260.0 * k, 85.0 * k), o, false, 3.0 * k, true)
	for wi in 4:
		var wx := hx + 26.0 * k + wi * 58.0 * k
		draw_rect(Rect2(wx, y0 - 185.0 * k, 30.0 * k, 24.0 * k), Color("ffd36b"))
		draw_rect(Rect2(wx, y0 - 185.0 * k, 30.0 * k, 24.0 * k), o, false, 2.5 * k, true)
		draw_circle(Vector2(wx + 15.0 * k, y0 - 173.0 * k), 30.0 * k, Color(1, 0.85, 0.4, 0.06 + 0.03 * sin(t * 2.0 + wi)), true, -1.0, true)
	var roof := PackedVector2Array([Vector2(hx - 24.0 * k, y0 - 200.0 * k), Vector2(hx + 30.0 * k, y0 - 252.0 * k), Vector2(hx + 230.0 * k, y0 - 252.0 * k), Vector2(hx + 284.0 * k, y0 - 200.0 * k)])
	draw_colored_polygon(roof, Color("7a3e1d"))
	for j in 3:
		var ry := y0 - (240.0 - j * 14.0) * k
		draw_line(Vector2(hx + (18.0 - j * 12.0) * k, ry), Vector2(hx + (242.0 + j * 12.0) * k, ry), Color("5e2e14"), 2.0 * k, true)
	var rl := roof.duplicate()
	rl.append(roof[0])
	draw_polyline(rl, o, 4.0 * k, true)
	# porta aberta + rampa até ao chão
	var dx := x0 - 175.0 * k
	var door := Rect2(dx, y0 - 108.0 * k, 52.0 * k, 78.0 * k)
	draw_rect(door, Color("1a0e05"))
	draw_circle(door.get_center(), 60.0 * k, Color(1, 0.8, 0.4, 0.10 + 0.04 * sin(t * 3.0)), true, -1.0, true)
	draw_rect(door, o, false, 3.0 * k, true)
	var ramp := PackedVector2Array([Vector2(dx, y0 - 30.0 * k), Vector2(dx + 52.0 * k, y0 - 30.0 * k), Vector2(dx - 10.0 * k, base.y + 4.0 * k), Vector2(dx - 70.0 * k, base.y + 4.0 * k)])
	draw_colored_polygon(ramp, Color("b07a40"))
	var rpl := ramp.duplicate()
	rpl.append(ramp[0])
	draw_polyline(rpl, o, 3.0 * k, true)
	for j in range(1, 5):
		var u := j / 5.0
		draw_line(Vector2(lerpf(dx, dx - 70.0 * k, u), lerpf(y0 - 30.0 * k, base.y + 4.0 * k, u)), Vector2(lerpf(dx + 52.0 * k, dx - 10.0 * k, u), lerpf(y0 - 30.0 * k, base.y + 4.0 * k, u)), Color("7a4a24"), 2.0 * k, true)
