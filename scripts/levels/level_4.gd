extends Node2D
# =====================================================================
# NÍVEL 4 – "VAI, POMBA"  (último nível) – Godot 4.x
# Base bíblica: Gênesis 8:6-12
#
# PARTE 1  – Dentro da Arca: Noé procura o corvo e a pomba PELO SOM.
#            Escuro, 3 andares, lamparina, aves assustadiças (não corras!).
# PARTE 2  – Fora da Arca: solta o corvo, 1.ª viagem da pomba (volta cansada),
#            7 dias a passar, a pomba confia em Noé e a 3.ª viagem (JOGÁVEL):
#            controlas a POMBA: vento, correntes quentes, cansaço, pousos,
#            oliveira, folha, volta à Arca. Final com zoom na folha.
#
# Tudo é desenhado em _draw() e o som é sintetizado por código (sem ficheiros de áudio).
# Imagens usadas (opcionais; há desenho de reserva):
#   res://assets/noe/frames/walk_0..4  jump_0..4  celeb_0..6  collect_0..5  sleep
#   res://assets/animals/N.png  (animais nos cercados da Arca)
#
# TECLAS:  ← → andar | ↑ ↓ escadas | E chamar/pegar | Shift correr (ASSUSTA!)
#          L lamparina | Esc pausa | Enter saltar cena
#   Voo da pomba:  ← → direção | Espaço ou ↑ bater asas | ↓ ou E pousar
# =====================================================================

# =====================================================================
# 1) AJUSTES  –  MEXE AQUI PARA BALANCEAR
# =====================================================================
const SHOW_TOUCH_UI := true        # botões no ecrã (telemóvel)
const SHOW_SOUND_HINTS := true     # mostra "♪" nas bordas quando uma ave canta (ajuda a quem está sem som)
const HINT_AFTER := 45.0           # após quantos segundos as dicas ficam sempre visíveis

# --- Parte 1: Arca ---
const DARK_A := 0.9                # escuridão da Arca (0 = claro, 1 = breu)
const LAMP_RADIUS := 250.0         # alcance da luz da lamparina
const LAMP_OFF_RADIUS := 85.0      # luz à volta de Noé com a lamparina apagada
const WALK_SPEED := 105.0          # andar devagar (silencioso)
const RUN_SPEED := 210.0           # correr (faz barulho)
const NOISY_SPEED := 150.0         # acima desta velocidade faz barulho
const CLIMB_SPEED := 120.0         # velocidade nas escadas
const LADDER_HALF := 26.0          # metade da largura da escada (as mãos do Noé agarram aqui)
const LADDER_STEP := 16.0          # distância entre degraus
const CATCH_RANGE := 150.0         # distância para a ave vir à mão ao ser chamada
const CALL_RANGE := 520.0          # distância a que a ave "responde" ao chamamento
const FEAR_RADIUS := 340.0         # distância a que o barulho assusta
const FEAR_RUN_RATE := 1.6         # medo/seg ao correr perto
const FEAR_CREEP_RATE := 0.12      # medo/seg ao aproximar-se (mesmo devagar)
const FEAR_DECAY := 0.35           # medo que passa por segundo
const FEAR_CALL_LIMIT := 0.7       # acima disto a ave foge quando a chamas
const BIRD_CALL_MIN := 2.6         # intervalo mínimo entre cantos
const BIRD_CALL_MAX := 4.2         # intervalo máximo entre cantos

# --- Parte 2: voo da pomba ---
const FLIGHT_SPEED := 150.0        # velocidade horizontal a planar
const FLAP_SPEED_BONUS := 40.0     # velocidade extra ao bater asas
const FLAP_IMPULSE := 300.0        # impulso para cima de cada batida
const FLAP_COOLDOWN := 0.22        # tempo mínimo entre batidas (segurar = bate sempre)
const FLAP_COST := 0.018            # cansaço por batida (stamina vai de 1 a 0)
const GLIDE_FALL := 70.0           # velocidade de descida a planar
const GRAVITY_F := 320.0
const EXHAUSTED_FALL := 120.0      # queda quando está exausta
const STAMINA_GLIDE_REGEN := 0.03 # recupera pouco a planar
const STAMINA_REST_REGEN := 0.5   # recupera depressa pousada
const THERMAL_RISE := 140.0        # subida numa corrente quente
const THERMAL_REGEN := 0.08
const WET_TIME := 8.0             # segundos com as asas molhadas
const WET_SLOW := 0.85              # velocidade com asas molhadas
const WET_COST_MUL := 1.2          # cansaço extra com asas molhadas
const SPLASH_LIMIT := 5            # mergulhos seguidos até "perder as forças"
const GRIP_WIND_RATE := 0.05       # quanto a folha "escorrega" por segundo no vento
const GRIP_SPLASH_LOSS := 0.35      # perda de aperto ao molhar-se
const THERMAL_SLOW := 0.65          # a pomba abranda dentro do ar quente (fica a subir mais tempo)
const LEARN_FLAPS := 3             # batidas de asas ensinadas antes de a pomba começar a avançar
const STRIP_H := 120.0             # altura da faixa de baixo (Noé na janela)

# --- Noé (imagens) ---
const NOE_DIR := "res://assets/noe/frames/"
const NOE_FRAMES := {"walk": 4, "jump": 5, "celeb": 7, "collect": 6, "climb": 4}  # nº de imagens de cada animação
const NOE_DRAW_H := 98.0           # altura com que o Noé é desenhado
const NOE_FACES_RIGHT := true      # true se as imagens olham para a direita
const NOE_Y_OFFSET := 0.0          # sobe/desce o Noé (se as imagens tiverem margem em baixo)
const WALK_STRIDE := 20.0          # px por frame da caminhada

# --- Duração das cenas (segundos) ---
const DURS := {"cages": 3.4, "deck": 5.0, "raven": 7.0, "dove1": 11.0, "wait7": 8.0, "dove2": 7.0, "final": 11.5}
const NEXT := {"cages": "deck", "deck": "raven", "raven": "dove1", "dove1": "wait7", "wait7": "dove2", "dove2": "flight"}

# --- Mundo / simulação ---
const SCREEN_W := 960.0
const SCREEN_H := 540.0
const STEP := 1.0 / 120.0
const CAM_SMOOTH := 7.0
const MAX_DROPS := 220
const MIX_RATE := 11025

# =====================================================================
# 2) DADOS DO NÍVEL
# =====================================================================
# ---- Arca (interior) ----
const ARK_W := 2400.0
const FLOOR_Y := [510.0, 350.0, 190.0]   # chão de cada andar (0 = baixo, 2 = cima)
const CEIL_H := 150.0
# Escadas: x, andar de baixo "a", andar de cima "b"
const LADDERS := [{"x": 320.0, "a": 0, "b": 1}, {"x": 1120.0, "a": 1, "b": 2}, {"x": 1480.0, "a": 0, "b": 1}, {"x": 2080.0, "a": 1, "b": 2}]
# Esconderijos: [andar, x]. Corvo = entre as madeiras; pomba = atrás dos sacos de comida.
const RAVEN_SPOTS := [[2, 560.0], [2, 1420.0], [2, 1900.0], [1, 820.0], [2, 2260.0]]
const DOVE_SPOTS := [[0, 700.0], [1, 1650.0], [0, 1750.0], [1, 520.0], [0, 2150.0]]
const DECOY_SACKS := [[0, 1000.0], [1, 1300.0], [2, 300.0], [0, 2300.0], [1, 2250.0], [2, 800.0]]
const PEN_ANIMALS := [0, 1, 2, 3, 4, 5, 12, 13, 14, 15, 16, 17, 24, 25, 26, 27, 28, 29, 30, 31, 32]

# ---- Voo (3.ª viagem) ----
const LOGS := [1100.0, 2100.0, 3100.0]   # 3 troncos a boiar (centros)
const PEAK_X := 3900.0                    # topo da montanha
const PEAK_ALT := 185.0                   # altura do topo acima do mar
const VALLEY_X := 4400.0                  # onde começa a terra (vale verde)
const TREE_X := 4800.0                    # oliveira
const NEST_X := 5150.0                    # ninho (zona de exploração)
const EXPLORE_X := 5000.0
const SOIL_X := 5450.0                    # terra seca
const FLIGHT_END := 5800.0
const RETURN_X := 70.0                    # a pomba chega à Arca
# [x centro, largura] das correntes de ar quente
const THERMALS := [[350.0, 170.0], [850.0, 170.0], [1350.0, 170.0], [1900.0, 170.0], [2350.0, 170.0], [2900.0, 170.0], [3300.0, 170.0], [4150.0, 170.0]]
# [x início, x fim, força (px/s)] – ventos fortes que empurram para trás
const WINDS := [[500.0, 700.0, 70.0], [1500.0, 1750.0, 85.0], [2500.0, 2750.0, 95.0], [3450.0, 3700.0, 100.0]]

# =====================================================================
# 3) PALETAS
# =====================================================================
const SKY_KEYS := [
	[0.00, Color("2b3a78"), Color("e8806a"), Color("ffc98a"), 0.55, 0.9],
	[0.08, Color("3f78c8"), Color("9fc4e8"), Color("ffe3b5"), 0.15, 0.5],
	[0.16, Color("2f86e6"), Color("7cc3f5"), Color("c8ecff"), 0.0, 0.1],
	[0.30, Color("1f78e8"), Color("66b9f7"), Color("bfe8ff"), 0.0, 0.0],
	[0.42, Color("2d7fdc"), Color("8cc4ef"), Color("e9ecd8"), 0.0, 0.25],
	[0.50, Color("4a4d96"), Color("e8774e"), Color("ffb347"), 0.2, 1.0],
	[0.57, Color("232a62"), Color("8a4a78"), Color("e8905a"), 0.55, 0.7],
	[0.66, Color("0d1438"), Color("1e2a5e"), Color("3a4478"), 0.92, 0.1],
	[0.80, Color("070b24"), Color("101c48"), Color("203060"), 1.0, 0.0],
	[0.92, Color("1a2152"), Color("4a4278"), Color("a06a82"), 0.78, 0.3],
	[1.00, Color("2b3a78"), Color("e8806a"), Color("ffc98a"), 0.55, 0.9]]
const NIGHT_MUL := Color(0.26, 0.32, 0.58)
const CLOUD_BLOBS := [Vector3(-34, 6, 0.8), Vector3(-16, -6, 1.0), Vector3(6, -10, 1.15), Vector3(28, -2, 0.95), Vector3(44, 6, 0.75), Vector3(0, 8, 1.0)]
const STAR_COLS := [Color("ffd23f"), Color("ff7b54"), Color("6bd6ff"), Color("9be564"), Color("ff8ad8")]

# =====================================================================
# 4) VARIÁVEIS
# =====================================================================
var state := "intro"       # intro | play | paused | end
var phase := "ark"         # ark | cages | deck | raven | dove1 | wait7 | dove2 | flight | final
var pause_prev := "play"
var t := 0.0
var cs_t := 0.0            # tempo dentro da cena atual
var font: Font = ThemeDB.fallback_font
var tex_cache: Dictionary = {}
var noe_sc := -1.0
var view_w := SCREEN_W
var view_h := SCREEN_H
var off_y := 0.0
var cam_x := 0.0
var cam_draw := 0.0
var snap_cam := true
var cur_base := Transform2D.IDENTITY
var acc := 0.0
var msg := ""
var mt := 0.0
var cap := ""              # legenda das cenas

# áudio
var snd: Dictionary = {}
var players: Dictionary = {}
var panners: Dictionary = {}
var light_tex: GradientTexture2D
var warm_tex: GradientTexture2D

# Arca
var noe := Vector2(180.0, 510.0)
var noe_prev := Vector2(180.0, 510.0)
var face := 1.0
var floor_i := 0
var climbing := false
var climb_lad := 0
var climb_to := 0
var walk_dist := 0.0
var noise := 0.0
var lamp_on := true
var catch_t := -1.0
var catch_i := 0
var call_latch := false
var birds: Array = []
var cage := {"raven": false, "dove": false}
var ark_time := 0.0
var swell_t := 9.0
var swell := 0.0
var hint_on := false
var drips: Array = []

# voo
var dove := Vector2(60.0, 230.0)   # x, ALTITUDE acima do mar
var dove_prev := Vector2(60.0, 230.0)
var dvx := 0.0
var dvy := 0.0
var stamina := 1.0
var resting := false
var wet := 0.0
var splashes := 0
var splash_decay := 12.0
var flap_cd := 0.0
var flap_anim := 0.0
var flap_latch := false
var land_dive := 0.0
var dface := 1.0
var carrying := false
var grip := 1.0
var has_soil := false
var explored := false
var checkpoint_x := 60.0
var checkpoint_rest := false
var leaf_drop: Array = []
var cam_off := 0.32
var in_thermal := false
var first_land := true
var pick_t := 0.0
var leaf_rest_t := 0.0
var flaps_count := 0
var tut_seen := {}
var coach_text := ""
var coach_t := 0.0
var coach_key := ""
var coach_id := ""
var coach_target := Vector2(-1.0, 0.0)
var coach_label := ""

# cenas
var sea_drop := 0.0
var zoom_z := 1.0
var zoom_pivot := Vector2.ZERO

# ambiente / efeitos
var day_phase := 0.2
var sky_top := Color("2f86e6")
var sky_mid := Color("7cc3f5")
var sky_hor := Color("c8ecff")
var night := 0.0
var warm := 0.0
var storm := 0.0
var rain_fade := 1.0
var sun_pos := Vector2.ZERO
var sun_vis := 0.0
var sun_u := 0.0
var moon_pos := Vector2.ZERO
var moon_vis := 0.0
var drops: Array = []
var parts: Array = []
var hud_parts: Array = []
var floaters: Array = []
var fw_timer := 0.0

# UI
var ui_layer: CanvasLayer
var touch_layer: CanvasLayer
var touch: Dictionary = {}
var pause_btn: Button
var skip_btn: Button
var intro_ui: Control
var pause_ui: Control
var end_ui: Control
var sb_hud: StyleBoxFlat
var sb_slot: StyleBoxFlat
var sb_slot_full: StyleBoxFlat
var sb_msg: StyleBoxFlat
var sb_bar: StyleBoxFlat
var sb_coach: StyleBoxFlat
var sb_key: StyleBoxFlat

# =====================================================================
# 5) INICIALIZAÇÃO
# =====================================================================
func _ready() -> void:
	position = Vector2.ZERO
	scale = Vector2.ONE
	rotation = 0.0
	for c in get_children():
		if c is Camera2D:
			(c as Camera2D).enabled = false
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var w := get_window()
	w.content_scale_size = Vector2i(int(SCREEN_W), int(SCREEN_H))
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	w.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	get_viewport().size_changed.connect(_layout)
	_add_action("move_left", [KEY_LEFT, KEY_A])
	_add_action("move_right", [KEY_RIGHT, KEY_D])
	_add_action("move_up", [KEY_UP, KEY_W])
	_add_action("move_down", [KEY_DOWN, KEY_S])
	_add_action("jump", [KEY_SPACE])
	_add_action("interact", [KEY_E])
	_add_action("run", [KEY_SHIFT])
	_add_action("lamp", [KEY_L])
	_add_action("skip", [KEY_ENTER, KEY_KP_ENTER])
	_add_action("pause", [KEY_ESCAPE, KEY_P])
	for i in MAX_DROPS:
		drops.append(Vector3(randf() * 1100.0, randf() * SCREEN_H, randf_range(520.0, 800.0)))
	_make_light_textures()
	_make_audio()
	_make_styles()
	_make_touch()
	_make_ui()
	_layout()
	_start_level()
	set_state("intro")

func _add_action(n: String, keys: Array) -> void:
	if not InputMap.has_action(n):
		InputMap.add_action(n)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(n, e)

func _start_level() -> void:
	phase = "ark"
	cs_t = 0.0
	noe = Vector2(180.0, fy(0))
	noe_prev = noe
	floor_i = 0
	climbing = false
	face = 1.0
	walk_dist = 0.0
	noise = 0.0
	lamp_on = true
	catch_t = -1.0
	call_latch = false
	cage = {"raven": false, "dove": false}
	ark_time = 0.0
	swell_t = 9.0
	swell = 0.0
	hint_on = false
	drips.clear()
	parts.clear()
	hud_parts.clear()
	floaters.clear()
	_spawn_birds()
	_reset_flight()
	storm = 0.0
	rain_fade = 1.0
	day_phase = 0.2
	sea_drop = 0.0
	zoom_z = 1.0
	cap = ""
	acc = 0.0
	snap_cam = true
	_update_env()
	_update_touch()
	say("40 dias de chuva... Noé está cansado. Escuta: as aves fugiram da gaiola.", 6.0)

func say(s: String, secs: float) -> void:
	msg = s
	mt = secs

func fy(f: int) -> float:
	return FLOOR_Y[f]

func fmt(sec: float) -> String:
	var n := int(ceil(sec))
	return "%d:%02d" % [n / 60, n % 60]

# =====================================================================
# 6) ÁUDIO SINTETIZADO (sem ficheiros) – som das aves, lamparina, etc.
# =====================================================================
func _make_audio() -> void:
	snd = {"caw": _snd_caw(), "coo": _snd_coo(), "whistle": _snd_whistle(), "creak": _snd_creak(), "chime": _snd_chime(), "splash": _snd_splash()}
	for nm in snd.keys():
		var p := AudioStreamPlayer.new()
		p.stream = snd[nm]
		var bn := "L4_" + String(nm)
		var bi := AudioServer.get_bus_index(bn)
		if bi == -1:
			AudioServer.add_bus()
			bi = AudioServer.bus_count - 1
			AudioServer.set_bus_name(bi, bn)
			AudioServer.add_bus_effect(bi, AudioEffectPanner.new())
			AudioServer.set_bus_send(bi, "Master")
		p.bus = bn
		add_child(p)
		players[nm] = p
		panners[nm] = AudioServer.get_bus_effect(bi, 0)

# Toca um som. vol 0..1, pan -1 (esquerda) .. 1 (direita)
func play_snd(nm: String, vol: float, pan: float) -> void:
	var p: AudioStreamPlayer = players.get(nm)
	if p == null:
		return
	var pn := panners.get(nm) as AudioEffectPanner
	if pn != null:
		pn.pan = clampf(pan, -1.0, 1.0)
	p.volume_db = linear_to_db(maxf(vol, 0.001))
	p.play()

