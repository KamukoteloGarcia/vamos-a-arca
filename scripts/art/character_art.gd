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
# NOÉ (igual à ilustração oficial: cabelo e barba brancos, túnica creme,
#      manto vermelho, cinto de corda, cajado com curva)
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
	if spr != null and opts.has("anim"):
		# estado vindo do NoeAnimator (níveis): animação + frame + inclinação
		var an: String = opts["anim"]
		var tex := ActorFrames.frame_frac(spr, an, float(opts["f"])) if opts.has("f") else ActorFrames.frame_at(spr, an, int(opts.get("idx", 0)))
		var lean: float = opts.get("lean", 0.0)
		var br := 1.0 + sin(t * (1.4 if an == "sleep" else 2.2)) * (0.022 if an == "sleep" else 0.01)
		var mod2: Color = opts.get("mod", Color.WHITE)
		ActorFrames.draw(ci, xf * Transform2D(lean, Vector2(1.0, br), 0.0, Vector2.ZERO), h, tex, mod2)
		if an == "sleep":
			_zzz(ci, xf, h, t, mod2.a)
		return
	if spr != null:
		var moving: bool = opts.get("moving", false)
		var sleeping: bool = opts.get("sleep", false)
		var anim := "idle"
		if opts.get("cheer", false) or opts.get("wave", false):
			anim = "celeb"
		elif float(opts.get("air", 0.0)) > 0.0:
			anim = "jump"
		elif opts.get("carry", false):
			anim = "carry" if moving and spr.has("carry") else ("carry_idle" if spr.has("carry_idle") else "celeb")
		elif moving:
			anim = "walk" if spr.has("walk") else "run"
		elif sleeping and spr.has("sleep"):
			anim = "sleep"
		elif spr.has("blink") and fmod(t + 0.37, 3.7) < 0.14:
			anim = "blink"
		# movimento extra por transformação (à volta dos pés)
		var w: float = opts.get("walk", t * 11.0)
		var ax := Transform2D(0.0, Vector2(1.0, 1.0 + sin(t * 2.2) * 0.012), 0.0, Vector2.ZERO)  # respirar
		match anim:
			"run", "walk", "carry":
				# corpo inclinado para a frente, na direção em que anda (o flip do xf trata da esquerda)
				var lean: float = opts.get("lean", 0.10)
				ax = Transform2D(lean + sin(w) * 0.02, Vector2.ONE, 0.0, Vector2(0, 0 if spr.has("run") else -absf(sin(w)) * 6.0))
			"jump":
				var st := clampf(-float(opts.get("vy", 0.0)) / 900.0, -1.0, 1.0)
				ax = Transform2D(0.05 * st, Vector2(1.0 - st * 0.05, 1.0 + st * 0.07), 0.0, Vector2.ZERO)
			"celeb":
				var hp := absf(sin(t * 6.0))
				ax = Transform2D(sin(t * 6.0) * 0.04, Vector2(1.0 - hp * 0.02, 1.0 + hp * 0.03), 0.0, Vector2(0, -hp * 10.0))
			"sleep":
				ax = Transform2D(sin(t * 0.9) * 0.015, Vector2(1.0 + sin(t * 1.4) * 0.012, 1.0 + sin(t * 1.4) * 0.025), 0.0, Vector2.ZERO)
		var mod: Color = opts.get("mod", Color.WHITE)
		ActorFrames.draw(ci, xf * ax, h, ActorFrames.frame(spr, anim, t, float(opts.get("vy", 0.0))), mod)
		if anim == "sleep":
			_zzz(ci, xf, h, t, mod.a)
		return
	_begin(ci, xf, h, 100.0, opts.get("mod", Color.WHITE))
	var moving: bool = opts.get("moving", false)
	var air: float = opts.get("air", 0.0)
	var carry: bool = opts.get("carry", false) or opts.get("cheer", false)
	var waving: bool = opts.get("wave", false)
	var w: float = opts.get("walk", 0.0)
	var mv := 1.0 if moving and air == 0.0 else 0.0
	var sw := sin(w) * mv
	var bob := absf(sin(w)) * 2.0 * mv
	var br := sin(t * 2.2) * 0.6 * (1.0 - mv)
	var up := Vector2(0, -bob + br)
	var blink: bool = opts.get("blink", fmod(t + 0.37, 3.7) < 0.12)

	# paleta da ilustração oficial
	var skin := Color("f4b78f")
	var skin_d := Color("dc9672")
	var nose := Color("f08f78")
	var white := Color("f7f5f0")
	var white_d := Color("d9d3c8")
	var cream := Color("f4e4c3")
	var cream_d := Color("dcc59b")
	var red := Color("d1372b")
	var red_d := Color("a3271e")
	var red_l := Color("e8584a")
	var rope := Color("c99858")
	var wood := Color("8b5a2b")
	var sandal := Color("8a5228")
	var hs := sw * 2.4

	# ---- manto vermelho (parte de trás, ondula) ----
	var ms := sin(t * 2.6 + w) * 1.2 - sw * 2.0
	_poly(PackedVector2Array([
		Vector2(-12, -70) + up, Vector2(2, -71) + up, Vector2(-2, -40) + up,
		Vector2(-10 + ms, -7), Vector2(-24 + ms, -7), Vector2(-19, -45) + up]), red_d)

	# ---- braço de trás ----
	var sh_b := Vector2(-4, -63) + up
	if carry:
		var hb := Vector2(-6, -104) + up
		_limb(sh_b, sh_b.lerp(hb, 0.5) + Vector2(-5, 0), 5.4, red_d)
		_limb(sh_b.lerp(hb, 0.5) + Vector2(-5, 0), hb, 5.0, red_d)
		_circ(hb, 3.8, skin_d)
	else:
		var ab := -sw * 0.6 + (0.5 if air > 0.0 else 0.0)
		var el := sh_b + Vector2(0, 13).rotated(ab)
		var hb2 := el + Vector2(0, 12).rotated(ab - 0.55)
		_limb(sh_b, el, 5.4, red_d)
		_limb(el, hb2, 5.0, red_d)
		_circ(hb2, 3.6, skin_d)

	# ---- pés (sandálias por baixo da túnica) ----
	var fa := Vector2(4 + sw * 9.0, -2 - maxf(0.0, sin(w)) * 3.0 * mv)
	var fb := Vector2(-4 - sw * 9.0, -2 - maxf(0.0, -sin(w)) * 3.0 * mv)
	if air > 0.0:
		fa = Vector2(8, -8)
		fb = Vector2(-6, -4)
	_limb(Vector2(-3, -12) + up * 0.5, fb, 3.4, skin_d)
	_ell(fb + Vector2(3.5, 0.5), 7.0, 2.8, sandal)
	_limb(Vector2(3, -12) + up * 0.5, fa, 3.4, skin)
	_ell(fa + Vector2(3.5, 0.5), 7.0, 2.8, Color("9c5f2e"))

	# ---- corpo: manto vermelho + túnica creme à frente ----
	_poly(PackedVector2Array([
		Vector2(-14, -69) + up, Vector2(8, -69) + up, Vector2(10 + hs, -8),
		Vector2(-19 + hs, -8), Vector2(-17, -48) + up]), red)
	_ci.draw_colored_polygon(PackedVector2Array([
		Vector2(-10, -64) + up, Vector2(-4, -64) + up, Vector2(-8 + hs, -10), Vector2(-15 + hs, -10)]), _c(red_l))
	_poly(PackedVector2Array([
		Vector2(2, -68) + up, Vector2(11, -67) + up, Vector2(14.5, -52) + up,
		Vector2(16 + hs, -7), Vector2(5 + hs, -7)]), cream)
	_line(Vector2(9, -40) + up, Vector2(12 + hs, -9), cream_d, 1.6)
	_line(Vector2(6, -38) + up, Vector2(8 + hs, -9), cream_d, 1.4)
	_line(Vector2(2.5, -67) + up, Vector2(5.5 + hs, -8), red_l, 2.4)
	# cinto de corda com nó e borlas
	_poly(PackedVector2Array([Vector2(-17, -46) + up, Vector2(14.5, -46) + up, Vector2(15, -41.5) + up, Vector2(-17.5, -41.5) + up]), rope, true, 1.4)
	for k in 4:
		_line(Vector2(-14 + k * 7.5, -46) + up, Vector2(-11 + k * 7.5, -41.5) + up, Color("a87a40"), 1.2)
	var tz := sin(t * 3.0 + w) * 1.2 + sw * 1.5
	_circ(Vector2(12, -43.5) + up, 2.6, rope)
	_line(Vector2(12, -42) + up, Vector2(13 + tz, -26) + up, rope, 2.4)
	_line(Vector2(11, -42) + up, Vector2(9.5 + tz, -29) + up, rope, 2.2)
	_ell(Vector2(13 + tz, -24) + up, 2.4, 3.4, Color("b5844a"))
	_ell(Vector2(9.5 + tz, -27) + up, 2.2, 3.2, Color("b5844a"))

	# ---- cabeça ----
	var hc := Vector2(4, -81) + up
	var hsw := sin(t * 1.8 + w * 0.5) * 0.8
	# cabelo branco volumoso (atrás e em cima)
	for c in [[Vector2(-9, -4), 9.0], [Vector2(-6, -11), 9.0], [Vector2(1, -14), 8.0], [Vector2(8, -12), 6.0], [Vector2(-12, 4), 8.0], [Vector2(-10, 11), 7.0]]:
		_circ(hc + c[0] + Vector2(hsw * 0.5, 0), c[1], white)
	_circ(hc, 12.0, skin)
	_circ(hc + Vector2(-6.5, 1), 3.2, skin_d)  # orelha
	# mechas brancas por cima da testa
	_poly(PackedVector2Array([hc + Vector2(-8, -9), hc + Vector2(2, -13), hc + Vector2(10, -10), hc + Vector2(4, -8), hc + Vector2(-3, -7)]), white, true, 1.6)
	# olho grande
	if blink:
		_ci.draw_arc(hc + Vector2(6, -2), 2.6, 0.2, PI - 0.2, 8, _c(OUTLINE), 1.8, true)
	else:
		_ell(hc + Vector2(6, -2.5), 2.8, 3.4, Color.WHITE)
		_ci.draw_circle(hc + Vector2(7, -2.2), 1.8, _c(Color("3a2414")), true, -1.0, true)
		_ci.draw_circle(hc + Vector2(7.6, -3), 0.6, _c(Color.WHITE), true, -1.0, true)
	# sobrancelha branca grossa
	_poly(PackedVector2Array([hc + Vector2(2, -6.5), hc + Vector2(6, -9.5), hc + Vector2(10.5, -8), hc + Vector2(6.5, -6.6)]), white, true, 1.4)
	_ci.draw_circle(hc + Vector2(3, 4), 2.6, _c(Color(1, 0.45, 0.45, 0.35)), true, -1.0, true)
	# barba grande (balança) + bigode + nariz
	var bs := sin(t * 2.0 + w * 0.5) * 1.3 + sw * 0.8
	_poly(PackedVector2Array([
		hc + Vector2(11, 2), hc + Vector2(13, 9), hc + Vector2(11, 18), hc + Vector2(7 + bs, 28),
		hc + Vector2(4 + bs, 31), hc + Vector2(0, 25), hc + Vector2(-5, 17), hc + Vector2(-7, 7), hc + Vector2(-4, 3)]), white)
	for k in 3:
		_line(hc + Vector2(-1 + k * 4.0, 11), hc + Vector2(0 + k * 3.5 + bs * 0.7, 24 - k * 2.0), white_d, 1.3)
	_ell(hc + Vector2(8.5, 4.6), 5.0, 2.4, white, true, -0.1)
	_ell(hc + Vector2(12.5, 7), 2.4, 1.4, Color("8f2a1f"), false)  # sorriso
	_circ(hc + Vector2(13, 1.5), 3.6, nose)
	_ci.draw_circle(hc + Vector2(13.8, 0.4), 1.1, _c(Color(1, 1, 1, 0.6)), true, -1.0, true)

	# ---- braço da frente (+ cajado / aceno / carregar) ----
	var sh_f := Vector2(4, -63) + up
	if carry:
		var hf := Vector2(10, -104) + up
		var elf := sh_f.lerp(hf, 0.5) + Vector2(6, 0)
		_limb(sh_f, elf, 5.6, red)
		_limb(elf, hf, 5.2, red)
		_circ(hf, 4.0, skin)
	elif waving:
		var wa := sin(t * 9.0) * 0.35
		var elw := sh_f + Vector2(11, -4)
		var hw := elw + Vector2(2, -14).rotated(wa)
		_limb(sh_f, elw, 5.6, red)
		_limb(elw, hw, 5.2, red)
		_ell(hw, 4.4, 5.2, skin)
	else:
		var hand := Vector2(15 + sw * 4.0, -45) + up
		if air > 0.0:
			hand += Vector2(3, -8)
		var top := hand + Vector2(3, -58)
		var bot := hand + Vector2(-1.5, 44 + bob)
		_limb(bot, top, 2.4, wood)
		_ci.draw_arc(top + Vector2(-5.5, 0), 5.5, -0.1, -PI - 1.2, 14, _c(OUTLINE), 7.4, true)
		_ci.draw_arc(top + Vector2(-5.5, 0), 5.5, -0.1, -PI - 1.2, 14, _c(wood), 4.6, true)
		var elb := sh_f.lerp(hand, 0.5) + Vector2(-3, 2)
		_limb(sh_f, elb, 5.6, red)
		_limb(elb, hand, 5.2, red)
		_ell(hand + Vector2(-1.5, 0), 4.6, 3.0, red_l, true)  # punho da manga
		_circ(hand, 4.0, skin)

