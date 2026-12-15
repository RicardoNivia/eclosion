## Duelo contra el bot. Tablero 3D (Board3D) detrás y la interfaz 2D encima:
##   arriba a la izquierda el rival y abajo a la izquierda tú (retrato, vida, maná y contadores);
##   a la izquierda el inspector de cartas; a la derecha las fases y el botón de acción;
##   abajo la mano en abanico; en el centro los avisos, las elecciones y los carteles de turno.
## Flujo del turno humano: Eclosión → Robo → Principal → Batalla → Fin.
class_name DuelScreen
extends Control

var HAND_SCALE: float = 0.55 if DS.touch else 0.42   ## en pantallas táctiles la mano es más grande para leerla
## Dificultad del rival: nivel del bot (1 ataca siempre; 2 calcula los intercambios; 3 además empieza con una carta más)
## y cuántas facciones mezcla su baraja.
## Consejo que aparece la primera vez que el jugador llega a cada fase (se recuerda en Store.settings.tuto).
const COACH := {
	"eclosion": ["Eclosión", "Tus huevos crecen 1 turno por ronda. Puedes hacerlos nacer ya como Cría o Adulto, o esperar: con 3 turnos nacen como Alfa, su forma más fuerte."],
	"robo": ["Robo", "Cada turno robas una carta y tu maná sube 1 (hasta 5). Pulsa «Robar carta»."],
	"principal": ["Juega tus cartas", "Arrastra cartas al tablero. Los monstruos se ponen como huevo en una columna vacía y quedan protegidos un turno. Mantén pulsada una carta para leerla. Si te sobra maná, «Incubar» adelanta un huevo."],
	"batalla": ["Batalla", "Cada monstruo ataca lo que tiene justo enfrente; si la columna del rival está vacía, golpea al rival. Toca los que brillan o usa «Atacar con todos»."],
	"descarte": ["Mano llena", "Solo puedes tener 6 cartas. Toca la que quieras soltar para poder robar."],
}
const HOW_TO := """[b]Objetivo:[/b] deja al rival en 0 de vida (empiezan con 24; 27 con una baraja de una sola facción).
[b]Mano inicial:[/b] antes de empezar puedes devolver al mazo las cartas que no quieras y robar otras tantas.

[b]1 · Eclosión.[/b] Cada huevo suma 1 turno. Con 1 turno puede nacer como Cría; con 2, como Cría o Adulto. Si esperas, al tercer turno nace solo como [color=#ffd27a]Alfa[/color], su forma más fuerte, con +1 de ataque de premio por esperar.
[b]2 · Robo.[/b] Robas 1 carta y tu maná sube 1 (hasta 5).
[b]3 · Principal.[/b] Juega cartas pagando maná:
  · [b]Monstruo[/b]: va como huevo a una columna vacía. Común y Rara cuestan 1, Épica y Legendaria 2 (algunas 3). El huevo queda protegido hasta tu siguiente turno.
  · [b]Hechizo[/b]: efecto inmediato.
  · [b]Trampa[/b]: boca abajo en tus runas (1 por turno); se activa sola.
  · [b]Reliquia[/b]: se equipa a un monstruo nacido.
  · [b]Incubar[/b] (2 de maná, 1 vez por turno): un huevo tuyo con 0 o 1 turnos avanza 1 turno. Usa el maná que te sobra (un huevo con 2 turnos ya nace Alfa en tu próximo turno).
[b]4 · Batalla.[/b] Cada monstruo ataca lo que tiene justo enfrente. Si la columna rival está vacía o su huevo está protegido, golpea al rival.

[b]Terreno:[/b] el dibujo de cada columna es una facción; sus monstruos ganan +1 de ataque ahí.
[b]Vínculo:[/b] con 2 monstruos nacidos de la misma facción se activa su habilidad.
[b]Consejo:[/b] mantén pulsada cualquier carta para leerla."""

const DIFICULTAD := {
	"facil": {"name": "Fácil", "bot": 1, "clans": 1, "info": "Se apura en eclosionar y a veces se equivoca.", "easy": ["hatch", "play", "trap"], "simple": true},
	"normal": {"name": "Normal", "bot": 2, "clans": 1, "info": "Juega bien y elige sus ataques."},
	"dificil": {"name": "Difícil", "bot": 3, "clans": 2, "bot_hp": 3, "info": "Dos facciones, una carta y 3 de vida más · +200 gemas."},
}
const HAND_HOVER_SCALE := 0.8           ## al pasar el mouse la carta crece para leer su texto
const HAND_Y := 905.0                   ## línea inferior de la mano (un poco por debajo de la pantalla)
const KEY_HINTS := "Espacio: siguiente fase · Esc: cancelar"

var g: Game
var me: PlayerState
var bot: PlayerState
var _skip_hatch := {}                   ## huevo -> turno en que el jugador eligió seguir incubando
var phase := "setup"                    ## setup, eclosion, principal, batalla, bot, fin
var selected = null                     ## carta de la mano seleccionada
var valid_targets: Array = []
var busy := false                       ## turno del rival en curso
var anim := false                       ## hay una animación de jugada en curso (no se aceptan toques)
var ended := false
var _hand_n := 0                        ## cartas en mano la última vez que se dibujó (para animar las robadas)

var board3d: Board3D
var board: Control
var hand_box: Control
var drag_peek := false     ## la carta se está mirando (mantener pulsado), no arrastrando
var drag_play := false     ## la carta se puede arrastrar para jugarla (fase principal)
var hint_p: PanelContainer
var keys_l: Label
var snd_btn: Control
var log_btn: Button
var quit_btn: Button
var help_btn: Button
var coach: Control
var tut: DuelTutorial = null          ## tutorial guiado en curso (null en un duelo normal)
var start_tutorial := false           ## lo pide main.go("tutorial")
var _offer_e: Ent = null              ## huevo cuya eclosión se está ofreciendo
var _insp_slot := Vector2i(-1, -1)   ## casilla bajo el cursor: el inspector se rehace en cada _refresh para no quedar viejo
var hud_me: DuelHud.PlayerHud
var hud_bot: DuelHud.PlayerHud
var tracker: DuelHud.PhaseTracker
var inspector: DuelHud.Inspector
var turn_pill: PanelContainer
var turn_l: Label
var hint_l: Label
var log_panel: Control
var log_box: RichTextLabel
var btn_next: Button
var btn_attack_all: Button
var btn_incubar: Button                 ## poder Incubar (fase principal)
const INCUBAR_SEL := {"id": "_incubar", "name": "Incubar", "incubar": true}   ## «carta» seleccionada al elegir huevo
var prompt: PanelContainer
var prompt_title: Label
var choice_box: HBoxContainer
var toast_box: VBoxContainer
var setup_layer: Control
var fx_layer: Control
## Arrastre de una carta de la mano hacia el tablero
var drag_card = null
var drag_view: Control = null
var drag_from := Vector2.ZERO
var drag_offset := Vector2.ZERO
var drag_moved := false


func _ready() -> void:
	_build_layout()
	resized.connect(_layout)
	_layout.call_deferred()
	# el tutorial se abre desde la pantalla de modos (main.go("tutorial"))
	if start_tutorial:
		_start_tutorial.call_deferred()
	else:
		_show_setup()


## Dificultad elegida. Quien nunca eligió una (jugador nuevo) empieza en Fácil.
func _dif_key() -> String:
	return Store.settings.get("dificultad", "facil")


## Ancho y alto lógicos reales: en 4:3 o 20:9 no son 1600×900 (stretch "expand").
func _vw() -> float:
	return size.x if size.x > 0 else 1600.0


func _vh() -> float:
	return size.y if size.y > 0 else 900.0


## Ubica la interfaz según el tamaño de la pantalla: jugadores y botones en las esquinas, mano e
## indicación abajo al centro, fases a la derecha.
func _layout() -> void:
	var w := _vw()
	var h := _vh()
	var cx := w / 2.0
	hud_me.position = Vector2(14, h - 160)
	hint_p.position = Vector2(cx - hint_p.custom_minimum_size.x / 2.0, h - (288.0 if DS.touch else 228.0))   # sobre la mano (más alta en táctil)
	tracker.position = Vector2(w - tracker.size.x - 14, 150)
	btn_next.position = Vector2(w - 48 - 236, h - 40 - 74)
	btn_attack_all.position = Vector2(btn_next.position.x, btn_next.position.y - 64 - 14)
	btn_incubar.position = Vector2(btn_next.position.x + 13, btn_next.position.y - 54 - 14)
	keys_l.position = Vector2(w - 160, 462)
	snd_btn.position = Vector2(w - 420, 13)
	help_btn.position = Vector2(w - 476, 14)
	log_btn.position = Vector2(w - 360, 14)
	quit_btn.position = Vector2(w - 198, 14)
	log_panel.position = Vector2(w - 430, 68)
	toast_box.position = Vector2(cx - 260, 64)
	if g != null:
		_hand_sig = ""
		_refresh()