func _wav_from(s: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(s.size() * 2)
	for i in s.size():
		data.encode_s16(i * 2, int(clampf(s[i], -1.0, 1.0) * 28000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = MIX_RATE
	w.stereo = false
	w.data = data
	return w

# Corvo: "crá-crá" rouco (onda grave com harmónicos e ruído)
func _snd_caw() -> AudioStreamWAV:
	var n := int(MIX_RATE * 0.9)
	var s := PackedFloat32Array()
	s.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var ph := 0.0
	for i in n:
		var tt := float(i) / MIX_RATE
		var e := 0.0
		for c in [0.02, 0.45]:
			var u: float = tt - c
			if u >= 0.0 and u < 0.32:
				e = maxf(e, sin(u / 0.32 * PI) * (1.0 - u * 0.8))
		var f := 170.0 + 50.0 * sin(tt * 14.0) - tt * 40.0
		ph += TAU * f / MIX_RATE
		var v := sin(ph) + 0.6 * sin(ph * 2.0) + 0.35 * sin(ph * 3.0) + (rng.randf() - 0.5) * 0.9
		s[i] = v * e * 0.45
	return _wav_from(s)

# Pomba: "ru-ruuu" baixinho e suave (3 sílabas)
func _snd_coo() -> AudioStreamWAV:
	var n := int(MIX_RATE * 1.1)
	var s := PackedFloat32Array()
	s.resize(n)
	var ph := 0.0
	for i in n:
		var tt := float(i) / MIX_RATE
		var e := 0.0
		for sy in [[0.05, 0.22], [0.32, 0.5], [0.62, 1.05]]:
			var a: float = sy[0]
			var b: float = sy[1]
			if tt >= a and tt < b:
				e = maxf(e, pow(sin((tt - a) / (b - a) * PI), 0.8))
		var f := 300.0 - 40.0 * tt + 12.0 * sin(tt * 38.0)
		ph += TAU * f / MIX_RATE
		s[i] = (sin(ph) + 0.25 * sin(ph * 2.0)) * e * 0.4
	return _wav_from(s)

# Assobio de Noé a chamar
func _snd_whistle() -> AudioStreamWAV:
	var n := int(MIX_RATE * 0.5)
	var s := PackedFloat32Array()
	s.resize(n)
	var ph := 0.0
	for i in n:
		var tt := float(i) / MIX_RATE
		ph += TAU * (520.0 + 420.0 * tt / 0.5) / MIX_RATE
		s[i] = sin(ph) * pow(sin(PI * tt / 0.5), 1.2) * 0.35
	return _wav_from(s)

# Rangido da madeira da Arca
func _snd_creak() -> AudioStreamWAV:
	var n := int(MIX_RATE * 1.3)
	var s := PackedFloat32Array()
	s.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var ph := 0.0
	var lp := 0.0
	for i in n:
		var tt := float(i) / MIX_RATE
		ph += TAU * (70.0 + 40.0 * sin(tt * 3.0) + 25.0 * sin(tt * 11.0)) / MIX_RATE
		var v := (fposmod(ph / TAU, 1.0) * 2.0 - 1.0) * 0.5 + (rng.randf() - 0.5) * 0.3
		lp += (v - lp) * 0.15
		s[i] = lp * sin(PI * tt / 1.3) * 0.6
	return _wav_from(s)

# Sininho (sucesso)
func _snd_chime() -> AudioStreamWAV:
	var n := int(MIX_RATE * 0.9)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var tt := float(i) / MIX_RATE
		var v := 0.0
		var fr := [660.0, 880.0, 1320.0]
		var st := [0.0, 0.12, 0.26]
		for k in 3:
			var u: float = tt - st[k]
			if u >= 0.0:
				v += sin(TAU * float(fr[k]) * u) * exp(-u * 5.0)
		s[i] = v * 0.25
	return _wav_from(s)

func _snd_splash() -> AudioStreamWAV:
	var n := int(MIX_RATE * 0.4)
	var s := PackedFloat32Array()
	s.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var lp := 0.0
	for i in n:
		var tt := float(i) / MIX_RATE
		lp += ((rng.randf() - 0.5) - lp) * 0.5
		s[i] = lp * exp(-tt * 9.0) * 0.9
	return _wav_from(s)

# Texturas radiais para a escuridão e o brilho da lamparina
func _make_light_textures() -> void:
	var g := Gradient.new()
	g.set_offset(0, 0.0)
	g.set_color(0, Color(0.02, 0.02, 0.07, 0.0))
	g.set_offset(1, 1.0)
	g.set_color(1, Color(0.02, 0.02, 0.07, DARK_A))
	g.add_point(0.5, Color(0.02, 0.02, 0.07, DARK_A * 0.3))
	light_tex = GradientTexture2D.new()
	light_tex.gradient = g
	light_tex.fill = GradientTexture2D.FILL_RADIAL
	light_tex.fill_from = Vector2(0.5, 0.5)
	light_tex.fill_to = Vector2(1.0, 0.5)
	light_tex.width = 256
	light_tex.height = 256
	var g2 := Gradient.new()
	g2.set_offset(0, 0.0)
	g2.set_color(0, Color(1.0, 0.85, 0.5, 1.0))
	g2.set_offset(1, 1.0)
	g2.set_color(1, Color(1.0, 0.85, 0.5, 0.0))
	warm_tex = GradientTexture2D.new()
	warm_tex.gradient = g2
	warm_tex.fill = GradientTexture2D.FILL_RADIAL
	warm_tex.fill_from = Vector2(0.5, 0.5)
	warm_tex.fill_to = Vector2(1.0, 0.5)
	warm_tex.width = 128
	warm_tex.height = 128

# =====================================================================
# 7) INTERFACE
# =====================================================================
func _style(c: Color, border: Color, bw := 3, rad := 10, shadow := 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(rad)
	sb.shadow_color = Color(0, 0, 0, 0.38)
	sb.shadow_size = shadow
	sb.shadow_offset = Vector2(0, 3)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb

func _btn_style(c: Color, border: Color) -> StyleBoxFlat:
	var sb := _style(c, border, 3, 12, 4)
	sb.border_width_bottom = 7
	return sb

func _make_styles() -> void:
	sb_hud = _style(Color("6b4020"), Color("2a180a"), 3, 12, 5)
	sb_slot = _style(Color(0.12, 0.07, 0.03, 0.85), Color("3a2210"), 2, 7, 0)
	sb_slot_full = _style(Color(0.30, 0.20, 0.08, 0.95), Color("ffd23f"), 2, 7, 0)
	sb_msg = _style(Color(0.05, 0.16, 0.14, 0.9), Color("9be564"), 2, 12, 4)
	sb_bar = _style(Color(0.0, 0.0, 0.0, 0.55), Color("2a180a"), 2, 8, 0)
	sb_coach = _style(Color(0.10, 0.18, 0.30, 0.93), Color("ffd23f"), 3, 14, 8)
	sb_key = _style(Color("f4ecd8"), Color("8a6a40"), 2, 7, 2)
	sb_key.border_width_bottom = 5

func _btn(text: String, cb: Callable, w := 360.0, fs := 22) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(w, 54)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", fs)
	b.add_theme_stylebox_override("normal", _btn_style(Color("9a6530"), Color("3a2210")))
	b.add_theme_stylebox_override("hover", _btn_style(Color("c8822f"), Color("3a2210")))
	b.add_theme_stylebox_override("pressed", _btn_style(Color("7a4a20"), Color("3a2210")))
	b.add_theme_stylebox_override("focus", _btn_style(Color("c8822f"), Color("ffd23f")))
	for cn in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(cn, Color("fff3d6"))
	b.add_theme_color_override("font_outline_color", Color("2a180a"))
	b.add_theme_constant_override("outline_size", 4)
	b.pressed.connect(cb)
	return b

func _label(text: String, fs: int, col: Color, outline := true) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	if outline:
		l.add_theme_color_override("font_outline_color", Color("2a180a"))
		l.add_theme_constant_override("outline_size", 6)
	return l

func _panel(title: String, sub: String, buttons: Array, dim_a := 0.6, tfs := 40) -> Control:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.03, 0.12, dim_a)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(cc)
	var box := PanelContainer.new()
	var sb := _style(Color("6b4020"), Color("2a180a"), 5, 18, 18)
	sb.content_margin_left = 40
	sb.content_margin_right = 40
	sb.content_margin_top = 18
	sb.content_margin_bottom = 30
	box.add_theme_stylebox_override("panel", sb)
	cc.add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	box.add_child(v)
	var rib := PanelContainer.new()
	var rsb := _style(Color("a8371f"), Color("ffd23f"), 3, 10, 4)
	rsb.content_margin_top = 4
	rsb.content_margin_bottom = 8
	rib.add_theme_stylebox_override("panel", rsb)
	rib.add_child(_label(title, tfs, Color("fff3d6")))
	v.add_child(rib)
	var sl := _label(sub, 17, Color("fff3d6"), false)
	sl.visible = sub != ""
	v.add_child(sl)
	root.set_meta("sub", sl)
	for b in buttons:
		v.add_child(b)
	return root

func _set_sub(panel: Control, s: String) -> void:
	if panel != null and panel.has_meta("sub"):
		var l := panel.get_meta("sub") as Label
		if l != null:
			l.text = s
			l.visible = s != ""

func _make_ui() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 10
	add_child(ui_layer)
	intro_ui = _panel("Nível 4 – Vai, Pomba", "Gênesis 8:6-12\n\nA Arca está escura e barulhenta. As aves fugiram.\nEscuta o corvo e a pomba, anda DEVAGAR e usa a lamparina.\nQuando estiveres perto, chama-as.\n\n← →  andar     ↑ ↓  escadas     E  chamar     L  lamparina     Shift  correr (assusta!)", [_btn("Começar", _on_play)], 0.55, 44)
	pause_ui = _panel("Jogo pausado", "", [_btn("Continuar", _toggle_pause), _btn("Reiniciar Nível", _on_retry), _btn("Menu Principal", _on_menu)])
	end_ui = _panel("Fim da viagem", " ", [_btn("Jogar de novo", _on_retry), _btn("Menu Principal", _on_menu)], 0.35, 50)
	pause_btn = _btn("II", _toggle_pause, 56.0, 24)
	pause_btn.custom_minimum_size = Vector2(56, 40)
	skip_btn = _btn("Saltar ▶", _skip_cutscene, 150.0, 18)
	skip_btn.custom_minimum_size = Vector2(150, 42)
	ui_layer.add_child(intro_ui)
	ui_layer.add_child(pause_ui)
	ui_layer.add_child(end_ui)
	ui_layer.add_child(pause_btn)
	ui_layer.add_child(skip_btn)

# Botões de toque: as SETAS são exatamente as do Nível 1 (UiKit.touch_texture,
# 110 px); os outros são redondos no mesmo estilo, com um desenho que diz o que
# fazem (boneco a correr, balão a chamar, lamparina, mão com folha) e o nome
# numa fita por baixo. Os botões que se podem usar AGORA pulsam; os outros
# ficam mais apagados, para a criança saber sempre o que fazer.
const TB_ARROW := 110      # setas (iguais ao Nível 1)
const TB_ACT := 130        # botão principal (chamar / pegar)
const TB_SIDE := 96        # correr / luz
const TB_M := 18.0         # margem (igual ao Nível 1)

var touch_base := {}       # posição de cada botão (sem o "pulsar")
var touch_hot := {}        # botão disponível agora?
var touch_ribbon := {}     # fita com o nome (para mudar o texto)

func _touch_btn(action: String, tex_n: Texture2D, tex_p: Texture2D, label := "", primary := false) -> TouchScreenButton:
	var b := TouchScreenButton.new()
	b.texture_normal = tex_n
	b.texture_pressed = tex_p
	b.action = action
	b.passby_press = true
	if label != "":
		var rib := PanelContainer.new()
		var st := UiKit.sb(Color("e8392f") if primary else Color(0.3, 0.17, 0.07, 0.92), 14, Color("fff4dc") if primary else Color("c8913f"), 2)
		st.content_margin_left = 10
		st.content_margin_right = 10
		st.content_margin_top = 0
		st.content_margin_bottom = 2
		rib.add_theme_stylebox_override("panel", st)
		rib.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var lb := UiKit.label(label, 17 if primary else 15, Color.WHITE, 900, 5, Color(0.3, 0.06, 0.03))
		lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rib.add_child(lb)
		b.add_child(rib)
		var w := float(tex_n.get_width())
		var h := float(tex_n.get_height())
		rib.resized.connect(func(): rib.position = Vector2((w - rib.size.x) * 0.5, h - 18.0))
		touch_ribbon[action] = lb
	touch_layer.add_child(b)
	return b

func _make_touch() -> void:
	touch_layer = CanvasLayer.new()
	touch_layer.layer = 8
	add_child(touch_layer)
	touch = {
		"L": _touch_btn("move_left", UiKit.touch_texture("left", false, TB_ARROW), UiKit.touch_texture("left", true, TB_ARROW)),
		"R": _touch_btn("move_right", UiKit.touch_texture("right", false, TB_ARROW), UiKit.touch_texture("right", true, TB_ARROW)),
		"UP": _touch_btn("move_up", UiKit.touch_texture("jump", false, TB_ARROW), UiKit.touch_texture("jump", true, TB_ARROW)),
		"DOWN": _touch_btn("move_down", UiKit.touch_texture("grab", false, TB_ARROW), UiKit.touch_texture("grab", true, TB_ARROW)),
		# asas da pomba = a MESMA seta de saltar do Nível 1
		"WING": _touch_btn("jump", UiKit.touch_texture("jump", false, TB_ARROW), UiKit.touch_texture("jump", true, TB_ARROW), "ASAS"),
		"CALL": _touch_btn("interact", UiKit.touch_icon_texture("call", false, TB_ACT, true), UiKit.touch_icon_texture("call", true, TB_ACT, true), "CHAMAR", true),
		"PICK": _touch_btn("interact", UiKit.touch_icon_texture("pick", false, TB_ACT, true), UiKit.touch_icon_texture("pick", true, TB_ACT, true), "PEGAR", true),
		"RUN": _touch_btn("run", UiKit.touch_icon_texture("run", false, TB_SIDE), UiKit.touch_icon_texture("run", true, TB_SIDE), "CORRER"),
		"LAMP": _touch_btn("lamp", UiKit.touch_icon_texture("lamp", false, TB_SIDE), UiKit.touch_icon_texture("lamp", true, TB_SIDE), "LUZ")}

func _layout() -> void:
	var vs := get_viewport_rect().size
	view_w = vs.x
	view_h = vs.y
	off_y = maxf(0.0, view_h - SCREEN_H)
	if pause_btn != null:
		pause_btn.position = Vector2(view_w - 68.0, 12.0)
	if skip_btn != null:
		skip_btn.position = Vector2(view_w - 166.0, view_h - 58.0)
	if touch.is_empty():
		return
	# mesma disposição do Nível 1: setas ← → em baixo à esquerda, ação grande
	# no canto inferior direito; ↑ ↓ numa coluna ao lado; correr e luz à volta.
	var sr := Game.safe_rect(get_viewport())
	var m := TB_M
	var by := sr.end.y - TB_ARROW - m
	touch_base["L"] = Vector2(sr.position.x + m, by)
	touch_base["R"] = Vector2(sr.position.x + m + TB_ARROW + 16.0, by)
	var act := Vector2(sr.end.x - TB_ACT - m, sr.end.y - TB_ACT - m - 26.0)
	touch_base["CALL"] = act
	touch_base["PICK"] = act
	var col_x := act.x - TB_ARROW - 18.0
	touch_base["DOWN"] = Vector2(col_x, by)
	touch_base["UP"] = Vector2(col_x, by - TB_ARROW - 14.0)
	touch_base["WING"] = touch_base["UP"]
	# correr fica à altura da seta ↑ (o polegar direito segura-o enquanto o esquerdo anda)
	touch_base["RUN"] = Vector2(col_x - TB_SIDE - 22.0, touch_base["UP"].y + (TB_ARROW - TB_SIDE) * 0.5)
	touch_base["LAMP"] = Vector2(act.x + (TB_ACT - TB_SIDE) * 0.5, act.y - TB_SIDE - 30.0)
	for k in touch:
		(touch[k] as TouchScreenButton).position = touch_base[k]

func _release_touch() -> void:
	for a in ["move_left", "move_right", "move_up", "move_down", "interact", "run", "lamp", "jump"]:
		Input.action_release(a)

# Que botões fazem algo AGORA? (pulsam; os outros ficam meio apagados)
func _touch_tick() -> void:
	if touch.is_empty() or not touch_layer.visible:
		return
	var hot := {"L": true, "R": true, "RUN": true, "LAMP": true, "WING": true}
	if phase == "ark":
		var up_ok := false
		var down_ok := false
		if not climbing:
			for lad in LADDERS:
				if absf(noe.x - float(lad["x"])) < 30.0:
					up_ok = up_ok or floor_i == int(lad["a"])
					down_ok = down_ok or floor_i == int(lad["b"])
		hot["UP"] = up_ok
		hot["DOWN"] = down_ok
		hot["CALL"] = _bird_in_reach()
		hot["LAMP"] = not lamp_on       # a luz apagada: lembra que existe
	else:
		hot["DOWN"] = true
		hot["PICK"] = resting
	for k in touch:
		var b: TouchScreenButton = touch[k]
		if not b.visible:
			continue
		var h: bool = hot.get(k, true)
		var dim: bool = k in ["UP", "DOWN", "CALL", "PICK"] and not h
		b.modulate = Color(1, 1, 1, 0.45) if dim else Color.WHITE
		var sz := float(b.texture_normal.get_width())
		var pulse: bool = h and k in ["UP", "DOWN", "CALL", "PICK"]
		var s := 1.0 + (0.07 * (0.5 + 0.5 * sin(t * 6.0)) if pulse else 0.0)
		if b.is_pressed():
			s = 0.94
		b.scale = Vector2(s, s)
		b.position = touch_base[k] - Vector2(sz, sz) * (s - 1.0) * 0.5
	# correr perto das aves assusta: a fita do CORRER fica vermelha a avisar
	if touch_ribbon.has("run"):
		var lb: Label = touch_ribbon["run"]
		var scary := Input.is_action_pressed("run") and noise > 0.6
		lb.text = "ASSUSTA!" if scary else "CORRER"
		lb.add_theme_color_override("font_color", Color("ffd0c8") if scary else Color.WHITE)

# alguma ave escondida perto e à luz? (o CHAMAR resulta)
func _bird_in_reach() -> bool:
	for b in birds:
		if b["state"] == "hidden" and int(b["f"]) == floor_i and absf(float(b["x"]) - noe.x) <= CATCH_RANGE and float(b["vis"]) > 0.5:
			return true
	return false

func _update_touch() -> void:
	if touch.is_empty():
		return
	var playing := state == "play" and SHOW_TOUCH_UI
	var ark := phase == "ark" and playing
	var fl := phase == "flight" and playing
	for k in ["L", "R", "DOWN"]:
		touch[k].visible = ark or fl
	touch["UP"].visible = ark
	touch["CALL"].visible = ark
	touch["WING"].visible = fl
	touch["PICK"].visible = fl
	touch["RUN"].visible = ark
	touch["LAMP"].visible = ark
	if skip_btn != null:
		skip_btn.visible = state == "play" and phase not in ["ark", "flight"]
	_release_touch()

func set_state(s: String) -> void:
	state = s
	pause_btn.visible = s == "play" and phase in ["ark", "flight"]
	intro_ui.visible = s == "intro"
	pause_ui.visible = s == "paused"
	end_ui.visible = s == "end"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_viewport().gui_release_focus()
	_update_touch()

func _toggle_pause() -> void:
	if state == "paused":
		set_state("play")
	elif state == "play":
		set_state("paused")

func _on_play() -> void:
	_start_level()
	set_state("play")

func _on_retry() -> void:
	_start_level()
	set_state("play")

func _on_menu() -> void:
	if ResourceLoader.exists("res://main_menu.tscn"):
		get_tree().change_scene_to_file("res://main_menu.tscn")
	elif ResourceLoader.exists("res://scenes/menu.tscn"):
		get_tree().change_scene_to_file("res://scenes/menu.tscn")
	else:
		_start_level()
		set_state("intro")

# =====================================================================
# 8) LOOP PRINCIPAL E FASES
# =====================================================================
func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	var vs := get_viewport_rect().size
	if absf(vs.x - view_w) > 0.5 or absf(vs.y - view_h) > 0.5:
		_layout()
	if Input.is_action_just_pressed("pause"):
		_toggle_pause()
	if state == "paused":
		queue_redraw()
		return
	t += delta
	if state == "play":
		if Input.is_action_just_pressed("interact"):
			call_latch = true
		if Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("move_up"):
			flap_latch = true
		if Input.is_action_just_pressed("lamp") and phase == "ark":
			lamp_on = not lamp_on
		if Input.is_action_just_pressed("skip") and phase not in ["ark", "flight"]:
			_skip_cutscene()
		if phase == "ark" or phase == "flight":
			_run_steps(delta)
		else:
			_update_cutscene(delta)
	_touch_tick()
	_update_env_phase()
	_update_effects(delta)
	_update_camera(delta)
	queue_redraw()

# Passo fixo (120 Hz) + interpolação: movimento e câmara sem tremores.
func _run_steps(delta: float) -> void:
	acc += delta
	var n := 0
	while acc >= STEP and n < 10:
		acc -= STEP
		n += 1
		if phase == "ark":
			noe_prev = noe
			_step_ark(STEP)
		else:
			dove_prev = dove
			_step_flight(STEP)
		if state != "play" or (phase != "ark" and phase != "flight"):
			acc = 0.0
			break

func _update_camera(delta: float) -> void:
	var target := 0.0
	if phase == "ark":
		var rn := noe_prev.lerp(noe, clampf(acc / STEP, 0.0, 1.0))
		target = clampf(rn.x - view_w * 0.5, 0.0, maxf(0.0, ARK_W - view_w))
	elif phase == "flight":
		var rd := dove_prev.lerp(dove, clampf(acc / STEP, 0.0, 1.0))
		cam_off = lerpf(cam_off, 0.68 if carrying else 0.32, 1.0 - exp(-2.0 * delta))
		target = clampf(rd.x - view_w * cam_off, 0.0, maxf(0.0, FLIGHT_END + 300.0 - view_w))
	if state == "intro" or snap_cam:
		cam_x = target
		snap_cam = false
	else:
		cam_x += (target - cam_x) * (1.0 - exp(-CAM_SMOOTH * delta))
	cam_draw = roundf(cam_x)

func _start_phase(p: String) -> void:
	phase = p
	cs_t = 0.0
	snap_cam = true
	acc = 0.0
	match p:
		"cages":
			say("Noé coloca cada ave numa gaiolinha.", 4.0)
		"deck":
			storm = 1.0
			rain_fade = 1.0
		"flight":
			_reset_flight()
		"final":
			zoom_z = 1.0
	set_state(state)

func _skip_cutscene() -> void:
	if phase in DURS:
		cs_t = float(DURS[phase])

func _update_cutscene(delta: float) -> void:
	cs_t += delta
	var d: float = DURS[phase]
	match phase:
		"deck":
			storm = 1.0 - clampf(cs_t / 3.5, 0.0, 1.0)
			day_phase = lerpf(0.06, 0.16, clampf(cs_t / d, 0.0, 1.0))
			cap = "A chuva parou. A luz entra pela janela da arca."
		"raven":
			day_phase = 0.18
			cap = "Noé solta o corvo. O corvo voa sem destino... e não volta."
		"dove1":
			day_phase = 0.2
			cap = "Noé solta a pomba. Ela não encontra onde pousar e volta cansada."
		"wait7":
			day_phase = fposmod(0.16 + clampf(cs_t / d, 0.0, 1.0) * 7.0, 1.0)
			var dia := mini(int(clampf(cs_t / d, 0.0, 0.999) * 7.0) + 1, 7)
			cap = "Passam-se sete dias...   Dia %d" % dia
		"dove2":
			day_phase = 0.18
			cap = "Desta vez a pomba confia em Noé e vem ter com ele."
		"cages":
			cap = ""
		"final":
			day_phase = 0.22
			cap = ""
			var z := clampf((cs_t - 5.5) / 3.5, 0.0, 1.0)
			zoom_z = 1.0 + 3.0 * z * z * (3.0 - 2.0 * z)
	match phase:
		"wait7": sea_drop = 22.0 * clampf(cs_t / d, 0.0, 1.0)
		"dove2": sea_drop = 22.0
		"final": sea_drop = 22.0 + 14.0 * clampf(cs_t / 8.0, 0.0, 1.0)
		_: sea_drop = 0.0
	if phase != "deck":
		storm = 0.0
	if cs_t >= d:
		if phase == "final":
			_finish_level()
		else:
			_start_phase(NEXT[phase])

func _finish_level() -> void:
	var s := "Noé sabe que as águas secaram e já pode sair da Arca."
	if has_soil:
		s += "\nBónus: voltaste com um bocadinho de terra no pé!"
	_set_sub(end_ui, s)
	phase = "final"
	cs_t = 10.0
	set_state("end")

# =====================================================================
# 9) PARTE 1 – DENTRO DA ARCA
# =====================================================================
func _spawn_birds() -> void:
	birds.clear()
	var rs: Array = [0, 1, 2, 4]
	var ds: Array = [0, 1, 2, 3, 4]
	birds.append(_new_bird("raven", rs[randi() % rs.size()]))
	birds.append(_new_bird("dove", ds[randi() % ds.size()]))

func _spots(kind: String) -> Array:
	return RAVEN_SPOTS if kind == "raven" else DOVE_SPOTS

func _new_bird(kind: String, idx: int) -> Dictionary:
	var s: Array = _spots(kind)[idx]
	return {"kind": kind, "spot": idx, "f": int(s[0]), "x": float(s[1]), "state": "hidden", "fear": 0.0, "call_t": randf_range(1.0, 2.5), "fly_t": 0.0, "from": Vector2.ZERO, "to": Vector2.ZERO, "vis": 0.0, "hint_t": 0.0, "hint_vol": 0.0}

# Onde a ave fica escondida (corvo nas madeiras do teto, pomba atrás dos sacos)
func _hide_pos(kind: String, f: int, x: float) -> Vector2:
	return Vector2(x, fy(f) - (122.0 if kind == "raven" else 40.0))

func _lamp_world() -> Vector2:
	return Vector2(noe.x + face * 26.0, noe.y - 58.0)

func lamp_radius() -> float:
	var r := LAMP_RADIUS if lamp_on else LAMP_OFF_RADIUS
	return r * (1.0 + sin(t * 13.0) * 0.03 + sin(t * 23.7) * 0.02)

func _bird_pos(b: Dictionary) -> Vector2:
	var st: String = b["state"]
	if st == "flying":
		var u: float = b["fly_t"]
		var e := u * u * (3.0 - 2.0 * u)
		var p0: Vector2 = b["from"]
		var p1: Vector2 = b["to"]
		return p0.lerp(p1, e) + Vector2(0.0, -sin(u * PI) * 80.0)
	if st == "catching":
		var u2 := clampf(catch_t / 0.7, 0.0, 1.0)
		var p2: Vector2 = b["from"]
		return p2.lerp(_lamp_world() + Vector2(face * 6.0, 8.0), u2 * u2 * (3.0 - 2.0 * u2))
	return _hide_pos(String(b["kind"]), int(b["f"]), float(b["x"]))

func _step_ark(dt: float) -> void:
	ark_time += dt
	swell_t -= dt
	if swell_t <= 0.0:  # onda grande: a Arca range e inclina
		swell = 1.0
		swell_t = randf_range(11.0, 17.0)
		play_snd("creak", 0.5, 0.0)
	swell = maxf(0.0, swell - dt * 0.7)
	noise = maxf(0.0, noise - dt * 2.5)
	if catch_t >= 0.0:
		_step_catch(dt)
	else:
		_move_noe(dt)
		if call_latch:
			_do_call()
	call_latch = false
	_update_birds(dt)
	_update_drips(dt)
	hint_on = SHOW_SOUND_HINTS and ark_time > HINT_AFTER

func _move_noe(dt: float) -> void:
	var dir := Input.get_axis("move_left", "move_right")
	var up := Input.is_action_pressed("move_up") or Input.is_action_pressed("jump")
	var down := Input.is_action_pressed("move_down")
	if climbing:
		var lad: Dictionary = LADDERS[climb_lad]
		noe.x = move_toward(noe.x, float(lad["x"]), 220.0 * dt)
		noe.y = move_toward(noe.y, fy(climb_to), CLIMB_SPEED * dt)
		noise = maxf(noise, 0.3)
		walk_dist += CLIMB_SPEED * dt
		if absf(noe.y - fy(climb_to)) < 0.5:
			climbing = false
			floor_i = climb_to
		return
	var speed := RUN_SPEED if Input.is_action_pressed("run") else WALK_SPEED
	if dir != 0.0:
		face = signf(dir)
		noe.x = clampf(noe.x + dir * speed * dt, 40.0, ARK_W - 40.0)
		walk_dist += speed * dt
		if speed > NOISY_SPEED:
			noise = 1.0
	for i in LADDERS.size():
		var lad2: Dictionary = LADDERS[i]
		if absf(noe.x - float(lad2["x"])) < 30.0:
			if up and floor_i == int(lad2["a"]):
				climbing = true
				climb_lad = i
				climb_to = int(lad2["b"])
			elif down and floor_i == int(lad2["b"]):
				climbing = true
				climb_lad = i
				climb_to = int(lad2["a"])

func _update_birds(dt: float) -> void:
	var lamp := _lamp_world()
	var rad := lamp_radius()
	for b in birds:
		var st: String = b["state"]
		b["hint_t"] = maxf(0.0, float(b["hint_t"]) - dt)
		if st == "hidden":
			var bp := _bird_pos(b)
			var vt := 1.0 if lamp.distance_to(bp) < rad * 0.9 else 0.0
			b["vis"] = move_toward(float(b["vis"]), vt, dt * 4.0)
			var f: int = b["f"]
			var df := absi(f - floor_i)
			var d := absf(float(b["x"]) - noe.x) + 230.0 * df
			var fear: float = b["fear"]
			if noise > 0.5 and d < FEAR_RADIUS:
				fear += FEAR_RUN_RATE * (1.0 - d / FEAR_RADIUS) * dt
			elif df == 0 and d < 110.0:
				fear += FEAR_CREEP_RATE * dt
			else:
				fear -= FEAR_DECAY * dt
			fear = clampf(fear, 0.0, 1.2)
			b["fear"] = fear
			if fear >= 1.0:
				_scare(b)
				continue
			b["call_t"] = float(b["call_t"]) - dt
			if float(b["call_t"]) <= 0.0:
				_bird_call(b)
				b["call_t"] = randf_range(BIRD_CALL_MIN, BIRD_CALL_MAX)
		elif st == "flying":
			b["fly_t"] = float(b["fly_t"]) + dt / 1.3
			if float(b["fly_t"]) >= 1.0:
				var s: Array = _spots(String(b["kind"]))[int(b["spot"])]
				b["f"] = int(s[0])
				b["x"] = float(s[1])
				b["state"] = "hidden"
				b["fear"] = 0.25
				b["call_t"] = randf_range(1.0, 2.2)
				b["vis"] = 0.0

# A ave assusta-se e voa para outro esconderijo (de preferência noutro andar)
func _scare(b: Dictionary) -> void:
	var kind: String = b["kind"]
	var spots: Array = _spots(kind)
	var cur: int = b["spot"]
	var cur_f: int = b["f"]
	var other: Array = []
	var any: Array = []
	for i in spots.size():
		if i == cur:
			continue
		any.append(i)
		if int(spots[i][0]) != cur_f:
			other.append(i)
	var pool: Array = other if other.size() > 0 else any
	var ni: int = pool[randi() % pool.size()]
	b["from"] = _bird_pos(b)
	b["spot"] = ni
	b["to"] = _hide_pos(kind, int(spots[ni][0]), float(spots[ni][1]))
	b["state"] = "flying"
	b["fly_t"] = 0.0
	b["fear"] = 0.0
	b["vis"] = 1.0
	say("A ave assustou-se e voou para outro lado! Anda mais devagar.", 3.0)

func _bird_call(b: Dictionary) -> void:
	var kind: String = b["kind"]
	var bp := _bird_pos(b)
	var d := absf(bp.x - noe.x) + 230.0 * absi(int(b["f"]) - floor_i)
	var gain := 1.0 if kind == "raven" else 0.55
	var vol := clampf(1.0 - d / 1500.0, 0.05, 1.0) * gain
	play_snd("caw" if kind == "raven" else "coo", vol, (bp.x - noe.x) / 700.0)
	b["hint_t"] = 1.4
	b["hint_vol"] = vol

# Chamar: perto + à luz = a ave vem; longe = a ave responde; com medo = foge
func _do_call() -> void:
	play_snd("whistle", 0.5, 0.0)
	var answered := false
	for i in birds.size():
		var b: Dictionary = birds[i]
		if b["state"] != "hidden":
			continue
		var df := absi(int(b["f"]) - floor_i)
		var dx := absf(float(b["x"]) - noe.x)
		if df == 0 and dx <= CATCH_RANGE and float(b["vis"]) > 0.5 and not climbing:
			if float(b["fear"]) <= FEAR_CALL_LIMIT:
				b["from"] = _bird_pos(b)
				b["state"] = "catching"
				catch_i = i
				catch_t = 0.0
				return
			else:
				_scare(b)
				return
		if dx + 230.0 * df < CALL_RANGE:
			b["call_t"] = minf(float(b["call_t"]), 0.5)
			answered = true
	if answered:
		say("Ouviste uma resposta... aproxima-te devagar com a lamparina acesa.", 3.0)
	else:
		say("Ninguém respondeu. Continua a escutar.", 2.5)

func _step_catch(dt: float) -> void:
	catch_t += dt
	if catch_t >= 0.95:
		var b: Dictionary = birds[catch_i]
		b["state"] = "caught"
		var kind: String = b["kind"]
		cage[kind] = true
		catch_t = -1.0
		play_snd("chime", 0.7, 0.0)
		floaters.append({"p": _lamp_world() + Vector2(0, -40), "l": 1.0, "txt": "Corvo apanhado!" if kind == "raven" else "Pomba apanhada!", "col": Color("fff3a0")})
		say("Apanhaste o corvo!" if kind == "raven" else "Apanhaste a pomba!", 3.0)
		if cage["raven"] and cage["dove"]:
			_start_phase("cages")

func _update_drips(dt: float) -> void:
	if randf() < 2.0 * dt:
		var f := randi() % 3
		drips.append({"x": cam_x + randf() * view_w, "y": fy(f) - CEIL_H + 10.0, "f": f, "v": 0.0})
	for k in range(drips.size() - 1, -1, -1):
		var d: Dictionary = drips[k]
		d["v"] = float(d["v"]) + 600.0 * dt
		d["y"] = float(d["y"]) + float(d["v"]) * dt
		if float(d["y"]) >= fy(int(d["f"])):
			drips.remove_at(k)

# =====================================================================
# 10) PARTE 2 – VOO DA POMBA
# =====================================================================
func _reset_flight() -> void:
	dove = Vector2(60.0, 230.0)
	dove_prev = dove
	dvx = 0.0
	dvy = 0.0
	stamina = 1.0
	resting = false
	wet = 0.0
	splashes = 0
	splash_decay = 12.0
	flap_cd = 0.0
	flap_anim = 0.0
	flap_latch = false
	land_dive = 0.0
	dface = 1.0
	carrying = false
	grip = 1.0
	has_soil = false
	explored = false
	checkpoint_x = 60.0
	checkpoint_rest = false
	leaf_drop.clear()
	cam_off = 0.32
	first_land = true
	pick_t = 0.0
	leaf_rest_t = 0.0
	flaps_count = 0
	tut_seen = {}
	coach_text = ""
	coach_t = 0.0
	coach_id = ""

func sea_y() -> float:
	return view_h - STRIP_H - 60.0

func alt_max() -> float:
	return sea_y() - 30.0

# posição no ecrã de um ponto do mundo do voo (x do mundo, altitude acima do mar)
func fp(x: float, alt: float) -> Vector2:
	return Vector2(x - cam_draw, sea_y() - alt)

func ground_alt(x: float) -> float:
	if x < VALLEY_X:
		return -1000.0
	var u := clampf((x - VALLEY_X) / 260.0, 0.0, 1.0)
	return lerpf(-6.0, 48.0, u * u * (3.0 - 2.0 * u)) + sin(x * 0.012) * 8.0 + sin(x * 0.034) * 3.0

func peak_alt(x: float) -> float:
	var dx := absf(x - PEAK_X)
	if dx < 85.0:
		return PEAK_ALT
	if dx < 330.0:
		return lerpf(PEAK_ALT, -30.0, (dx - 85.0) / 245.0)
	return -1000.0

func log_alt(i: int) -> float:
	return 6.0 + sin(t * 1.3 + float(LOGS[i])) * 3.0

# Superfície sólida em x: (altitude, pousável?). altitude -999 = só mar.
func _terrain(x: float) -> Vector2:
	var best := Vector2(-999.0, 0.0)
	for i in LOGS.size():
		if absf(x - float(LOGS[i])) < 75.0:
			best = Vector2(log_alt(i), 1.0)
	var pk := peak_alt(x)
	if pk > -900.0:
		var plateau := 1.0 if absf(x - PEAK_X) < 85.0 else 0.0
		if pk > best.x:
			best = Vector2(pk, plateau)
	var g := ground_alt(x)
	if g > 0.0 and g > best.x:
		best = Vector2(g, 1.0)
	return best

func _in_thermal(x: float) -> bool:
	for th in THERMALS:
		if absf(x - float(th[0])) < float(th[1]) * 0.5:
			return true
	return false

# Vento em x: x = força atual (com rajadas), y = sinal (-1 empurra para a Arca, +1 para o vale)
func _wind_at(x: float) -> Vector2:
	for i in WINDS.size():
		var w: Array = WINDS[i]
		if x >= float(w[0]) and x <= float(w[1]):
			var g := 0.45 + 0.55 * (0.5 + 0.5 * sin(t * 0.8 + i * 1.7))
			return Vector2(float(w[2]) * g, 1.0 if carrying else -1.0)
	return Vector2.ZERO

func _step_flight(dt: float) -> void:
	var key_dir := Input.get_axis("move_left", "move_right")
	var flap_press := flap_latch
	flap_latch = false
	var want_flap := Input.is_action_pressed("jump") or Input.is_action_pressed("move_up")
	if flap_press:
		flaps_count += 1
	if call_latch:
		call_latch = false
		if resting:
			_try_pick()
	var diving := Input.is_action_pressed("move_down")
	var wetm := WET_SLOW if wet > 0.0 else 1.0
	wet = maxf(0.0, wet - dt)
	splash_decay -= dt
	if splash_decay <= 0.0 and splashes > 0:
		splashes -= 1
		splash_decay = 12.0
	flap_cd -= dt
	flap_anim = maxf(0.0, flap_anim - dt)
	# No início a pomba espera (quase parada) até o jogador aprender a bater as asas
	var learning := flaps_count < LEARN_FLAPS and dove.x < 400.0
	# A pomba voa SOZINHA: para a direita à ida, para a esquerda com a folha.
	var auto_dir := -1.0 if carrying else 1.0
	var near_tree := false
	if dove.x > VALLEY_X - 120.0 and not carrying:
		var dxt := TREE_X - dove.x
		auto_dir = signf(dxt) if absf(dxt) > 30.0 else 0.0
		near_tree = absf(dxt) < 140.0
	var dir := key_dir if key_dir != 0.0 else auto_dir
	if dir != 0.0:
		dface = signf(dir)
	var wz := _wind_at(dove.x)
	# ---- pousada: recupera o fôlego ----
	if resting:
		var s := _terrain(dove.x)
		if s.x > -900.0:
			dove.y = s.x
		stamina = minf(1.0, stamina + STAMINA_REST_REGEN * dt)
		if carrying:
			grip = minf(1.0, grip + 0.5 * dt)
		# apanha SOZINHA a folha da oliveira e a terra (sem carregar em nada)
		if (not carrying and absf(dove.x - TREE_X) < 130.0) or (not has_soil and absf(dove.x - SOIL_X) < 110.0):
			pick_t += dt
			if pick_t > 0.8:
				_try_pick()
		else:
			pick_t = 0.0
		if carrying and dove.x > VALLEY_X:
			leaf_rest_t += dt
			if leaf_rest_t > 1.5:  # com a folha, parte sozinha de volta à Arca
				resting = false
				dvy = 220.0
				leaf_rest_t = 0.0
		if flap_press or key_dir != 0.0:
			resting = false
			dvy = 220.0
			pick_t = 0.0
		_tutor_check()
		return
	# ---- bater asas (mais fraco só se estiver mesmo cansada) ----
	if stamina > 0.0 and (flap_press or (want_flap and flap_cd <= 0.0)):
		var power := lerpf(0.55, 1.0, clampf(stamina / 0.3, 0.0, 1.0))
		dvy = FLAP_IMPULSE * wetm * power
		stamina = maxf(0.0, stamina - FLAP_COST * (WET_COST_MUL if wet > 0.0 else 1.0))
		flap_cd = FLAP_COOLDOWN
		flap_anim = 0.25
	in_thermal = _in_thermal(dove.x)
	if in_thermal and not diving:
		# ar quente: sobe, mas perde força perto do teto (para ir mais alto é preciso bater as asas)
		var lift := THERMAL_RISE * clampf((alt_max() * 0.8 - dove.y) / 60.0, 0.0, 1.0)
		dvy = move_toward(dvy, lift, 700.0 * dt)
		stamina = minf(1.0, stamina + THERMAL_REGEN * dt)
	else:
		dvy -= GRAVITY_F * dt
		var fall := EXHAUSTED_FALL if stamina <= 0.0 else GLIDE_FALL
		if learning:
			fall = 20.0
		if diving:
			dvy = maxf(dvy - 500.0 * dt, -380.0)
		else:
			dvy = maxf(dvy, -fall)
		if flap_anim <= 0.0:
			stamina = minf(1.0, stamina + STAMINA_GLIDE_REGEN * dt)
	# ---- horizontal: voo automático + vento ----
	var spd := FLIGHT_SPEED + (FLAP_SPEED_BONUS if flap_anim > 0.0 else 0.0)
	if in_thermal or near_tree:
		spd *= THERMAL_SLOW
	if learning:
		spd *= 0.35
	dvx = move_toward(dvx, dir * spd * wetm, 600.0 * dt)
	var push := wz.x * wz.y * (0.6 if in_thermal else 1.0)
	dove.x = clampf(dove.x + (dvx + push) * dt, 20.0, FLIGHT_END)
	dove.y += dvy * dt
	if dove.y > alt_max():
		dove.y = alt_max()
		dvy = minf(dvy, 0.0)
	# ---- folha: só escorrega devagar com vento ----
	if carrying:
		if wz.x > 0.0:
			grip -= GRIP_WIND_RATE * (wz.x / 100.0) * (1.4 if flap_anim > 0.0 else 0.8) * dt
		else:
			grip = minf(1.0, grip + 0.08 * dt)
		if grip <= 0.0:
			_drop_leaf()
	# ---- colisões: pouso "magnético" (perto do tronco/montanha/terra ela pousa sozinha) ----
	var tr := _terrain(dove.x)
	if tr.x > -900.0:
		if tr.y > 0.5 and dove.y <= tr.x + 45.0 and dvy <= 20.0 and absf(dvx + push) < 300.0:
			_land(tr.x)
		elif dove.y <= tr.x:
			dove.y = tr.x
			dvy = maxf(dvy, 0.0)
	elif dove.y <= 0.0:
		_splash()
	if dove.x > EXPLORE_X and not explored:
		explored = true
		say("Vês um ninho e terra seca!", 4.0)
	_tutor_check()
	if carrying and dove.x <= RETURN_X:
		_start_phase("final")

func _land(alt: float) -> void:
	resting = true
	dove.y = alt
	dvy = 0.0
	dvx = 0.0
	checkpoint_x = dove.x
	checkpoint_rest = true
	pick_t = 0.0
	leaf_rest_t = 0.0
	if dove.x < VALLEY_X:
		_tutor("rest", "Boa! Pousaste. Descansa até a Força encher.\nDepois bate as asas para partir.", 8.0, "space")

func _try_pick() -> void:
	if not carrying and absf(dove.x - TREE_X) < 130.0:
		carrying = true
		grip = 1.0
		pick_t = 0.0
		play_snd("chime", 0.7, 0.0)
		if tut_seen.has("leaf"):
			say("Apanhaste outra folha! Volta para a Arca.", 4.0)
		else:
			_tutor("leaf", "Apanhaste uma folha de oliveira!\nAgora volta para a Arca (para a esquerda).\nA pomba voa sozinha. Não deixes a folha cair!", 10.0)
	elif not has_soil and absf(dove.x - SOIL_X) < 110.0:
		has_soil = true
		pick_t = 0.0
		play_snd("chime", 0.5, 0.0)
		say("Levas um bocadinho de terra no pé!", 4.0)

func _splash() -> void:
	wet = WET_TIME
	splashes += 1
	splash_decay = 12.0
	burst(hud_parts, fp(dove.x, 0.0), 10, "dot", [Color("bfe6ff"), Color("ffffff")])
	play_snd("splash", 0.7, 0.0)
	dove.y = 3.0
	dvy = 300.0
	_tutor("splash", "Tocaste na água! As asas molhadas ficam mais lentas.\nBate as asas para subir e tenta não voltar a tocar.", 7.0, "space")
	if carrying:
		grip -= GRIP_SPLASH_LOSS
		if grip <= 0.0:
			_drop_leaf()
	if splashes >= SPLASH_LIMIT:
		_dove_fail()

# ---- Dicas à medida que se joga (cada dica aparece UMA vez, quando faz sentido) ----
func _tutor(id: String, text: String, secs: float, key := "", target := Vector2(-1.0, 0.0), label := "") -> void:
	if tut_seen.has(id):
		return
	if coach_t > 1.2:
		return  # espera a dica atual acabar
	tut_seen[id] = true
	coach_id = id
	coach_text = text
	coach_t = secs
	coach_key = key
	coach_target = target
	coach_label = label

func _tutor_check() -> void:
	var x := dove.x
	# dispensa a dica quando o jogador já fez o que ela pedia
	if coach_id == "fly" and flaps_count >= LEARN_FLAPS:
		coach_t = minf(coach_t, 0.6)
	elif coach_id == "th" and in_thermal:
		coach_t = minf(coach_t, 0.6)
	elif (coach_id == "log" or coach_id == "peak" or coach_id == "rest") and resting and coach_id != "rest":
		coach_t = minf(coach_t, 0.6)
	_tutor("fly", "A pomba voa sozinha!\nCarrega ESPAÇO (ou o botão ASAS) para bater as asas e subir.", 14.0, "space")
	if flaps_count >= LEARN_FLAPS:
		_tutor("force", "A barra verde é a Força. Cada batida gasta um bocadinho.\nSe não bateres, a pomba desce devagarinho.", 7.0, "bar")
	for th in THERMALS:
		var dxh: float = float(th[0]) - x
		if dxh > -60.0 and dxh < 450.0:
			_tutor("th", "Vês a coluna amarela? É AR QUENTE!\nEntra nela e a pomba sobe sozinha, sem gastar Força.", 9.0, "", Vector2(float(th[0]), 150.0), "Ar quente")
			break
	if in_thermal:
		_tutor("th2", "Muito bem! Fica aí dentro para subires.\nQuando estiveres bem alto, ela sai sozinha.", 6.0)
	if _wind_at(x).x > 0.0:
		_tutor("wind", "Cuidado, vento! Empurra a pomba para trás.\nBate as asas para avançar.", 7.0, "space")
	for lg in LOGS:
		var dxl: float = float(lg) - x
		if dxl > 0.0 and dxl < 500.0:
			_tutor("log", "Um tronco a boiar!\nDesce devagar até ele: a pomba pousa sozinha e descansa.", 9.0, "", Vector2(float(lg), 60.0), "Pousa aqui")
	var dxp := PEAK_X - x
	if dxp > 0.0 and dxp < 500.0:
		_tutor("peak", "Uma montanha! Pousa no topo plano para descansar.", 8.0, "", Vector2(PEAK_X, PEAK_ALT + 30.0), "Pousa aqui")
	if stamina < 0.25 and not resting:
		_tutor("tired", "Estás cansada! Procura ar quente (coluna amarela)\nou um tronco para descansar.", 7.0)
	if x > VALLEY_X - 250.0 and not carrying:
		_tutor("valley", "Terra verde à vista! A pomba vai sozinha até à oliveira.\nDesce devagar e ela pousa perto da árvore.", 9.0, "", Vector2(TREE_X, ground_alt(TREE_X) + 150.0), "Oliveira")
	if carrying and grip < 0.5:
		_tutor("grip", "A folha está a escorregar!\nPousa num tronco ou foge do vento para a segurar melhor.", 7.0)
	if carrying and x > VALLEY_X - 100.0:
		_tutor("explore", "Queres explorar? Segura → para ver o ninho.\nOu deixa a pomba voar de volta à Arca.", 8.0, "arrows")
	if carrying and x < 900.0:
		_tutor("home", "A Arca está perto! Continua!", 4.0)

func _dove_fail() -> void:
	say("A pomba perdeu as forças... recomeça do último descanso.", 4.0)
	dove.x = checkpoint_x
	wet = 0.0
	splashes = 0
	stamina = 0.6
	dvx = 0.0
	dvy = 0.0
	if checkpoint_rest:
		var s := _terrain(dove.x)
		dove.y = maxf(s.x, 0.0)
		resting = true
	else:
		dove.y = 230.0
		resting = false

func _drop_leaf() -> void:
	leaf_drop.append({"x": dove.x, "alt": dove.y, "vy": 0.0, "rot": 0.0})
	carrying = false
	grip = 1.0
	say("A folha caiu! Volta à oliveira para apanhar outra.", 4.0)

# =====================================================================
# 11) AMBIENTE E EFEITOS
# =====================================================================
func _update_env_phase() -> void:
	if phase in ["flight"]:
		day_phase = 0.2 + clampf(dove.x / FLIGHT_END, 0.0, 1.0) * 0.08
		storm = 0.0
	if phase != "ark":
		_update_env()

func _update_env() -> void:
	var ph := day_phase
	var i := 0
	while i < SKY_KEYS.size() - 2 and ph > float(SKY_KEYS[i + 1][0]):
		i += 1
	var a: Array = SKY_KEYS[i]
	var b: Array = SKY_KEYS[i + 1]
	var u := clampf((ph - float(a[0])) / (float(b[0]) - float(a[0])), 0.0, 1.0)
	u = u * u * (3.0 - 2.0 * u)
	sky_top = (a[1] as Color).lerp(b[1], u)
	sky_mid = (a[2] as Color).lerp(b[2], u)
	sky_hor = (a[3] as Color).lerp(b[3], u)
	night = lerpf(float(a[4]), float(b[4]), u)
	warm = lerpf(float(a[5]), float(b[5]), u)
	var hy := off_y + 372.0
	var zen := off_y + 120.0
	if ph < 0.5:
		sun_u = ph / 0.5
		sun_pos = Vector2(view_w * (0.08 + 0.84 * sun_u), hy - sin(sun_u * PI) * (hy - zen))
		sun_vis = 1.0
		moon_vis = 0.0
	else:
		var mu := (ph - 0.5) / 0.5
		moon_pos = Vector2(view_w * (0.08 + 0.84 * mu), hy - sin(mu * PI) * (hy - zen))
		moon_vis = 1.0
		sun_vis = 0.0

func _update_effects(delta: float) -> void:
	var lv := storm * rain_fade
	var spd_f := lerpf(0.55, 1.0, lv)
	for k in drops.size():
		var d: Vector3 = drops[k]
		d.y += d.z * spd_f * delta
		d.x -= lerpf(30.0, 140.0, lv) * delta
		if d.y > view_h or d.x < -20.0:
			d = Vector3(randf() * (view_w + 200.0), -randf() * 60.0, randf_range(520.0, 800.0))
		drops[k] = d
	for k in range(leaf_drop.size() - 1, -1, -1):
		var ld: Dictionary = leaf_drop[k]
		ld["vy"] = float(ld["vy"]) + 90.0 * delta
		ld["alt"] = float(ld["alt"]) - float(ld["vy"]) * delta
		ld["rot"] = float(ld["rot"]) + 2.0 * delta
		if float(ld["alt"]) <= -10.0:
			leaf_drop.remove_at(k)
	_tick_parts(parts, delta)
	_tick_parts(hud_parts, delta)
	for k in range(floaters.size() - 1, -1, -1):
		var f2: Dictionary = floaters[k]
		f2["p"] = Vector2(f2["p"]) + Vector2(0, -40.0 * delta)
		f2["l"] = float(f2["l"]) - delta * 0.7
		if f2["l"] <= 0.0:
			floaters.remove_at(k)
	mt -= delta
	coach_t = maxf(0.0, coach_t - delta)
	if state == "end":
		fw_timer -= delta
		if fw_timer <= 0.0:
			fw_timer = randf_range(0.3, 0.6)
			firework(hud_parts, Vector2(randf_range(100.0, view_w - 100.0), randf_range(90.0, 260.0)))

func burst(arr: Array, c: Vector2, n: int, kind := "dot", cols: Array = []) -> void:
	for i in n:
		var a := randf() * TAU
		var sp := randf_range(50.0, 190.0)
		var col: Color = STAR_COLS[randi() % 5]
		if cols.size() > 0:
			col = cols[randi() % cols.size()]
		arr.append({"p": c, "v": Vector2(cos(a), sin(a) - 0.7) * sp, "l": 1.0, "c": col, "s": randf_range(2.0, 4.0), "g": 420.0, "k": kind, "r": randf() * TAU, "w": randf_range(-6.0, 6.0), "d": 1.0})

func firework(arr: Array, c: Vector2) -> void:
	var col: Color = STAR_COLS[randi() % 5]
	for i in 30:
		var a := i / 30.0 * TAU
		var sp := randf_range(90.0, 190.0)
		arr.append({"p": c, "v": Vector2(cos(a), sin(a)) * sp, "l": 1.6, "c": col, "s": randf_range(2.0, 3.6), "g": 110.0, "k": "dot", "r": 0.0, "w": 0.0, "d": 1.1})

func _tick_parts(arr: Array, delta: float) -> void:
	for k in range(arr.size() - 1, -1, -1):
		var p: Dictionary = arr[k]
		var v: Vector2 = p["v"]
		v.y += float(p["g"]) * delta
		p["v"] = v
		p["p"] = Vector2(p["p"]) + v * delta
		p["l"] = float(p["l"]) - delta * float(p.get("d", 1.1))
		if p["l"] <= 0.0:
			arr.remove_at(k)

# =====================================================================
# 12) HELPERS DE DESENHO
# =====================================================================
func _tex(path: String) -> Texture2D:
	if tex_cache.has(path):
		return tex_cache[path]
	var res: Texture2D = null
	if ResourceLoader.exists(path):
		res = load(path)
	tex_cache[path] = res
	return res

func _h(n: int) -> float:
	return fposmod(sin(float(n) * 12.9898) * 43758.5453, 1.0)

func set_layer(xf: Transform2D) -> void:
	cur_base = xf
	draw_set_transform_matrix(xf)

func make_xf(o: Vector2, rot: float, sx: float, sy: float, flip: float) -> Transform2D:
	var c := cos(rot)
	var s := sin(rot)
	return Transform2D(Vector2(c * sx * flip, s * sx * flip), Vector2(-s * sy, c * sy), o)

func env(c: Color, haze := 0.0) -> Color:
	var d := c.lerp(c * NIGHT_MUL, night)
	d = d * Color(1.0, 1.0 - 0.14 * warm, 1.0 - 0.38 * warm)
	d = d.lerp(d * Color(0.7, 0.75, 0.82), storm * 0.6)
	return d.lerp(sky_hor, haze * (1.0 - night * 0.5))

func txt(s: String, cx: float, y: float, size: int, col := Color.WHITE) -> void:
	draw_string(font, Vector2(cx - 300.0, y), s, HORIZONTAL_ALIGNMENT_CENTER, 600.0, size, col)

func txt_o(s: String, cx: float, y: float, size: int, col: Color, oc := Color("2a180a"), os := 5) -> void:
	draw_string_outline(font, Vector2(cx - 300.0, y), s, HORIZONTAL_ALIGNMENT_CENTER, 600.0, size, os, oc)
	draw_string(font, Vector2(cx - 300.0, y), s, HORIZONTAL_ALIGNMENT_CENTER, 600.0, size, col)

func ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 14:
		var a := i / 14.0 * TAU
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)

func leaf_poly(p: Vector2, s: float, rot: float) -> PackedVector2Array:
	var c := cos(rot)
	var sn := sin(rot)
	var out := PackedVector2Array()
	for q in [Vector2(-s, 0.0), Vector2(0.0, -s * 0.45), Vector2(s, 0.0), Vector2(0.0, s * 0.45)]:
		var qx: float = q.x
		var qy: float = q.y
		out.append(p + Vector2(qx * c - qy * sn, qx * sn + qy * c))
	return out

# Folha de oliveira (alongada, verde-prateada)
func draw_olive_leaf(p: Vector2, sz: float, rot: float) -> void:
	var c := cos(rot)
	var sn := sin(rot)
	var top := PackedVector2Array()
	var bot := PackedVector2Array()
	for k in range(0, 9):
		var u := k / 8.0
		var x := lerpf(-sz, sz, u)
		var w := sin(u * PI) * 0.26 * sz
		top.append(p + Vector2(x * c - (-w) * sn, x * sn + (-w) * c))
		bot.append(p + Vector2(x * c - w * sn, x * sn + w * c))
	var poly := PackedVector2Array()
	for q in top:
		poly.append(q)
	for k in range(bot.size() - 1, -1, -1):
		poly.append(bot[k])
	draw_colored_polygon(poly, Color("86a64c"))
	draw_colored_polygon(PackedVector2Array([top[1], top[4], top[7], p + Vector2(sz * 0.55 * c, sz * 0.55 * sn)]), Color("a9c670", 0.55))
	draw_line(p + Vector2(-sz * c, -sz * sn), p + Vector2(sz * c, sz * sn), Color("5e7a30"), 1.5)

func draw_parts(arr: Array) -> void:
	for p in arr:
		var a: float = clampf(p["l"], 0.0, 1.0)
		var col: Color = p["c"]
		col.a = a
		var pp: Vector2 = p["p"]
		var k: String = p.get("k", "dot")
		if k == "leaf":
			draw_colored_polygon(leaf_poly(pp, float(p["s"]), float(p["r"])), col)
		else:
			draw_circle(pp, float(p["s"]) * (0.6 + a * 0.4), col)

func draw_animal(i: int, xf: Transform2D, h: float, mod := Color.WHITE) -> void:
	draw_set_transform_matrix(cur_base * xf)
	var tx := _tex("res://assets/animals/%d.png" % i)
	if tx != null:
		var ts := tx.get_size()
		var sc := h / ts.y
		draw_texture_rect(tx, Rect2(-ts.x * sc / 2.0, -h, ts.x * sc, h), false, mod)
	else:
		var col := Color.from_hsv(fposmod(i * 0.137, 1.0), 0.45, 0.8)
		col.a = mod.a
		draw_circle(Vector2(0, -h * 0.42), h * 0.40, col)
		draw_circle(Vector2(h * 0.30, -h * 0.72), h * 0.21, col)
		draw_circle(Vector2(h * 0.36, -h * 0.76), h * 0.04, Color(1, 1, 0.6, mod.a))
	draw_set_transform_matrix(cur_base)

# ---------- Noé (imagens separadas assets/noe/frames/anim_n.png) ----------
func noe_tex(anim: String, i: int) -> Texture2D:
	if anim == "sleep":
		return _tex(NOE_DIR + "sleep.png")
	return _tex(NOE_DIR + "%s_%d.png" % [anim, i])

func _calc_noe_sc() -> void:
	var ref := _tex(NOE_DIR + "walk_0.png")
	noe_sc = NOE_DRAW_H / float(ref.get_height()) if ref != null else 1.0

# Desenha um frame do Noé (origem = pés, centrado em x). Todas as imagens usam a MESMA escala.
func draw_noe_at(o: Vector2, anim: String, frame: int, flip: float, sm := 1.0, mod := Color.WHITE, rot := 0.0) -> void:
	if noe_sc <= 0.0:
		_calc_noe_sc()
	var n: int = NOE_FRAMES.get(anim, 1)
	var tx := noe_tex(anim, clampi(frame, 0, n - 1))
	var fx := flip if NOE_FACES_RIGHT else -flip
	if tx == null:
		draw_set_transform_matrix(cur_base * make_xf(o, rot, sm, sm, fx))
		draw_colored_polygon(PackedVector2Array([Vector2(-14, -16), Vector2(14, -16), Vector2(11, -58), Vector2(-11, -58)]), Color(0.65, 0.2, 0.2, mod.a))
		draw_circle(Vector2(0, -68), 13.0, Color(0.91, 0.72, 0.53, mod.a))
		draw_colored_polygon(PackedVector2Array([Vector2(-9, -64), Vector2(9, -64), Vector2(0, -42)]), Color(0.92, 0.92, 0.92, mod.a))
		draw_set_transform_matrix(cur_base)
		return
	var sc := noe_sc * sm
	var w := float(tx.get_width()) * sc
	var h := float(tx.get_height()) * sc
	draw_set_transform_matrix(cur_base * make_xf(o + Vector2(0, NOE_Y_OFFSET), rot, 1.0, 1.0, fx))
	draw_texture_rect(tx, Rect2(-w / 2.0, -h, w, h), false, mod)
	draw_set_transform_matrix(cur_base)

# ---------- aves desenhadas por código ----------
# wa = posição da asa (-1 baixo .. +1 alto); folded = asas fechadas
func draw_bird(kind: String, p: Vector2, facing: float, wa: float, sz := 1.0, alpha := 1.0, is_wet := false, leaf := false, soil := false, folded := false) -> void:
	var dove_k := kind == "dove"
	var body := Color("f8f8f4") if dove_k else Color("1a1a24")
	var shade := body.darkened(0.14) if dove_k else body.lightened(0.14)
	if is_wet:
		body = body.darkened(0.15)
		shade = shade.darkened(0.15)
	body.a = alpha
	shade.a = alpha
	var s := 1.0 if dove_k else 1.25
	draw_set_transform_matrix(cur_base * make_xf(p, 0.0, sz, sz, facing))
	draw_colored_polygon(PackedVector2Array([Vector2(-12 * s, -3 * s), Vector2(-28 * s, -8 * s), Vector2(-27 * s, 0), Vector2(-12 * s, 3 * s)]), shade)
	var yt := -2.0 - 22.0 * wa + 8.0 * (1.0 - absf(wa))
	if folded:
		yt = 6.0
	var wing_back := PackedVector2Array([Vector2(2 * s, -2 * s), Vector2(-12 * s, -2 * s), Vector2(-20 * s, yt * s), Vector2(-6 * s, (yt - 2.0) * s)])
	draw_colored_polygon(wing_back, shade)
	ellipse(Vector2(0, 0), 15.0 * s, 9.0 * s, body)
	var wing_front := PackedVector2Array([Vector2(6 * s, -2 * s), Vector2(-8 * s, -2 * s), Vector2(-16 * s, (yt + 2.0) * s), Vector2(-2 * s, (yt - 1.0) * s)])
	draw_colored_polygon(wing_front, body)
	draw_circle(Vector2(14 * s, -5 * s), 6.5 * s, body)
	draw_colored_polygon(PackedVector2Array([Vector2(19 * s, -6 * s), Vector2(27 * s, -3 * s), Vector2(19 * s, -2 * s)]), Color("e8a84a", alpha) if dove_k else Color("55555f", alpha))
	draw_circle(Vector2(16 * s, -6.5 * s), 1.4 * s, Color(0.05, 0.05, 0.05, alpha) if dove_k else Color(0.9, 0.85, 0.7, alpha))
	if leaf:
		draw_colored_polygon(leaf_poly(Vector2(29, -3), 7.0, 0.2), Color("86a64c", alpha))
	if soil:
		draw_circle(Vector2(-2, 11), 3.5, Color("6a4a28", alpha))
	draw_line(Vector2(-2, 8 * s), Vector2(-3, 14 * s), Color("c8782a", alpha), 1.5)
	draw_line(Vector2(3, 8 * s), Vector2(4, 14 * s), Color("c8782a", alpha), 1.5)
	draw_set_transform_matrix(cur_base)

func draw_cage(p: Vector2, open_door: bool, kind: String, inside: bool) -> void:
	var r := Rect2(p.x - 20.0, p.y - 34.0, 40.0, 34.0)
	draw_rect(r, Color(0.1, 0.06, 0.03, 0.35))
	if inside:
		draw_bird(kind, p + Vector2(0, -16), 1.0, 0.0, 0.8, 1.0, false, false, false, true)
	for k in range(0, 5):
		var x := r.position.x + 4.0 + k * 8.0
		if open_door and k == 4:
			continue
		draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), Color("c8a050"), 1.5)
	draw_rect(Rect2(r.position.x - 2, r.position.y - 3, r.size.x + 4, 4), Color("7a4a24"))
	draw_rect(Rect2(r.position.x - 2, r.end.y - 1, r.size.x + 4, 4), Color("7a4a24"))
	draw_arc(Vector2(p.x, r.position.y - 3.0), 8.0, PI, TAU, 8, Color("c8a050"), 2.0)

