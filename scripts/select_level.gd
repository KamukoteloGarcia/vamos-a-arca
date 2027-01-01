extends Control
# =====================================================================
# Escolha de nível: MAPA VISTO DE CIMA.
# Um trilho liga os níveis (estaleiro -> floresta -> Arca no mar -> monte).
# Ao tocar num nível, o Noé caminha pelo trilho, passando pelos níveis do
# meio (do 1 ao 3 passa pelo 2), e quando chega entra nesse nível.
# Por agora todos os níveis estão abertos (Game.LOCK_LEVELS = false).
# =====================================================================

const LEVELS := [
	{"n": 1, "title": "A Construção", "path": "res://cenas/levels/level_1.tscn", "thumb": "",
	 "desc": "Constrói a Arca como Deus mandou: madeira de gofer, três andares e betume.",
	 "chips": [["star", "Génesis 6"], ["clock", "3 fases"]], "col": Color("e0a13a")},
	{"n": 2, "title": "A Floresta", "path": "res://cenas/levels/level_2.tscn", "thumb": "res://assets/banners/level1_thumb.jpg",
	 "desc": "Uma longa jornada: resgata 15 animais antes do dilúvio e foge de quem zomba de ti.",
	 "chips": [["clock", "Tempo à escolha"], ["paw", "15 animais"]], "col": Color("4caf50")},
	{"n": 3, "title": "Dentro da Arca", "path": "res://cenas/levels/level_3.tscn", "thumb": "res://assets/banners/level2_thumb.jpg",
	 "desc": "Lá fora chove sem parar. Arruma os animais por categoria: mamíferos, aves, insetos... e pelo que comem!",
	 "chips": [["clock", "3 fases"], ["paw", "Categorias"]], "col": Color("3d8fd6")},
	{"n": 4, "title": "Vai, Pomba", "path": "res://cenas/levels/level_4.tscn", "thumb": "",
	 "desc": "Procura o corvo e a pomba na Arca e ajuda a pomba a encontrar terra verde.",
	 "chips": [["star", "Génesis 8"], ["clock", "2 partes"]], "col": Color("9b6bd6")},
]

const MAP := Vector2(1166, 656)       # tamanho do mapa (coordenadas virtuais)
# pontos de controlo do trilho; os níveis estão nos índices de NODE_IDX
const CTRL := [Vector2(165, 500), Vector2(235, 455), Vector2(300, 345), Vector2(425, 300),
	Vector2(540, 270), Vector2(605, 385), Vector2(745, 395), Vector2(860, 395), Vector2(905, 300), Vector2(1010, 215)]
const NODE_IDX := [0, 3, 6, 9]
const WALK_SPEED := 230.0             # px/s no mapa
const NODE_R := 40.0
const RIVER := [Vector2(640, -20), Vector2(610, 90), Vector2(660, 190), Vector2(612, 300), Vector2(560, 370), Vector2(610, 470), Vector2(680, 560), Vector2(700, 700)]

var t := 0.0
var path := PackedVector2Array()     # trilho denso
var cum := PackedFloat32Array()      # comprimento acumulado
var node_s: Array[float] = []        # posição (comprimento) de cada nível no trilho
var noe_s := 0.0                     # onde o Noé está no trilho
var target := -1                     # nível para onde vai (índice 0..3)
var walking := false
var enter_t := -1.0                  # contagem para entrar no nível depois de chegar
var face := 1.0
var hover := -1
var sel := 0
var noe_anim := NoeAnimator.new()
var trees: Array = []                # árvores (vista de cima) {p, r, c}
var flowers: Array = []
var clouds: Array = []
var play_after := false    # entrar no nível quando o Noé chegar (só com JOGAR)
var font: Font = UiKit.font(900)
var font_b: Font = UiKit.font(800)
var bridge := {}                     # onde o trilho atravessa o rio
var passed: Array = []               # níveis do meio já "visitados" na caminhada (para o brilho)
var ping := {}                       # brilho de passagem por nível
var thumbs := {}
var animal_tex: Array = []

# interface (Controls)
var panel: PanelContainer
var p_title: Label
var p_desc: Label
var p_chips: HBoxContainer
var p_btn: Button
var p_badge: Label
var hint: Label

