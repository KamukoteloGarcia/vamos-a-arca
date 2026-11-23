class_name CharacterArt
extends RefCounted
# =====================================================================
# Personagens vetoriais animados (desenhados por código, sem imagens).
#  - draw_noe(): Noé (idoso, barba branca, túnica azul, manto e cajado)
#  - draw_person(): zombadores com vários visuais (roupa, pele, cabelo)
#
# Convenções: origem = PÉS, "para cima" = y negativo, personagem olha
# para +x. Para virar, passa um Transform2D com escala x negativa.
# As funções NÃO repõem a transformação: quem chama deve fazê-lo.
# =====================================================================

const OUTLINE := Color("2a1a10")

static var _ci: CanvasItem
static var _mod := Color.WHITE

# Visuais dos zombadores (o índice escolhe um)
const LOOKS := [
	{"skin": Color("e0a878"), "tunic": Color("c0392b"), "trim": Color("f1c40f"), "legs": Color("3b2f4a"), "hair": Color("3a2414"), "style": 0},
	{"skin": Color("a86b45"), "tunic": Color("2e86c1"), "trim": Color("ecf0f1"), "legs": Color("4a3a2a"), "hair": Color("1c120c"), "style": 1},
	{"skin": Color("f0c49a"), "tunic": Color("8e44ad"), "trim": Color("f5cba7"), "legs": Color("5b3a1e"), "hair": Color("7b4a1e"), "style": 2},
	{"skin": Color("c98c5e"), "tunic": Color("d68910"), "trim": Color("6e2c00"), "legs": Color("2c3e50"), "hair": Color("8a8a8a"), "style": 3},
	{"skin": Color("8d5a3b"), "tunic": Color("16a085"), "trim": Color("f9e79f"), "legs": Color("3b2f2a"), "hair": Color("120c08"), "style": 2},
]

# ---------------------------------------------------------------------
# primitivas
# ---------------------------------------------------------------------
static func _c(c: Color) -> Color:
	return Color(c.r * _mod.r, c.g * _mod.g, c.b * _mod.b, c.a * _mod.a)

static func _poly(pts: PackedVector2Array, fill: Color, outline := true, w := 2.2) -> void:
	_ci.draw_colored_polygon(pts, _c(fill))
	if outline:
		var p2 := pts.duplicate()
		p2.append(pts[0])
		_ci.draw_polyline(p2, _c(OUTLINE), w, true)

static func _circ(p: Vector2, r: float, fill: Color, outline := true) -> void:
	if outline:
		_ci.draw_circle(p, r + 1.3, _c(OUTLINE), true, -1.0, true)
	_ci.draw_circle(p, r, _c(fill), true, -1.0, true)

static func _ell(c: Vector2, rx: float, ry: float, fill: Color, outline := true, rot := 0.0) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var a := i / 20.0 * TAU
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
	_poly(pts, fill, outline, 2.0)

# membro (braço/perna): cápsula com contorno
static func _limb(a: Vector2, b: Vector2, r: float, fill: Color) -> void:
	var o := _c(OUTLINE)
	_ci.draw_line(a, b, o, r * 2.0 + 2.6, true)
	_ci.draw_circle(a, r + 1.3, o, true, -1.0, true)
	_ci.draw_circle(b, r + 1.3, o, true, -1.0, true)
	var f := _c(fill)
	_ci.draw_line(a, b, f, r * 2.0, true)
	_ci.draw_circle(a, r, f, true, -1.0, true)
	_ci.draw_circle(b, r, f, true, -1.0, true)

static func _line(a: Vector2, b: Vector2, col: Color, w: float) -> void:
	_ci.draw_line(a, b, _c(col), w, true)

static func _begin(ci: CanvasItem, xf: Transform2D, h: float, base_h: float, mod: Color) -> void:
	_ci = ci
	_mod = mod
	var s := h / base_h
	ci.draw_set_transform_matrix(xf * Transform2D(0.0, Vector2(s, s), 0.0, Vector2.ZERO))