# =====================================================================
# 13) DESENHO PRINCIPAL
# =====================================================================
func _draw() -> void:
	match phase:
		"ark":
			draw_ark_scene()
		"cages":
			draw_ark_scene()
		"flight":
			draw_flight()
		_:
			draw_cutscene()
	set_layer(Transform2D.IDENTITY)
	draw_hud()

# ---------------------------------------------------------------------
# 13.1) INTERIOR DA ARCA
# ---------------------------------------------------------------------
func _rock_xf() -> Transform2D:
	var rot := sin(t * 0.6) * 0.012 + sin(t * 1.7) * 0.004 + sin(t * 3.0) * 0.012 * swell
	var pivot := Vector2(view_w * 0.5, view_h * 0.5)
	return Transform2D(0.0, pivot) * Transform2D(rot, Vector2.ZERO) * Transform2D(0.0, -pivot)

func ceil_y(f: int) -> float:
	return fy(f + 1) + 18.0 if f < 2 else fy(2) - CEIL_H

func draw_ark_scene() -> void:
	var rn := noe_prev.lerp(noe, clampf(acc / STEP, 0.0, 1.0))
	set_layer(_rock_xf() * Transform2D(0.0, Vector2(-cam_draw, off_y)))
	draw_rect(Rect2(cam_draw - 200.0, -200.0, view_w + 400.0, view_h + 400.0), Color("100a06"))
	draw_ark_structure()
	draw_ark_pens()
	draw_ark_decor_back()
	draw_ark_decor_front()
	draw_ark_noe(rn)
	draw_ark_birds_flying()
	for d in drips:
		var dx: float = d["x"]
		var dy: float = d["y"]
		draw_line(Vector2(dx, dy), Vector2(dx, dy + 8.0), Color(0.6, 0.7, 0.9, 0.45), 1.5)
	# ---- escuridão com a luz da lamparina ----
	set_layer(Transform2D.IDENTITY)
	var lamp_w := Vector2(rn.x + face * 26.0, rn.y - 58.0 + sin(t * 4.0) * 1.5)
	var lp := Vector2(lamp_w.x - cam_draw, lamp_w.y + off_y)
	var rad := lamp_radius()
	var d_col := Color(0.02, 0.02, 0.07, DARK_A)
	var rc := Rect2(lp.x - rad, lp.y - rad, rad * 2.0, rad * 2.0)
	draw_rect(Rect2(0, 0, view_w, maxf(0.0, rc.position.y)), d_col)
	draw_rect(Rect2(0, rc.end.y, view_w, maxf(0.0, view_h - rc.end.y)), d_col)
	draw_rect(Rect2(0, maxf(0.0, rc.position.y), maxf(0.0, rc.position.x), minf(rc.size.y, view_h - maxf(0.0, rc.position.y))), d_col)
	draw_rect(Rect2(rc.end.x, maxf(0.0, rc.position.y), maxf(0.0, view_w - rc.end.x), minf(rc.size.y, view_h - maxf(0.0, rc.position.y))), d_col)
	draw_texture_rect(light_tex, rc, false)
	if lamp_on:
		draw_texture_rect(warm_tex, rc, false, Color(1, 1, 1, 0.22))
	draw_circle(lp, 6.0, Color(1.0, 0.9, 0.55, 0.95 if lamp_on else 0.25))
	if phase == "cages":
		var fa := clampf((cs_t - 2.2) / 1.2, 0.0, 1.0)  # luz branca da saída
		draw_rect(Rect2(0, 0, view_w, view_h), Color(1, 1, 0.92, fa))