# ------------------------------------------------------------------ layout
func _build_layout() -> void:
	board3d = Board3D.new()
	board3d.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(board3d)
	# si cambia el tamaño de la ventana, los botones de las casillas se recolocan sobre las zonas 3D
	board3d.resized.connect(func(): if g != null: _refresh())

	board = Control.new()
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(board)

	# jugadores
	hud_bot = DuelHud.PlayerHud.new(false)
	hud_bot.position = Vector2(14, 14)
	add_child(hud_bot)
	hud_me = DuelHud.PlayerHud.new(true)
	hud_me.position = Vector2(14, 740)
	add_child(hud_me)

	# inspector de cartas (izquierda)
	inspector = DuelHud.Inspector.new()
	inspector.position = Vector2(14, 172)
	add_child(inspector)

	# turno e indicación (arriba al centro)
	turn_pill = PanelContainer.new()
	turn_pill.add_theme_stylebox_override("panel", DuelHud._glass(20, UiKit.GOLD))
	turn_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	turn_pill.visible = false   # aparece al empezar el duelo (vacía se veía como un círculo suelto)
	add_child(turn_pill)
	turn_l = UiKit.label("", 18, UiKit.GOLD)
	turn_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	turn_pill.add_child(turn_l)
	# indicación de qué hacer ahora: justo encima de la mano
	hint_p = PanelContainer.new()
	var hsb := DuelHud._glass(14)
	hsb.content_margin_top = 5
	hsb.content_margin_bottom = 5
	hint_p.add_theme_stylebox_override("panel", hsb)
	hint_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_p.position = Vector2(330, 672)
	hint_p.custom_minimum_size = Vector2(940, 0)
	add_child(hint_p)
	hint_l = UiKit.label("", 19 if DS.touch else 15, Color(1, 1, 1, 0.92))
	hint_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_p.add_child(hint_l)

	# fases y acciones (derecha)
	tracker = DuelHud.PhaseTracker.new()
	tracker.position = Vector2(1426, 150)
	add_child(tracker)
	# botones de acción abajo a la derecha, separados del borde (como el "terminar turno" de los juegos de cartas)
	btn_next = DS.btn("Continuar", "primary", "next", 21)
	btn_next.custom_minimum_size = Vector2(236, 74)
	btn_next.size = btn_next.custom_minimum_size
	btn_next.position = Vector2(1600 - 48 - 236, 900 - 40 - 74)
	btn_next.pressed.connect(_on_next)
	add_child(btn_next)
	btn_attack_all = DS.btn("Atacar con todos", "secondary", "swords", 19)
	btn_attack_all.custom_minimum_size = Vector2(236, 64)   # mismo ancho que el botón de fase: es la acción principal de la batalla
	btn_attack_all.size = btn_attack_all.custom_minimum_size
	btn_attack_all.position = Vector2(btn_next.position.x, btn_next.position.y - 64 - 14)
	btn_attack_all.pressed.connect(_attack_all)
	btn_attack_all.visible = false
	add_child(btn_attack_all)
	btn_incubar = DS.btn("Incubar · %d" % GameConfig.INCUBAR_COST, "secondary", "egg", 17)
	btn_incubar.custom_minimum_size = Vector2(210, 54)
	btn_incubar.size = btn_incubar.custom_minimum_size
	btn_incubar.position = Vector2(btn_next.position.x + 13, btn_next.position.y - 54 - 14)
	btn_incubar.tooltip_text = "Paga %d de maná: un huevo tuyo avanza 1 turno (una vez por turno). Si llega a 3, nace como Alfa al empezar tu próximo turno." % GameConfig.INCUBAR_COST
	btn_incubar.pressed.connect(_on_incubar)
	btn_incubar.visible = false
	add_child(btn_incubar)
	keys_l = UiKit.label(KEY_HINTS.replace(" · ", "\n"), 12, Color(1, 1, 1, 0.6))
	keys_l.visible = not (OS.has_feature("mobile") or DisplayServer.is_touchscreen_available())   # sin teclado no sirven
	add_child(keys_l)

	# registro y salida (arriba a la derecha)
	snd_btn = Sfx.settings_button(15)
	add_child(snd_btn)
	log_btn = DS.btn("Registro", "ghost", "list", 15)
	log_btn.custom_minimum_size = Vector2(150, 46)
	add_child(log_btn)
	help_btn = DS.btn("?", "ghost", "", 20)
	help_btn.custom_minimum_size = Vector2(46, 46)
	help_btn.tooltip_text = "Cómo jugar"
	help_btn.pressed.connect(_show_help)
	add_child(help_btn)
	quit_btn = DS.btn("Salir", "ghost", "logout", 15)
	quit_btn.custom_minimum_size = Vector2(170, 46)
	quit_btn.pressed.connect(func():
		if tut != null and Store.settings.get("tutorial", "") == "pendiente":
			Store.settings["tutorial"] = "saltado"   # no se vuelve a abrir solo; queda en «Aprender a jugar»
			Store.save()
		get_meta("main").go("home"))
	add_child(quit_btn)
	var logp := PanelContainer.new()
	var log_sb := DuelHud._glass(16)
	log_sb.bg_color.a = 0.97   # opaco: que no se vea el panel de fases detrás
	logp.add_theme_stylebox_override("panel", log_sb)
	logp.size = Vector2(416, 560)
	logp.visible = false
	log_panel = logp
	log_btn.pressed.connect(func(): logp.visible = not logp.visible)
	add_child(logp)
	log_box = RichTextLabel.new()
	log_box.bbcode_enabled = true
	log_box.scroll_following = true
	log_box.custom_minimum_size = Vector2(384, 530)
	log_box.add_theme_font_size_override("normal_font_size", 18 if DS.touch else 16)
	logp.add_child(log_box)

	hand_box = Control.new()
	hand_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hand_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hand_box)

	# elección en el centro del tablero (eclosionar, lanzar, cancelar)
	prompt = PanelContainer.new()
	prompt.add_theme_stylebox_override("panel", DuelHud._glass(18, UiKit.GOLD))
	prompt.visible = false
	add_child(prompt)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 10)
	prompt.add_child(pv)
	prompt_title = UiKit.label("", 20 if DS.touch else 18, UiKit.GOLD)
	prompt_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pv.add_child(prompt_title)
	choice_box = HBoxContainer.new()
	choice_box.alignment = BoxContainer.ALIGNMENT_CENTER
	choice_box.add_theme_constant_override("separation", 10)
	pv.add_child(choice_box)

	toast_box = VBoxContainer.new()
	# avisos en el espacio central del tablero (entre las dos filas), sin tapar casillas
	# arriba, bajo el turno (lo ubica _layout): así no tapan los números de los monstruos del rival
	toast_box.custom_minimum_size = Vector2(520, 0)
	toast_box.add_theme_constant_override("separation", 6)
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toast_box)

	fx_layer = Control.new()
	fx_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fx_layer)
	setup_layer = Control.new()
	setup_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# la capa en sí deja pasar los clics: solo bloquean su velo oscuro y sus botones mientras existen
	setup_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(setup_layer)


func _show_setup() -> void:
	phase = "setup"
	btn_next.visible = false   # detrás del velo no debe verse otro botón dorado
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	setup_layer.add_child(shade)
	var card := DS.glass("glass", 30)
	card.surf.apply({"nacre": 0.9, "glow": 0.8})
	card.position = Vector2(_vw() / 2.0 - 380, 70)
	card.custom_minimum_size = Vector2(760, 0)
	setup_layer.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	card.add_child(box)
	var head := DS.overline("Preparar duelo")
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(head)
	# tablero: al azar o uno fijo (se recuerda)
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 10)
	brow.add_child(DS.icon("layers", 20, DS.TEXT_2))
	brow.add_child(DS.text("Tablero", 18, DS.TEXT_2, "body_bold"))
	var bopt := OptionButton.new()
	bopt.focus_mode = Control.FOCUS_NONE
	bopt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bopt.add_theme_font_size_override("font_size", 18)
	for st in ["normal", "hover", "pressed"]:
		bopt.add_theme_stylebox_override(st, UiKit.panel_style(Color(DS.INK_700, 0.9), DS.LINE if st == "normal" else DS.AMBER_300, 12))
	bopt.add_item("Al azar")
	var boards := Boards.available()
	var pref: String = Store.settings.get("tablero", "azar")
	for i in boards.size():
		bopt.add_item(boards[i].name)
		if boards[i].id == pref:
			bopt.select(i + 1)
	bopt.item_selected.connect(func(i: int):
		Store.settings["tablero"] = "azar" if i == 0 else boards[i - 1].id
		Store.save())
	brow.add_child(bopt)
	box.add_child(brow)
	# dificultad del rival (se recuerda)
	var drow := HBoxContainer.new()
	drow.add_theme_constant_override("separation", 10)
	drow.add_child(DS.icon("swords", 20, DS.TEXT_2))
	drow.add_child(DS.text("Rival", 18, DS.TEXT_2, "body_bold"))
	var dif_info := DS.text("", 15, DS.TEXT_3, "body")
	var dif_btns: Array = []
	for k in DIFICULTAD:
		var b := DS.chip(DIFICULTAD[k].name, _dif_key() == k, 16)
		b.custom_minimum_size = Vector2(96, 40)
		b.pressed.connect(func():
			Store.settings["dificultad"] = k
			Store.save()
			for i in dif_btns.size():
				dif_btns[i].set_variant("chip_on" if DIFICULTAD.keys()[i] == k else "chip")
			dif_info.text = DIFICULTAD[k].info)
		dif_btns.append(b)
		drow.add_child(b)
	dif_info.text = DIFICULTAD[_dif_key()].info
	drow.add_child(dif_info)
	box.add_child(drow)
	DS.pop_in(card, 0.05)
	# barajas propias válidas (la de batalla primero)
	var valid: Array = Store.decks.filter(func(d): return Rules.deck_error(d.cards) == "")
	valid.sort_custom(func(a, b): return a.id == Store.active_deck and b.id != Store.active_deck)
	if not valid.is_empty():
		var t0 := DS.text("Juega con tu baraja", 34, DS.TEXT, "display")
		t0.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(t0)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		box.add_child(hb)
		var opt := OptionButton.new()
		opt.focus_mode = Control.FOCUS_NONE
		opt.custom_minimum_size = Vector2(470, 56)
		opt.add_theme_font_size_override("font_size", 19)
		opt.add_theme_stylebox_override("normal", UiKit.panel_style(Color(0.06, 0.05, 0.08, 0.9), UiKit.GOLD_DARK, 12))
		opt.add_theme_stylebox_override("hover", UiKit.panel_style(Color(0.1, 0.08, 0.12, 0.95), UiKit.GOLD, 12))
		opt.add_theme_stylebox_override("pressed", UiKit.panel_style(Color(0.1, 0.08, 0.12, 0.95), UiKit.GOLD, 12))
		for d in valid:
			var cl: Array = Rules.deck_clans(d.cards).map(func(k): return Data.clan_names[k])
			opt.add_item("%s%s  ·  %s" % ["★ " if d.id == Store.active_deck else "", d.name, " + ".join(cl)])
		hb.add_child(opt)
		var go := DS.btn("¡A jugar!", "play", "swords", 22)
		go.custom_minimum_size = Vector2(210, 58)
		go.pressed.connect(func():
			var d: Dictionary = valid[opt.selected]
			Store.active_deck = d.id
			Store.save()
			_start_deck(d.cards))
		hb.add_child(go)
		var edit := DS.btn("Editar barajas", "ghost", "layers", 16)
		edit.custom_minimum_size = Vector2(0, 38)
		edit.pressed.connect(func(): get_meta("main").go("decks"))
		box.add_child(edit)
		var sep := Control.new()
		sep.custom_minimum_size = Vector2(0, 8)
		box.add_child(sep)
	var t := DS.text("Baraja automática de una facción" if not valid.is_empty() else "Elige tu facción", 24 if not valid.is_empty() else 34, DS.TEXT, "display")
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)
	var gridc := GridContainer.new()
	gridc.columns = 2
	gridc.add_theme_constant_override("h_separation", 10)
	gridc.add_theme_constant_override("v_separation", 10)
	box.add_child(gridc)
	for k in Data.clans:
		var b := DS.btn(Data.clan_names[k], "secondary", "", 19)
		b.icon = DS.icon_tex("dot", 14, Data.clan_color(k, "acc"))
		b.custom_minimum_size = Vector2(345, 50)
		b.tooltip_text = Data.clan_styles[k]
		b.pressed.connect(_start.bind(k))
		if not Store.unlocked.has(k):
			# se desbloquea con el regalo diario
			b.text = "%s  ·  bloqueada" % Data.clan_names[k]
			b.disabled = true
		gridc.add_child(b)


## Baraja automática de una facción con las cartas que tienes (o todas, si no alcanzan).
func _start(clan: String) -> void:
	var mine := Rules.auto_deck([clan], Store.owned)
	if mine.size() < GameConfig.DECK_SIZE:
		mine = Rules.auto_deck([clan])
	_start_deck(mine)