static func _zzz(ci: CanvasItem, xf: Transform2D, h: float, t: float, alpha: float) -> void:
	var s := h / ActorFrames.BODY_H
	var head := Vector2((180.0 - ActorFrames.FRAME_W * 0.5) * s, (40.0 - ActorFrames.FOOT_Y) * s)
	var base := xf * head
	var k := absf(xf.get_scale().y)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	var f := UiKit.font(900)
	for i in 3:
		var u := fposmod(t * 0.45 + i / 3.0, 1.0)
		var p := base + Vector2(10.0 + u * 26.0 + sin(t * 2.0 + i) * 4.0, -u * 46.0) * k
		var fs := int((12.0 + u * 12.0) * k)
		var a := sin(u * PI) * alpha
		ci.draw_string_outline(f, p, "Z", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, maxi(2, fs / 4), Color(0.1, 0.15, 0.35, a))
		ci.draw_string(f, p, "Z", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, a))

# Posição da palma do Noé a carregar (em relação aos pés). Sem sprites: por cima da cabeça.
static func noe_palm(h: float) -> Vector2:
	var spr = ActorFrames.noe()
	if spr != null and spr.has("carry"):
		return ActorFrames.palm_offset(h)
	if spr != null:
		return Vector2(h * 0.04, -h * 0.97)  # arte nova: o animal vai por cima da cabeça
	return Vector2(0, -h + 4.0)