func draw_ark_structure() -> void:
	var x0 := maxf(0.0, cam_draw - 60.0)
	var x1 := minf(ARK_W, cam_draw + view_w + 60.0)
	for f in 3:
		var top := ceil_y(f)
		var bot := fy(f)
		draw_rect(Rect2(x0, top, x1 - x0, bot - top), Color("4a2e18"))
		var x := floorf(x0 / 46.0) * 46.0
		while x < x1:
			var r := _h(int(x / 46.0) + f * 91)
			draw_line(Vector2(x, top), Vector2(x, bot), Color("3a2210").lerp(Color("5e3c1e"), r), 2.0)
			if r > 0.8:
				draw_circle(Vector2(x + 14.0, top + 30.0 + r * 60.0), 3.0, Color("2a180a"))
			x += 46.0
		draw_rect(Rect2(x0, top, x1 - x0, 12.0), Color("2a180a"))
		var b := floorf(x0 / 300.0) * 300.0
		while b < x1:
			draw_rect(Rect2(b - 7.0, top, 14.0, bot - top), Color("3a2210"))
			b += 300.0
	for f in 3:
		var sy := fy(f)
		draw_rect(Rect2(x0, sy, x1 - x0, 18.0 if f > 0 else 70.0), Color("6a4524"))
		draw_rect(Rect2(x0, sy, x1 - x0, 3.0), Color("8a5a2a"))
	for lad in LADDERS:
		var lx: float = lad["x"]
		if lx < cam_draw - 50.0 or lx > cam_draw + view_w + 50.0:
			continue
		var ya := fy(int(lad["b"]))
		var yb := fy(int(lad["a"]))
		draw_rect(Rect2(lx - 34.0, ya, 68.0, 18.0), Color("0a0604"))
		var y := yb
		while y > ya - 24.0:
			draw_line(Vector2(lx - LADDER_HALF, y), Vector2(lx + LADDER_HALF, y), Color("a8723a"), 3.0)
			draw_line(Vector2(lx - LADDER_HALF, y + 1.5), Vector2(lx + LADDER_HALF, y + 1.5), Color("6a4020"), 1.0)
			y -= LADDER_STEP
		for sx in [-1.0, 1.0]:
			draw_line(Vector2(lx + sx * LADDER_HALF, ya - 26.0), Vector2(lx + sx * LADDER_HALF, yb), Color("8a5a2a"), 5.0)
			draw_line(Vector2(lx + sx * LADDER_HALF - 1.5, ya - 26.0), Vector2(lx + sx * LADDER_HALF - 1.5, yb), Color("b07a40"), 1.5)
	draw_rect(Rect2(-30.0, 0.0, 30.0, 700.0), Color("2a180a"))
	draw_rect(Rect2(ARK_W, 0.0, 30.0, 700.0), Color("2a180a"))

