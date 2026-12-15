## Pantalla «Modos de juego» (se abre con el botón JUGAR).
## Un jugador nuevo solo tiene el tutorial; al terminarlo (Store.settings.tutorial = "hecho")
## se desbloquean los demás modos. Los que aún no existen se muestran como «Próximamente»:
## para habilitar uno, pon "ready": true en MODES y su destino en "go".
class_name ModesScreen
extends Control

## Pasos del tutorial. Solo el primero existe hoy (el duelo guiado de DuelTutorial).
const TUTORIAL_STEPS := [
	{"name": "Primer duelo guiado", "desc": "Huevos, Alfa, trampas, hechizos, Incubar y batalla.", "ready": true},
	{"name": "Vínculos y terrenos", "desc": "Cómo sacar ventaja de tu facción y de cada columna.", "ready": false},
	{"name": "Mano inicial y estrategia", "desc": "Qué cartas cambiar y cuándo esperar al Alfa.", "ready": false},
]

## Modos de juego. "go" = pantalla de main.go(); "needs_tutorial" = se bloquea hasta terminar el tutorial.
const MODES := [
	{"id": "libre", "name": "Partida libre", "icon": "swords", "go": "duel", "ready": true, "needs_tutorial": true,
		"desc": "Duelo contra el nido con tu baraja o una facción. Eliges el tablero y la dificultad."},
	{"id": "multijugador", "name": "Multijugador", "icon": "user", "ready": false, "needs_tutorial": true,
		"desc": "Duelos en línea contra otros domadores y amigos."},
	{"id": "clasificatorias", "name": "Clasificatorias", "icon": "star", "ready": false, "needs_tutorial": true,
		"desc": "Sube de rango en cada temporada y gana premios según tu puesto."},
	{"id": "torre", "name": "La Torre", "icon": "shield", "ready": false, "needs_tutorial": true,
		"desc": "Sube piso a piso contra rivales cada vez más duros. Si pierdes, vuelves a empezar."},
	{"id": "arena", "name": "Arena", "icon": "cards", "ready": false, "needs_tutorial": true,
		"desc": "Te damos una baraja al azar y compites por niveles: cuantas más victorias, mejor el premio."},
]

var grid: GridContainer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = 84
	scroll.offset_bottom = -120   # deja libre la barra de navegación
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 18)
	center.add_child(col)
	var head := VBoxContainer.new()
	head.add_theme_constant_override("separation", -6)
	head.add_child(DS.overline("Jugar"))
	head.add_child(DS.brand_text("Modos de juego", 46, "display"))
	col.add_child(head)
	var done := tutorial_done()
	var sub := DS.text("Elige cómo quieres jugar." if done else "Empieza por el tutorial: al terminarlo se abren los demás modos.", 18 if DS.touch else 17, DS.TEXT_2 if done else DS.AMBER_300, "body")
	col.add_child(sub)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 18)
	col.add_child(body)
	body.add_child(_tutorial_card(done))
	grid = GridContainer.new()
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 18)
	body.add_child(grid)
	var cards: Array = []
	for m in MODES:
		var c := _mode_card(m, done)
		grid.add_child(c)
		cards.append(c)
	_fit()
	resized.connect(_fit)
	DS.stagger(cards, 0.1)


static func tutorial_done() -> bool:
	return Store.settings.get("tutorial", "") == "hecho"


## En pantallas angostas (4:3 o teléfono vertical) las tarjetas pasan a una columna menos.
func _fit() -> void:
	var w := get_viewport_rect().size.x
	grid.columns = 3 if w >= 1560 else (2 if w >= 1150 else 1)


func _tutorial_card(done: bool) -> Control:
	var p := DS.glass("glass", 22)
	p.custom_minimum_size = Vector2(380, 0)
	if not done:
		p.surf.apply({"glow_col": Color(DS.AMBER, 0.7), "glow": 0.9})
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	p.add_child(vb)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	top.add_child(DS.icon("wand", 30, DS.AMBER))
	top.add_child(DS.text("Tutorial", 26, DS.TEXT, "display"))
	vb.add_child(top)
	vb.add_child(DS.text("Completado: ya conoces lo básico." if done else "Para jugadores nuevos. Aprende paso a paso y gana %d gemas." % DuelTutorial.REWARD, 16, DS.AMBER_300 if not done else DS.TEXT_2, "body"))
	for i in TUTORIAL_STEPS.size():
		var st: Dictionary = TUTORIAL_STEPS[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var ok := done and i == 0
		var ic := DS.icon("check" if ok else ("next" if st.ready else "lock"), 22, Color("8fe3a0") if ok else (DS.AMBER if st.ready else DS.TEXT_3))
		ic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(ic)
		var tv := VBoxContainer.new()
		tv.add_theme_constant_override("separation", 0)
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var name_l := DS.text("Paso %d · %s" % [i + 1, st.name], 18, DS.TEXT if st.ready else DS.TEXT_3, "body_bold")
		tv.add_child(name_l)
		var d := DS.text(st.desc if st.ready else st.desc + " (próximamente)", 15, DS.TEXT_2 if st.ready else DS.TEXT_3, "body")
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(300, 0)
		tv.add_child(d)
		row.add_child(tv)
		vb.add_child(row)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(gap)
	var b := DS.btn("Repasar el tutorial" if done else "Empezar el tutorial", "ghost" if done else "play", "" if done else "wand", 18 if done else 22)
	b.custom_minimum_size = Vector2(0, 56 if DS.touch or not done else 48)
	b.pressed.connect(func(): get_meta("main").go("tutorial"))
	vb.add_child(b)
	return p


func _mode_card(m: Dictionary, done: bool) -> Control:
	var locked: bool = m.needs_tutorial and not done
	var open: bool = m.ready and not locked
	var p := DS.glass("glass", 20)
	p.custom_minimum_size = Vector2(340, 214)
	if not open:
		p.modulate = Color(1, 1, 1, 0.72)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	p.add_child(vb)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	top.add_child(DS.icon(m.icon, 28, DS.AMBER if open else DS.TEXT_3))
	var t := DS.text(m.name, 24, DS.TEXT if open else DS.TEXT_2, "display")
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	vb.add_child(top)
	var d := DS.text(m.desc, 16, DS.TEXT_2, "body")
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(296, 0)
	vb.add_child(d)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(gap)
	if open:
		var b := DS.btn("Jugar", "primary", "swords", 19)
		b.custom_minimum_size = Vector2(0, 56 if DS.touch else 50)
		b.pressed.connect(func(): get_meta("main").go(m.go))
		vb.add_child(b)
	else:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.add_child(DS.icon("lock", 18, DS.TEXT_3))
		var why := "Completa el tutorial para desbloquearlo" if locked and m.ready else ("Próximamente · completa el tutorial" if locked else "Próximamente")
		row.add_child(DS.text(why, 16, DS.TEXT_3, "body_bold"))
		vb.add_child(row)
	return p
