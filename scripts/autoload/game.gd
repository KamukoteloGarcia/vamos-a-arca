extends CanvasLayer
# =====================================================================
# Autoload "Game" – serviços globais do jogo:
#  - transições suaves entre cenas (fade)       -> Game.go(path)
#  - efeitos sonoros gerados por código         -> Game.sfx("click")
#  - música de fundo em loop                     -> Game.music("menu")
#  - definições guardadas (volume, ecrã cheio, botões de toque)
#  - progresso (níveis concluídos)
#  - botão "voltar" do Android (chama on_back() da cena atual)
# =====================================================================

const SAVE_PATH := "user://save.cfg"
const LIVES := 3                    # vidas (tentativas) do Noé em cada nível
const LEVEL_COUNT := 4
const PROGRESS_VERSION := 3         # 3 = Nível 4 "Vai, Pomba"
const DESIGN_SIZE := Vector2i(1166, 656)
const MAIN_MENU := "res://cenas/main_menu.tscn"

var volume := 0.8
var fullscreen := false
var touch_controls := true
var sound_on := true         # efeitos sonoros
var music_on := true         # música de fundo
var level1_time := 120       # tempo do Nível 2 (Floresta) escolhido pelo jogador (segundos)
const LEVEL1_TIMES := [60, 90, 120, 150, 180, 240, 300]
var completed := {}
var map_level := 1            # nível onde o Noé está no mapa de escolha de níveis
# traje do Noé (assets/noe/trajes/<id>; "vermelho" é o original)
var costume := "vermelho"
const COSTUMES := [
	{"id": "vermelho", "name": "Vermelho"},
	{"id": "azul", "name": "Azul"},
	{"id": "verde", "name": "Verde"},
	{"id": "roxo", "name": "Roxo"},
]
var preloaded := {}          # cenas pré-carregadas pelo splash (carregamento instantâneo)

var _fade: ColorRect
var _busy := false
var _players: Array[AudioStreamPlayer] = []
var _sounds := {}
var _music: AudioStreamPlayer
var _music_name := ""
var _ambient: AudioStreamPlayer     # som ambiente em loop (ex.: chuva no Nível 3)
var _ambient_name := ""
var _voice: AudioStreamPlayer       # vozes da história (narradora, Deus, Noé)
var _duck: Tween
const MUSIC_DB := -9.0
const MUSIC_DUCK_DB := -21.0        # a música baixa enquanto alguém fala
const MUSIC := {
	"menu": "res://assets/audio/music_menu.wav",
	"level1": "res://assets/audio/music_level1.wav",
	"level2": "res://assets/audio/music_level2.wav",
}

func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.theme = UiKit.make_theme()
	get_tree().quit_on_go_back = false
	touch_controls = OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	_fade = ColorRect.new()
	_fade.color = Color("0b1020")
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.modulate.a = 0.0
	add_child(_fade)
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	_music.volume_db = -9.0
	_music.finished.connect(_on_music_finished)
	add_child(_music)
	_ambient = AudioStreamPlayer.new()
	_ambient.volume_db = -6.0
	add_child(_ambient)
	_make_voice()
	_build_sounds()
	load_settings()
	apply_settings()

# ---------------------------------------------------------------------
# Navegação
# ---------------------------------------------------------------------
func go(path: String) -> void:
	if _busy:
		return
	_busy = true
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	tw.tween_property(_fade, "modulate:a", 1.0, 0.25)
	await tw.finished
	get_tree().paused = false
	get_window().content_scale_size = DESIGN_SIZE
	var res = preloaded.get(path)
	if res is PackedScene:
		get_tree().change_scene_to_packed(res)
	else:
		get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	var tw2 := create_tween()
	tw2.tween_property(_fade, "modulate:a", 0.0, 0.35)
	await tw2.finished
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		var sc := get_tree().current_scene
		if sc != null and sc.has_method("on_back"):
			sc.on_back()
		else:
			get_tree().quit()

# ---------------------------------------------------------------------
# Definições + progresso
# ---------------------------------------------------------------------
func load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(SAVE_PATH) != OK:
		return
	volume = cf.get_value("settings", "volume", volume)
	fullscreen = cf.get_value("settings", "fullscreen", fullscreen)
	touch_controls = cf.get_value("settings", "touch_controls", touch_controls)
	sound_on = cf.get_value("settings", "sound_on", sound_on)
	music_on = cf.get_value("settings", "music_on", music_on)
	level1_time = cf.get_value("settings", "level1_time", level1_time)
	completed = cf.get_value("progress", "completed", {})
	# o progresso antigo era de outra numeração dos níveis: recomeça do Nível 1
	if int(cf.get_value("progress", "version", 1)) < PROGRESS_VERSION:
		completed = {}
	costume = cf.get_value("settings", "costume", costume)
	map_level = int(cf.get_value("progress", "map_level", map_level))