func _ready() -> void:
	Game.music("menu")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_path()
	_build_scenery()
	for L in LEVELS:
		if String(L["thumb"]) != "":
			thumbs[L["n"]] = load(L["thumb"])
	for sp in [0, 2, 14, 6, 7, 9, 13, 21]:
		animal_tex.append(load("res://assets/animals/%d.png" % sp))
	sel = clampi(Game.map_level, 1, LEVELS.size()) - 1
	noe_s = node_s[sel]
	_build_ui()
	_update_panel()
	var back := UiKit.icon_button("back", func(): Game.go(Game.MAIN_MENU), "orange", 64)
	back.position = Vector2(24, 20)
	add_child(back)

# ---------------------------------------------------------------- trilho
func _catmull(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, u: float) -> Vector2:
	var u2 := u * u
	var u3 := u2 * u
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * u + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * u2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * u3)

func _build_path() -> void:
	path = PackedVector2Array()
	var idx_at := {}
	for i in CTRL.size() - 1:
		var p0: Vector2 = CTRL[maxi(i - 1, 0)]
		var p1: Vector2 = CTRL[i]
		var p2: Vector2 = CTRL[i + 1]
		var p3: Vector2 = CTRL[mini(i + 2, CTRL.size() - 1)]
		idx_at[i] = path.size()
		for k in 24:
			path.append(_catmull(p0, p1, p2, p3, k / 24.0))
	idx_at[CTRL.size() - 1] = path.size()
	path.append(CTRL[CTRL.size() - 1])
	cum = PackedFloat32Array()
	var acc := 0.0
	for i in path.size():
		if i > 0:
			acc += path[i].distance_to(path[i - 1])
		cum.append(acc)
	node_s = []
	for ni in NODE_IDX:
		node_s.append(cum[idx_at[ni]])
	# ponte: onde o trilho cruza o rio
	for i in path.size() - 1:
		for j in RIVER.size() - 1:
			var hit = Geometry2D.segment_intersects_segment(path[i], path[i + 1], RIVER[j], RIVER[j + 1])
			if hit != null:
				bridge = {"p": hit, "dir": (path[i + 1] - path[i]).normalized()}

func _point_at(s: float) -> Vector2:
	s = clampf(s, 0.0, cum[cum.size() - 1])
	var lo := 0
	var hi := cum.size() - 1
	while hi - lo > 1:
		var mid := (lo + hi) / 2
		if cum[mid] <= s:
			lo = mid
		else:
			hi = mid
	var seg := maxf(0.0001, cum[hi] - cum[lo])
	return path[lo].lerp(path[hi], (s - cum[lo]) / seg)

# ---------------------------------------------------------------- cenário
func _build_scenery() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	# floresta à volta do Nível 2 e árvores soltas (sem tapar o trilho nem o mar)
	var tries := 0
	while trees.size() < 95 and tries < 3000:
		tries += 1
		var p := Vector2(rng.randf_range(20, 1140), rng.randf_range(60, 640))
		var dense := p.distance_to(Vector2(425, 300)) < 230.0
		if not dense and rng.randf() < 0.6:
			continue
		if _near_path(p, 46.0) or _in_sea(p) or _near_river(p, 30.0) or p.distance_to(Vector2(1010, 215)) < 150.0:
			continue
		if p.y < 120 and p.x > 760:
			continue
		var ok := true
		for tr in trees:
			if p.distance_to(tr["p"]) < float(tr["r"]) + 14.0:
				ok = false
				break
		if ok:
			trees.append({"p": p, "r": rng.randf_range(16, 28) * (1.1 if dense else 0.9), "c": rng.randi_range(0, 2)})
	trees.sort_custom(func(a, b): return a["p"].y < b["p"].y)
	for i in 70:
		var fp := Vector2(rng.randf_range(10, 1150), rng.randf_range(80, 650))
		if not _in_sea(fp) and not _near_path(fp, 26.0):
			flowers.append({"p": fp, "c": rng.randi_range(0, 3)})
	for i in 5:
		clouds.append(Vector3(rng.randf_range(0, 1400), rng.randf_range(40, 600), rng.randf_range(0.8, 1.5)))

func _near_path(p: Vector2, d: float) -> bool:
	for i in range(0, path.size(), 3):
		if p.distance_to(path[i]) < d:
			return true
	return false

func _near_river(p: Vector2, d: float) -> bool:
	for j in RIVER.size() - 1:
		var c := Geometry2D.get_closest_point_to_segment(p, RIVER[j], RIVER[j + 1])
		if p.distance_to(c) < d:
			return true
	return false