# =====================================================================
# NOÉ
# opts:
#   walk (float)   fase da caminhada (ex.: t * 11)
#   moving (bool)  está a andar
#   air (float)    0 = no chão; >0 = no ar (pose de salto)
#   carry (bool)   braços no ar (a carregar um animal)
#   cheer (bool)   comemoração (braços no ar, sem cajado)
#   wave (bool)    acena com a mão
#   blink (bool)   olhos fechados
#   mod (Color)    tinta/transparência
# =====================================================================
static func draw_noe(ci: CanvasItem, xf: Transform2D, h: float, t: float, opts := {}) -> void:
	# Se existirem sprites ilustrados do Noé (formato Valente), usa-os.
	var spr = ActorFrames.noe()
	if spr != null:
		var anim := "idle"
		if opts.get("carry", false) or opts.get("cheer", false) or opts.get("wave", false):
			anim = "celeb"
		elif float(opts.get("air", 0.0)) > 0.0:
			anim = "jump"
		elif opts.get("moving", false):
			anim = "run"
		ActorFrames.draw(ci, xf, h, ActorFrames.frame(spr, anim, t, float(opts.get("vy", 0.0))), opts.get("mod", Color.WHITE))
		return
	_begin(ci, xf, h, 100.0, opts.get("mod", Color.WHITE))
	var moving: bool = opts.get("moving", false)
	var air: float = opts.get("air", 0.0)
	var carry: bool = opts.get("carry", false) or opts.get("cheer", false)
	var waving: bool = opts.get("wave", false)
	var w: float = opts.get("walk", 0.0)
	var mv := 1.0 if moving and air == 0.0 else 0.0
	var sw := sin(w) * mv
	var bob := absf(sin(w)) * 2.2 * mv
	var br := sin(t * 2.2) * 0.7 * (1.0 - mv)
	var up := Vector2(0, -bob + br)
	var blink: bool = opts.get("blink", fmod(t + 0.37, 3.7) < 0.12)

	var robe := Color("2f5f93")
	var robe_d := Color("244a73")
	var robe_l := Color("3c75b0")
	var skin := Color("ecb68b")
	var skin_d := Color("c98e66")
	var mantle := Color("a8432f")
	var gold := Color("e8b84a")
	var beard := Color("f4f1ea")
	var wood := Color("8b5a2b")

	# ---- pernas (por baixo da túnica) ----
	var hip := Vector2(0, -34) + up
	var la := sw * 0.55
	var lb := -sw * 0.55
	if air > 0.0:
		la = 0.55
		lb = -0.35
	var fa := hip + Vector2(sin(la), cos(la)) * 33.0
	var fb := hip + Vector2(sin(lb), cos(lb)) * 33.0
	if air > 0.0:
		fa.y -= 4.0
	_limb(hip + Vector2(-2, 0), fb, 4.2, skin_d)
	_ell(fb + Vector2(3.5, -1.5), 7.0, 3.0, Color("5b3418"))
	_limb(hip + Vector2(2, 0), fa, 4.2, skin)
	_ell(fa + Vector2(3.5, -1.5), 7.0, 3.0, Color("6e4320"))

	# ---- braço de trás ----
	var sh_b := Vector2(-3, -64) + up
	if carry:
		var hb := Vector2(-6, -104) + up
		_limb(sh_b, sh_b.lerp(hb, 0.5) + Vector2(-5, 0), 5.0, robe_d)
		_limb(sh_b.lerp(hb, 0.5) + Vector2(-5, 0), hb, 4.6, robe_d)
		_circ(hb, 3.6, skin_d)
	else:
		var ab := -sw * 0.6 + (0.5 if air > 0.0 else 0.0)
		var el := sh_b + Vector2(0, 14).rotated(ab)
		var hb2 := el + Vector2(0, 13).rotated(ab - 0.55)
		_limb(sh_b, el, 5.0, robe_d)
		_limb(el, hb2, 4.6, robe_d)
		_circ(hb2, 3.5, skin_d)

	# ---- túnica ----
	var hs := sw * 2.6
	_poly(PackedVector2Array([
		Vector2(-13, -68) + up, Vector2(11, -68) + up, Vector2(14.5, -55) + up,
		Vector2(17 + hs, -13), Vector2(-18 + hs, -13), Vector2(-15.5, -50) + up]), robe)
	_ci.draw_colored_polygon(PackedVector2Array([
		Vector2(2, -66) + up, Vector2(10.5, -66) + up, Vector2(13.6, -55) + up,
		Vector2(15.6 + hs, -14.5), Vector2(5 + hs, -14.5)]), _c(robe_l))
	_line(Vector2(6, -64) + up, Vector2(9 + hs, -15), gold, 2.2)
	_line(Vector2(-17.2 + hs, -15.5), Vector2(16.2 + hs, -15.5), gold, 3.0)
	# faixa (cinto) com a ponta a balançar
	_poly(PackedVector2Array([Vector2(-15.8, -47) + up, Vector2(14.8, -47) + up, Vector2(15.2, -41) + up, Vector2(-16.2, -41) + up]), gold, true, 1.6)
	_line(Vector2(9, -42) + up, Vector2(11 + sw * 2.5, -29) + up, Color("c7861c"), 3.0)

	# ---- manto sobre o ombro (ondula) ----
	var ms := sin(t * 3.0 + w) * 1.5 - sw * 2.0
	_poly(PackedVector2Array([
		Vector2(-14, -70) + up, Vector2(1, -71) + up, Vector2(-4, -60) + up,
		Vector2(-16 + ms, -30) + up, Vector2(-21 + ms, -33) + up, Vector2(-18, -55) + up]), mantle)
	_line(Vector2(-2, -66) + up, Vector2(-18 + ms, -32) + up, Color("7e2f21"), 1.6)

	# ---- cabeça ----
	var hc := Vector2(3, -80) + up
	# capuz (parte de trás)
	_poly(PackedVector2Array([
		hc + Vector2(9, -3), hc + Vector2(10, -9), hc + Vector2(2, -14.5), hc + Vector2(-9, -12),
		hc + Vector2(-15, -4), hc + Vector2(-17, 10), hc + Vector2(-20, 18), hc + Vector2(-10, 15),
		hc + Vector2(-7, 4), hc + Vector2(-3, -2)]), Color("efe0bd"))
	_circ(hc, 10.2, skin)
	# rosto
	_circ(hc + Vector2(10.5, 2), 2.6, skin_d, false)
	_ci.draw_circle(hc + Vector2(4.5, 4), 2.3, _c(Color(1, 0.45, 0.45, 0.3)), true, -1.0, true)
	if blink:
		_line(hc + Vector2(3.6, -1), hc + Vector2(7.2, -1), OUTLINE, 1.6)
	else:
		_ci.draw_circle(hc + Vector2(5.5, -1.2), 1.5, _c(OUTLINE), true, -1.0, true)
		_ci.draw_circle(hc + Vector2(5.9, -1.7), 0.5, _c(Color.WHITE), true, -1.0, true)
	_line(hc + Vector2(2.6, -4.8), hc + Vector2(8.2, -4.2), beard, 2.4)
	# barba longa (balança)
	var bs := sin(t * 2.0 + w * 0.5) * 1.3 + sw * 0.8
	_poly(PackedVector2Array([
		hc + Vector2(9.5, 3), hc + Vector2(10.5, 9), hc + Vector2(8.5, 18), hc + Vector2(4 + bs, 27),
		hc + Vector2(-0.5, 21), hc + Vector2(-5, 13), hc + Vector2(-6, 4), hc + Vector2(-1, 5.5)]), beard)
	_line(hc + Vector2(3, 10), hc + Vector2(2.5 + bs * 0.7, 21), Color("d6d0c4"), 1.4)
	_line(hc + Vector2(6.5, 9), hc + Vector2(6 + bs * 0.8, 18), Color("d6d0c4"), 1.2)
	_ell(hc + Vector2(8.6, 4.4), 4.2, 1.9, beard, true, -0.15)
	# faixa da cabeça
	_line(hc + Vector2(-6, -10.5), hc + Vector2(10.4, -5.4), Color("8a5a2a"), 3.0)
	_line(hc + Vector2(-13, -6), hc + Vector2(-16 + bs, 4), Color("8a5a2a"), 2.0)

	# ---- braço da frente (+ cajado / aceno / carregar) ----
	var sh_f := Vector2(3, -63) + up
	if carry:
		var hf := Vector2(10, -104) + up
		var elf := sh_f.lerp(hf, 0.5) + Vector2(6, 0)
		_limb(sh_f, elf, 5.2, robe)
		_limb(elf, hf, 4.8, robe)
		_circ(hf, 3.8, skin)
	elif waving:
		var wa := sin(t * 9.0) * 0.35
		var elw := sh_f + Vector2(10, -6)
		var hw := elw + Vector2(0, -15).rotated(wa)
		_limb(sh_f, elw, 5.2, robe)
		_limb(elw, hw, 4.8, robe)
		_circ(hw, 4.2, skin)
	else:
		var hand := Vector2(14 + sw * 4.0, -44) + up
		if air > 0.0:
			hand += Vector2(3, -8)
		var top := hand + Vector2(2.5, -54)
		var bot := hand + Vector2(-1.5, 43 + bob)
		_limb(bot, top, 2.0, wood)
		_ci.draw_arc(top + Vector2(-4.6, 0), 4.6, -0.15, -PI - 1.0, 12, _c(OUTLINE), 6.2, true)
		_ci.draw_arc(top + Vector2(-4.6, 0), 4.6, -0.15, -PI - 1.0, 12, _c(wood), 3.6, true)
		var elb := sh_f.lerp(hand, 0.5) + Vector2(-3, 2)
		_limb(sh_f, elb, 5.2, robe)
		_limb(elb, hand, 4.8, robe)
		_circ(hand, 3.9, skin)