func save_settings() -> void:
	var cf := ConfigFile.new()
	cf.set_value("settings", "volume", volume)
	cf.set_value("settings", "fullscreen", fullscreen)
	cf.set_value("settings", "touch_controls", touch_controls)
	cf.set_value("settings", "sound_on", sound_on)
	cf.set_value("settings", "music_on", music_on)
	cf.set_value("settings", "level1_time", level1_time)
	cf.set_value("progress", "completed", completed)
	cf.set_value("progress", "version", PROGRESS_VERSION)
	cf.set_value("settings", "costume", costume)
	cf.set_value("progress", "map_level", map_level)
	cf.save(SAVE_PATH)

func apply_settings() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(0, volume <= 0.001)
	if not music_on:
		_music.stop()
	elif _music_name != "" and not _music.playing:
		_music.play()
	if not sound_on:
		_ambient.stop()
	elif _ambient_name != "" and not _ambient.playing:
		_ambient.play()
	if not OS.has_feature("mobile") and not OS.has_feature("web"):
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != want:
			DisplayServer.window_set_mode(want)

# Imagens do Noé para um traje (por defeito, o escolhido)
func noe_frames_dir(id := "") -> String:
	var c := costume if id == "" else id
	return "res://assets/noe/frames/" if c == "vermelho" else "res://assets/noe/trajes/%s/frames/" % c

func noe_portrait(id := "") -> String:
	var c := costume if id == "" else id
	return "res://assets/ui/ref/portrait.png" if c == "vermelho" else "res://assets/noe/trajes/%s/portrait.png" % c

func noe_big(id := "") -> String:
	var c := costume if id == "" else id
	return "res://assets/noe/noe_grande.png" if c == "vermelho" else "res://assets/noe/trajes/%s/noe.png" % c

func mark_complete(level: int) -> void:
	completed[level] = true
	save_settings()

func is_complete(level: int) -> bool:
	return completed.get(level, false)

# Por agora todos os níveis estão abertos (antes: só depois de passar o anterior).
const LOCK_LEVELS := false
func is_unlocked(level: int) -> bool:
	if not LOCK_LEVELS:
		return true
	return level <= 1 or is_complete(level - 1)

# ---------------------------------------------------------------------
# Sons (sintetizados – não precisam de ficheiros de áudio)
# ---------------------------------------------------------------------
func _on_music_finished() -> void:
	if music_on and _music.stream != null:
		_music.play()  # loop

# Música de fundo: troca suavemente de faixa (não recomeça se já for a mesma).
# Se existir assets/audio/musica_jogo.ogg (ou .mp3), toca essa música em TODO o jogo,
# sem recomeçar ao mudar de ecrã. (Esse ficheiro não vai para o git: ver .gitignore.)
const MUSIC_ALL := "res://assets/audio/musica_jogo"

func _music_all() -> String:
	for ext in [".ogg", ".mp3"]:
		if ResourceLoader.exists(MUSIC_ALL + ext):
			return MUSIC_ALL + ext
	return ""

func music(name: String) -> void:
	var all := _music_all()
	if all != "":
		name = "jogo"
	if name == _music_name:
		if music_on and not _music.playing:
			_music.play()
		return
	_music_name = name
	# Se existir um ficheiro .ogg ou .mp3 com o mesmo nome (ex.: música licenciada), usa-o.
	var path: String = all if all != "" else MUSIC.get(name, "")
	for ext in [".ogg", ".mp3"]:
		var alt: String = path.get_basename() + String(ext)
		if path != "" and ResourceLoader.exists(alt):
			path = alt
			break
	var stream: AudioStream = load(path) if path != "" and ResourceLoader.exists(path) else null
	# a música nunca acaba: repete sempre, sem pausa (ogg/mp3 em loop contínuo;
	# os .wav recomeçam pelo sinal "finished" em _on_music_finished)
	if stream is AudioStreamOggVorbis or stream is AudioStreamMP3:
		stream.set("loop", true)
	var tw := create_tween()
	if _music.playing:
		tw.tween_property(_music, "volume_db", -40.0, 0.4)
	tw.tween_callback(func():
		_music.stream = stream
		_music.volume_db = -9.0
		if music_on and stream != null:
			_music.play())

# Som ambiente em loop ("rain"); "" para parar. vol: 0..1 (para fazer fade).
func ambient(name: String, vol := 1.0) -> void:
	if name == "":
		_ambient_name = ""
		_ambient.stop()
		return
	if name != _ambient_name:
		_ambient_name = name
		_ambient.stream = _sounds.get(name)
	_ambient.volume_db = linear_to_db(maxf(vol, 0.0001)) - 6.0
	if sound_on and not _ambient.playing and _ambient.stream != null:
		_ambient.play()