func _sea_poly() -> PackedVector2Array:
	var pts := PackedVector2Array([Vector2(MAP.x + 300, MAP.y + 300), Vector2(560, MAP.y + 300)])
	for k in 21:
		var x := lerpf(600.0, MAP.x + 300.0, k / 20.0)
		var y := 590.0 - (x - 600.0) * 0.12 + sin(x * 0.02) * 12.0
		if x > 980.0:
			y -= (x - 980.0) * 0.35
		pts.append(Vector2(x, y))
	return pts

func _in_sea(p: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(p, _sea_poly())

# ---------------------------------------------------------------- interface
func _build_ui() -> void:
	# título
	var plank := PanelContainer.new()
	var psb := UiKit.sb(Color("6b3f1c"), 22, Color("c8913f"), 4, 14, Vector2(0, 6))
	psb.content_margin_left = 30
	psb.content_margin_right = 30
	psb.content_margin_top = 4
	psb.content_margin_bottom = 8
	plank.add_theme_stylebox_override("panel", psb)
	plank.add_child(UiKit.label("MAPA DA AVENTURA", 34, Color("ffcf3a"), 900, 12, Color("3a1e0a")))
	plank.set_anchors_preset(Control.PRESET_CENTER_TOP)
	plank.grow_horizontal = Control.GROW_DIRECTION_BOTH
	plank.position.y = 14
	add_child(plank)
	plank.resized.connect(func(): plank.position.x = (size.x - plank.size.x) * 0.5)
	# painel do nível escolhido (em baixo)
	panel = PanelContainer.new()
	var st := UiKit.card(24)
	st.content_margin_left = 16
	st.content_margin_right = 16
	st.content_margin_top = 10
	st.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", st)
	panel.custom_minimum_size = Vector2(620, 0)
	add_child(panel)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	panel.add_child(h)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var trow := HBoxContainer.new()
	trow.add_theme_constant_override("separation", 10)
	v.add_child(trow)
	p_badge = UiKit.label("NÍVEL 1", 16, Color.WHITE, 900, 5, Color("5a0f0a"))
	trow.add_child(p_badge)
	p_title = UiKit.label("", 26, Color.WHITE, 900, 8, Color("3a1e0a"))
	trow.add_child(p_title)
	p_desc = UiKit.label("", 15, Color(1, 0.96, 0.88), 700, 4, Color("3a1e0a"))
	p_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	p_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p_desc.custom_minimum_size = Vector2(400, 0)
	v.add_child(p_desc)
	p_chips = HBoxContainer.new()
	p_chips.add_theme_constant_override("separation", 8)
	v.add_child(p_chips)
	p_btn = UiKit.button("JOGAR", func(): go_to(sel, true), "primary", "play", Vector2(170, 64), 26)
	p_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(p_btn)
	hint = UiKit.label("Toca num nível: o Noé vai a caminhar até lá!", 16, Color(1, 0.97, 0.85), 800, 5, Color("2a1406"))
	add_child(hint)

func _update_panel() -> void:
	var L: Dictionary = LEVELS[sel]
	p_badge.text = "NÍVEL %d" % int(L["n"])
	p_title.text = L["title"]
	p_desc.text = L["desc"]
	for c in p_chips.get_children():
		c.queue_free()
	var chips: Array = (L["chips"] as Array).duplicate()
	if Game.is_complete(int(L["n"])):
		chips.append(["check", "Concluído"])
	for ch in chips:
		var p := PanelContainer.new()
		var cs := UiKit.sb(Color("4a2a12") if ch[0] != "check" else UiKit.LEAF, 14, Color("c8913f"), 2)
		cs.content_margin_left = 9
		cs.content_margin_right = 11
		cs.content_margin_top = 2
		cs.content_margin_bottom = 4
		p.add_theme_stylebox_override("panel", cs)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 5)
		var ic := TextureRect.new()
		ic.texture = UiKit.icon(ch[0], 16)
		ic.modulate = Color("ffcf3a") if ch[0] != "check" else Color.WHITE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		hb.add_child(ic)
		hb.add_child(UiKit.label(ch[1], 14, Color.WHITE, 800))
		p.add_child(hb)
		p_chips.add_child(p)
	p_btn.disabled = enter_t >= 0.0
	if hint != null:
		if walking and not play_after:
			hint.text = "O Noé vai a caminho..."
		elif walking or enter_t >= 0.0:
			hint.text = "Vamos lá!"
		else:
			hint.text = "Toca noutro nível para ir até lá, ou carrega JOGAR para entrar!"