func _start_deck(mine: Array) -> void:
	for ch in setup_layer.get_children():
		ch.queue_free()
	var my_clans := Rules.deck_clans(mine)
	var clan: String = my_clans[0]
	var others: Array = Data.clans.filter(func(k): return not my_clans.has(k))
	others.shuffle()
	var dif: Dictionary = DIFICULTAD.get(_dif_key(), DIFICULTAD.normal)
	var enemy_clans: Array = others.slice(0, dif.clans)
	var enemy: String = enemy_clans[0]
	_apply_board()
	# Fácil: el rival arma su baraja sin pesos y comete errores (Game.easy); Difícil: más vida
	var enemy_deck: Array = Rules.auto_deck_simple(enemy_clans) if dif.get("simple", false) else Rules.auto_deck(enemy_clans)
	g = Game.new(mine, enemy_deck, {"bot": dif.bot, "easy": dif.get("easy", []), "bot_hp": dif.get("bot_hp", 0)})
	me = g.p[0]
	bot = g.p[1]
	board3d.setup(g.terrain, clan, enemy)
	hud_me.set_clan(clan)
	hud_bot.set_clan(enemy)
	hud_me.update(me, false)    # vida real (24 o 27) desde la mano inicial
	hud_bot.update(bot, false)
	_log("[color=#e9c46a]Duelo: %s contra %s.[/color] Terrenos: %s." % [" + ".join(my_clans.map(func(k): return Data.clan_names[k])), " + ".join(enemy_clans.map(func(k): return Data.clan_names[k])), ", ".join(g.terrain.map(func(k): return Data.clan_names[k]))])
	_log("Empiezas tú." if g.first == 0 else "Empieza el rival.")
	_show_mulligan()


## Tutorial guiado: duelo armado (DuelTutorial) sin mano inicial que cambiar.
func _start_tutorial() -> void:
	for ch in setup_layer.get_children():
		ch.queue_free()
	g = Game.new(DuelTutorial.PLAYER_DECK, DuelTutorial.BOT_DECK, DuelTutorial.OPTS)
	me = g.p[0]
	bot = g.p[1]
	board3d.setup(g.terrain, me.clan, bot.clan)
	hud_me.set_clan(me.clan)
	hud_bot.set_clan(bot.clan)
	hud_me.update(me, false)
	hud_bot.update(bot, false)
	_log("[color=#e9c46a]Tutorial: Volcán contra Pantano.[/color] Empiezas tú.")
	tut = DuelTutorial.new(self)
	add_child(tut)   # encima de todo: el aro debe verse también sobre la elección de eclosión
	phase = "mulligan_done"
	btn_next.visible = true
	_next_turn()


# ------------------------------------------------------------------ mano inicial
var _mull_row: HBoxContainer
var _mull_ok: Button              ## botón «Mantener / Cambiar N» de la mano inicial
var _mull_marked: Array = []   ## índices de las cartas de la mano inicial que se van a cambiar


## Mano inicial: el jugador toca las cartas que quiere devolver al mazo y roba otras tantas.
func _show_mulligan() -> void:
	phase = "mulligan"
	_mull_marked.clear()
	for ch in setup_layer.get_children():
		ch.queue_free()
	var shade := ColorRect.new()
	shade.color = Color(DS.INK_900, 0.78)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	setup_layer.add_child(shade)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 18)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	setup_layer.add_child(box)
	var ov := DS.overline("Empiezas tú" if g.first == 0 else "Empieza el rival · robas una carta más", DS.AMBER_300, 16)
	ov.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(ov)
	var t := DS.brand_text("MANO INICIAL", 54)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)
	var sub := DS.text("Toca las cartas que quieras devolver al mazo: robarás otras tantas. Solo puedes hacerlo ahora.", 19, DS.TEXT_2, "body")
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(sub)
	var row := HBoxContainer.new()
	row.name = "MullRow"
	_mull_row = row
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	box.add_child(row)
	var ok := DS.btn("Mantener mano", "play", "check", 22)
	ok.name = "MullOk"
	ok.custom_minimum_size = Vector2(300, 64)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok.pressed.connect(_confirm_mulligan)
	_mull_ok = ok
	box.add_child(ok)
	_mull_fill(row, me.hand, true, [])
	# sin monstruos baratos el primer turno se pierde: se avisa y se dejan marcadas las cartas a cambiar
	if not me.hand.any(func(c): return c.type == "monstruo" and int(c.cost) <= 2):
		var warn := DS.text("No tienes monstruos baratos: te conviene cambiar. Ya marcamos las cartas sugeridas.", 18, DS.AMBER_300, "body_bold")
		warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(warn)
		box.move_child(warn, row.get_index())
		var sug: Array = g.bot_mulligan(me)
		for i in me.hand.size():
			if sug.has(me.hand[i]) and not _mull_marked.has(i):
				sug.erase(me.hand[i])   # con copias repetidas, marca solo tantas como sugirió
				_mull_flip(i, row.get_child(i))
	box.modulate.a = 0.0
	box.create_tween().tween_property(box, "modulate:a", 1.0, 0.35)


## Escala de las cartas del panel: que quepan todas a lo ancho y a lo alto de la pantalla.
func _mull_scale(n: int) -> float:
	var s := minf((_vw() - 120.0) / (maxf(n, 1) * (CardView.W + 18.0)), (_vh() * 0.5) / CardView.H)
	return clampf(s, 0.35, 0.8 if DS.touch else 0.62)


## Pone las cartas en la fila. Si `pick`, cada toque marca o desmarca la carta; `fresh` son los
## índices de las cartas recién robadas (se resaltan).
func _mull_fill(row: HBoxContainer, cards: Array, pick: bool, fresh: Array) -> void:
	for ch in row.get_children():
		ch.queue_free()
	var sc := _mull_scale(cards.size())
	for i in cards.size():
		var holder := Control.new()
		holder.custom_minimum_size = Vector2(CardView.W, CardView.H) * sc
		holder.mouse_filter = Control.MOUSE_FILTER_STOP if pick else Control.MOUSE_FILTER_IGNORE
		var cv := CardView.new().setup(cards[i], null, true)
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.pivot_offset = Vector2.ZERO   # escala desde la esquina: así la carta llena su hueco
		cv.scale = Vector2(sc, sc)
		holder.add_child(cv)
		var mark := Control.new()
		mark.name = "Mark"
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mark.visible = false
		var x := UiKit.label("✕\nCambiar", 30, Color("ff7a66"))
		x.add_theme_constant_override("outline_size", 8)
		x.add_theme_color_override("font_outline_color", Color.BLACK)
		x.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		x.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		x.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		x.anchor_top = 0.12      # sobre la ilustración: no tapa el nombre ni el texto de la carta
		x.anchor_bottom = 0.48
		x.offset_top = 0
		x.offset_bottom = 0
		mark.add_child(x)
		holder.add_child(mark)
		if fresh.has(i):
			var nl := UiKit.label("¡Nueva!", 24, DS.AMBER_300)
			nl.add_theme_constant_override("outline_size", 8)
			nl.add_theme_color_override("font_outline_color", Color.BLACK)
			nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			nl.position = Vector2(0, holder.custom_minimum_size.y + 6)   # debajo de la carta
			nl.size = Vector2(holder.custom_minimum_size.x, 30)
			holder.add_child(nl)
			DS.pop_in(holder, 0.1)
		if pick:
			holder.gui_input.connect(_mull_toggle.bind(i, holder))
		row.add_child(holder)


func _mull_toggle(ev: InputEvent, i: int, holder: Control) -> void:
	if not (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT):
		return
	_mull_flip(i, holder)
	Sfx.play("carta")


## Marca o desmarca la carta i de la mano inicial.
func _mull_flip(i: int, holder: Control) -> void:
	if _mull_marked.has(i):
		_mull_marked.erase(i)
	else:
		_mull_marked.append(i)
	holder.get_node("Mark").visible = _mull_marked.has(i)
	# la carta marcada se oscurece (el marco tiene bordes transparentes: un velo no calzaría)
	holder.get_child(0).modulate = Color(0.4, 0.4, 0.4) if _mull_marked.has(i) else Color.WHITE
	var ok := _mull_ok
	if is_instance_valid(ok):
		ok.text = "Mantener mano" if _mull_marked.is_empty() else "Cambiar %d carta%s" % [_mull_marked.size(), "" if _mull_marked.size() == 1 else "s"]


## Aplica el cambio del jugador y el del rival, muestra las cartas nuevas un momento y empieza.
func _confirm_mulligan() -> void:
	if phase != "mulligan":
		return
	phase = "mulligan_done"
	var keep_cards: Array = []
	var back: Array = []
	for i in me.hand.size():
		if _mull_marked.has(i):
			back.append(me.hand[i])
		else:
			keep_cards.append(me.hand[i])
	var n := g.mulligan(me, back)
	var nb := g.mulligan(bot, g.bot_mulligan(bot))
	if n > 0:
		_log("Cambias %d carta%s de tu mano inicial." % [n, "" if n == 1 else "s"])
	_log("El rival cambia %d carta%s." % [nb, "" if nb == 1 else "s"] if nb > 0 else "El rival mantiene su mano.")
	if n > 0:
		# g.mulligan quita las devueltas y añade las nuevas al final de la mano
		if is_instance_valid(_mull_ok):
			_mull_ok.visible = false
		var row := _mull_row
		var fresh: Array = range(me.hand.size() - n, me.hand.size())
		Sfx.play("carta")
		_mull_fill(row, me.hand, false, fresh)
		await get_tree().create_timer(1.4).timeout
	for ch in setup_layer.get_children():
		ch.queue_free()
	btn_next.visible = true
	_next_turn()


## Si el jugador eligió otro tablero en la configuración, se reemplaza el que se creó al abrir el duelo.
func _apply_board() -> void:
	var b := Boards.pick(Store.settings.get("tablero", "azar"))
	if Store.settings.get("tablero", "azar") == "azar" or b.id == board3d.board.get("id", ""):
		return
	var i := board3d.get_index()
	board3d.queue_free()
	board3d = Board3D.new()
	board3d.board = b
	board3d.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(board3d)
	move_child(board3d, i)
	board3d.resized.connect(func(): if g != null: _refresh())


# ------------------------------------------------------------------ flujo
func _next_turn() -> void:
	if _check_end():
		return
	var q: PlayerState = g.p[g.cur]
	g.start_turn(q)
	if q.idx == 1:
		_banner("TURNO DEL RIVAL", Color("ff9d8a"))
	else:
		_banner("TU TURNO", UiKit.GOLD)
	anim = true
	await _flush()
	anim = false
	if not is_inside_tree() or _check_end():
		return
	if q.idx == 1:
		_bot_turn()
		return
	phase = "eclosion"
	var rdy := g.ready(me)
	if rdy.is_empty():
		_to_draw()
	else:
		_refresh()
		# ofrece elegir cómo nace el primer huevo listo, cuando termina el aviso de "TU TURNO"
		await _wait(1.0)
		if is_inside_tree() and phase == "eclosion" and not _locked() and choice_box.get_child_count() == 0:
			var still := g.ready(me)
			if not still.is_empty():
				_offer_hatch(still[0])