func _near_spot(f: int, x: float) -> bool:
	for sp in RAVEN_SPOTS:
		if int(sp[0]) == f and absf(float(sp[1]) - x) < 110.0:
			return true
	for sp in DOVE_SPOTS:
		if int(sp[0]) == f and absf(float(sp[1]) - x) < 110.0:
			return true
	for sp in DECOY_SACKS:
		if int(sp[0]) == f and absf(float(sp[1]) - x) < 90.0:
			return true
	return false

func draw_ark_pens() -> void:
	for f in 3:
		var floor_y := fy(f)
		var k0 := int(floorf((cam_draw - 80.0) / 190.0))
		for k in range(k0, k0 + int(view_w / 190.0) + 3):
			var x := 150.0 + k * 190.0
			if x < 60.0 or x > ARK_W - 60.0:
				continue
			var near_lad := false
			for lad in LADDERS:
				if absf(float(lad["x"]) - x) < 95.0:
					near_lad = true
			if near_lad or _near_spot(f, x):
				continue
			var id: int = PEN_ANIMALS[int(_h(f * 97 + k * 13) * PEN_ANIMALS.size()) % PEN_ANIMALS.size()]
			var ah := 58.0 + (id % 3) * 6.0
			draw_rect(Rect2(x - 55.0, floor_y - 12.0, 110.0, 12.0), Color("8a6a30"))
			draw_animal(id, make_xf(Vector2(x, floor_y - 6.0), sin(t * 1.4 + k) * 0.02, 1.0, 1.0 + sin(t * 2.0 + k) * 0.015, 1.0 if k % 2 == 0 else -1.0), ah, Color(0.8, 0.75, 0.7))
			draw_line(Vector2(x - 55.0, floor_y), Vector2(x - 55.0, floor_y - 52.0), Color("7a4a24"), 5.0)
			draw_line(Vector2(x + 55.0, floor_y), Vector2(x + 55.0, floor_y - 52.0), Color("7a4a24"), 5.0)
			draw_line(Vector2(x - 55.0, floor_y - 20.0), Vector2(x + 55.0, floor_y - 20.0), Color("6a3e1a"), 4.0)
			draw_line(Vector2(x - 55.0, floor_y - 44.0), Vector2(x + 55.0, floor_y - 44.0), Color("6a3e1a"), 4.0)

func draw_sack_pile(x: float, floor_y: float) -> void:
	for o in [Vector3(-22, 0, 1.0), Vector3(6, 0, 1.1), Vector3(-8, -22, 1.0), Vector3(22, -14, 0.9)]:
		var c := Color("b8955a").lerp(Color("8a6a38"), _h(int(x + o.x)) * 0.6)
		ellipse(Vector2(x + o.x, floor_y - 14.0 + o.y), 17.0 * o.z, 15.0 * o.z, c)
		draw_line(Vector2(x + o.x - 5.0, floor_y - 26.0 + o.y), Vector2(x + o.x + 5.0, floor_y - 26.0 + o.y), Color("5a3a1a"), 2.0)

func draw_beams(x: float, floor_y: float) -> void:
	var top := floor_y - CEIL_H + 8.0
	draw_colored_polygon(PackedVector2Array([Vector2(x - 46, top), Vector2(x - 34, top), Vector2(x + 46, top + 52), Vector2(x + 34, top + 52)]), Color("5a3418"))
	draw_colored_polygon(PackedVector2Array([Vector2(x + 34, top), Vector2(x + 46, top), Vector2(x - 34, top + 52), Vector2(x - 46, top + 52)]), Color("6a4020"))
	draw_rect(Rect2(x - 52.0, top + 44.0, 104.0, 8.0), Color("4a2a12"))