# ---------------------------------------------------------------- caminhar
# Tocar num nível: o Noé só CAMINHA até lá e fica à espera.
# JOGAR (play = true): entra no nível; se o Noé estiver noutro sítio, caminha primeiro e depois entra.
func go_to(i: int, play := false) -> void:
	if enter_t >= 0.0:
		return
	if not Game.is_unlocked(int(LEVELS[i]["n"])):
		Game.sfx("wrong")
		return
	Game.sfx("click")
	sel = i
	target = i
	play_after = play
	if not walking:
		passed.clear()
	if absf(noe_s - node_s[i]) < 1.0:
		_arrive()
	else:
		walking = true   # também dá para mudar de destino a meio do caminho
	_update_panel()

func _arrive() -> void:
	var was_walking := walking
	walking = false
	Game.map_level = target + 1
	Game.save_settings()
	ping[target] = 1.0
	if play_after:
		Game.sfx("pickup", 1.2)
		noe_anim.collect()
		enter_t = 0.75
	elif was_walking:
		Game.sfx("pickup", 1.0)
	_update_panel()

func _process(delta: float) -> void:
	t += delta
	var speed := 0.0
	if walking:
		var goal: float = node_s[target]
		var dir := signf(goal - noe_s)
		var before := noe_s
		noe_s += dir * WALK_SPEED * delta
		if (dir > 0.0 and noe_s >= goal) or (dir < 0.0 and noe_s <= goal):
			noe_s = goal
		# passa por níveis do meio: pequeno brilho e som
		for k in node_s.size():
			if k != target and not passed.has(k) and ((before < node_s[k] and noe_s >= node_s[k]) or (before > node_s[k] and noe_s <= node_s[k])):
				passed.append(k)
				ping[k] = 1.0
				Game.sfx("jump", 1.4)
		var a := _point_at(before)
		var b := _point_at(noe_s)
		if absf(b.x - a.x) > 0.05:
			face = signf(b.x - a.x)
		speed = WALK_SPEED
		if noe_s == goal:
			_arrive()
	for k in ping.keys():
		ping[k] = maxf(0.0, float(ping[k]) - delta * 1.6)
	if enter_t >= 0.0:
		enter_t -= delta
		if enter_t < 0.0:
			Game.go(String(LEVELS[target]["path"]))
			enter_t = 999.0   # não voltar a entrar
	noe_anim.update(delta, {"speed": speed, "on_ground": true, "vy": 0.0, "carry": false, "win": enter_t >= 0.0 and enter_t < 900.0})
	for i in clouds.size():
		var c: Vector3 = clouds[i]
		c.x += delta * 14.0 * c.z
		if c.x > MAP.x + 250.0:
			c.x = -250.0
		clouds[i] = c
	_layout_ui()
	queue_redraw()

# ---------------------------------------------------------------- entrada
func _map_k() -> float:
	return minf(size.x / MAP.x, size.y / MAP.y)

func _map_off() -> Vector2:
	return (size - MAP * _map_k()) * 0.5

func _to_map(p: Vector2) -> Vector2:
	return (p - _map_off()) / _map_k()

func _node_at(mp: Vector2) -> int:
	for i in node_s.size():
		if mp.distance_to(CTRL[NODE_IDX[i]]) < NODE_R + 10.0:
			return i
	return -1

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		var h := _node_at(_to_map(e.position))
		if h != hover:
			hover = h
	elif (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed):
		var n := _node_at(_to_map(e.position))
		if n != -1:
			go_to(n)

func _unhandled_input(e: InputEvent) -> void:
	if enter_t >= 0.0:
		return
	# teclas: ← → levam o Noé ao nível ao lado; ENTER = JOGAR
	if e.is_action_pressed("ui_right") or e.is_action_pressed("ui_up"):
		go_to(mini(sel + 1, LEVELS.size() - 1))
	elif e.is_action_pressed("ui_left") or e.is_action_pressed("ui_down"):
		go_to(maxi(sel - 1, 0))
	elif e.is_action_pressed("ui_accept"):
		go_to(sel, true)

func on_back() -> void:
	Game.go(Game.MAIN_MENU)

func _layout_ui() -> void:
	if panel == null:
		return
	var safe := Game.safe_rect(get_viewport())
	panel.size = panel.get_combined_minimum_size()
	panel.position = Vector2((size.x - panel.size.x) * 0.5, safe.end.y - panel.size.y - 12.0)
	hint.size = hint.get_combined_minimum_size()
	hint.position = Vector2((size.x - hint.size.x) * 0.5, panel.position.y - hint.size.y - 6.0)
	hint.modulate.a = 0.75 + 0.25 * sin(t * 3.0)