## Fase de robo: espera a que el jugador robe (botón "Robar carta" o Espacio). En el primer turno no se roba.
func _to_draw() -> void:
	_clear_choices()
	if g.turn_no == 0:
		_do_draw()
		return
	phase = "robo"
	Sfx.play("turno", -6.0, 1.3)
	_refresh()


func _do_draw() -> void:
	if g.turn_no > 0 and me.hand.size() >= GameConfig.MAX_HAND:
		# mano llena: el jugador decide qué carta suelta (antes se descartaba sola)
		phase = "descarte"
		_show_prompt("Mano llena: toca la carta que quieres descartar")
		_place_prompt()
		_refresh()
		return
	_finish_draw()


## La carta peor valorada de la mano (la que descarta «Descartar la peor»).
func _worst_card() -> Dictionary:
	var worst: Dictionary = me.hand[0]
	for c in me.hand:
		if g.val(c) < g.val(worst):
			worst = c
	return worst


func _discard_and_draw(c: Dictionary) -> void:
	_clear_choices()
	g.discard(me, c)
	_finish_draw()


func _finish_draw() -> void:
	g.draw_phase(me)
	phase = "principal"
	_clear_choices()
	_resolve()


func _locked() -> bool:
	return busy or anim or ended or phase.begins_with("mulligan")


## En el tutorial guionizado solo vale la acción que pide el paso actual.
func _tut_ok(kind: String, arg = null) -> bool:
	return tut == null or tut.allows(kind, arg)


func _on_next() -> void:
	if _locked() or not _tut_ok("next"):
		return
	match phase:
		"eclosion":
			_to_draw()
		"robo":
			_do_draw()
		"descarte":
			_discard_and_draw(_worst_card())
		"principal":
			phase = "batalla"
			_clear_selection()
			_refresh()
		"batalla":
			g.end_turn()
			_next_turn()


## Ataca con cada monstruo que pueda, uno tras otro, de izquierda a derecha.
func _attack_all() -> void:
	if phase != "batalla" or _locked() or not _tut_ok("attack_all"):
		return
	anim = true
	_refresh(false)
	for c in 3:
		var e = me.cols[c]
		if g.winner != -1 or e == null or e.egg or e.atk_done or g.atk_of(e) <= 0:
			continue
		g.attack_one(me, c)
		await _flush()
		if not is_inside_tree():
			return
		_refresh()
		await _wait(0.25)
	anim = false
	_refresh()
	_check_end()


## Reproduce los eventos de la última jugada y luego redibuja todo.
func _resolve() -> void:
	anim = true
	_refresh(false)
	await _flush()
	anim = false
	if not is_inside_tree():
		return
	_refresh()
	_check_end()


func _wait(t: float) -> void:
	if is_inside_tree():
		await get_tree().create_timer(t).timeout


## Turno del rival: cada paso (eclosión, cartas, ataques) se anima por separado.
func _bot_turn() -> void:
	busy = true
	phase = "bot"
	_refresh()
	await _wait(0.7)
	for i in 3:
		if g.bot_hatch_one(bot, i):
			await _bot_step()
	g.bot_prepare(bot)
	await _bot_step(0.3)
	for k in 12:
		if not is_inside_tree() or g.winner != -1 or not g.bot_main_step(bot):
			break
		await _bot_step(0.45)
	for c in 3:
		if not is_inside_tree() or g.winner != -1:
			break
		if g.bot_attack_step(bot, c):
			await _bot_step(0.25)
	await _wait(0.5)
	if not is_inside_tree():
		return
	busy = false
	if _check_end():
		return
	g.end_turn()
	_next_turn()


func _bot_step(pause := 0.2) -> void:
	await _flush()
	if not is_inside_tree():
		return
	_refresh()
	await _wait(pause)


func _check_end() -> bool:
	if g == null or g.winner == -1:
		return false
	if ended:
		return true
	ended = true
	phase = "fin"
	hand_box.visible = false   # que no asome ninguna carta bajo el panel de resultado
	if is_instance_valid(coach):
		coach.queue_free()
	_refresh()
	var won: bool = g.winner == 0
	Sfx.music("")
	Sfx.play("victoria" if won else "derrota", 0.0, 1.0, 0.0)
	if tut != null:
		_tutorial_end(won)
		return true
	# gemas con tope diario (Store.duel_prize las suma y guarda); Difícil paga más al ganar
	var prize := Store.duel_prize(won, _dif_key() == "dificil")
	btn_next.visible = false
	btn_attack_all.visible = false
	_clear_choices()
	var shade := ColorRect.new()
	shade.color = Color(DS.INK_900, 0.0)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	setup_layer.add_child(shade)
	shade.create_tween().tween_property(shade, "color:a", 0.72, 0.5)
	# panel de resultado: título, recompensa, turnos y los dos botones lado a lado
	var panel := DS.glass("glass", 36)
	panel.surf.apply({"nacre": 1.0, "glow_col": Color(DS.AMBER if won else DS.DANGER, 0.6), "glow": 0.8})
	panel.custom_minimum_size = Vector2(620, 0)
	setup_layer.add_child(panel)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	var ov := DS.overline("Fin del duelo", DS.TEXT_2, 15)
	ov.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(ov)
	var t := DS.brand_text("¡VICTORIA!" if won else "DERROTA", 76)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if not won:
		t.material = null   # sin el degradado dorado de la marca: la derrota va en rojo
		t.add_theme_color_override("font_color", Color("ff7a66"))
	box.add_child(t)
	var sub := DS.text("Tu facción domina el nido." if won else "El nido te espera para la revancha.", 20, DS.TEXT_2, "body")
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)
	if not won:
		var tips := [
			"Consejo: si esperas, tus huevos nacen como Alfa, su forma más fuerte.",
			"Consejo: los huevos recién puestos están protegidos; los ataques pasan al rival.",
			"Consejo: un monstruo en el terreno de su facción gana +1 de ataque.",
			"Consejo: las trampas en tus runas se activan solas en el turno del rival.",
		]
		var tip := DS.text(tips[randi() % tips.size()], 17, DS.AMBER_300, "body")
		tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tip.custom_minimum_size = Vector2(520, 0)
		box.add_child(tip)
	var reward := HBoxContainer.new()
	reward.alignment = BoxContainer.ALIGNMENT_CENTER
	reward.add_theme_constant_override("separation", 10)
	reward.add_child(DS.icon("gem", 30, DS.GEM))
	reward.add_child(DS.text("+%d gemas" % prize.gems, 30, DS.TEXT, "display"))
	reward.add_child(DS.text("   ·   %d rondas" % (g.turn_no / 2 + 1), 18, DS.TEXT_3, "body"))
	box.add_child(reward)
	var resumen := DS.text("Daño al rival %d  ·  Monstruos nacidos %d (Alfas %d)  ·  Piezas rivales destruidas %d" % [_stats.dmg, _stats.hatch, _stats.alfa, _stats.kills], 16, DS.TEXT_2, "body")
	resumen.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(resumen)
	var uso := DS.text("Las gemas sirven para abrir huevos en el Nido y conseguir cartas nuevas.", 15, DS.TEXT_3, "body")
	uso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(uso)
	if won and _dif_key() == "facil":
		var up := DS.text("¿Listo para más? Prueba la dificultad Normal: paga lo mismo y el rival juega mejor.", 16, DS.AMBER_300, "body_bold")
		up.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(up)
	var note := ""
	if prize.first:
		note = "Incluye +%d por tu primera victoria del día." % Store.FIRST_WIN_BONUS
	elif prize.reduced:
		note = "Ya cobraste las recompensas completas de hoy: mañana vuelven."
	if note != "":
		var nl := DS.text(note, 15, DS.TEXT_3, "body")
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(nl)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	box.add_child(gap)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	var home := DS.btn("Volver al inicio", "secondary", "home", 20)
	home.custom_minimum_size = Vector2(240, 64)
	home.pressed.connect(func(): get_meta("main").go("home"))
	row.add_child(home)
	var again := DS.btn("Jugar otra vez", "play", "swords", 22)
	again.custom_minimum_size = Vector2(260, 64)
	again.pressed.connect(func(): get_meta("main").go("duel"))
	row.add_child(again)
	panel.modulate.a = 0.0
	_center_end_panel(panel)
	return true


## Fin del tutorial: premio la primera vez, los consejos de fase ya no hacen falta y se invita a un duelo de verdad.
func _tutorial_end(won: bool) -> void:
	tut.queue_free()
	tut = null
	var first: bool = won and Store.settings.get("tutorial", "") != "hecho"
	if won:
		Store.settings["tutorial"] = "hecho"
		var seen := {}
		for k in COACH:
			seen[k] = true
		Store.settings["tuto"] = seen
		if first:
			Store.gems += DuelTutorial.REWARD
		Store.save()
	btn_next.visible = false
	btn_attack_all.visible = false
	btn_incubar.visible = false
	_clear_choices()
	var shade := ColorRect.new()
	shade.color = Color(DS.INK_900, 0.0)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	setup_layer.add_child(shade)
	shade.create_tween().tween_property(shade, "color:a", 0.72, 0.5)
	var panel := DS.glass("glass", 36)
	panel.surf.apply({"nacre": 1.0, "glow_col": Color(DS.AMBER if won else DS.DANGER, 0.6), "glow": 0.8})
	panel.custom_minimum_size = Vector2(620, 0)
	setup_layer.add_child(panel)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	var ov := DS.overline("Aprender a jugar", DS.TEXT_2, 15)
	ov.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(ov)
	var t := DS.brand_text("¡LO LOGRASTE!" if won else "CASI", 70)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)
	var msg := "Ya sabes poner huevos, esperar al Alfa, usar trampas y hechizos, incubar y atacar. Ahora toca un duelo de verdad." if won else "El rival ganó esta vez. Vuelve a intentarlo: el tutorial te guía paso a paso."
	var sub := DS.text(msg, 19, DS.TEXT_2, "body")
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.custom_minimum_size = Vector2(540, 0)
	box.add_child(sub)
	if first:
		var reward := HBoxContainer.new()
		reward.alignment = BoxContainer.ALIGNMENT_CENTER
		reward.add_theme_constant_override("separation", 10)
		reward.add_child(DS.icon("gem", 30, DS.GEM))
		reward.add_child(DS.text("+%d gemas: ¡3 huevos para abrir en el Nido!" % DuelTutorial.REWARD, 26, DS.TEXT, "display"))
		box.add_child(reward)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	var home := DS.btn("Volver al inicio", "secondary", "home", 20)
	home.custom_minimum_size = Vector2(240, 64)
	home.pressed.connect(func(): get_meta("main").go("home"))
	row.add_child(home)
	var again := DS.btn("Jugar un duelo" if won else "Intentar otra vez", "play", "swords", 22)
	again.custom_minimum_size = Vector2(260, 64)
	again.pressed.connect(func(): get_meta("main").go("duel" if won else "tutorial"))
	row.add_child(again)
	panel.modulate.a = 0.0
	_center_end_panel(panel)