# =====================================================================
# PESSOA QUE ZOMBA (inimigo)
# look: índice em LOOKS. opts: walk, moving, laugh (0..1), mod
# =====================================================================
static func draw_person(ci: CanvasItem, xf: Transform2D, h: float, t: float, look_i: int, opts := {}) -> void:
	# Se existirem sprites ilustrados dos zombadores, usa-os.
	var spr = ActorFrames.person(look_i)
	if spr != null:
		var ph: float = opts.get("ph", 0.0)
		var anim := "walk" if opts.get("moving", false) and spr.has("walk") else ("laugh" if spr.has("laugh") else "idle")
		# a rir: o corpo treme, salta e balança (gargalhada)
		var sh := absf(sin(t * 13.0 + ph))
		# inclina-se para trás a gargalhar (o braço aberto aponta para o Noé)
		var lx := Transform2D(0.07 + sin(t * 9.0 + ph) * 0.05, Vector2(1.0 + sh * 0.02, 1.0 - sh * 0.035), 0.0, Vector2(sin(t * 26.0 + ph) * 1.2, -sh * 4.0))
		ActorFrames.draw(ci, xf * lx, h, ActorFrames.frame(spr, anim, t + ph), opts.get("mod", Color.WHITE))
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
	var hc := neck + Vector2(1.5, -12.5).rotated(tilt)
	var R := func(v: Vector2) -> Vector2: return hc + v.rotated(tilt)
	if style == 2:  # lenço na cabeça (parte de trás)
		_poly(PackedVector2Array([R.call(Vector2(8, -6)), R.call(Vector2(2, -13)), R.call(Vector2(-9, -11)),
			R.call(Vector2(-14, 0)), R.call(Vector2(-16, 16)), R.call(Vector2(-6, 14)), R.call(Vector2(-4, 2))]), trim.darkened(0.1))
	_circ(hc, 12.0, skin)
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
	_circ(R.call(Vector2(12.2, 0.8)), 3.6, skin.lerp(Color("f08f78"), 0.55))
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