# ---------------------------------------------------------------- desenho
func _draw() -> void:
	# fundo (fora do mapa): mar
	draw_rect(Rect2(Vector2.ZERO, size), Color("3f9fd8"))
	var k := _map_k()
	var off := _map_off()
	var xf := Transform2D(0.0, Vector2(k, k), 0.0, off)
	draw_set_transform_matrix(xf)
	# terra (ilha grande) com margem a ondular para o mar à volta
	var land := PackedVector2Array()
	for i in 64:
		var a := i / 64.0 * TAU
		var r := Vector2(MAP.x * 0.62, MAP.y * 0.66) + Vector2(sin(a * 5.0) * 18.0, cos(a * 4.0) * 14.0)
		land.append(Vector2(MAP.x * 0.5, MAP.y * 0.48) + Vector2(cos(a) * r.x, sin(a) * r.y))
	draw_colored_polygon(land, Color("e8d39a"))   # areia
	var grass := PackedVector2Array()
	for p in land:
		grass.append(Vector2(MAP.x * 0.5, MAP.y * 0.48) + (p - Vector2(MAP.x * 0.5, MAP.y * 0.48)) * 0.95)
	draw_colored_polygon(grass, Color("7cc35a"))
	# manchas de relva mais escura e mais clara
	for i in 26:
		var c := Vector2(fposmod(sin(i * 12.9898) * 43758.5453, 1.0) * MAP.x, fposmod(sin(i * 7.31) * 9241.13, 1.0) * MAP.y)
		draw_circle(c, 40.0 + 30.0 * fposmod(sin(i * 3.1) * 999.0, 1.0), Color("6fb84e") if i % 2 == 0 else Color("8bd06a"), true, -1.0, true)
	# mar (canto de baixo à direita) e ondinhas
	var sea := _sea_poly()
	var sand := PackedVector2Array()
	for p in sea:
		sand.append(p + Vector2(0, -14))
	draw_colored_polygon(sand, Color("ecd9a2"))
	draw_colored_polygon(sea, Color("3f9fd8"))
	for i in 14:
		var wx := 640.0 + fposmod(i * 97.0 + t * 12.0, 540.0)
		var wy := 620.0 + (i % 4) * 9.0 - (wx - 640.0) * 0.1
		if _in_sea(Vector2(wx, wy)):
			draw_arc(Vector2(wx, wy), 7.0, PI * 1.1, PI * 1.9, 6, Color(1, 1, 1, 0.55), 2.0, true)
	# rio
	draw_polyline(PackedVector2Array(RIVER), Color("2f86c4"), 30.0, true)
	draw_polyline(PackedVector2Array(RIVER), Color("4aa8e0"), 20.0, true)
	for j in 8:
		var u := fposmod(t * 0.08 + j / 8.0, 1.0)
		var seg := int(u * (RIVER.size() - 1))
		var fp: Vector2 = RIVER[seg].lerp(RIVER[mini(seg + 1, RIVER.size() - 1)], u * (RIVER.size() - 1) - seg)
		draw_line(fp + Vector2(-4, 0), fp + Vector2(4, 0), Color(1, 1, 1, 0.6), 2.0)
	# montanhas (Nível 4: o monte onde a pomba encontra terra)
	_mountain(Vector2(1010, 170), 120.0, 1.0)
	_mountain(Vector2(905, 120), 80.0, 0.8)
	_mountain(Vector2(1100, 260), 70.0, 0.7)
	# flores
	for f in flowers:
		var fc: Color = [Color("ffffff"), Color("ffe35a"), Color("ff8ad8"), Color("ff6b5a")][int(f["c"])]
		draw_circle(f["p"], 3.0, fc, true, -1.0, true)
	# trilho (terra batida com borda)
	draw_polyline(path, Color("8a5a2b"), 30.0, true)
	draw_polyline(path, Color("d9b277"), 22.0, true)
	for i in range(6, path.size() - 6, 8):
		draw_circle(path[i], 2.2, Color("b88c52"), true, -1.0, true)
	# ponte de madeira sobre o rio
	if not bridge.is_empty():
		var bp: Vector2 = bridge["p"]
		var bd: Vector2 = bridge["dir"]
		var bxf := Transform2D(bd.angle(), bp)
		draw_set_transform_matrix(xf * bxf)
		draw_rect(Rect2(-30, -19, 60, 38), Color("7a4a24"))
		for q in 7:
			draw_rect(Rect2(-28 + q * 8.4, -17, 6.4, 34), Color("b8783f"))
		draw_rect(Rect2(-32, -21, 64, 5), Color("5a3216"))
		draw_rect(Rect2(-32, 16, 64, 5), Color("5a3216"))
		draw_set_transform_matrix(xf)
	# cenários de cada nível
	_site_build(CTRL[0] + Vector2(-70, 42))
	_site_ark(Vector2(1000, 585))
	# árvores (vista de cima: sombra, copa e brilho)
	for tr in trees:
		_tree(tr["p"], tr["r"], int(tr["c"]))
	# animais a passear perto da floresta e do mar
	for i in animal_tex.size():
		var at: Texture2D = animal_tex[i]
		var base := Vector2(300 + i * 70.0, 520 + sin(i * 2.0) * 26.0)
		if i >= 4:
			base = Vector2(520 + (i - 4) * 55.0, 560 + cos(i) * 10.0)
		var wob := Vector2(sin(t * 0.6 + i) * 18.0, 0)
		var p := base + wob
		if _in_sea(p) or _near_path(p, 22.0):
			continue
		var hh := 26.0
		var ww := at.get_size().x * hh / at.get_size().y
		var fl := 1.0 if cos(t * 0.6 + i) >= 0.0 else -1.0
		draw_set_transform_matrix(xf * Transform2D(0.0, Vector2(fl, 1.0), 0.0, p))
		draw_circle(Vector2(0, 0), ww * 0.4, Color(0, 0, 0, 0.18), true, -1.0, true)
		draw_texture_rect(at, Rect2(-ww * 0.5, -hh - absf(sin(t * 6.0 + i)) * 2.0, ww, hh), false)
		draw_set_transform_matrix(xf)
	# pomba a voar em círculos sobre o monte e arco-íris
	_rainbow(Vector2(1010, 200), 70.0)
	var dv := Vector2(1010, 160) + Vector2(cos(t * 1.2), sin(t * 1.2) * 0.5) * 60.0
	_dove(dv, cos(t * 1.2 + PI * 0.5) < 0.0)
	# níveis
	for i in node_s.size():
		_node(i)
	# o Noé
	var np := _point_at(noe_s)
	var hop := absf(sin(t * 4.0)) * 10.0 if enter_t >= 0.0 and enter_t < 900.0 else 0.0
	draw_circle(np + Vector2(0, 2), 16.0, Color(0, 0, 0, 0.25), true, -1.0, true)
	CharacterArt.draw_noe(self, xf * Transform2D(0.0, Vector2(face, 1.0), 0.0, np - Vector2(0, hop)), 74.0, t, noe_anim.opts())
	draw_set_transform_matrix(xf)
	# seta sobre o Noé quando está parado
	if not walking and enter_t < 0.0:
		var ay := np.y - 92.0 - absf(sin(t * 3.0)) * 6.0
		draw_colored_polygon(PackedVector2Array([Vector2(np.x - 9, ay), Vector2(np.x + 9, ay), Vector2(np.x, ay + 12)]), Color("ffd23f"))
	# sombras de nuvens a passar (dá a sensação de estar a ver de cima)
	for c in clouds:
		var cp := Vector2(c.x, c.y)
		for o in [Vector2(-40, 6), Vector2(0, -8), Vector2(42, 4), Vector2(10, 14)]:
			draw_circle(cp + o * c.z + Vector2(26, 34), 34.0 * c.z, Color(0, 0, 0, 0.05), true, -1.0, true)
		for o in [Vector2(-40, 6), Vector2(0, -8), Vector2(42, 4), Vector2(10, 14)]:
			draw_circle(cp + o * c.z, 34.0 * c.z, Color(1, 1, 1, 0.32), true, -1.0, true)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func _node(i: int) -> void:
	var L: Dictionary = LEVELS[i]
	var c: Vector2 = CTRL[NODE_IDX[i]]
	var col: Color = L["col"]
	var is_sel := i == sel
	var pg := float(ping.get(i, 0.0))
	var s := 1.0 + (0.1 if i == hover else 0.0) + 0.06 * sin(t * 3.0) * (1.0 if is_sel else 0.0) + pg * 0.25
	var r := NODE_R * s
	if is_sel or pg > 0.0:
		draw_circle(c, r + 12.0 + pg * 14.0, Color(1, 0.85, 0.3, 0.25 + 0.15 * sin(t * 4.0) + pg * 0.3), true, -1.0, true)
	draw_circle(c + Vector2(3, 6), r + 4.0, Color(0, 0, 0, 0.25), true, -1.0, true)
	draw_circle(c, r + 5.0, Color("5a3216"), true, -1.0, true)
	draw_circle(c, r, Color("c8913f"), true, -1.0, true)
	draw_circle(c, r - 6.0, col, true, -1.0, true)
	draw_circle(c + Vector2(-r * 0.25, -r * 0.3), r * 0.35, Color(1, 1, 1, 0.18), true, -1.0, true)
	var txt := str(int(L["n"]))
	draw_string_outline(font, c + Vector2(-30, 13), txt, HORIZONTAL_ALIGNMENT_CENTER, 60, int(38 * s), 7, Color("2a1406"))
	draw_string(font, c + Vector2(-30, 13), txt, HORIZONTAL_ALIGNMENT_CENTER, 60, int(38 * s), Color.WHITE)
	# nome do nível numa fita por baixo
	var name_: String = L["title"]
	var tw := font_b.get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 22.0
	var rr := Rect2(c.x - tw * 0.5, c.y + r + 6.0, tw, 24)
	draw_style_box(UiKit.sb(Color("6b3f1c"), 12, Color("c8913f"), 2), rr)
	draw_string(font_b, Vector2(rr.position.x, rr.position.y + 17), name_, HORIZONTAL_ALIGNMENT_CENTER, tw, 15, Color("ffe9b0"))
	# concluído: estrela dourada
	if Game.is_complete(int(L["n"])):
		var sp := c + Vector2(r * 0.75, -r * 0.75)
		_star(sp, 15.0, Color("2a1406"))
		_star(sp, 12.0, Color("ffd23f"))

