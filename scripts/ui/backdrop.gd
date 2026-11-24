class_name Backdrop
extends Control
# =====================================================================
# Fundo ilustrado partilhado pelas telas (níveis, opções): a ilustração
# do menu desfocada, com zoom lento, luz suave e brilhos a flutuar.
# =====================================================================

@export var dim := 0.25

var tex: Texture2D
var t := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	tex = load("res://assets/banners/splash_bg.jpg")

func _process(delta: float) -> void:
	t += delta
	queue_redraw()

func _draw() -> void:
	var W := size.x
	var H := size.y
	var ts := tex.get_size()
	var s := maxf(W / ts.x, H / ts.y) * (1.05 + sin(t * 0.25) * 0.02)
	var bsz := ts * s
	draw_texture_rect(tex, Rect2((Vector2(W, H) - bsz) * 0.5, bsz), false)
	var a := Color(0.04, 0.10, 0.30, dim)
	var b := Color(0.12, 0.06, 0.02, dim + 0.15)
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(W, 0), Vector2(W, H), Vector2(0, H)]), PackedColorArray([a, a, b, b]))
	var c := Vector2(W * 0.5, -H * 0.2)
	for i in 12:
		var ang := PI * 0.5 + sin(t * 0.2) * 0.15 + (i - 5.5) * 0.11
		draw_colored_polygon(PackedVector2Array([c, c + Vector2(cos(ang - 0.03), sin(ang - 0.03)) * H * 1.6, c + Vector2(cos(ang + 0.03), sin(ang + 0.03)) * H * 1.6]), Color(1, 0.95, 0.7, 0.05))
	for i in 24:
		var px := fposmod(sin(i * 12.9898) * 43758.5453, 1.0) * W
		var py := fposmod(fposmod(sin(i * 7.31) * 9241.13, 1.0) * H - t * (14.0 + i), H)
		draw_circle(Vector2(px, py), 2.4, Color(1, 0.97, 0.75, 0.3 + 0.3 * sin(t * 3.0 + i)), true, -1.0, true)