## Centra el panel de resultado cuando ya tiene su tamaño (un cuadro después) y lo hace aparecer.
func _center_end_panel(panel: Control) -> void:
	await get_tree().process_frame
	if not is_instance_valid(panel):
		return
	panel.reset_size()
	panel.position = Vector2(_vw() / 2.0, _vh() / 2.0 - 20) - panel.size / 2.0
	panel.pivot_offset = panel.size / 2.0
	panel.modulate.a = 1.0
	DS.pop_in(panel, 0.1)


# ------------------------------------------------------------------ acciones del jugador
func _on_slot_clicked(side: int, col: int) -> void:
	if _locked() or g == null or not _tut_ok("slot", Vector2i(side, col)):
		return
	var e = g.p[side].cols[col]
	if phase == "eclosion" and side == 0 and e and e.egg and e.counter >= 1 and e.counter < 3:
		_offer_hatch(e)
		return
	if phase == "principal" and selected != null:
		for t in valid_targets:
			if (t is Dictionary and side == 0 and t.slot == col) or (t is Ent and t == e):
				_play(selected, t)
				return
	if phase == "batalla" and side == 0 and e and not e.egg and _can_act(side, col):
		g.attack_one(me, col)
		_resolve()


func _offer_hatch(e: Ent) -> void:
	_clear_choices()
	_offer_e = e
	# si el huevo no sobrevive al próximo ataque, conviene que nazca ya
	var thr: int = g.threat(me, me.cols.find(e))
	var danger: bool = thr >= e.hp
	# forma recomendada con peligro: la más fuerte que aguante el golpe (0 = ninguna aguanta)
	var safe := 0
	if danger:
		for form in range(1, mini(e.counter, 2) + 1):
			if e.card.forms[form - 1][1] + e.hp_bonus > thr:
				safe = form
	var title := "¿Cómo nace %s?" % e.card.name
	if danger:
		title = ("¡Peligro! Si esperas, el rival destruye este huevo. ¿Cómo nace %s?" % e.card.name) if safe > 0 else ("¡Peligro! Ninguna forma aguanta el golpe del rival: que nazca lo más fuerte posible para devolver el daño. ¿Cómo nace %s?" % e.card.name)
		if safe == 0:
			safe = mini(e.counter, 2)   # si nada aguanta, la forma más fuerte al menos pega más
	_show_prompt(title)
	# primero la opción recomendada, con lo que se gana escrito en el botón (en táctil no hay tooltips)
	var a: Array = [e.card.forms[2][0] + GameConfig.ALFA_ATK, e.card.forms[2][1] + GameConfig.ALFA_HP]   # con el premio del Alfa
	var faltan: int = maxi(3 - e.counter, 1)
	var no := DS.btn("Esperar → Alfa ⚔ %d ♥ %d en %d turno%s" % [a[0], a[1], faltan, "" if faltan == 1 else "s"], "secondary" if danger else "primary", "", 20 if DS.touch else 17)
	no.custom_minimum_size = Vector2(0, 54)
	no.pressed.connect(func():
		if not _tut_ok("wait", e.card.id):
			return
		# sigue incubando este huevo: pasa al siguiente listo o, si no queda ninguno, a la fase de robo
		_clear_choices()
		_skip_hatch[e.id] = g.turn_no
		var rest := g.ready(me).filter(func(x): return _skip_hatch.get(x.id, -1) != g.turn_no)
		if rest.is_empty():
			_to_draw()
		else:
			_offer_hatch(rest[0]))
	choice_box.add_child(no)
	for form in range(1, mini(e.counter, 2) + 1):
		var f: Array = e.card.forms[form - 1]
		var b := DS.btn("%s ya  ⚔ %d ♥ %d" % [Data.FORM_NAMES[form - 1], f[0], f[1]], "primary" if danger and form == safe else "secondary", "", 20 if DS.touch else 17)
		b.custom_minimum_size = Vector2(0, 54)
		b.pressed.connect(func():
			if _locked() or not _tut_ok("hatch", e.card.id):
				return
			g.hatch(me, e, form)
			_clear_choices()
			await _resolve()
			if is_inside_tree() and phase == "eclosion":
				var rest := g.ready(me).filter(func(x): return _skip_hatch.get(x.id, -1) != g.turn_no)
				if rest.is_empty():
					_to_draw()
				else:
					_offer_hatch(rest[0]))
		choice_box.add_child(b)
	if danger:
		choice_box.move_child(no, -1)   # con peligro, esperar va al final
		# la recomendada va primera (un novato toca lo primero que ve)
		for ch in choice_box.get_children():
			if ch is DS.Btn and ch.variant == "primary":
				choice_box.move_child(ch, 0)
				break
	_place_prompt()
	if tut != null:
		tut.update.call_deferred()


func _on_hand_clicked(c: Dictionary) -> void:
	if _locked():
		return
	if phase == "principal" and not _tut_ok("hand", c.id):
		return
	# antes de jugar hay que pasar por la eclosión y robar
	if phase == "eclosion":
		_toast("Primero decide tus huevos y roba tu carta.")
		return
	if phase == "robo":
		if _tut_ok("next"):
			_do_draw()
		return
	if phase != "principal":
		return
	_clear_choices()
	if c.type == "trampa":
		if g.can_runa(me, c):
			g.place_runa(me, c)
			_resolve()
			return
		else:
			_toast("Solo puedes poner 1 trampa por turno (máximo %d runas)." % GameConfig.MAX_RUNAS, Color("ff9d8a"))
		_refresh()
		return
	if g.cost(me, c) > me.mana:
		_toast("Te falta maná para %s." % c.name, Color("ff9d8a"))
		return
	var ts := g.targets(me, c)
	if ts.is_empty():
		_toast("%s no tiene objetivos válidos ahora." % c.name, Color("ff9d8a"))
		return
	selected = c
	valid_targets = ts
	# Objetivos sin casilla: "none" (sin objetivo) o "face" (el rival)
	var has_free := false
	for t in ts:
		if typeof(t) == TYPE_STRING:
			has_free = true
			var b := UiKit.button("Lanzar" if t == "none" else "Al rival", true, 17)
			b.custom_minimum_size = Vector2(150, 50)
			b.pressed.connect(func(): _play(c, t))
			choice_box.add_child(b)
	var cancel := UiKit.button("Cancelar", false, 16)
	cancel.custom_minimum_size = Vector2(130, 50)
	cancel.pressed.connect(func(): _clear_selection(); _refresh())
	choice_box.add_child(cancel)
	var on_board := ts.filter(func(t): return typeof(t) != TYPE_STRING).size() > 0
	var msg := ": elige una casilla dorada"
	if has_free and on_board:
		msg = ": elige un objetivo en el tablero o lánzalo"
	elif has_free:
		msg = ": ¿lo lanzas?"
	_show_prompt(c.name + msg)
	_place_prompt()
	_refresh()


## Botón Incubar: con un solo huevo posible lo incuba; si hay varios, hay que tocar uno.
func _on_incubar() -> void:
	if _locked() or phase != "principal" or not _tut_ok("incubar"):
		return
	var ts := g.incubar_targets(me)
	if ts.is_empty():
		_toast("Necesitas %d de maná y un huevo tuyo para incubar." % GameConfig.INCUBAR_COST, Color("ff9d8a"))
		return
	if ts.size() == 1:
		_play(INCUBAR_SEL, ts[0])
		return
	_clear_choices()
	selected = INCUBAR_SEL
	valid_targets = ts
	var cancel := UiKit.button("Cancelar", false, 16)
	cancel.custom_minimum_size = Vector2(130, 50)
	cancel.pressed.connect(func(): _clear_selection(); _refresh())
	choice_box.add_child(cancel)
	_show_prompt("Incubar: toca el huevo que quieres adelantar")
	_place_prompt()
	_refresh()


func _play(c: Dictionary, t) -> void:
	if _locked():
		return
	if c.get("incubar", false):
		g.incubar(me, t)
		_clear_selection()
		_resolve()
		return
	if t is String and not _tut_ok("hand", c.id):   # «Lanzar» / «Al rival» sin casilla
		return
	g.play(me, c, t)
	_clear_selection()
	_resolve()


func _clear_selection() -> void:
	selected = null
	valid_targets = []
	_clear_choices()


func _clear_choices() -> void:
	for ch in choice_box.get_children():
		ch.queue_free()
	prompt.visible = false
	hint_p.modulate.a = 1.0
	_sync_next_variant()


func _show_prompt(title: String) -> void:
	prompt_title.text = title
	prompt.visible = true
	_sync_next_variant()


## Centra el panel de elección en el espacio entre las dos filas del tablero.
## Una sola acción dorada: «Continuar» pasa a segundo plano mientras hay una elección abierta o,
## en la fase principal, mientras te quedan cartas por jugar (así no invita a saltarse el turno).
func _sync_next_variant() -> void:
	if btn_next == null or g == null:
		return
	var cards_left: bool = phase == "principal" and g.cur == 0 and me.hand.any(_playable)
	# sin cartas por jugar pero con maná para Incubar: Incubar es la acción recomendada
	var inc: bool = phase == "principal" and g.cur == 0 and not cards_left and not prompt.visible and btn_incubar.visible and not g.incubar_targets(me).is_empty()
	# en batalla, mientras alguien pueda atacar, la acción es «Atacar con todos», no terminar el turno
	var atk: bool = phase == "batalla" and btn_attack_all.visible and not btn_attack_all.disabled
	var nv := "secondary" if (prompt.visible or cards_left or inc or atk) else "primary"
	if btn_next.variant != nv:
		btn_next.set_variant(nv)
	var iv := "primary" if inc else "secondary"
	if btn_incubar.variant != iv:
		btn_incubar.set_variant(iv)
	var av := "primary" if atk else "secondary"   # «Atacar con todos» es el dorado mientras alguien pueda atacar
	if btn_attack_all.variant != av:
		btn_attack_all.set_variant(av)


func _place_prompt() -> void:
	await get_tree().process_frame
	if not is_instance_valid(prompt):
		return
	prompt.reset_size()
	# en el lugar de la barra de indicaciones (que se oculta mientras tanto): no tapa las casillas
	# y no repite el mismo texto dos veces
	prompt.position = Vector2(_vw() / 2.0 - prompt.size.x / 2.0, hint_p.position.y + hint_p.size.y - prompt.size.y)
	hint_p.modulate.a = 0.0 if prompt.visible else 1.0


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER] and phase == "mulligan":
			_confirm_mulligan()
			accept_event()
		elif ev.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER] and not _locked():
			_on_next()
			accept_event()
		elif ev.keycode == KEY_ESCAPE and selected != null:
			_clear_selection()
			_refresh()
			accept_event()