# decoração ATRÁS das aves escondidas (cordas, barris, lanternas apagadas)
func draw_ark_decor_back() -> void:
	for f in 3:
		var floor_y := fy(f)
		var x := floorf((cam_draw - 40.0) / 300.0) * 300.0
		while x < cam_draw + view_w + 40.0:
			var r := _h(int(x / 300.0) * 7 + f * 31)
			if r > 0.45 and x > 60.0 and x < ARK_W - 60.0 and not _near_spot(f, x + 150.0):
				var bx := x + 150.0
				draw_rect(Rect2(bx - 16.0, floor_y - 34.0, 32.0, 34.0), Color("6a4020"))
				draw_line(Vector2(bx - 16.0, floor_y - 24.0), Vector2(bx + 16.0, floor_y - 24.0), Color("2a180a"), 3.0)
				draw_line(Vector2(bx - 16.0, floor_y - 10.0), Vector2(bx + 16.0, floor_y - 10.0), Color("2a180a"), 3.0)
			var lx := x + 60.0 + r * 120.0
			draw_line(Vector2(lx, ceil_y(f)), Vector2(lx, ceil_y(f) + 30.0), Color("3a2a1a"), 2.0)
			draw_rect(Rect2(lx - 6.0, ceil_y(f) + 30.0, 12.0, 16.0), Color("5a4a2a"))
			x += 300.0
	for b in birds:
		if b["state"] == "hidden" and float(b["vis"]) > 0.01:
			var bp := _bird_pos(b)
			var kind: String = b["kind"]
			draw_bird(kind, bp, -1.0 if float(b["x"]) > noe.x else 1.0, sin(t * 3.0) * 0.1, 1.0, float(b["vis"]), false, false, false, true)

# decoração À FRENTE das aves (sacos, madeiras) = esconde parte da ave
func draw_ark_decor_front() -> void:
	for sp in DOVE_SPOTS:
		draw_sack_pile(float(sp[1]), fy(int(sp[0])))
	for sp in RAVEN_SPOTS:
		draw_beams(float(sp[1]), fy(int(sp[0])))
	for sp in DECOY_SACKS:
		draw_sack_pile(float(sp[1]), fy(int(sp[0])))

func draw_ark_noe(rn: Vector2) -> void:
	var o := Vector2(rn.x, rn.y)
	var anim := "walk"
	var frame := 0
	if catch_t >= 0.0:
		anim = "collect"
		frame = mini(int(catch_t / 0.16), 5)
	elif phase == "cages":
		anim = "collect"
		frame = int(cs_t / 0.4) % 6
	elif climbing:
		# de costas, mão e perna contrárias; a imagem acompanha os degraus
		# (cada degrau = 16 px; ciclo de 4 imagens = 2 degraus)
		anim = "climb"
		var lad: Dictionary = LADDERS[climb_lad]
		frame = int(fposmod(fy(int(lad["a"])) - noe.y, LADDER_STEP * 2.0) / (LADDER_STEP * 0.5)) % 4
	elif absf(noe.x - noe_prev.x) > 0.0001:
		frame = int(walk_dist / WALK_STRIDE) % 5
	draw_noe_at(o, anim, frame, 1.0 if climbing else face)
	if climbing:
		# a subir: a lamparina vai pendurada no cinto
		var bl := Vector2(o.x + 14.0, o.y - 30.0 + sin(t * 9.0) * 1.5)
		draw_line(bl + Vector2(0, -8), bl + Vector2(0, -2), Color("3a2a1a"), 1.5)
		draw_rect(Rect2(bl.x - 5.0, bl.y - 2.0, 10.0, 13.0), Color("c8a050") if lamp_on else Color("5a4a30"))
		if lamp_on:
			draw_circle(bl + Vector2(0, 4), 3.0, Color("fff0a0"))
		return
	# lamparina na mão
	var lh := Vector2(o.x + face * 26.0, o.y - 58.0 + sin(t * 4.0) * 1.5)
	draw_line(lh + Vector2(0, -8), lh + Vector2(0, -2), Color("3a2a1a"), 1.5)
	draw_rect(Rect2(lh.x - 5.0, lh.y - 2.0, 10.0, 13.0), Color("c8a050") if lamp_on else Color("5a4a30"))
	if lamp_on:
		draw_circle(lh + Vector2(0, 4), 3.0, Color("fff0a0"))
	if phase == "cages":
		draw_cage(o + Vector2(70, 0), false, "raven", true)
		draw_cage(o + Vector2(120, 0), false, "dove", true)

func draw_ark_birds_flying() -> void:
	for b in birds:
		var st: String = b["state"]
		if st == "flying" or st == "catching":
			var bp := _bird_pos(b)
			var kind: String = b["kind"]
			draw_bird(kind, bp, -1.0 if st == "flying" and (b["to"] as Vector2).x < (b["from"] as Vector2).x else 1.0, sin(t * 20.0), 1.0, 1.0)

# ---------------------------------------------------------------------
# 13.2) CÉU / MAR (partilhado pelas cenas exteriores e pelo voo)
# ---------------------------------------------------------------------
func draw_sky() -> void:
	var top := sky_top.lerp(Color("39435a"), storm * 0.75)
	var mid := sky_mid.lerp(Color("4a5368"), storm * 0.75)
	var hor := sky_hor.lerp(Color("606a7e"), storm * 0.7)
	var m := 60.0
	var my := off_y + 200.0
	var hy := off_y + 360.0
	draw_polygon(PackedVector2Array([Vector2(-m, -m), Vector2(view_w + m, -m), Vector2(view_w + m, my), Vector2(-m, my)]), PackedColorArray([top, top, mid, mid]))
	draw_polygon(PackedVector2Array([Vector2(-m, my), Vector2(view_w + m, my), Vector2(view_w + m, hy), Vector2(-m, hy)]), PackedColorArray([mid, mid, hor, hor]))
	draw_rect(Rect2(-m, hy, view_w + 2.0 * m, view_h - hy + m), hor)

func draw_celestials() -> void:
	var clear := 1.0 - storm
	if night > 0.05:
		for k in 60:
			var tw := (0.5 + 0.5 * sin(t * 2.0 + k)) * night * clear
			draw_circle(Vector2(fposmod(k * 97.3, view_w), fposmod(k * 53.7, off_y + 230.0) + 6.0), 2.0 if k % 9 == 0 else 1.2, Color(1, 1, 0.92, tw * 0.9))
	if sun_vis > 0.0:
		var sc := Color("fff4c2").lerp(Color("ff9a45"), warm)
		for rr in [[130.0, 0.05], [85.0, 0.08], [56.0, 0.14]]:
			draw_circle(sun_pos, rr[0], Color(sc.r, sc.g, sc.b, float(rr[1]) * clear))
		draw_circle(sun_pos, 33.0, Color(sc.r, sc.g, sc.b, clear))
		draw_circle(sun_pos, 27.0, Color(1, 1, 0.92, 0.9 * clear))
		var ra := 0.12 * (1.0 - night) * clear
		for k in 6:
			var ang := PI * 0.5 + (k - 2.5) * 0.25 + sin(t * 0.15 + k) * 0.05
			var p1 := sun_pos + Vector2(cos(ang - 0.04), sin(ang - 0.04)) * 900.0
			var p2 := sun_pos + Vector2(cos(ang + 0.04), sin(ang + 0.04)) * 900.0
			draw_polygon(PackedVector2Array([sun_pos, p1, p2]), PackedColorArray([Color(sc.r, sc.g, sc.b, ra), Color(sc.r, sc.g, sc.b, 0.0), Color(sc.r, sc.g, sc.b, 0.0)]))
	if moon_vis > 0.0:
		var ma := clear * clampf(night * 1.3, 0.0, 1.0)
		for rr in [[110.0, 0.05], [70.0, 0.09], [46.0, 0.15]]:
			draw_circle(moon_pos, rr[0], Color(0.85, 0.9, 1.0, float(rr[1]) * ma))
		draw_circle(moon_pos, 30.0, Color(0.96, 0.95, 0.88, ma))
		draw_circle(moon_pos + Vector2(-9, -6), 6.0, Color(0.8, 0.8, 0.74, 0.5 * ma))
		draw_circle(moon_pos + Vector2(8, 5), 8.0, Color(0.8, 0.8, 0.74, 0.4 * ma))

func draw_clouds() -> void:
	for k in 7:
		var spd := 5.0 + (k % 3) * 4.0
		var cx := fposmod(t * spd + k * 210.0 - cam_draw * (0.03 + 0.015 * (k % 3)), view_w + 420.0) - 210.0
		var cy := off_y + 40.0 + k * 24.0 + sin(k * 3.1) * 10.0
		var sz := 22.0 + float((k * 7) % 5) * 5.0 + storm * 8.0
		var base := env(Color(0.98, 0.99, 1.0), 0.1).lerp(Color(0.3, 0.33, 0.4), storm * 0.85)
		var shade := base.darkened(0.14)
		var m := sz / 22.0
		for o in CLOUD_BLOBS:
			draw_circle(Vector2(cx, cy) + Vector2(o.x, o.y + 5.0) * m, o.z * sz, shade)
		for o in CLOUD_BLOBS:
			draw_circle(Vector2(cx, cy) + Vector2(o.x, o.y) * m, o.z * sz * 0.95, base)

# Mar: faixa com gradiente e camadas de ondas. top = superfície, scroll = parallax
func draw_sea(top: float, scroll: float, from_layer: int, to_layer: int, fill := true) -> void:
	if fill:
		var c0 := env(Color("3a9bc4"), 0.2)
		var c1 := env(Color("1b5f88"))
		draw_polygon(PackedVector2Array([Vector2(-60, top), Vector2(view_w + 60, top), Vector2(view_w + 60, view_h + 60), Vector2(-60, view_h + 60)]), PackedColorArray([c0, c0, c1, c1]))
	for i in range(from_layer, to_layer):
		var pts := PackedVector2Array()
		var yb := top + 4.0 + i * 16.0
		var f := 0.5 + i * 0.12
		var x := -40.0
		while x <= view_w + 60.0:
			pts.append(Vector2(x, yb + sin((x + scroll * f) * 0.02 + t * (0.8 + i * 0.2)) * (2.0 + i * 0.8)))
			x += 24.0
		draw_polyline(pts, Color(1, 1, 1, 0.2 + 0.05 * i), 2.0)

# ---------------------------------------------------------------------
# 13.3) CENAS NO CONVÉS / FORA DA ARCA
# ---------------------------------------------------------------------
func _cs_u(a: float, b: float) -> float:
	return clampf((cs_t - a) / (b - a), 0.0, 1.0)

func draw_deck(dk_y: float) -> void:
	draw_rect(Rect2(-60, dk_y, view_w + 120.0, view_h - dk_y + 60.0), env(Color("7a4a24")))
	draw_rect(Rect2(-60, dk_y, view_w + 120.0, 6.0), env(Color("a8723a")))
	var x := -40.0
	while x < view_w + 60.0:
		draw_line(Vector2(x, dk_y), Vector2(x, view_h + 60.0), env(Color("5a3418")), 2.0)
		x += 70.0
	# grade da amurada ao fundo
	var px := 20.0
	while px < view_w + 60.0:
		draw_rect(Rect2(px, dk_y - 112.0, 8.0, 112.0), env(Color("6a4020")))
		px += 90.0
	draw_rect(Rect2(-60, dk_y - 116.0, view_w + 120.0, 8.0), env(Color("8a5a2a")))
	draw_rect(Rect2(-60, dk_y - 62.0, view_w + 120.0, 5.0), env(Color("6a4020")))
	# parede da cabine, à esquerda
	draw_rect(Rect2(-60, dk_y - 200.0, 70.0, 200.0), env(Color("4a2e18")))

func draw_land_horizon(hz: float, u: float) -> void:
	if u <= 0.0:
		return
	var pts := PackedVector2Array()
	var x0 := view_w * 0.55
	var n := 24
	for i in range(0, n + 1):
		var x := lerpf(x0, view_w + 20.0, i / float(n))
		pts.append(Vector2(x, hz - u * (18.0 + sin(i * 0.9) * 8.0) * sin(float(i) / float(n) * PI * 0.8 + 0.3)))
	var poly := pts.duplicate()
	poly.append(Vector2(view_w + 20.0, hz + 2.0))
	poly.append(Vector2(x0, hz + 2.0))
	draw_colored_polygon(poly, env(Color("5a9a58"), 0.35))

func draw_cutscene() -> void:
	var dk_y := view_h - 84.0
	var nx := view_w * 0.2
	var cage_r := Vector2(nx + 86.0, dk_y)
	var cage_d := Vector2(nx + 140.0, dk_y)
	var hand := Vector2(nx + 46.0, dk_y - 74.0)
	var hz := view_h * 0.50 + sea_drop
	var rock := sin(t * 0.8) * 0.008
	if phase == "wait7":
		rock = sin(t * 1.5) * 0.02
	var pivot := Vector2(view_w * 0.5, view_h)
	var rx := Transform2D(0.0, pivot) * Transform2D(rock, Vector2.ZERO) * Transform2D(0.0, -pivot)
	var zx := Transform2D.IDENTITY
	var leaf_p := hand + Vector2(10, -10)
	if phase == "final" and zoom_z > 1.0:
		zoom_pivot = leaf_p
		zx = Transform2D(Vector2(zoom_z, 0.0), Vector2(0.0, zoom_z), zoom_pivot - zoom_pivot * zoom_z)
	set_layer(zx * rx)
	draw_sky()
	draw_celestials()
	draw_clouds()
	draw_sea(hz, 0.0, 0, 6)
	if phase == "final":
		draw_land_horizon(hz, clampf(cs_t / 6.0, 0.0, 1.0))
	draw_deck(dk_y)
	var feet := Vector2(nx, dk_y + 8.0)
	match phase:
		"deck":
			draw_noe_at(feet, "walk", 0, 1.0)
			draw_cage(cage_r, false, "raven", true)
			draw_cage(cage_d, false, "dove", true)
		"raven":
			var u0 := _cs_u(0.0, 1.2)
			if cs_t < 1.2:
				draw_noe_at(feet, "collect", mini(int(u0 * 6.0), 5), 1.0)
			else:
				draw_noe_at(feet, "walk", 0, 1.0)
			draw_cage(cage_r, cs_t >= 0.6, "raven", cs_t < 1.2)
			draw_cage(cage_d, false, "dove", true)
			if cs_t >= 1.2:
				var u := _cs_u(1.2, 6.4)
				var px := cage_r.x + u * (view_w * 1.1 - cage_r.x)
				var py := cage_r.y - 40.0 - u * dk_y * 0.45 + sin(u * 22.0) * 10.0 * (1.0 - u * 0.5)
				draw_bird("raven", Vector2(px, py), 1.0, sin(t * 14.0), lerpf(1.1, 0.35, u))
		"dove1":
			_draw_dove1(feet, cage_r, cage_d, hand, hz, dk_y)
		"wait7":
			draw_noe_at(feet, "sleep", 0, 1.0)
			draw_cage(cage_r, false, "raven", false)
			draw_cage(cage_d, false, "dove", true)
			for k in 3:
				var zu := fposmod(t * 0.5 + k * 0.33, 1.0)
				txt_o("z", feet.x + 30.0 + zu * 24.0, feet.y - 70.0 - zu * 50.0, 20 + k * 4, Color(1, 1, 1, 1.0 - zu), Color(0.1, 0.1, 0.2, 1.0 - zu), 3)
		"dove2":
			_draw_dove2(feet, hand, dk_y)
		"final":
			_draw_final(feet, hand, hz, leaf_p)
	if storm > 0.02:
		set_layer(Transform2D.IDENTITY)
		draw_rain()
		set_layer(zx * rx)
	set_layer(Transform2D.IDENTITY)
	# portinhola da câmara a abrir: revela o exterior
	if phase == "deck":
		var open_u := _cs_u(0.0, 1.8)
		var wdt := view_w * 0.5 * (1.0 - open_u * open_u)
		if wdt > 1.0:
			draw_rect(Rect2(0, 0, wdt, view_h), Color("2a1a0c"))
			draw_rect(Rect2(view_w - wdt, 0, wdt, view_h), Color("2a1a0c"))
			draw_rect(Rect2(wdt - 8.0, 0, 8.0, view_h), Color("4a2e18"))
			draw_rect(Rect2(view_w - wdt, 0, 8.0, view_h), Color("4a2e18"))
		var la := open_u * (1.0 - _cs_u(3.0, 5.0)) * 0.12
		draw_polygon(PackedVector2Array([Vector2(view_w * 0.3, 0), Vector2(view_w * 0.5, 0), Vector2(view_w * 0.6, view_h), Vector2(view_w * 0.2, view_h)]), PackedColorArray([Color(1, 0.95, 0.7, la), Color(1, 0.95, 0.7, la), Color(1, 0.95, 0.7, 0.0), Color(1, 0.95, 0.7, 0.0)]))
	# vinheta; no zoom final escurece os cantos
	var vg := 0.2 + (zoom_z - 1.0) * 0.22 if phase == "final" else 0.2
	var m := 140.0 + (zoom_z - 1.0) * 60.0
	var d := Color(0, 0, 0, clampf(vg, 0.0, 0.8))
	var z := Color(0, 0, 0, 0.0)
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(m, 0), Vector2(m, view_h), Vector2(0, view_h)]), PackedColorArray([d, z, z, d]))
	draw_polygon(PackedVector2Array([Vector2(view_w - m, 0), Vector2(view_w, 0), Vector2(view_w, view_h), Vector2(view_w - m, view_h)]), PackedColorArray([z, d, d, z]))
	# fade de entrada/saída entre cenas
	var fa2 := maxf(1.0 - cs_t / 0.5, 0.0)
	if phase == "dove2":
		fa2 = maxf(fa2, _cs_u(6.4, 7.0))
	if phase == "final":
		fa2 = maxf(fa2, _cs_u(10.6, 11.5))
		draw_rect(Rect2(0, 0, view_w, view_h), Color(1, 1, 0.95, 0.0))
	if fa2 > 0.0:
		draw_rect(Rect2(0, 0, view_w, view_h), Color(1, 1, 0.95, fa2))