func _star(p: Vector2, s: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in 10:
		var a := -PI * 0.5 + k * PI / 5.0
		var rr := s if k % 2 == 0 else s * 0.45
		pts.append(p + Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(pts, col)

func _tree(p: Vector2, r: float, kind: int) -> void:
	var cols: Array = [[Color("2f7a35"), Color("3f9a45"), Color("5cbf5a")], [Color("2a6e3a"), Color("3a8c4a"), Color("58b066")], [Color("3c7f2a"), Color("4fa03a"), Color("77c75a")]][kind]
	draw_circle(p + Vector2(r * 0.35, r * 0.45), r, Color(0, 0, 0, 0.18), true, -1.0, true)
	draw_circle(p, r, cols[0], true, -1.0, true)
	draw_circle(p + Vector2(-r * 0.15, -r * 0.15), r * 0.78, cols[1], true, -1.0, true)
	draw_circle(p + Vector2(-r * 0.32, -r * 0.34), r * 0.36, cols[2], true, -1.0, true)

func _mountain(c: Vector2, r: float, sh: float) -> void:
	# vista de cima um pouco inclinada: base larga, encosta clara e escura, neve no topo
	var top := c + Vector2(0, -r * 0.55)
	var base := [c + Vector2(-r, r * 0.35), c + Vector2(-r * 0.4, r * 0.55), c + Vector2(r * 0.5, r * 0.5), c + Vector2(r, r * 0.3)]
	draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 1.05, r * 0.4), top, c + Vector2(r * 1.05, r * 0.38), c + Vector2(r * 0.3, r * 0.62), c + Vector2(-r * 0.5, r * 0.6)]), Color(0, 0, 0, 0.12))
	draw_colored_polygon(PackedVector2Array([base[0], top, base[1]]), Color("9a8f86").darkened(0.05 * sh))
	draw_colored_polygon(PackedVector2Array([base[1], top, base[2]]), Color("b7aca2"))
	draw_colored_polygon(PackedVector2Array([base[2], top, base[3]]), Color("82776f"))
	var sn := 0.32
	draw_colored_polygon(PackedVector2Array([top, top.lerp(base[0], sn), top.lerp(base[1], sn * 0.8), top.lerp(base[2], sn * 0.9), top.lerp(base[3], sn)]), Color("f4f7fb"))