# ---------------------------------------------------------------------
# Vozes: um canal próprio; a voz de Deus passa por um bus com eco (reverb)
# ---------------------------------------------------------------------
func _make_voice() -> void:
	var bi := AudioServer.get_bus_index("VozDeus")
	if bi == -1:
		bi = AudioServer.bus_count
		AudioServer.add_bus(bi)
		AudioServer.set_bus_name(bi, "VozDeus")
		AudioServer.set_bus_send(bi, "Master")
		var rv := AudioEffectReverb.new()
		rv.room_size = 0.6
		rv.damping = 0.55
		rv.spread = 0.6
		rv.predelay_msec = 45.0
		rv.predelay_feedback = 0.1
		rv.wet = 0.16
		rv.dry = 1.0
		AudioServer.add_bus_effect(bi, rv)
	_voice = AudioStreamPlayer.new()
	_voice.volume_db = 2.0
	_voice.finished.connect(_unduck)
	add_child(_voice)

# Toca uma fala (path sem extensão: usa .ogg, .mp3 ou .wav, o que existir).
# who = "Deus" põe eco. Devolve a duração (0 se não houver ficheiro / som desligado).
func voice(path_no_ext: String, who := "") -> float:
	stop_voice()
	# a voz só se cala quando o jogo está todo em silêncio (música e efeitos desligados)
	if not (sound_on or music_on):
		return 0.0
	var stream: AudioStream = null
	for ext in [".ogg", ".mp3", ".wav"]:
		if ResourceLoader.exists(path_no_ext + ext):
			stream = load(path_no_ext + ext)
			break
	if stream == null:
		return 0.0
	_voice.bus = "VozDeus" if who == "Deus" else "Master"
	_voice.stream = stream
	_voice.play()
	if _duck != null:
		_duck.kill()
	_duck = create_tween()
	_duck.tween_property(_music, "volume_db", MUSIC_DUCK_DB, 0.35)
	return stream.get_length()

func voice_playing() -> bool:
	return _voice.playing

func stop_voice() -> void:
	if _voice.playing:
		_voice.stop()
		_unduck()

func _unduck() -> void:
	if _duck != null:
		_duck.kill()
	_duck = create_tween()
	_duck.tween_property(_music, "volume_db", MUSIC_DB, 0.8)

func sfx(name: String, pitch := 1.0) -> void:
	if not sound_on or not _sounds.has(name):
		return
	for p in _players:
		if not p.playing:
			p.stream = _sounds[name]
			p.pitch_scale = pitch
			p.play()
			return

func _build_sounds() -> void:
	_sounds["click"] = _synth([[880.0, 0.05]], 0.25, "sine", 0.0)
	_sounds["jump"] = _synth([[330.0, 0.14]], 0.22, "square", 1.1)
	_sounds["pickup"] = _synth([[784.0, 0.06], [988.0, 0.06], [1319.0, 0.12]], 0.3, "sine", 0.0)
	_sounds["wrong"] = _synth([[196.0, 0.12], [147.0, 0.2]], 0.3, "square", 0.0)
	_sounds["hit"] = _synth([[220.0, 0.3]], 0.35, "square", -0.6)
	_sounds["win"] = _synth([[523.0, 0.1], [659.0, 0.1], [784.0, 0.1], [1047.0, 0.35]], 0.3, "sine", 0.0)
	_sounds["thunder"] = _thunder(3.2)
	_sounds["rain"] = _rain(4.0)
	_sounds["chop"] = _knock(150.0, 0.16, 0.55)     # machado a bater na madeira
	_sounds["hammer"] = _knock(420.0, 0.09, 0.35)   # maço de madeira a bater nas cavilhas
	_sounds["timber"] = _thunder(1.1)               # árvore a cair

# notes: [[freq, dur], ...]; slide: variação de frequência ao longo de cada nota
func _synth(notes: Array, vol: float, wave: String, slide: float) -> AudioStreamWAV:
	var rate := 22050
	var data := PackedByteArray()
	var total := 0
	for n in notes:
		total += int(float(n[1]) * rate)
	data.resize(total * 2)
	var i := 0
	var ph := 0.0
	for n in notes:
		var cnt := int(float(n[1]) * rate)
		for k in cnt:
			var u := float(k) / cnt
			ph += float(n[0]) * (1.0 + slide * u) / rate
			var x := sin(ph * TAU)
			if wave == "square":
				x = 0.55 if fmod(ph, 1.0) < 0.5 else -0.55
			var env := minf(1.0, u * 40.0) * pow(1.0 - u, 1.6)
			data.encode_s16(i * 2, int(clampf(x * env * vol, -1.0, 1.0) * 32767.0))
			i += 1
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w