func _draw_dove1(feet: Vector2, cage_r: Vector2, cage_d: Vector2, hand: Vector2, hz: float, dk_y: float) -> void:
	draw_cage(cage_r, false, "raven", false)
	var wa := sin(t * 14.0)
	if cs_t < 1.2:
		draw_noe_at(feet, "collect", mini(int(_cs_u(0.0, 1.2) * 6.0), 5), 1.0)
		draw_cage(cage_d, cs_t >= 0.6, "dove", true)
		return
	draw_cage(cage_d, true, "dove", false)
	var p := Vector2.ZERO
	var folded := false
	var amp := 1.0
	if cs_t < 3.0:
		var u := _cs_u(1.2, 3.0)
		var e := u * u * (3.0 - 2.0 * u)
		p = cage_d.lerp(Vector2(view_w * 0.55, hz - 136.0), e) + Vector2(0, -sin(u * PI) * 40.0)
		draw_noe_at(feet, "walk", 0, 1.0)
	elif cs_t < 7.4:
		var u2 := _cs_u(3.0, 7.4)
		p = Vector2(view_w * (0.55 + 0.28 * sin(u2 * TAU * 1.3)), hz - 36.0 - 100.0 * absf(cos(u2 * PI * 3.0)))
		draw_noe_at(feet, "walk", 0, 1.0)
	elif cs_t < 9.6:
		var u3 := _cs_u(7.4, 9.6)
		var e3 := u3 * u3 * (3.0 - 2.0 * u3)
		var start := Vector2(view_w * 0.82, hz - 136.0)
		p = start.lerp(hand + Vector2(14.0, -8.0), e3) + Vector2(0, sin(u3 * PI) * 30.0)
		amp = 0.45
		wa = sin(t * 7.0) * 0.6
		draw_noe_at(feet, "collect", mini(int(u3 * 4.0), 3), 1.0)
	else:
		p = hand + Vector2(14.0, -8.0)
		folded = true
		draw_noe_at(feet, "collect", mini(int(_cs_u(9.6, 11.0) * 2.0) + 4, 5), 1.0)
	draw_bird("dove", p, -1.0 if (cs_t > 7.4 and cs_t < 9.6) else 1.0, wa * amp, 1.15, 1.0, false, false, false, folded)

func _draw_dove2(feet: Vector2, hand: Vector2, dk_y: float) -> void:
	var perch := Vector2(view_w * 0.82, dk_y - 118.0)
	var dove_p := perch
	var folded := false
	var wa := sin(t * 14.0)
	var fcg := -1.0
	if cs_t < 1.2:
		folded = true
		draw_noe_at(feet, "walk", 0, 1.0)
	elif cs_t < 3.6:
		var u := _cs_u(1.2, 3.6)
		var e := u * u * (3.0 - 2.0 * u)
		dove_p = perch.lerp(hand + Vector2(14.0, -8.0), e) + Vector2(0, -sin(u * PI) * 50.0)
		draw_noe_at(feet, "walk", 0, 1.0)
	elif cs_t < 5.0:
		dove_p = hand + Vector2(14.0, -8.0)
		folded = true
		fcg = 1.0
		draw_noe_at(feet, "collect", mini(int(_cs_u(3.6, 5.0) * 6.0), 5), 1.0)
	else:
		var u2 := _cs_u(5.0, 6.8)
		fcg = 1.0
		dove_p = (hand + Vector2(14.0, -8.0)) + Vector2(u2 * view_w * 0.9, -u2 * 140.0 + sin(u2 * 20.0) * 8.0)
		draw_noe_at(feet, "collect", 5, 1.0)
	draw_bird("dove", dove_p, fcg, wa, 1.15, 1.0, false, false, false, folded)

func _draw_final(feet: Vector2, hand: Vector2, hz: float, leaf_p: Vector2) -> void:
	var dp := Vector2.ZERO
	var folded := false
	var show_leaf_beak := true
	var wa := sin(t * 12.0)
	if cs_t < 2.5:
		var u := _cs_u(0.0, 2.5)
		var e := u * u * (3.0 - 2.0 * u)
		dp = Vector2(view_w + 60.0, hz - 100.0).lerp(hand + Vector2(14.0, -8.0), e) + Vector2(0, sin(u * PI) * 24.0)
		draw_noe_at(feet, "walk", 0, 1.0)
	elif cs_t < 4.0:
		dp = hand + Vector2(14.0, -8.0)
		folded = true
		draw_noe_at(feet, "collect", mini(int(_cs_u(2.5, 4.0) * 6.0), 5), 1.0)
	else:
		draw_noe_at(feet, "collect", 5, 1.0)
		show_leaf_beak = false
		var u2 := _cs_u(4.5, 7.0)
		dp = hand + Vector2(14.0, -8.0) + Vector2(u2 * u2 * view_w * 0.8, -u2 * 120.0)
	if cs_t < 4.5:
		draw_bird("dove", dp, -1.0, wa * (0.2 if folded else 1.0), 1.15, 1.0, false, show_leaf_beak, has_soil, folded)
	else:
		draw_bird("dove", dp, 1.0, wa, 1.15 * (1.0 - _cs_u(4.5, 7.0) * 0.6), 1.0 - _cs_u(6.0, 7.0), false, false, has_soil)
	# a folha passa do bico para a mão de Noé
	if cs_t >= 3.4:
		var lu := _cs_u(3.4, 5.0)
		var lstart := hand + Vector2(40.0, -6.0)
		var lp := lstart.lerp(leaf_p, lu)
		draw_olive_leaf(lp, 9.0 + lu * 4.0, -0.4 + lu * 0.3)
		if has_soil and lu >= 1.0:
			draw_circle(leaf_p + Vector2(18, 8), 4.5, Color("6a4a28"))
		if cs_t > 6.5:
			for k in 6:
				var a := t * 1.2 + k * TAU / 6.0
				var r := 14.0 + sin(t * 3.0 + k) * 3.0
				draw_circle(leaf_p + Vector2(cos(a) * r, sin(a) * r * 0.7), 1.6, Color(1, 0.95, 0.7, 0.7))

# ---------------------------------------------------------------------
# 13.4) VOO DA POMBA (3.ª VIAGEM)
# ---------------------------------------------------------------------
func draw_flight() -> void:
	set_layer(Transform2D.IDENTITY)
	var sy := sea_y()
	draw_sky()
	draw_celestials()
	draw_clouds()
	# névoa no horizonte
	var hc := sky_hor
	draw_polygon(PackedVector2Array([Vector2(0, sy - 120.0), Vector2(view_w, sy - 120.0), Vector2(view_w, sy), Vector2(0, sy)]), PackedColorArray([Color(hc.r, hc.g, hc.b, 0.0), Color(hc.r, hc.g, hc.b, 0.0), Color(hc.r, hc.g, hc.b, 0.35), Color(hc.r, hc.g, hc.b, 0.35)]))
	draw_thermals()
	draw_winds()
	draw_sea(sy, cam_draw, 0, 3, true)
	draw_terrain()
	draw_logs()
	draw_sea(sy, cam_draw, 3, 6, false)
	draw_flight_actors()
	draw_parts(hud_parts)
	draw_strip()

func draw_thermals() -> void:
	var sy := sea_y()
	for th in THERMALS:
		var cx: float = th[0]
		var w: float = th[1]
		var sx := cx - cam_draw
		if sx < -w or sx > view_w + w:
			continue
		var c0 := Color(1.0, 0.82, 0.40, 0.28)
		var c1 := Color(1.0, 0.82, 0.40, 0.06)
		draw_polygon(PackedVector2Array([Vector2(sx - w * 0.5, sy), Vector2(sx + w * 0.5, sy), Vector2(sx + w * 0.5 + sin(t) * 6.0, 10.0), Vector2(sx - w * 0.5 + sin(t) * 6.0, 10.0)]), PackedColorArray([c0, c0, c1, c1]))
		draw_line(Vector2(sx - w * 0.5, sy), Vector2(sx - w * 0.5, 10.0), Color(1.0, 0.9, 0.5, 0.35), 2.0)
		draw_line(Vector2(sx + w * 0.5, sy), Vector2(sx + w * 0.5, 10.0), Color(1.0, 0.9, 0.5, 0.35), 2.0)
		# setas a subir: "ar quente sobe"
		for k in 5:
			var yy := sy - fposmod(t * 80.0 + k * 70.0, sy - 40.0)
			var xo := sin(t * 1.2 + k * 1.9) * w * 0.25
			draw_polyline(PackedVector2Array([Vector2(sx + xo - 12.0, yy + 9.0), Vector2(sx + xo, yy - 5.0), Vector2(sx + xo + 12.0, yy + 9.0)]), Color(1.0, 0.95, 0.6, 0.7), 3.0)
		txt_o("Ar quente", sx, 36.0, 15, Color("fff0b0"), Color("5a3a0a"), 4)

func draw_winds() -> void:
	var sy := sea_y()
	for i in WINDS.size():
		var w: Array = WINDS[i]
		var x0: float = w[0]
		var x1: float = w[1]
		if x1 - cam_draw < 0.0 or x0 - cam_draw > view_w:
			continue
		var g := 0.45 + 0.55 * (0.5 + 0.5 * sin(t * 0.8 + i * 1.7))
		var dirn := 1.0 if carrying else -1.0
		for k in 14:
			var yy := 40.0 + _h(k + i * 50) * (sy - 90.0)
			var span := x1 - x0
			var xx := x0 + fposmod(k * 131.0 + t * 260.0 * g * dirn, span)
			var sx := xx - cam_draw
			draw_line(Vector2(sx, yy), Vector2(sx - dirn * (30.0 + 40.0 * g), yy + sin(t * 3.0 + k) * 2.0), Color(1, 1, 1, 0.22 + 0.2 * g), 2.0)
		var mid := (x0 + x1) * 0.5 - cam_draw
		txt_o("Vento", mid, 64.0, 16, Color("e8f4ff"), Color("1a3a5a"), 4)

func draw_terrain() -> void:
	var sy := sea_y()
	# montanha
	if PEAK_X + 340.0 > cam_draw and PEAK_X - 340.0 < cam_draw + view_w:
		var pts := PackedVector2Array()
		for p in [[-330.0, -30.0], [-200.0, 60.0], [-85.0, PEAK_ALT], [85.0, PEAK_ALT], [140.0, 110.0], [230.0, 40.0], [330.0, -30.0]]:
			pts.append(fp(PEAK_X + float(p[0]), float(p[1])))
		draw_colored_polygon(pts, env(Color("7a7468"), 0.1))
		draw_colored_polygon(PackedVector2Array([fp(PEAK_X - 85.0, PEAK_ALT), fp(PEAK_X + 85.0, PEAK_ALT), fp(PEAK_X + 140.0, 110.0), fp(PEAK_X + 40.0, 130.0)]), env(Color("5a5448"), 0.1))
		draw_rect(Rect2(fp(PEAK_X - 85.0, PEAK_ALT).x, fp(0, PEAK_ALT).y - 6.0, 170.0, 8.0), env(Color("5a9a48")))
		for k in 6:
			var gx := PEAK_X - 70.0 + k * 28.0
			draw_line(fp(gx, PEAK_ALT + 2.0), fp(gx + wind_sway(), PEAK_ALT + 12.0 + _h(k) * 6.0), env(Color("6fb858")), 2.0)
	# vale verde
	if cam_draw + view_w > VALLEY_X - 60.0:
		var pts2 := PackedVector2Array()
		var x := maxf(VALLEY_X - 40.0, floorf(cam_draw / 24.0) * 24.0 - 24.0)
		var xe := minf(FLIGHT_END + 400.0, cam_draw + view_w + 48.0)
		var first := x
		while x <= xe:
			pts2.append(fp(x, maxf(ground_alt(x), -8.0)))
			x += 24.0
		var poly := pts2.duplicate()
		poly.append(Vector2(xe - cam_draw, view_h + 20.0))
		poly.append(Vector2(first - cam_draw, view_h + 20.0))
		draw_colored_polygon(poly, env(Color("6a4a28")))
		draw_polyline(pts2, env(Color("5fb04a")), 8.0)
		# rebentos de relva a nascer
		var gx2 := floorf(maxf(first, cam_draw) / 30.0) * 30.0
		while gx2 < xe:
			if gx2 > VALLEY_X + 40.0:
				var ga := ground_alt(gx2)
				var r := _h(int(gx2 / 30.0) + 5)
				if r < 0.6:
					var b := fp(gx2, ga)
					draw_line(b, b + Vector2(wind_sway(), -8.0 - r * 10.0), env(Color("7fcf58")), 2.0)
					draw_line(b, b + Vector2(wind_sway() + 4.0, -6.0 - r * 8.0), env(Color("9be564")), 2.0)
				elif r < 0.7:
					draw_circle(fp(gx2, ga + 5.0), 2.5, env(Color("ffd23f")))
			gx2 += 30.0
		draw_olive_tree()
		draw_nest_and_soil()

func wind_sway() -> float:
	return sin(t * 1.4) * 2.0

func draw_olive_tree() -> void:
	var b := fp(TREE_X, ground_alt(TREE_X))
	if b.x < -150.0 or b.x > view_w + 150.0:
		return
	var bark := env(Color("6a5a40"))
	draw_colored_polygon(PackedVector2Array([b + Vector2(-16, 4), b + Vector2(-6, -50), b + Vector2(-12, -90), b + Vector2(6, -92), b + Vector2(2, -48), b + Vector2(16, 4)]), bark)
	var sw := wind_sway()
	for o in [Vector3(-34, -112, 30), Vector3(30, -116, 32), Vector3(0, -132, 34), Vector3(-10, -100, 28), Vector3(18, -98, 26)]:
		draw_circle(b + Vector2(o.x + sw, o.y), o.z, env(Color("7e9a58")))
	for o in [Vector3(-34, -118, 18), Vector3(28, -122, 20), Vector3(0, -140, 20)]:
		draw_circle(b + Vector2(o.x + sw, o.y), o.z, env(Color("a8c27a")))
	for k in 10:
		var a := _h(k + 3) * TAU
		draw_olive_leaf(b + Vector2(cos(a) * 44.0 + sw, -112.0 + sin(a) * 36.0), 7.0, a)
	for k in 5:
		draw_circle(b + Vector2(-30.0 + k * 15.0 + sw, -96.0 + _h(k + 9) * 24.0), 2.5, env(Color("4a3a5a")))

func draw_nest_and_soil() -> void:
	var nb := fp(NEST_X, ground_alt(NEST_X))
	if nb.x > -100.0 and nb.x < view_w + 100.0:
		draw_line(nb, nb + Vector2(2, -70), env(Color("5a4a30")), 6.0)
		draw_line(nb + Vector2(2, -50), nb + Vector2(36, -64), env(Color("5a4a30")), 4.0)
		ellipse(nb + Vector2(34, -68), 18.0, 7.0, env(Color("8a6a38")))
		for k in 3:
			draw_circle(nb + Vector2(28.0 + k * 7.0, -73.0), 3.2, env(Color("bfe0e8")))
	var sb2 := fp(SOIL_X, ground_alt(SOIL_X))
	if sb2.x > -100.0 and sb2.x < view_w + 100.0:
		ellipse(sb2 + Vector2(0, 2), 50.0, 7.0, env(Color("8a6a40")))
		draw_line(sb2 + Vector2(-20, 2), sb2 + Vector2(-8, -3), env(Color("5a4228")), 2.0)
		draw_line(sb2 + Vector2(10, 3), sb2 + Vector2(24, -2), env(Color("5a4228")), 2.0)
		if not has_soil:
			draw_circle(sb2 + Vector2(0, -3), 5.0, env(Color("6a4a28")))
			draw_circle(sb2 + Vector2(-1, -4), 2.0, env(Color("8a6a40")))

# Setas verdes a descer = "pousa aqui" (troncos, montanha)
func draw_beacon(x: float, alt: float) -> void:
	var b := fp(x, alt)
	if b.x < -60.0 or b.x > view_w + 60.0:
		return
	draw_circle(b + Vector2(0, -4.0), 38.0 + sin(t * 3.0) * 3.0, Color(0.6, 1.0, 0.4, 0.12))
	for k in 3:
		var u := fposmod(t * 1.4 - k * 0.22, 1.0)
		var y := b.y - 70.0 + u * 52.0
		draw_polyline(PackedVector2Array([Vector2(b.x - 11.0, y - 8.0), Vector2(b.x, y + 3.0), Vector2(b.x + 11.0, y - 8.0)]), Color(0.65, 1.0, 0.45, 0.9 - u * 0.7), 3.0)

func draw_logs() -> void:
	for i in LOGS.size():
		draw_beacon(float(LOGS[i]), log_alt(i) + 6.0)
	draw_beacon(PEAK_X, PEAK_ALT + 4.0)
	for i in LOGS.size():
		var lx: float = LOGS[i]
		var b := fp(lx, log_alt(i))
		if b.x < -120.0 or b.x > view_w + 120.0:
			continue
		var tilt := sin(t * 1.1 + lx) * 0.03
		draw_set_transform_matrix(cur_base * make_xf(b + Vector2(0, 8.0), tilt, 1.0, 1.0, 1.0))
		draw_rect(Rect2(-72.0, -8.0, 144.0, 20.0), env(Color("7a4a24")))
		draw_rect(Rect2(-72.0, -8.0, 144.0, 6.0), env(Color("9a6a38")))
		for k in 4:
			draw_line(Vector2(-60.0 + k * 34.0, -4.0), Vector2(-48.0 + k * 34.0, 10.0), env(Color("5a3418")), 1.5)
		draw_circle(Vector2(72.0, 2.0), 10.0, env(Color("c8985a")))
		draw_arc(Vector2(72.0, 2.0), 5.0, 0.0, TAU, 12, env(Color("8a5a2a")), 1.5)
		draw_circle(Vector2(-72.0, 2.0), 10.0, env(Color("b88848")))
		draw_circle(Vector2(-20.0, -9.0), 7.0, env(Color("4fa63f")))
		draw_set_transform_matrix(cur_base)
		draw_arc(b + Vector2(0, 14.0), 80.0 + sin(t + lx) * 4.0, PI * 1.1, PI * 1.9, 14, Color(1, 1, 1, 0.3), 2.0)

func draw_flight_actors() -> void:
	var rd := dove_prev.lerp(dove, clampf(acc / STEP, 0.0, 1.0))
	var p := fp(rd.x, rd.y)
	var wa := 0.0
	if resting:
		wa = 0.0
	elif flap_anim > 0.0:
		wa = sin(t * 26.0)
	else:
		wa = 0.25 * sin(t * 3.0) + (0.4 if in_thermal else 0.0)
	# aviso de térmica / cansaço
	if stamina < 0.2 and not resting and fmod(t, 0.6) < 0.3:
		txt_o("Cansada!", p.x, p.y - 44.0, 16, Color("ff9a7a"), Color("2a180a"), 4)
	draw_bird("dove", p, dface, wa, 1.2, 1.0, wet > 0.0, carrying, has_soil, resting)
	if wet > 0.0:
		for k in 3:
			var u := fposmod(t * 1.6 + k * 0.33, 1.0)
			draw_circle(p + Vector2(-6.0 + k * 6.0, 8.0 + u * 22.0), 2.0, Color(0.7, 0.85, 1.0, 1.0 - u))
	for ld in leaf_drop:
		draw_olive_leaf(fp(float(ld["x"]), float(ld["alt"])), 9.0, float(ld["rot"]))
	# dicas de interação
	if resting:
		if not carrying and absf(rd.x - TREE_X) < 110.0:
			txt_o("[E] Apanhar folha", p.x, p.y - 44.0, 16, Color("e8ffd0"))
		elif not has_soil and absf(rd.x - SOIL_X) < 100.0:
			txt_o("[E] Apanhar terra", p.x, p.y - 44.0, 16, Color("ffe8c0"))