func _rainbow(c: Vector2, r: float) -> void:
	var cols := [Color("ff4b4b"), Color("ff9f1c"), Color("ffe14b"), Color("5bd45b"), Color("4ba6ff"), Color("8a5bff")]
	for i in cols.size():
		draw_arc(c, r - i * 5.0, PI * 1.08, PI * 1.92, 32, Color(cols[i], 0.55), 5.0, true)

func _dove(p: Vector2, left: bool) -> void:
	var fl := -1.0 if left else 1.0
	var flap := sin(t * 12.0) * 6.0
	draw_circle(p + Vector2(4, 10), 6.0, Color(0, 0, 0, 0.12), true, -1.0, true)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-2 * fl, 0), p + Vector2(-12 * fl, -8 - flap), p + Vector2(4 * fl, -2)]), Color("f4f4f4"))
	draw_colored_polygon(PackedVector2Array([p + Vector2(-2 * fl, 0), p + Vector2(-10 * fl, 8 + flap), p + Vector2(4 * fl, 2)]), Color("e2e2e2"))
	draw_circle(p, 5.0, Color.WHITE, true, -1.0, true)
	draw_circle(p + Vector2(6 * fl, -2), 3.2, Color.WHITE, true, -1.0, true)
	draw_line(p + Vector2(8 * fl, -2), p + Vector2(14 * fl, 0), Color("6bb34a"), 2.0)   # ramo de oliveira

