extends Control
# =====================================================================
# Menu principal: usa a ilustração oficial (assets/banners/menu_bg.jpg)
# como ecrã inteiro. Os botões pintados na imagem recebem botões REAIS
# invisíveis por cima (com brilho ao passar e "afundar" ao carregar).
#
# A imagem é escalada para caber na ALTURA do ecrã (o título e os botões
# nunca são cortados). Em ecrãs mais largos, as faixas laterais são
# preenchidas com o reflexo das bordas da própria imagem.
# =====================================================================

const BG := "res://assets/banners/menu_bg.jpg"
const IMG := Vector2(1672, 941)

# zonas dos botões na imagem original (px)
const HOT := {
	"play": Rect2(155, 445, 465, 135),
	"help": Rect2(210, 590, 380, 85),
	"options": Rect2(210, 685, 380, 85),
	"quit": Rect2(210, 780, 380, 80),
	"sound": Rect2(1565, 20, 90, 92),
}

var tex: Texture2D
var t := 0.0
var hover := ""
var press := ""
var help_ui: Control
var hot_btns := {}

func _ready() -> void:
	Game.music("menu")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tex = load(BG)
	for k in HOT:
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for st in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		var key: String = k
		b.mouse_entered.connect(func(): hover = key)
		b.mouse_exited.connect(func(): if hover == key: hover = "")
		b.button_down.connect(func(): press = key)
		b.button_up.connect(func(): if press == key: press = "")
		b.pressed.connect(func(): _on_hot(key))
		add_child(b)
		hot_btns[k] = b
	if OS.has_feature("web"):
		hot_btns["quit"].visible = false

	help_ui = UiKit.modal("Como jogar",
		"NÍVEL 1 – A Construção\nCorta as árvores com E, leva os troncos ao estaleiro, cobre a Arca de betume e põe a porta e a janela (Génesis 6:14-16).\n\nNÍVEL 2 – A Floresta\nAnda com ← → (ou A/D) e salta com ESPAÇO. Toca nos animais para os resgatares, salta os caixotes e foge de quem zomba. Resgata 15 animais e leva-os à Arca antes do dilúvio! A meio há uma bandeira: se caíres, voltas lá. O tempo do nível escolhe-se em Opções.\n\nNÍVEL 3 – Dentro da Arca\nPega no animal da caixa com E e leva-o à baia da sua categoria: mamíferos, aves, répteis, anfíbios, insetos e, depois, herbívoros, carnívoros e omnívoros. Lê as pistas das placas; se errares, uma seta mostra a baia certa!\n\nNÍVEL 4 – Vai, Pomba\nDentro da Arca, anda pelos três andares, encontra o corvo e a pomba sem correr e leva-os ao convés. Depois controla a pomba no voo, usa correntes de ar quente, pousa nos troncos e leva a folha de oliveira de volta à Arca!\n\nNo telemóvel usa os botões no ecrã.",
		[UiKit.button("Entendi!", func(): help_ui.visible = false, "primary", "check", Vector2(260, 60), 24)], 0.6, 40)
	help_ui.visible = false
	add_child(help_ui)
	resized.connect(_layout)
	_layout()

# ---- geometria: imagem ajustada à altura e centrada ----
func _fit() -> Array:
	var s := size.y / IMG.y
	if IMG.x * s > size.x:  # ecrã mais estreito que a imagem: ajusta à largura
		s = size.x / IMG.x
	var off := (size - IMG * s) * 0.5
	return [s, off]

func _to_screen(r: Rect2) -> Rect2:
	var f := _fit()
	return Rect2(f[1] + r.position * float(f[0]), r.size * float(f[0]))

func _layout() -> void:
	for k in hot_btns:
		var r := _to_screen(HOT[k])
		hot_btns[k].position = r.position
		hot_btns[k].size = r.size