# =====================================================================
# PESSOA QUE ZOMBA (inimigo)
# look: índice em LOOKS. opts: walk, moving, laugh (0..1), mod
# =====================================================================
static func draw_person(ci: CanvasItem, xf: Transform2D, h: float, t: float, look_i: int, opts := {}) -> void:
	# Se existirem sprites ilustrados dos zombadores, usa-os.
	var spr = ActorFrames.person(look_i)
	if spr != null:
		var anim := "laugh" if spr.has("laugh") else ("run" if opts.get("moving", false) else "idle")
		ActorFrames.draw(ci, xf, h, ActorFrames.frame(spr, anim, t + float(opts.get("ph", 0.0))), opts.get("mod", Color.WHITE))
		return
	_begin(ci, xf, h, 100.0, opts.get("mod", Color.WHITE))
	var L: Dictionary = LOOKS[posmod(look_i, LOOKS.size())]
	var style: int = L["style"]
	var moving: bool = opts.get("moving", false)
	var w: float = opts.get("walk", 0.0)
	var laugh: float = opts.get("laugh", 1.0)
	var ph: float = opts.get("ph", 0.0)
	var mv := 1.0 if moving else 0.0
	var sw := sin(w) * mv
	var shake := sin(t * 24.0 + ph) * 1.3 * laugh
	var up := Vector2(0, -absf(sin(w)) * 2.0 * mv + shake)
	var skin: Color = L["skin"]
	var skin_d: Color = skin.darkened(0.18)
	var tunic: Color = L["tunic"]
	var trim: Color = L["trim"]
	var legs: Color = L["legs"]
	var hair: Color = L["hair"]
	var dress := style == 2
	var hem_y := -12.0 if dress else -32.0

	# ---- pernas + botas ----
	var hip := Vector2(0, -36) + up
	var la := sw * 0.6
	var lb := -sw * 0.6
	var fa := hip + Vector2(sin(la) * 34.0, cos(la) * 34.0)
	var fb := hip + Vector2(sin(lb) * 34.0, cos(lb) * 34.0)
	_limb(hip + Vector2(-2, 0), fb, 4.4, legs.darkened(0.2))
	_ell(fb + Vector2(3.5, -2), 7.0, 3.4, Color("3a2414"))
	_limb(hip + Vector2(2, 0), fa, 4.4, legs)
	_ell(fa + Vector2(3.5, -2), 7.0, 3.4, Color("4a2e18"))

	# ---- braço de trás: mão na barriga (a rir) ----
	var sh_b := Vector2(-4, -64) + up
	var belly := Vector2(7, -44) + up
	_limb(sh_b, Vector2(-6, -50) + up, 4.8, tunic.darkened(0.22))
	_limb(Vector2(-6, -50) + up, belly, 4.4, tunic.darkened(0.22))
	_circ(belly, 3.4, skin_d)

	# ---- corpo (túnica / vestido) ----
	var hs := sw * 2.0
	_poly(PackedVector2Array([
		Vector2(-12, -69) + up, Vector2(11, -69) + up, Vector2(14, -50) + up,
		Vector2(15 + hs, hem_y), Vector2(-16 + hs, hem_y), Vector2(-14, -50) + up]), tunic)
	_line(Vector2(-14.5 + hs, hem_y - 2.5), Vector2(13.8 + hs, hem_y - 2.5), trim, 3.0)
	_line(Vector2(2, -68) + up, Vector2(4, -58) + up, trim, 2.4)
	_poly(PackedVector2Array([Vector2(-14.6, -47) + up, Vector2(13.8, -47) + up, Vector2(14.2, -42.5) + up, Vector2(-15, -42.5) + up]), Color("4a2e18"), true, 1.4)
	_ell(Vector2(-9, -40) + up, 3.6, 4.4, Color("7a4a24"), true)

	# ---- cabeça (inclina para trás ao rir) ----
	var tilt := -0.18 - absf(sin(t * 3.0 + ph)) * 0.14 * laugh
	var neck := Vector2(1, -70) + up
	var hc := neck + Vector2(1.5, -10.5).rotated(tilt)
	var R := func(v: Vector2) -> Vector2: return hc + v.rotated(tilt)
	if style == 2:  # lenço na cabeça (parte de trás)
		_poly(PackedVector2Array([R.call(Vector2(8, -6)), R.call(Vector2(2, -13)), R.call(Vector2(-9, -11)),
			R.call(Vector2(-14, 0)), R.call(Vector2(-16, 16)), R.call(Vector2(-6, 14)), R.call(Vector2(-4, 2))]), trim.darkened(0.1))
	_circ(hc, 10.0, skin)
	# cabelo
	match style:
		0:
			_poly(PackedVector2Array([R.call(Vector2(9, -5)), R.call(Vector2(5, -11.5)), R.call(Vector2(-4, -12)),
				R.call(Vector2(-10.5, -6)), R.call(Vector2(-10, 3)), R.call(Vector2(-5, 2)), R.call(Vector2(-3, -5))]), hair)
		1:
			for k in 6:
				var a := PI + k * 0.55
				_circ(hc + Vector2(cos(a) * 8.0 - 1.0, sin(a) * 8.0 - 1.0).rotated(tilt), 4.3, hair)
			_poly(PackedVector2Array([R.call(Vector2(-8, 3)), R.call(Vector2(-2, 9)), R.call(Vector2(6, 10.5)),
				R.call(Vector2(8, 6)), R.call(Vector2(2, 6)), R.call(Vector2(-5, 2))]), hair)
		2:
			_poly(PackedVector2Array([R.call(Vector2(9, -4)), R.call(Vector2(4, -12)), R.call(Vector2(-6, -12.5)),
				R.call(Vector2(-11, -5)), R.call(Vector2(-7, -3)), R.call(Vector2(0, -7))]), trim)
		3:
			_poly(PackedVector2Array([R.call(Vector2(-6, -2)), R.call(Vector2(-10.5, -1)), R.call(Vector2(-10, 6)), R.call(Vector2(-5, 5))]), hair)
			_ell(R.call(Vector2(6.5, 4.6)), 4.5, 1.8, hair, true, tilt)
	# olhos fechados de riso ( ^ ^ ) e boca aberta
	var e1: Vector2 = R.call(Vector2(5.5, -2))
	_ci.draw_arc(e1, 2.2, PI + 0.3, TAU - 0.3, 8, _c(OUTLINE), 1.6, true)
	_line(R.call(Vector2(3.5, -5.5)), R.call(Vector2(8, -6)), hair.darkened(0.2), 1.8)
	_circ(R.call(Vector2(10.6, 0.5)), 2.3, skin_d, false)
	var mo := 2.4 + 1.6 * absf(sin(t * 18.0 + ph)) * laugh
	_ell(R.call(Vector2(6.5, 5.5)), 3.2, mo, Color("6b1414"), true, tilt)
	_ell(R.call(Vector2(6.5, 5.5 - mo * 0.55)), 2.4, 0.9, Color.WHITE, false, tilt)
	_ci.draw_circle(R.call(Vector2(3, 3)), 2.0, _c(Color(1, 0.4, 0.4, 0.35)), true, -1.0, true)

	# ---- braço da frente: aponta para o Noé ----
	var sh_f := Vector2(3, -64) + up
	var point := sin(t * 6.0 + ph) * 1.5
	var elf := sh_f + Vector2(11, -2)
	var hand := elf + Vector2(12, -3 + point)
	_limb(sh_f, elf, 5.0, tunic)
	_limb(elf, hand, 4.4, tunic)
	_circ(hand, 3.6, skin)
	_limb(hand + Vector2(2, -1), hand + Vector2(8, -2 + point * 0.3), 1.4, skin)