# ------------------------------------------------------------------ eventos, registro y avisos
## Reproduce en orden los eventos del motor. Es una corrutina: los ataques y eclosiones esperan a su animación.
var _stats := {"dmg": 0, "hatch": 0, "alfa": 0, "kills": 0}   ## resumen del duelo para la pantalla final


func _count_stat(e: Dictionary) -> void:
	match e.t:
		"dmgp":
			if e.p == 1:
				_stats.dmg += int(e.n)
		"hatch":
			if e.e.owner == 0:
				_stats.hatch += 1
				if e.e.form == 3:
					_stats.alfa += 1
		"kill":
			if e.e.owner == 1:
				_stats.kills += 1


func _flush() -> void:
	if g == null:
		return
	var evs: Array = g.ev.duplicate()
	g.ev.clear()
	for e in evs:
		if not is_inside_tree():
			return
		_count_stat(e)
		match e.t:
			"log":
				var col := "#f4ecd8"
				if typeof(e.who) == TYPE_STRING and e.who == "tr":
					col = "#ffb3e6"
				elif e.who == 1:
					col = "#ff9d8a"
				elif e.who == 0:
					col = "#9dffb0"
				# lo malo para ti va en rojo, aunque hable de tu lado del tablero
				var txt: String = e.text
				if typeof(e.who) != TYPE_STRING and ((e.who == 0 and (txt.begins_with("Recibes") or txt.begins_with("Descartas") or txt.contains(" destruido"))) or (e.who == 1 and (txt.begins_with("El rival recibe") or txt.begins_with("El rival descarta")))):
					col = "#ff6b5a" if e.who == 0 else "#9dffb0"
				_log("[color=%s]%s[/color]" % [col, e.text])
				# lo que hace el rival y las trampas se anuncia en el centro
				if (typeof(e.who) == TYPE_STRING and e.who == "tr") or (typeof(e.who) != TYPE_STRING and e.who == 1):
					_toast(e.text, Color(col))
			"dmgp":
				var q: PlayerState = g.p[e.p]
				var hud: DuelHud.PlayerHud = hud_me if e.p == 0 else hud_bot
				hud.update(q, hud == hud_me and g.cur == 0 and phase != "bot")
				hud.crest.hit()
				Sfx.play("dano")
				_float_text("-%d" % e.n, hud.crest_center() + Vector2(30, -20), Color("ff6b5a"), e.n)
				_screen_flash(Color(1, 0.1, 0.05, 0.16 + 0.03 * mini(e.n, 6)) if e.p == 0 else Color(1, 0.7, 0.3, 0.06 + 0.02 * mini(e.n, 6)))
				board3d.shake_camera(0.12 + 0.04 * mini(e.n, 6))
				if e.n >= 5 or q.hp <= 0:
					board3d.punch_zoom(2.0, 0.5)
			"dmge":
				var ent: Ent = e.e
				board3d.hit(ent.id)
				Sfx.play("golpe", -4.0)
				var pt = board3d.ent_point(ent.id)
				if pt != null:
					_float_text("-%d" % e.n, pt - Vector2(16, 30), Color("ff6b5a"), e.n)
			"atk":
				await board3d.attack(e.e.id, e.get("face", false))
			"hatch":
				await board3d.hatch_fx(e.e.id, e.e.form)
				_hatch_title(e.e)
				await _wait(0.2)
			"kill":
				Sfx.play("muerte")
			"reveal":
				# Oráculo: muestra una runa del rival
				await _reveal(e.card, "RUNA DEL RIVAL", Color("ffb3e6"), "trampa", 1.2, false)
			"return":
				Sfx.play("carta")
			"egg":
				Sfx.play("poner", -3.0)
			"runa":
				Sfx.play("runa")
			"relic":
				Sfx.play("hechizo", -3.0, 0.75)
			"freeze":
				Sfx.play("grieta", 0.0, 1.7)
			"incubar":
				Sfx.play("runa", -4.0, 1.3)
				board3d.hit(e.e.id)
			"spell":
				await _reveal(e.card, "HECHIZO" if e.p == 0 else "HECHIZO DEL RIVAL", Color("9fd8ff") if e.p == 0 else Color("ff9d8a"), "hechizo", 0.35 if e.p == 0 else 0.9, false)
			"trap":
				await _reveal(e.card, "¡TU TRAMPA!" if e.o == 0 else "¡TRAMPA DEL RIVAL!", Color("ffb3e6"), "trampa", 0.9, true)


## Muestra una carta jugada en el centro del tablero (los hechizos y las trampas que se activan).
func _reveal(c: Dictionary, title: String, col: Color, sound: String, hold: float, flip: bool) -> void:
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx_layer.add_child(holder)
	var mid_y := (board3d.zone_rect(1, 1).end.y + board3d.zone_rect(0, 1).position.y) / 2.0
	var cv := CardView.new().setup(c)
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if flip:
		cv.set_face_down(true)
	cv.pivot_offset = Vector2(CardView.W, CardView.H) / 2.0
	cv.position = Vector2(board3d.zone_rect(0, 1).get_center().x, mid_y + 20) - cv.pivot_offset
	cv.scale = Vector2(0.2, 0.2)
	cv.modulate.a = 0.0
	holder.add_child(cv)
	var l := UiKit.label(title, 26, col)
	l.add_theme_constant_override("outline_size", 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(500, 40)
	l.position = Vector2(board3d.zone_rect(0, 1).get_center().x - 250, mid_y + 20 - CardView.H * 0.34 - 46)
	l.modulate.a = 0.0
	holder.add_child(l)
	Sfx.play(sound)
	var tw := holder.create_tween().set_parallel()
	tw.tween_property(cv, "scale", Vector2(0.62, 0.62), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(cv, "modulate:a", 1.0, 0.15)
	tw.tween_property(l, "modulate:a", 1.0, 0.2)
	if flip:
		cv.flip_up(0.25)
	await _wait(0.3 + hold + (0.35 if flip else 0.0))
	if not is_instance_valid(holder):
		return
	var out := holder.create_tween().set_parallel()
	out.tween_property(holder, "modulate:a", 0.0, 0.3)
	out.tween_property(cv, "position:y", cv.position.y - 40, 0.3)
	out.chain().tween_callback(holder.queue_free)
	await _wait(0.15)


## Nombre del monstruo que acaba de nacer, sobre su casilla. El Alfa además ilumina la pantalla.
func _hatch_title(e: Ent) -> void:
	var k := Board3D.key(e.owner, maxi(0, g.p[e.owner].cols.find(e)))
	var pt := board3d.zone_point(k / 3, k % 3, 1.2)
	var alfa: bool = e.form >= 3
	var txt := "¡%s %s!" % [Data.FORM_NAMES[e.form - 1].to_upper(), e.card.name]
	var l := UiKit.label(txt, 34 if alfa else 24, UiKit.GOLD if alfa else Color.WHITE)
	l.add_theme_constant_override("outline_size", 9)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(520, 50)
	l.pivot_offset = l.size / 2.0
	l.position = pt - l.size / 2.0
	l.scale = Vector2(0.4, 0.4)
	fx_layer.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.8 if alfa else 0.5)
	tw.tween_property(l, "modulate:a", 0.0, 0.4)
	tw.tween_callback(l.queue_free)
	if alfa:
		_screen_flash(Color(1, 0.95, 0.8, 0.55))


func _screen_flash(col: Color) -> void:
	if col.a <= 0.0:
		return
	var r := ColorRect.new()
	r.color = col
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx_layer.add_child(r)
	var tw := r.create_tween()
	tw.tween_property(r, "color:a", 0.0, 0.45)
	tw.tween_callback(r.queue_free)


func _log(t: String) -> void:
	log_box.append_text(t + "\n")


func _toast(t: String, col := UiKit.INK) -> void:
	while toast_box.get_child_count() >= 3:
		var old := toast_box.get_child(0)
		toast_box.remove_child(old)
		old.queue_free()
	var p := PanelContainer.new()
	var sb := DuelHud._glass(12, Color(col, 0.7))
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UiKit.label(t, 19 if DS.touch else 16, col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	toast_box.add_child(p)
	p.modulate.a = 0.0
	var tw := p.create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.2)
	tw.tween_interval(2.6)
	tw.tween_property(p, "modulate:a", 0.0, 0.5)
	tw.tween_callback(p.queue_free)


## Cartel grande en el centro al empezar cada turno.
func _banner(t: String, col: Color) -> void:
	var band := ColorRect.new()
	band.color = Color(0, 0, 0, 0.55)
	band.position = Vector2(0, 330)
	band.size = Vector2(_vw(), 110)
	band.position.y = _vh() / 2.0 - 120
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx_layer.add_child(band)
	Sfx.play("turno", -4.0, 1.0, 0.0)
	var l := UiKit.label(t, 58, col)
	l.add_theme_constant_override("outline_size", 10)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size = band.size
	band.add_child(l)
	band.modulate.a = 0.0
	l.pivot_offset = band.size / 2.0
	l.scale = Vector2(1.3, 1.3)
	var tw := band.create_tween()
	tw.tween_property(band, "modulate:a", 1.0, 0.18)
	tw.parallel().tween_property(l, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.5)
	tw.tween_property(band, "modulate:a", 0.0, 0.2)   # breve: no debe tapar el tablero mientras juegas
	tw.tween_callback(band.queue_free)


## Número que salta: crece con el daño (n) y entra de golpe, grande, antes de flotar.
func _float_text(t: String, pos: Vector2, col: Color, n := 1) -> void:
	var l := UiKit.label(t, 34 + 5 * clampi(n - 1, 0, 5), col)
	l.add_theme_constant_override("outline_size", 10)
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.02, 0.02))
	l.position = pos
	fx_layer.add_child(l)
	l.pivot_offset = l.get_combined_minimum_size() / 2.0
	l.scale = Vector2(1.9, 1.9)
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.15)
	tw.set_parallel()
	tw.tween_property(l, "position:y", pos.y - 55, 0.8)
	tw.tween_property(l, "modulate:a", 0.0, 0.8).set_delay(0.3)
	tw.chain().tween_callback(l.queue_free)