func _on_hot(k: String) -> void:
	Game.sfx("click")
	match k:
		"play": Game.go("res://cenas/select_level.tscn")
		"help": help_ui.visible = true
		"options": Game.go("res://cenas/options_menu.tscn")
		"quit": get_tree().quit()
		"sound":
			var on := not (Game.music_on or Game.sound_on)
			Game.music_on = on
			Game.sound_on = on
			Game.apply_settings()
			if on:
				Game.music("menu")
			Game.save_settings()

func _process(delta: float) -> void:
	t += delta
	queue_redraw()

func _draw() -> void:
	var f := _fit()
	var s: float = f[0]
	var off: Vector2 = f[1]
	var W := size.x
	var H := size.y
	draw_rect(Rect2(Vector2.ZERO, size), Color("2f8ff0"))
	# faixas laterais: reflexo das bordas da imagem
	if off.x > 0.5:
		var bw := off.x / s
		draw_texture_rect_region(tex, Rect2(off.x, 0, -off.x, H), Rect2(0, 0, bw, IMG.y))
		draw_texture_rect_region(tex, Rect2(W, 0, -off.x, H), Rect2(IMG.x - bw, 0, bw, IMG.y))
		draw_rect(Rect2(0, 0, off.x, H), Color(0, 0, 0, 0.12))
		draw_rect(Rect2(W - off.x, 0, off.x, H), Color(0, 0, 0, 0.12))
	if off.y > 0.5:
		draw_rect(Rect2(0, 0, W, off.y), Color("2f8ff0"))
	draw_texture_rect(tex, Rect2(off, IMG * s), false)
	# realce dos botões (passar o rato / carregar)
	for k in ["play", "help", "options", "quit"]:
		var r := _to_screen(HOT[k]).grow(-6.0 * s)
		if press == k:
			draw_style_box(UiKit.sb(Color(0, 0, 0, 0.18), int(40.0 * s)), r)
		elif hover == k:
			draw_style_box(UiKit.sb(Color(1, 1, 1, 0.16), int(40.0 * s)), r)
	# brilho a passar no botão JOGAR (chama a atenção)
	var pr := _to_screen(HOT["play"]).grow(-14.0 * s)
	var sx := pr.position.x + fposmod(t * 0.45, 1.6) * pr.size.x - pr.size.x * 0.2
	if sx > pr.position.x and sx < pr.end.x - 30.0 * s:
		draw_colored_polygon(PackedVector2Array([Vector2(sx, pr.position.y + 6), Vector2(sx + 36 * s, pr.position.y + 6), Vector2(sx + 6 * s, pr.end.y - 6), Vector2(sx - 30 * s, pr.end.y - 6)]), Color(1, 1, 1, 0.22))
	# som desligado: risca o botão do altifalante
	if not (Game.music_on or Game.sound_on):
		var sr := _to_screen(HOT["sound"])
		var c := sr.get_center()
		var rr := sr.size.x * 0.36
		draw_line(c + Vector2(-rr, -rr), c + Vector2(rr, rr), Color(0.15, 0.05, 0.02), 9.0 * s * 2.0, true)
		draw_line(c + Vector2(-rr, -rr), c + Vector2(rr, rr), Color("ff3b30"), 5.0 * s * 2.0, true)
	elif hover == "sound":
		var sr2 := _to_screen(HOT["sound"])
		draw_circle(sr2.get_center(), sr2.size.x * 0.48, Color(1, 1, 1, 0.16), true, -1.0, true)
	# brilhos a flutuar
	for i in 16:
		var px := fposmod(sin(i * 12.9898) * 43758.5453, 1.0) * W
		var py := fposmod(fposmod(sin(i * 7.31) * 9241.13, 1.0) * H - t * (14.0 + i), H)
		draw_circle(Vector2(px, py), 2.4, Color(1, 0.97, 0.75, 0.3 + 0.3 * sin(t * 3.0 + i)), true, -1.0, true)

func on_back() -> void:
	if help_ui.visible:
		help_ui.visible = false
	else:
		get_tree().quit()