# Faixa de baixo: Noé na janela da Arca, à espera e a orar
func draw_strip() -> void:
	var y0 := view_h - STRIP_H
	draw_rect(Rect2(0, y0, view_w, STRIP_H + 10.0), Color("3a2210"))
	var x := 0.0
	while x < view_w:
		draw_line(Vector2(x, y0), Vector2(x, view_h), Color("2a180a"), 2.0)
		x += 52.0
	draw_rect(Rect2(0, y0, view_w, 6.0), Color("8a5a2a"))
	var wx := view_w * 0.5 - 120.0
	var wy := y0 + 14.0
	var ww := 240.0
	var wh := STRIP_H - 20.0
	draw_rect(Rect2(wx, wy, ww, wh), Color("6a4a2a"))
	draw_polygon(PackedVector2Array([Vector2(wx + 8, wy + 8), Vector2(wx + ww - 8, wy + 8), Vector2(wx + ww - 8, wy + wh), Vector2(wx + 8, wy + wh)]), PackedColorArray([Color("3a2410"), Color("3a2410"), Color("6a4a22"), Color("6a4a22")]))
	draw_circle(Vector2(wx + ww * 0.5, wy + wh - 24.0), 64.0, Color(1.0, 0.8, 0.45, 0.1 + 0.04 * sin(t * 2.0)))
	var rd := dove_prev.lerp(dove, clampf(acc / STEP, 0.0, 1.0))
	var side := 1.0 if rd.x > 120.0 else -1.0
	draw_noe_at(Vector2(view_w * 0.5, wy + wh - 6.0 + sin(t * 1.5) * 1.0), "walk", 0, side, 0.8)
	for k in 5:  # orações: pontinhos de luz a subir
		var u := fposmod(t * 0.35 + k * 0.2, 1.0)
		draw_circle(Vector2(view_w * 0.5 + sin(t + k * 2.0) * 22.0, wy + wh - 40.0 - u * (wh - 40.0)), 2.0, Color(1.0, 0.95, 0.65, (1.0 - u) * 0.8))
	draw_rect(Rect2(wx, wy, ww, wh), Color("2a180a"), false, 5.0)
	draw_arc(Vector2(wx + ww * 0.5, wy), ww * 0.5, PI, TAU, 24, Color("2a180a"), 5.0)

# ---------- chuva (cenas) ----------
func draw_rain() -> void:
	var lv := storm * rain_fade
	if lv <= 0.0:
		return
	var n := mini(int(MAX_DROPS * lv), drops.size())
	var ln := lerpf(6.0, 16.0, lv)
	for k in n:
		var d: Vector3 = drops[k]
		draw_line(Vector2(d.x, d.y), Vector2(d.x + ln * 0.17, d.y - ln), Color(0.7, 0.8, 1.0, lerpf(0.25, 0.55, lv)), 1.3)
	draw_rect(Rect2(0, 0, view_w, view_h), Color(0, 0.02, 0.1, lv * 0.3))

# =====================================================================
# 14) HUD
# =====================================================================
func draw_caption(s: String) -> void:
	if s == "":
		return
	draw_style_box(sb_msg, Rect2(view_w * 0.5 - 320.0, view_h - 62.0, 640, 40))
	txt(s, view_w * 0.5, view_h - 36.0, 15, Color("e8ffe0"))

func draw_hud() -> void:
	if state == "intro":
		return
	if state == "end":
		draw_parts(hud_parts)
	match phase:
		"ark":
			draw_hud_ark()
		"flight":
			draw_hud_flight()
		"cages":
			pass
		"final":
			pass
		_:
			draw_caption(cap)
			if phase == "wait7":
				var dia := mini(int(clampf(cs_t / float(DURS["wait7"]), 0.0, 0.999) * 7.0) + 1, 7)
				txt_o("Dia %d" % dia, view_w * 0.5, 110.0, 54, Color("fff3d6"), Color("2a180a"), 8)

func draw_hud_ark() -> void:
	draw_style_box(sb_hud, Rect2(12, 10, 210, 42))
	draw_string_outline(font, Vector2(28, 38), "NÍVEL 4", HORIZONTAL_ALIGNMENT_LEFT, -1, 21, 5, Color("2a180a"))
	draw_string(font, Vector2(28, 38), "NÍVEL 4", HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color("ffd23f"))
	# gaiolas
	var px := view_w * 0.5 - 130.0
	draw_style_box(sb_hud, Rect2(px, 10, 260, 64))
	draw_string_outline(font, Vector2(px + 16, 32), "Aves", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Color("2a180a"))
	draw_string(font, Vector2(px + 16, 32), "Aves", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("fff3d6"))
	var kinds := ["raven", "dove"]
	for i in 2:
		var cx := px + 120.0 + i * 70.0
		var filled: bool = cage[kinds[i]]
		draw_style_box(sb_slot_full if filled else sb_slot, Rect2(cx - 28.0, 18.0, 56.0, 48.0))
		if filled:
			draw_bird(kinds[i], Vector2(cx, 44.0), 1.0, 0.0, 0.8, 1.0, false, false, false, true)
		else:
			txt("?", cx, 50.0, 22, Color(1, 1, 1, 0.25))
	# barulho (medidor): ensina que correr assusta
	var nx := view_w - 188.0
	draw_style_box(sb_bar, Rect2(nx, 14.0, 110.0, 24.0))
	draw_rect(Rect2(nx + 4.0, 20.0, 102.0 * noise, 12.0), Color("ff7a54").lerp(Color("ffd23f"), 1.0 - noise))
	txt_o("Barulho", nx + 55.0, 52.0, 12, Color("fff3d6"), Color("2a180a"), 3)
	draw_sound_hints()
	if mt > 0.0:
		# em cima, por baixo do painel das aves: nunca tapa os botões nem o Noé
		draw_style_box(sb_msg, Rect2(view_w * 0.5 - 300.0, 106.0, 600, 38))
		txt(msg, view_w * 0.5, 131.0, 14, Color("e8ffe0"))
	for f in floaters:
		pass

func draw_sound_hints() -> void:
	if not SHOW_SOUND_HINTS:
		return
	for b in birds:
		if b["state"] != "hidden":
			continue
		var ha := float(b["hint_t"])
		if hint_on:
			ha = maxf(ha, 0.35)
		if ha <= 0.0:
			continue
		var a := clampf(ha, 0.0, 1.0) * clampf(float(b["hint_vol"]) + 0.3, 0.0, 1.0)
		var dx := float(b["x"]) - noe.x
		var df := int(b["f"]) - floor_i
		if absf(dx) < 150.0 and df == 0:
			continue
		var side := 1.0 if dx >= 0.0 else -1.0
		var px := view_w - 44.0 if side > 0.0 else 44.0
		var py := view_h * 0.5 - df * 70.0
		var c := Color("e8f4ff") if b["kind"] == "dove" else Color("d0b0ff")
		draw_arc(Vector2(px, py), 18.0 + (1.0 - clampf(ha, 0.0, 1.0)) * 14.0, 0.0, TAU, 20, Color(c.r, c.g, c.b, a * 0.8), 2.5)
		draw_circle(Vector2(px - 3.0, py + 6.0), 4.0, Color(c.r, c.g, c.b, a))
		draw_line(Vector2(px + 1.0, py + 6.0), Vector2(px + 1.0, py - 10.0), Color(c.r, c.g, c.b, a), 2.0)
		draw_line(Vector2(px + 1.0, py - 10.0), Vector2(px + 8.0, py - 5.0), Color(c.r, c.g, c.b, a), 2.0)
		draw_colored_polygon(PackedVector2Array([Vector2(px + side * 30.0, py), Vector2(px + side * 20.0, py - 7.0), Vector2(px + side * 20.0, py + 7.0)]), Color(c.r, c.g, c.b, a))
		if df != 0:
			var sg := -1.0 if df > 0 else 1.0
			draw_colored_polygon(PackedVector2Array([Vector2(px, py + sg * 40.0 - 0.0), Vector2(px - 7.0, py + sg * 30.0), Vector2(px + 7.0, py + sg * 30.0)]), Color(c.r, c.g, c.b, a))

func draw_hud_flight() -> void:
	draw_style_box(sb_hud, Rect2(12, 10, 210, 42))
	draw_string_outline(font, Vector2(28, 38), "NÍVEL 4", HORIZONTAL_ALIGNMENT_LEFT, -1, 21, 5, Color("2a180a"))
	draw_string(font, Vector2(28, 38), "NÍVEL 4", HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color("ffd23f"))
	# força (cansaço)
	draw_style_box(sb_hud, Rect2(12, 58, 210, 40))
	draw_string_outline(font, Vector2(26, 84), "Força", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, Color("2a180a"))
	draw_string(font, Vector2(26, 84), "Força", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("fff3d6"))
	draw_rect(Rect2(80, 70, 130, 14), Color(0, 0, 0, 0.5))
	var sc := Color("7fcf58").lerp(Color("ff5a3a"), 1.0 - clampf(stamina * 1.6, 0.0, 1.0))
	draw_rect(Rect2(82, 72, 126.0 * stamina, 10), sc)
	# progresso da viagem
	var px := view_w * 0.5 - 220.0
	draw_style_box(sb_hud, Rect2(px, 10, 440, 40))
	var bx0 := px + 24.0
	var bx1 := px + 416.0
	draw_line(Vector2(bx0, 30.0), Vector2(bx1, 30.0), Color("2a180a"), 4.0)
	for lx in LOGS:
		draw_circle(Vector2(lerpf(bx0, bx1, float(lx) / FLIGHT_END), 30.0), 4.0, Color("c8985a"))
	draw_circle(Vector2(lerpf(bx0, bx1, PEAK_X / FLIGHT_END), 30.0), 5.0, Color("9a9488"))
	draw_circle(Vector2(lerpf(bx0, bx1, TREE_X / FLIGHT_END), 30.0), 6.0, Color("7fcf58"))
	draw_circle(Vector2(bx0, 30.0), 5.0, Color("a8723a"))
	var rd := dove_prev.lerp(dove, clampf(acc / STEP, 0.0, 1.0))
	draw_circle(Vector2(lerpf(bx0, bx1, clampf(rd.x / FLIGHT_END, 0.0, 1.0)), 30.0), 6.0, Color.WHITE)
	# vento
	var wz := _wind_at(rd.x)
	var wx := view_w - 190.0
	draw_style_box(sb_hud, Rect2(wx, 10, 120, 40))
	if wz.x > 0.0:
		var dirn := wz.y
		var ln := 10.0 + wz.x / 6.0
		draw_line(Vector2(wx + 60.0 - dirn * ln * 0.5, 30.0), Vector2(wx + 60.0 + dirn * ln * 0.5, 30.0), Color("bfe6ff"), 4.0)
		draw_colored_polygon(PackedVector2Array([Vector2(wx + 60.0 + dirn * ln * 0.5 + dirn * 8.0, 30.0), Vector2(wx + 60.0 + dirn * ln * 0.5, 23.0), Vector2(wx + 60.0 + dirn * ln * 0.5, 37.0)]), Color("bfe6ff"))
	else:
		txt("Vento fraco", wx + 60.0, 36.0, 13, Color("fff3d6"))
	# estados
	var sy := 108.0
	if wet > 0.0:
		draw_style_box(sb_bar, Rect2(12, sy, 210, 28))
		txt("Asas molhadas  %ds" % int(ceil(wet)), 117.0, sy + 19.0, 13, Color("bfe6ff"))
		sy += 34.0
	if in_thermal:
		draw_style_box(sb_bar, Rect2(12, sy, 210, 28))
		txt("Corrente quente: sobes!", 117.0, sy + 19.0, 13, Color("ffd88a"))
		sy += 34.0
	if carrying:
		draw_style_box(sb_bar, Rect2(12, sy, 210, 34))
		draw_olive_leaf(Vector2(30, sy + 17.0), 10.0, -0.3)
		draw_rect(Rect2(50, sy + 11.0, 150, 12), Color(0, 0, 0, 0.5))
		draw_rect(Rect2(52, sy + 13.0, 146.0 * grip, 8), Color("86a64c").lerp(Color("ff5a3a"), 1.0 - clampf(grip * 1.5, 0.0, 1.0)))
	# lembrete fixo dos controlos (canto)
	var rem := Rect2(12, view_h - STRIP_H - 40.0, 270, 30)
	draw_style_box(sb_bar, rem)
	var rem_t := "ASAS = subir   ·   ↓ = descer   ·   ← → = direção" if SHOW_TOUCH_UI and Game.touch_controls else "ESPAÇO = asas   ·   ↓ = descer   ·   ← → = direção"
	txt(rem_t, 147.0, view_h - STRIP_H - 20.0, 11, Color("fff3d6"))
	# zonas a evitar: a pomba, o lembrete e a dica. As mensagens escolhem sempre um canto livre.
	var dp := fp(rd.x, rd.y)
	var avoid: Array = [Rect2(dp.x - 50.0, dp.y - 50.0, 100.0, 100.0), rem]
	var cr := draw_coach(avoid)
	if cr.size.x > 0.0:
		avoid.append(cr)
	if mt > 0.0:
		var ml := _wrap(msg, 46)
		var mh := 18.0 + ml.size() * 20.0
		var mr := _slot_rect(450.0, mh, avoid)
		draw_style_box(sb_msg, mr)
		for i in ml.size():
			txt(ml[i], mr.position.x + 225.0, mr.position.y + 28.0 + i * 20.0, 14, Color("e8ffe0"))

func draw_keycap(p: Vector2, w: float, label: String) -> void:
	draw_style_box(sb_key, Rect2(p.x, p.y, w, 34.0))
	txt(label, p.x + w * 0.5, p.y + 23.0, 16, Color("2a180a"))

# Painel de ajuda grande e claro (fala com a criança) + seta para o objeto de que fala
func draw_coach(avoid: Array) -> Rect2:
	if coach_t <= 0.0 or coach_text == "":
		return Rect2()
	var lines := _wrap(coach_text, 44)
	var has_key := coach_key == "space" or coach_key == "arrows"
	var w := 450.0
	var h := 26.0 + lines.size() * 25.0 + (46.0 if has_key else 0.0)
	var r := _slot_rect(w, h, avoid)  # canto livre: nunca em cima da pomba
	draw_style_box(sb_coach, r)
	draw_circle(Vector2(r.position.x + 28.0, r.position.y + 30.0), 16.0, Color("ffd23f"))
	txt("!", r.position.x + 28.0, r.position.y + 38.0, 22, Color("5a2a0a"))
	for i in lines.size():
		txt(lines[i], r.position.x + w * 0.5 + 20.0, r.position.y + 32.0 + i * 25.0, 17, Color("fff3d6"))
	var cx := r.position.x + w * 0.5
	var ky := r.position.y + 28.0 + lines.size() * 25.0
	var bounce := absf(sin(t * 5.0)) * 4.0
	if coach_key == "space":
		draw_keycap(Vector2(cx - 135.0, ky - bounce), 130.0, "ESPAÇO")
		txt("ou botão ASAS", cx + 85.0, ky + 23.0, 15, Color("ffe9a8"))
	elif coach_key == "arrows":
		draw_keycap(Vector2(cx - 80.0, ky), 56.0, "←")
		draw_keycap(Vector2(cx + 24.0, ky - bounce), 56.0, "→")
	elif coach_key == "bar":
		var ap := Vector2(228.0, 78.0 + bounce * 0.5)
		draw_colored_polygon(PackedVector2Array([ap, ap + Vector2(16, -10), ap + Vector2(16, 10)]), Color("ffd23f"))
	# seta amarela a apontar para o sítio de que a dica fala
	if coach_target.x >= 0.0:
		var tp := fp(coach_target.x, coach_target.y)
		var bob := sin(t * 6.0) * 6.0
		if tp.x < 40.0 or tp.x > view_w - 40.0:
			var side := 1.0 if tp.x > view_w - 40.0 else -1.0
			var ex := view_w - 40.0 if side > 0.0 else 40.0
			draw_colored_polygon(PackedVector2Array([Vector2(ex + side * 22.0, tp.y), Vector2(ex - side * 6.0, tp.y - 14.0), Vector2(ex - side * 6.0, tp.y + 14.0)]), Color("ffd23f"))
		else:
			draw_colored_polygon(PackedVector2Array([Vector2(tp.x, tp.y + bob), Vector2(tp.x - 14.0, tp.y - 18.0 + bob), Vector2(tp.x + 14.0, tp.y - 18.0 + bob)]), Color("ffd23f"))
			draw_rect(Rect2(tp.x - 4.0, tp.y - 38.0 + bob, 8.0, 22.0), Color("ffd23f"))
			if coach_label != "":
				txt_o(coach_label, tp.x, tp.y - 46.0 + bob, 16, Color("fff3d6"), Color("2a180a"), 4)
	return r

# Parte o texto em linhas curtas (respeita os "\n")
func _wrap(text: String, maxc: int) -> Array:
	var out: Array = []
	for para in text.split("\n"):
		var line := ""
		for word in para.split(" "):
			if line == "":
				line = word
			elif line.length() + 1 + word.length() <= maxc:
				line += " " + word
			else:
				out.append(line)
				line = word
		out.append(line)
	return out

# Escolhe o primeiro canto do ecrã que não toca em nada da lista "avoid" (a pomba, outros painéis)
func _slot_rect(w: float, h: float, avoid: Array) -> Rect2:
	var bot := view_h - STRIP_H - h - 54.0
	var cands := [
		Rect2(view_w - w - 14.0, 62.0, w, h),
		Rect2(262.0, 62.0, w, h),
		Rect2(view_w - w - 14.0, bot, w, h),
		Rect2(292.0, bot, w, h),
		Rect2(view_w * 0.5 - w * 0.5, 62.0, w, h),
		Rect2(view_w * 0.5 - w * 0.5, 62.0 + 150.0, w, h),
		Rect2(14.0, view_h * 0.40, w, h),
		Rect2(14.0, view_h * 0.58 - h, w, h)]
	# os botões de toque também contam como "ocupado"
	var all_avoid := avoid.duplicate()
	for k in touch:
		var tb: TouchScreenButton = touch[k]
		if tb.visible:
			var tsz := float(tb.texture_normal.get_width())
			all_avoid.append(Rect2(touch_base[k], Vector2(tsz, tsz + 14.0)))
	for c in cands:
		var ok := true
		for a in all_avoid:
			if (c as Rect2).intersects((a as Rect2).grow(30.0)):
				ok = false
		if ok:
			return c
	return cands[0]