# ------------------------------------------------------------------ dibujo
## Redibuja la interfaz. Con sync_board = false solo cambia la mano y los botones
## (el tablero se actualiza al final de las animaciones de la jugada).
## La primera vez en cada fase muestra un consejo breve (no bloquea: se cierra con «Entendido»).
func _maybe_coach(ph: String) -> void:
	if not COACH.has(ph) or tut != null:   # en el tutorial guía su propio panel
		return
	var seen: Dictionary = Store.settings.get("tuto", {})
	if seen.get(ph, false):
		return
	seen[ph] = true
	Store.settings["tuto"] = seen
	Store.save()
	if is_instance_valid(coach):
		coach.queue_free()
	var p := DS.glass("glass", 18)
	p.surf.apply({"glow_col": Color(DS.AMBER, 0.5), "glow": 0.5})
	p.custom_minimum_size = Vector2(320, 0)
	p.size.x = 320
	# a la derecha, bajo el seguidor de fases: no tapa el inspector (izquierda) ni las casillas
	p.position = Vector2(_vw() - 334, tracker.position.y + tracker.size.y + 30)
	p.set_meta("ph", ph)
	add_child(p)
	coach = p
	_fit_coach(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	p.add_child(vb)
	vb.add_child(DS.overline("Consejo · " + COACH[ph][0]))
	var t := DS.text(COACH[ph][1], 17, DS.TEXT, "body")
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(t)
	var ok := DS.btn("Entendido", "secondary", "", 16)
	ok.custom_minimum_size = Vector2(0, 48)
	ok.pressed.connect(func(): if is_instance_valid(p): p.queue_free())
	vb.add_child(ok)
	DS.pop_in(p, 0.1)


## En pantallas bajas el consejo no debe pisar los botones de abajo a la derecha: si no cabe, sube.
func _fit_coach(p: Control) -> void:
	await get_tree().process_frame
	if not is_instance_valid(p):
		return
	p.reset_size()
	var limit := btn_incubar.position.y - 10.0 if btn_incubar.visible else btn_next.position.y - 10.0
	if p.position.y + p.size.y > limit:
		p.position.y = maxf(70.0, limit - p.size.y)


## Panel «Cómo jugar» (botón ?): reglas en breve y opción de volver a ver los consejos.
func _show_help() -> void:
	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(layer)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: layer.queue_free())
	layer.add_child(shade)
	var p := DS.glass("glass", 26)
	p.custom_minimum_size = Vector2(760, 0)
	p.position = Vector2(_vw() / 2.0 - 380, 60)
	layer.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	p.add_child(vb)
	vb.add_child(DS.text("Cómo jugar", 34, DS.TEXT, "display"))
	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	rt.fit_content = true
	rt.custom_minimum_size = Vector2(700, 0)
	rt.add_theme_font_override("normal_font", DS.font("body"))
	rt.add_theme_font_override("bold_font", DS.font("body_bold"))
	rt.add_theme_font_size_override("normal_font_size", 18)
	rt.add_theme_font_size_override("bold_font_size", 18)
	rt.text = HOW_TO
	vb.add_child(rt)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_END
	vb.add_child(row)
	var again := DS.btn("Ver los consejos otra vez", "ghost", "", 16)
	again.custom_minimum_size = Vector2(0, 50)
	again.pressed.connect(func():
		Store.settings["tuto"] = {}
		Store.save()
		layer.queue_free()
		_toast("Los consejos volverán a aparecer en cada fase."))
	row.add_child(again)
	var close := DS.btn("Volver al duelo", "primary", "", 18)
	close.custom_minimum_size = Vector2(220, 54)
	close.pressed.connect(layer.queue_free)
	row.add_child(close)
	DS.pop_in(p, 0.05)


func _refresh(sync_board := true) -> void:
	if g == null:
		return
	if tut != null:
		tut.update.call_deferred()
	var my_turn := phase != "bot" and g.cur == 0
	if is_instance_valid(coach) and (ended or coach.get_meta("ph", "") != phase):
		coach.queue_free()   # el consejo es de una fase: al pasar a otra se cierra solo
	if my_turn and not ended:
		_maybe_coach(phase)
	if _insp_slot.x >= 0 and inspector.visible and drag_card == null:
		_inspect_slot(_insp_slot.x, _insp_slot.y)
	if sync_board:
		for ch in board.get_children():
			ch.queue_free()
		hud_me.update(me, my_turn and phase != "fin")
		hud_bot.update(bot, phase == "bot")
	tracker.set_phase("robo" if phase == "descarte" else phase, my_turn, g.turn_no / 2 + 1)   # una ronda = tu turno + el del rival
	turn_l.text = "  RONDA %d  ·  %s  " % [g.turn_no / 2 + 1, "TU TURNO" if my_turn else "TURNO DEL RIVAL"]
	turn_pill.visible = true
	turn_pill.reset_size()
	turn_pill.position = Vector2(_vw() / 2.0 - turn_pill.size.x / 2.0, 12)
	hint_l.text = _hint()
	btn_next.text = {"eclosion": "Ir a Robo", "robo": "Robar carta", "descarte": "Descartar la peor", "principal": "Ir a Batalla", "batalla": "Terminar turno", "bot": "Turno del rival"}.get(phase, "…")
	btn_next.disabled = _locked() or not ["eclosion", "robo", "descarte", "principal", "batalla"].has(phase)
	btn_attack_all.visible = phase == "batalla"
	if phase == "batalla":
		var can_any := false
		for col in 3:
			if _can_act(0, col):
				can_any = true
		btn_attack_all.disabled = _locked() or not can_any
	else:
		btn_attack_all.disabled = true
	btn_incubar.visible = phase == "principal" and g.opts.get("incubar", GameConfig.RULE_INCUBAR)
	btn_incubar.disabled = _locked() or g.incubar_targets(me).is_empty()
	_sync_next_variant()
	if not sync_board:
		_draw_hand()
		return
	var marks := {}
	for side in [1, 0]:
		for col in 3:
			if _is_target(side, col) or _can_act(side, col):
				marks[Board3D.key(side, col)] = 1
			board.add_child(_slot_view(side, col))
	board3d.sync(g, marks)
	_draw_hand()


func _hint() -> String:
	match phase:
		"eclosion":
			return "Elige cómo nace tu huevo (o sigue incubando). Toca otro huevo que brille para cambiar."
		"robo":
			return "Fase de robo: pulsa «Robar carta» para sacar una carta de tu mazo."
		"descarte":
			return "Tu mano está llena: toca la carta que quieres descartar para poder robar."
		"principal":
			if selected != null:
				return "Suelta o toca una casilla dorada para jugar %s." % selected.name
			if not me.hand.any(func(c): return _playable(c)):
				if not g.incubar_targets(me).is_empty():
					return "Te sobra maná: pulsa «Incubar» para adelantar un huevo, o «Ir a Batalla»."
				return "No puedes jugar más cartas este turno. Pulsa «Ir a Batalla»."
			return "Arrastra cartas de tu mano al tablero.  Te quedan %d de maná." % me.mana
		"batalla":
			for col in 3:
				if _can_act(0, col):
					return "Toca tus monstruos que brillan: atacan lo que tienen enfrente en su columna."
			return "Ninguno de tus monstruos puede atacar ahora. Pulsa «Terminar turno»."
		"bot":
			return "El rival está jugando…"
	return ""


func _is_target(side: int, col: int) -> bool:
	var e = g.p[side].cols[col]
	for t in valid_targets:
		if (t is Dictionary and side == 0 and t.slot == col) or (t is Ent and t == e):
			return true
	return false


func _can_act(side: int, col: int) -> bool:
	var e = g.p[side].cols[col]
	return side == 0 and e != null and ((phase == "eclosion" and e.egg and e.counter >= 1 and e.counter < 3) or (phase == "batalla" and not e.egg and not e.atk_done and g.atk_of(e) > 0))


## Botón invisible encima de la zona 3D: recibe los toques y abre el inspector de la casilla.
func _slot_view(side: int, col: int) -> Control:
	var root := Button.new()
	root.flat = true
	root.focus_mode = Control.FOCUS_NONE
	var empty := StyleBoxEmpty.new()
	for st in ["normal", "hover", "pressed", "disabled", "focus"]:
		root.add_theme_stylebox_override(st, empty)
	var r := board3d.zone_rect(side, col)
	root.position = r.position
	root.size = r.size
	root.pressed.connect(_on_slot_clicked.bind(side, col))
	root.mouse_entered.connect(func():
		board3d.set_hover(Board3D.key(side, col))
		_insp_slot = Vector2i(side, col)
		_inspect_slot(side, col))
	root.mouse_exited.connect(func():
		board3d.set_hover(-1)
		_insp_slot = Vector2i(-1, -1)
		inspector.visible = false)
	return root


# ------------------------------------------------------------------ inspector
func _kw_lines(kws: Array) -> String:
	var out := ""
	for k in kws:
		out += "\n[color=#bfe6ff][b]%s[/b][/color] — %s" % [Data.keyword_names.get(k, k), Data.keyword_text.get(k, "")]
	return out


## Explica el terreno de la columna y si le sirve a esta carta (clan "" = no hablar de una carta).
func _terrain_line(col: int, clan_of := "") -> String:
	var clan: String = g.terrain[col]
	var cname: String = Data.clan_names[clan]
	if clan_of == "":
		return "\n[color=#e9c46a]Terreno %s:[/color] [color=#cccccc]los monstruos de %s ganan +1 de ataque aquí.[/color]" % [cname, cname]
	if clan_of == clan:
		return "\n[color=#e9c46a]Terreno %s:[/color] [color=#9dffb0]este monstruo gana +1 de ataque aquí.[/color]" % cname
	return "\n[color=#e9c46a]Terreno %s:[/color] [color=#aaaaaa]solo da +1 a los monstruos de %s; a este no.[/color]" % [cname, cname]


## Desglose del ataque: de dónde sale cada punto de más o de menos.
func _atk_parts(e) -> String:
	var parts: Array[String] = []
	var c: int = g.p[e.owner].cols.find(e)
	if c >= 0 and g.terrain[c] == e.card.clan:
		parts.append("terreno +1")
	if e.card.clan == "volcan" and g.p[e.owner].vinc("volcan"):
		parts.append("vínculo Volcán +1")
	if e.bonus != 0:
		parts.append("mejoras %+d" % e.bonus)
	if e.tmp != 0:
		parts.append("este turno %+d" % e.tmp)
	if e.debuff != 0:
		parts.append("debilitado %+d" % -e.debuff)
	var base: int = e.card.forms[e.form - 1][0]
	var rest: int = g.atk_of(e) - base
	var known: int = (1 if parts.has("terreno +1") else 0) + (1 if parts.has("vínculo Volcán +1") else 0) + e.bonus + e.tmp - e.debuff
	if rest != known and g.atk_of(e) > 0:
		parts.append("aura %+d" % (rest - known))
	if parts.is_empty():
		return ""
	return " [color=#aaaaaa](base %d · %s)[/color]" % [base, " · ".join(parts)]