func _site_build(p: Vector2) -> void:
	# estaleiro do Nível 1 visto de cima: arca em obra (cavernas) e pilha de troncos
	draw_rect(Rect2(p + Vector2(-58, -20), Vector2(116, 40)), Color(0, 0, 0, 0.12))
	draw_rect(Rect2(p + Vector2(-60, -24), Vector2(116, 40)), Color("b8783f"))
	for k in 9:
		draw_rect(Rect2(p + Vector2(-56 + k * 13.0, -24), Vector2(4, 40)), Color("7a4a24"))
	draw_rect(Rect2(p + Vector2(-60, -6), Vector2(116, 4)), Color("7a4a24"))
	for k in 3:
		var lp := p + Vector2(78, -12 + k * 10.0)
		draw_rect(Rect2(lp + Vector2(-16, -4), Vector2(32, 8)), Color("8f5a2c"))
		draw_circle(lp + Vector2(16, 0), 4.0, Color("d9a56a"), true, -1.0, true)

func _site_ark(p: Vector2) -> void:
	# a Arca no mar (Nível 3), vista de cima, com chuva de uma nuvem escura
	var bob := sin(t * 1.3) * 2.0
	var q := p + Vector2(0, bob)
	var hull := PackedVector2Array([q + Vector2(-90, 0), q + Vector2(-70, -26), q + Vector2(70, -26), q + Vector2(90, 0), q + Vector2(70, 26), q + Vector2(-70, 26)])
	draw_colored_polygon(PackedVector2Array([hull[0] + Vector2(8, 10), hull[1] + Vector2(8, 10), hull[2] + Vector2(8, 10), hull[3] + Vector2(8, 10), hull[4] + Vector2(8, 10), hull[5] + Vector2(8, 10)]), Color(0, 0, 0, 0.18))
	draw_colored_polygon(hull, Color("9a5f2e"))
	draw_colored_polygon(PackedVector2Array([q + Vector2(-64, -18), q + Vector2(64, -18), q + Vector2(64, 18), q + Vector2(-64, 18)]), Color("c0803f"))
	draw_line(q + Vector2(-64, 0), q + Vector2(64, 0), Color("7a4523"), 3.0)   # cumeeira do telhado
	for k in 8:
		draw_line(q + Vector2(-56 + k * 16.0, -18), q + Vector2(-56 + k * 16.0, 18), Color("a8692f"), 1.5)
	var hp := hull.duplicate()
	hp.append(hull[0])
	draw_polyline(hp, Color("4a2a12"), 3.0)
	# ondinhas à volta
	for k in 6:
		var a := k / 6.0 * TAU + t * 0.5
		draw_arc(q + Vector2(cos(a) * 110.0, sin(a) * 40.0), 8.0, PI * 1.1, PI * 1.9, 6, Color(1, 1, 1, 0.5), 2.0, true)
	# nuvem de chuva
	var cc := q + Vector2(-10, -70)
	for o in [Vector2(-30, 4), Vector2(0, -6), Vector2(30, 4)]:
		draw_circle(cc + o, 24.0, Color("5b6577", 0.85), true, -1.0, true)
	for j in 10:
		var rx := cc.x - 40.0 + fposmod(j * 17.0, 80.0)
		var ry := cc.y + 18.0 + fposmod(j * 11.0 + t * 90.0, 50.0)
		draw_line(Vector2(rx, ry), Vector2(rx - 2, ry + 7), Color(0.75, 0.85, 1.0, 0.8), 1.5)