# Pancada seca em madeira: tom grave que cai depressa + estalido de ruído.
func _knock(freq: float, dur: float, vol: float) -> AudioStreamWAV:
	var rate := 22050
	var cnt := int(dur * rate)
	var data := PackedByteArray()
	data.resize(cnt * 2)
	var ph := 0.0
	var lp := 0.0
	for k in cnt:
		var u := float(k) / cnt
		ph += freq * (1.0 - u * 0.5) / rate
		lp = lerpf(lp, randf_range(-1.0, 1.0), 0.5)
		var x := sin(ph * TAU) * exp(-u * 7.0) + lp * exp(-u * 30.0) * 0.8
		data.encode_s16(k * 2, int(clampf(x * vol, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w

# Trovão: estalo seco no início e depois um ribombo grave que rola e se apaga.
func _thunder(dur: float) -> AudioStreamWAV:
	var rate := 22050
	var cnt := int(dur * rate)
	var data := PackedByteArray()
	data.resize(cnt * 2)
	var lp1 := 0.0
	var lp2 := 0.0
	var roll := 0.0
	for k in cnt:
		var u := float(k) / cnt
		var n := randf_range(-1.0, 1.0)
		lp1 = lerpf(lp1, n, 0.35)            # estalo (mais agudo)
		lp2 = lerpf(lp2, n, 0.018)           # ribombo (muito grave)
		var crack := lp1 * exp(-u * 40.0) * 0.9
		# o ribombo "rola": volume a ondular em várias vagas
		roll = 0.55 + 0.45 * sin(u * 23.0 + sin(u * 7.0) * 2.0)
		var rumble := lp2 * 9.0 * minf(1.0, u * 12.0) * pow(1.0 - u, 1.4) * roll
		data.encode_s16(k * 2, int(clampf((crack + rumble) * 0.8, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w

# Chuva: ruído suave com pingos; feito para tocar em loop sem cortes.
func _rain(dur: float) -> AudioStreamWAV:
	var rate := 22050
	var cnt := int(dur * rate)
	var buf := PackedFloat32Array()
	buf.resize(cnt)
	var lp := 0.0
	var hp_prev := 0.0
	for k in cnt:
		var n := randf_range(-1.0, 1.0)
		lp = lerpf(lp, n, 0.25)
		var hiss := lp - hp_prev * 0.6        # tira os graves: soa a chuva, não a vento
		hp_prev = lp
		buf[k] = hiss * 0.22
	# pingos (estalinhos curtos espalhados)
	for d in int(dur * 90.0):
		var at := randi() % cnt
		var amp := randf_range(0.05, 0.22)
		var f := randf_range(1800.0, 4200.0)
		for j in 220:
			var idx := (at + j) % cnt
			buf[idx] += sin(TAU * f * j / rate) * amp * exp(-j / 40.0)
	# junta o fim ao início para o loop não estalar
	var fade := int(0.25 * rate)
	for j in fade:
		var a := float(j) / fade
		buf[j] = buf[j] * a + buf[cnt - fade + j] * (1.0 - a)
	var data := PackedByteArray()
	data.resize((cnt - fade) * 2)
	for k in cnt - fade:
		data.encode_s16(k * 2, int(clampf(buf[k], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = cnt - fade
	return w

func _noise(dur: float, vol: float) -> AudioStreamWAV:
	var rate := 22050
	var cnt := int(dur * rate)
	var data := PackedByteArray()
	data.resize(cnt * 2)
	var lp := 0.0
	for k in cnt:
		var u := float(k) / cnt
		lp = lerpf(lp, randf_range(-1.0, 1.0), 0.08)
		var env := minf(1.0, u * 30.0) * pow(1.0 - u, 2.0)
		data.encode_s16(k * 2, int(clampf(lp * env * vol * 3.0, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w

# ---------------------------------------------------------------------
# Área segura (notch, cantos arredondados) em coordenadas do viewport
# ---------------------------------------------------------------------
func safe_rect(vp: Viewport) -> Rect2:
	var vs := vp.get_visible_rect().size
	if not OS.has_feature("mobile"):
		return Rect2(Vector2.ZERO, vs)
	var ss := Vector2(DisplayServer.window_get_size())
	var sa := DisplayServer.get_display_safe_area()
	if ss.x <= 0.0 or sa.size.x <= 0:
		return Rect2(Vector2.ZERO, vs)
	var k := vs / ss
	return Rect2(Vector2(sa.position) * k, Vector2(sa.size) * k).intersection(Rect2(Vector2.ZERO, vs))