func _inspect_slot(side: int, col: int) -> void:
	if g == null:
		return
	var e = g.p[side].cols[col]
	if e == null:
		inspector.visible = false
		return
	var t := ""
	if e.egg:
		if side == 1:
			t = "[b]HUEVO DEL RIVAL[/b] · %s\nIncubación %d/3 · Vida %d%s" % [Data.clan_names[e.card.clan], mini(e.counter, 3), e.hp, "\n[color=#9fd8ff]Protegido este turno: los ataques pasan al rival.[/color]" if e.shield else ""]
			if e.counter >= 2:
				t += "\n[color=#ff9d8a]¡Nace como Alfa al empezar el turno del rival! Rómpelo antes si puedes.[/color]"
			inspector.show_card(e.card, t + _terrain_line(col, e.card.clan), true)
			return
		var f: Array = e.card.forms
		t = "[b]HUEVO[/b] · Incubación %d/3 · Vida %d" % [mini(e.counter, 3), e.hp]
		if e.counter >= 2:
			t += "\n[color=#ffd27a]Nace como Alfa al empezar tu próximo turno (no hace falta incubarlo).[/color]"
		t += "\nNace como: Cría %d/%d (1) · Adulto %d/%d (2) · Alfa %d/%d (3)" % [f[0][0], f[0][1], f[1][0], f[1][1], f[2][0] + GameConfig.ALFA_ATK, f[2][1] + GameConfig.ALFA_HP]
		if e.shield:
			t += "\n[color=#9fd8ff]Protegido hasta tu próximo turno.[/color]"
	else:
		t = "[b]%s[/b] · ⚔ Ataque %d%s · ♥ Vida %d" % [Data.FORM_NAMES[e.form - 1].to_upper(), g.atk_of(e), _atk_parts(e), e.hp]
		if e.frozen:
			t += "\n[color=#9fd8ff]Congelado: no ataca en su próximo turno.[/color]"
		elif e.frozen_now:
			t += "\n[color=#9fd8ff]Congelado: no puede atacar este turno.[/color]"
		elif side == 0 and e.atk_done:
			t += "\n[color=#aaaaaa]Ya atacó este turno.[/color]"
		if not e.relics.is_empty():
			t += "\n[color=#e9c46a]Reliquias:[/color] " + ", ".join(e.relics.map(func(r): return r.name if r is Dictionary else str(r)))
	t += _kw_lines(e.keywords()) + _terrain_line(col, e.card.clan)
	inspector.show_card(e.card, t)


func _inspect_hand(c: Dictionary) -> void:
	var what := {"monstruo": "Se juega como huevo en una columna vacía de tu lado.", "hechizo": "Efecto inmediato.", "trampa": "Se pone boca abajo en una runa (1 por turno) y se activa sola.", "reliquia": "Se equipa a uno de tus monstruos nacidos."}
	var cost: int = g.cost(me, c) if g != null else int(c.cost)
	var t := "[b]%s[/b] · Coste [color=#5ee7ff]%d[/color] de maná\n[color=#cccccc]%s[/color]" % [Data.type_names[c.type].to_upper(), cost, what.get(c.type, "")]
	if c.type == "monstruo":
		var f: Array = c.forms
		t += "\nCría %d/%d · Adulto %d/%d · Alfa %d/%d (con su premio de Alfa)" % [f[0][0], f[0][1], f[1][0], f[1][1], f[2][0] + GameConfig.ALFA_ATK, f[2][1] + GameConfig.ALFA_HP]
	t += _kw_lines(c.kw)
	if g != null and phase == "principal":
		if c.type == "trampa" and not g.can_runa(me, c):
			t += "\n[color=#ff9d8a]Ya pusiste una trampa este turno o no quedan runas.[/color]"
		elif c.type != "trampa" and cost > me.mana:
			t += "\n[color=#ff9d8a]Te falta maná (tienes %d).[/color]" % me.mana
	inspector.show_card(c, t)


# ------------------------------------------------------------------ mano en abanico
func _playable(c: Dictionary) -> bool:
	if phase == "descarte":
		return true
	if phase != "principal":
		return false
	if c.type == "trampa":
		return g.can_runa(me, c)
	return g.cost(me, c) <= me.mana and not g.targets(me, c).is_empty()   # sin objetivo no se puede jugar


var _hand_sig := ""


func _draw_hand() -> void:
	# solo se rehace si algo cambió: así no se cortan las animaciones de robo ni el hover
	var sig := "%s|%s|%d|%s|%s|%s" % [",".join(me.hand.map(func(c): return c.id)), phase, me.mana, selected.id if selected != null else "", str(g.can_runa(me)), ",".join(me.hand.map(func(c): return "1" if _playable(c) else "0"))]
	if sig == _hand_sig and hand_box.get_child_count() == me.hand.size():
		return
	_hand_sig = sig
	for ch in hand_box.get_children():
		hand_box.remove_child(ch)
		ch.queue_free()
	var n := me.hand.size()
	var spacing := minf(122.0, 700.0 / maxf(n, 1))
	var mid := (n - 1) / 2.0
	for i in n:
		var c: Dictionary = me.hand[i]
		var cv := CardView.new().setup(c, null, true)
		cv.pivot_offset = Vector2(CardView.W / 2.0, CardView.H)
		var off := i - mid
		var foot := Vector2(_vw() / 2.0 + off * spacing, _vh() + HAND_Y - 900.0 + off * off * 5.0)
		if c == selected:
			foot.y -= 40.0
		cv.position = foot - cv.pivot_offset
		cv.scale = Vector2(HAND_SCALE, HAND_SCALE)
		cv.rotation_degrees = off * 3.5
		cv.set_meta("foot", foot)
		cv.set_meta("rot", cv.rotation_degrees)
		# sin marco: las que no se pueden jugar se oscurecen
		if not _playable(c):
			cv.modulate = Color(0.6, 0.6, 0.66)
		cv.pressed.connect(func(_v): _begin_drag(c, cv))
		cv.mouse_entered.connect(_hand_hover.bind(cv, c, true))
		cv.mouse_exited.connect(_hand_hover.bind(cv, c, false))
		hand_box.add_child(cv)
		if i >= _hand_n:
			_fly_in(cv, i - _hand_n)
	_hand_n = n


## Una carta recién robada sale del mazo y vuela a su lugar en la mano.
func _fly_in(cv: Control, order: int) -> void:
	var target := cv.position
	var rot := cv.rotation_degrees
	var from := board3d.deck_point(0) - cv.pivot_offset
	cv.position = from
	cv.scale = Vector2(0.12, 0.12)
	cv.rotation_degrees = -25.0
	cv.modulate.a = 0.0
	var tw := cv.create_tween()
	tw.tween_interval(0.15 + order * 0.14)
	tw.tween_callback(func(): Sfx.play("carta"))
	tw.tween_property(cv, "modulate:a", 1.0, 0.08)
	tw.parallel().tween_property(cv, "position", target, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(cv, "scale", Vector2(HAND_SCALE, HAND_SCALE), 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(cv, "rotation_degrees", rot, 0.42)


## Al pasar el mouse, la carta sube, se endereza y se agranda; el inspector muestra su detalle.
func _hand_hover(cv: Control, c: Dictionary, on: bool) -> void:
	if not is_instance_valid(cv) or (drag_card != null and drag_moved):
		return
	var foot: Vector2 = cv.get_meta("foot")
	var tw := cv.create_tween().set_parallel()
	if on:
		cv.z_index = 10
		cv.get_parent().move_child(cv, -1)   # la ampliada recibe el mouse antes que sus vecinas
		var fx := clampf(foot.x, 40.0 + CardView.W * HAND_HOVER_SCALE / 2.0, _vw() - 40.0 - CardView.W * HAND_HOVER_SCALE / 2.0)
		tw.tween_property(cv, "position", Vector2(fx, _vh() - 8.0) - cv.pivot_offset, 0.12)
		tw.tween_property(cv, "scale", Vector2(HAND_HOVER_SCALE, HAND_HOVER_SCALE), 0.12)
		tw.tween_property(cv, "rotation_degrees", 0.0, 0.12)
		_inspect_hand(c)
	else:
		cv.z_index = 0
		tw.tween_property(cv, "position", foot - cv.pivot_offset, 0.12)
		tw.tween_property(cv, "scale", Vector2(HAND_SCALE, HAND_SCALE), 0.12)
		tw.tween_property(cv, "rotation_degrees", cv.get_meta("rot"), 0.12)
		inspector.visible = false


# ------------------------------------------------------------------ arrastrar y soltar
## Tocar una carta la selecciona; arrastrarla y soltarla sobre una zona la juega ahí.
func _begin_drag(c: Dictionary, cv: Control) -> void:
	if phase == "descarte" and not _locked():
		_discard_and_draw(c)
		return
	if _locked():
		return
	drag_card = c
	drag_view = cv
	drag_from = get_local_mouse_position()
	drag_offset = cv.position - drag_from
	drag_moved = false
	drag_peek = false
	drag_play = phase == "principal"
	# mantener pulsado (sin mover) amplía la carta para leerla: en pantallas táctiles no hay "pasar el mouse"
	get_tree().create_timer(0.45).timeout.connect(func():
		if drag_card == c and not drag_moved and is_instance_valid(cv):
			drag_peek = true
			_hand_hover(cv, c, true))


func _input(ev: InputEvent) -> void:
	if drag_card == null:
		return
	if ev is InputEventMouseMotion:
		var p: Vector2 = make_input_local(ev).position
		if not drag_play or drag_peek:
			return
		if not drag_moved and p.distance_to(drag_from) > 14.0:
			drag_moved = true
			if is_instance_valid(drag_view):
				drag_view.z_index = 20
				drag_view.rotation_degrees = 0.0
				drag_view.scale = Vector2(HAND_SCALE, HAND_SCALE) * 1.1
			inspector.visible = false
		if drag_moved and is_instance_valid(drag_view):
			# la carta queda centrada bajo el cursor
			drag_view.position = p - drag_view.pivot_offset + Vector2(0, CardView.H * HAND_SCALE * 0.55)
			board3d.set_hover(_zone_at(p))
	elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and not ev.pressed:
		var c = drag_card
		var moved := drag_moved
		var view = drag_view
		var p: Vector2 = make_input_local(ev).position
		drag_card = null
		drag_view = null
		board3d.set_hover(-1)
		if drag_peek:
			# solo se estaba mirando la carta: vuelve a la mano sin jugarse
			drag_peek = false
			if is_instance_valid(view):
				_hand_hover(view, c, false)
			return
		if not drag_play:
			_on_hand_clicked(c)
			return
		if moved:
			_drop_card(c, p)
		else:
			_on_hand_clicked(c)


func _zone_at(p: Vector2) -> int:
	for side in 2:
		for col in 3:
			if board3d.zone_rect(side, col).has_point(p):
				return Board3D.key(side, col)
	return -1


func _drop_card(c: Dictionary, p: Vector2) -> void:
	_hand_sig = ""                      # la carta arrastrada debe volver a su sitio si no se juega
	_on_hand_clicked(c)
	if selected != c:
		_refresh()
		return
	var k := _zone_at(p)
	if k >= 0 and _is_target(k / 3, k % 3):
		_on_slot_clicked(k / 3, k % 3)
		return
	# hechizos sin objetivo: basta soltarlos sobre la mesa; "al rival": soltarlos en su mitad
	var mid_y := (board3d.zone_rect(1, 1).end.y + board3d.zone_rect(0, 1).position.y) / 2.0
	for t in valid_targets:
		if typeof(t) == TYPE_STRING:
			if t == "face" and p.y < mid_y:
				_play(c, t)
				return
			if t == "none" and p.y < 680.0:
				_play(c, t)
				return
	_refresh()
