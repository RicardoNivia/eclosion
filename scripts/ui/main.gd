## Escena raíz: fondo animado, barra superior (marca, perfil y recursos), barra de navegación
## inferior con el botón central JUGAR, y las pantallas con transiciones.
extends Control

const TABS := [["home", "Inicio", "home"], ["eggs", "Huevos", "egg"], ["duel", "", ""], ["collection", "Colección", "cards"], ["decks", "Barajas", "layers"]]

var bg: AnimatedBg
var shade: ColorRect
var content: Control
var top_bar: Control
var brand_logo: Control   ## logo chico de la barra (se oculta en Inicio, que ya muestra el grande)
var nav: Control
var gems_pill: DS.Pill
var gold_pill: DS.Pill
var profile_l: Label
var current: Control
var current_name := ""
var tab_buttons := {}
var nav_glow: Control


func _ready() -> void:
	Data.ensure_loaded()
	Store.ensure_loaded()
	get_tree().root.theme = DS.theme()
	_fit_window()
	add_child(Sfx.new())
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg = AnimatedBg.new()
	add_child(bg)
	shade = ColorRect.new()
	shade.color = Color(DS.INK_900, 0.0)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	# viñeta: oscurece los bordes para dar profundidad
	var vig := TextureRect.new()
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.1, 0.5)
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0))
	g.set_color(1, Color(DS.INK_900, 0.85))
	g.add_point(0.55, Color(0, 0, 0, 0))
	gt.gradient = g
	vig.texture = gt
	vig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vig.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vig)
	content = Control.new()
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(content)
	_build_top_bar()
	_build_nav()
	var net := Net.new()
	add_child(net)
	# siempre empieza en la portada; al tocar, TitleScreen decide si va al menú o al inicio de sesión
	go("title")


## Si la ventana (1600×900) no cabe en la pantalla, la achica manteniendo 16:9 y la centra.
## El contenido se escala solo (stretch canvas_items), así nada queda fuera del borde.
func _fit_window() -> void:
	if DisplayServer.get_name() == "headless" or OS.has_feature("web") or OS.has_feature("mobile"):
		return
	var win := get_window()
	if win.mode != Window.MODE_WINDOWED:
		return
	var usable := DisplayServer.screen_get_usable_rect(win.current_screen)
	var cur := Vector2(win.size)
	var k := minf(usable.size.x * 0.96 / cur.x, (usable.size.y - 40) * 0.96 / cur.y)
	if k < 1.0:
		win.size = Vector2i(cur * k)
		win.position = usable.position + (usable.size - win.size) / 2


# ------------------------------------------------------------------ barra superior
func _build_top_bar() -> void:
	top_bar = Control.new()
	top_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_bar.custom_minimum_size = Vector2(0, 84)
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_bar)
	# franja oscura degradada detrás de la barra
	var band := TextureRect.new()
	var gt := GradientTexture2D.new()
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	var g := Gradient.new()
	g.set_color(0, Color(DS.INK_900, 0.85))
	g.set_color(1, Color(DS.INK_900, 0.0))
	gt.gradient = g
	band.texture = gt
	band.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	band.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	band.offset_bottom = 120
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(band)

	var left := HBoxContainer.new()
	left.position = Vector2(20, 8)
	left.add_theme_constant_override("separation", 18)
	top_bar.add_child(left)
	brand_logo = DS.logo_small()
	left.add_child(brand_logo)
	# perfil
	var prof := DS.glass("glass_flat", 0)
	prof.margins(6, 5, 16, 5)
	prof.surf.apply({"radius": DS.R_PILL})
	prof.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var ph := HBoxContainer.new()
	ph.add_theme_constant_override("separation", 10)
	prof.add_child(ph)
	var av := Panel.new()
	av.custom_minimum_size = Vector2(38, 38)
	av.add_theme_stylebox_override("panel", DS.flat(DS.INK_500, DS.AMBER_300, DS.R_PILL, 2))
	av.add_child(DS.icon("user", 22, DS.AMBER_100))
	av.get_child(0).position = Vector2(8, 8)
	ph.add_child(av)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", -4)
	profile_l = DS.text("Domador", 17, DS.TEXT, "body_bold")
	pv.add_child(profile_l)
	pv.add_child(DS.text("Temporada 1", 13, DS.TEXT_3, "body"))
	ph.add_child(pv)
	left.add_child(prof)
	# tocar el perfil abre la pantalla de cuenta
	var prof_btn := Button.new()
	prof_btn.flat = true
	prof_btn.focus_mode = Control.FOCUS_NONE
	prof_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	prof_btn.tooltip_text = "Tu cuenta"
	prof_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for st in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		prof_btn.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	prof_btn.pressed.connect(go.bind("login"))
	prof.add_child(prof_btn)

	var right := HBoxContainer.new()
	right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right.position = Vector2(-560, 18)
	right.custom_minimum_size = Vector2(540, 50)
	right.alignment = BoxContainer.ALIGNMENT_END
	right.add_theme_constant_override("separation", 12)
	top_bar.add_child(right)
	gems_pill = DS.Pill.new("gem", DS.GEM, func(): go("eggs"))
	gems_pill.tooltip_text = "Gemas: se usan para abrir huevos."
	right.add_child(gems_pill)
	gold_pill = DS.Pill.new("coin", DS.GOLD_COIN)
	gold_pill.tooltip_text = "Oro: lo dan las copias de más; sirve para crear cartas en la Colección."
	right.add_child(gold_pill)
	right.add_child(Sfx.settings_button())
	refresh_currency()


func refresh_currency() -> void:
	gems_pill.set_value(Store.gems)
	gold_pill.set_value(Store.gold)
	profile_l.text = Store.player_name()


# ------------------------------------------------------------------ navegación inferior
func _build_nav() -> void:
	nav = Control.new()
	nav.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	nav.size = Vector2(800, 92)
	nav.position = Vector2(-400, -108)
	nav.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(nav)
	var dock := DS.glass("glass", 0)
	dock.size = Vector2(800, 92)
	nav.add_child(dock)
	nav_glow = Panel.new()
	nav_glow.add_theme_stylebox_override("panel", DS.flat(DS.AMBER, Color(0, 0, 0, 0), DS.R_PILL))
	nav_glow.size = Vector2(44, 4)
	nav_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nav.add_child(nav_glow)
	var x := 10.0
	for t in TABS:
		if t[0] == "duel":
			var play := DS.btn("JUGAR", "play", "", 19)
			play.icon = DS.icon_tex("swords", 40, Color.WHITE)
			play.add_theme_constant_override("icon_max_width", 40)
			play.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			play.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
			play.custom_minimum_size = Vector2(132, 132)
			play.size = play.custom_minimum_size
			play.position = Vector2(400 - 66, -46)
			play.surf.apply({"radius": 66.0})
			play.tooltip_text = "Modos de juego"
			play.pressed.connect(go.bind("modes"))
			nav.add_child(play)
			x += 180.0
			continue
		var b := NavTab.new(t[1], t[2])
		b.position = Vector2(x, 6)
		b.size = Vector2(140, 80)
		b.pressed.connect(go.bind(t[0]))
		nav.add_child(b)
		tab_buttons[t[0]] = b
		x += 150.0


## Pestaña de la barra inferior: ícono arriba, nombre abajo; la activa se ilumina en ámbar.
class NavTab extends Button:
	var ic: TextureRect
	var lbl: Label
	var icon_name := ""
	var active := false

	func _init(t: String, icn: String) -> void:
		icon_name = icn
		flat = true
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var empty := StyleBoxEmpty.new()
		for s in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
			add_theme_stylebox_override(s, empty)
		ic = DS.icon(icn, 30, DS.TEXT_3)
		ic.position = Vector2(55, 10)
		add_child(ic)
		lbl = DS.text(t, 16, DS.TEXT_3, "body_bold")
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.position = Vector2(0, 46)
		lbl.size = Vector2(140, 24)
		add_child(lbl)
		mouse_entered.connect(func():
			Sfx.play("clic", -18.0, 1.6, 0.05)
			create_tween().tween_property(ic, "position:y", 4.0, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
		mouse_exited.connect(func(): create_tween().tween_property(ic, "position:y", 10.0, 0.2))
		pressed.connect(func(): Sfx.play("clic", -6.0))

	func set_active(on: bool) -> void:
		active = on
		var c := DS.AMBER_300 if on else DS.TEXT_3
		ic.texture = DS.icon_tex(icon_name, 30, c)
		lbl.add_theme_color_override("font_color", c)
		if on:
			DS.pop(ic, 1.25)


# ------------------------------------------------------------------ pantallas
func go(screen: String) -> void:
	Sfx.close_panel()
	var old := current
	if old:
		old.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tw := old.create_tween().set_parallel()
		tw.tween_property(old, "modulate:a", 0.0, 0.18)
		tw.tween_property(old, "position:y", 14.0, 0.18)
		tw.chain().tween_callback(old.queue_free)
	current_name = screen
	match screen:
		"home": current = HomeScreen.new()
		"collection": current = CollectionScreen.new()
		"eggs": current = EggsScreen.new()
		"modes": current = ModesScreen.new()
		"duel": current = DuelScreen.new()
		"tutorial":
			current = DuelScreen.new()
			current.start_tutorial = true
		"decks": current = DecksScreen.new()
		"login": current = LoginScreen.new()
		"title": current = TitleScreen.new()
	current.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	current.set_meta("main", self)
	content.add_child(current)
	var full := screen in ["duel", "tutorial", "login", "title"]
	Sfx.music("duelo" if screen in ["duel", "tutorial"] else "menu")
	top_bar.visible = not full
	brand_logo.visible = screen != "home"
	nav.visible = not full
	for k in tab_buttons:
		tab_buttons[k].set_active(k == screen)
	if tab_buttons.has(screen):
		var b: Control = tab_buttons[screen]
		create_tween().tween_property(nav_glow, "position", Vector2(b.position.x + 48, 84), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		nav_glow.visible = true
	else:
		nav_glow.visible = false
	var tw2 := create_tween()
	tw2.tween_property(shade, "color:a", {"home": 0.0, "duel": 0.85, "tutorial": 0.85, "login": 0.2, "title": 0.0}.get(screen, 0.72), 0.4)
	current.modulate.a = 0.0
	current.scale = Vector2(1.015, 1.015)
	current.pivot_offset = get_viewport_rect().size / 2.0
	var tw3 := current.create_tween().set_parallel()
	tw3.tween_property(current, "modulate:a", 1.0, 0.35).set_delay(0.08)
	tw3.tween_property(current, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).set_delay(0.08)
	refresh_currency()
