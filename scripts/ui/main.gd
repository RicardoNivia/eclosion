## Escena raíz: fondo animado compartido, barra superior (gemas/oro), navegación inferior y pantallas.
extends Control

var bg: AnimatedBg
var shade: ColorRect
var content: Control
var top_bar: HBoxContainer
var nav: HBoxContainer
var gems_l: Label
var gold_l: Label
var current: Control
var current_name := ""


func _ready() -> void:
	Data.ensure_loaded()
	Store.ensure_loaded()
	add_child(Sfx.new())
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg = AnimatedBg.new()
	add_child(bg)
	shade = ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.04, 0.0)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	content = Control.new()
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(content)
	_build_top_bar()
	_build_nav()
	go("home")


func _build_top_bar() -> void:
	top_bar = HBoxContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 24
	top_bar.offset_right = -24
	top_bar.offset_top = 16
	top_bar.add_theme_constant_override("separation", 12)
	add_child(top_bar)
	var title := UiKit.label("ECLOSIÓN", 34, UiKit.GOLD)
	top_bar.add_child(title)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(sp)
	for spec in [["gems", "💎"], ["gold", "🪙"]]:
		var p := UiKit.glass_panel()
		var l := UiKit.label("", 22)
		p.add_child(l)
		top_bar.add_child(p)
		if spec[0] == "gems":
			gems_l = l
		else:
			gold_l = l
	top_bar.add_child(Sfx.settings_button(18))
	refresh_currency()


func refresh_currency() -> void:
	gems_l.text = "Gemas  %d" % Store.gems
	gold_l.text = "Oro  %d" % Store.gold


func _build_nav() -> void:
	nav = HBoxContainer.new()
	nav.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	nav.offset_top = -78
	nav.offset_bottom = -16
	nav.grow_horizontal = Control.GROW_DIRECTION_BOTH
	nav.add_theme_constant_override("separation", 10)
	add_child(nav)
	for spec in [["home", "Inicio"], ["duel", "Batalla"], ["eggs", "Huevos"], ["collection", "Colección"], ["decks", "Barajas"]]:
		var b := UiKit.button(spec[1], spec[0] == "duel", 20)
		b.custom_minimum_size = Vector2(150, 56)
		b.pressed.connect(go.bind(spec[0]))
		nav.add_child(b)


func go(screen: String) -> void:
	if current:
		current.queue_free()
	current_name = screen
	match screen:
		"home": current = HomeScreen.new()
		"collection": current = CollectionScreen.new()
		"eggs": current = EggsScreen.new()
		"duel": current = DuelScreen.new()
		"decks": current = DecksScreen.new()
	current.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	current.set_meta("main", self)
	content.add_child(current)
	var in_duel := screen == "duel"
	Sfx.music("duelo" if in_duel else "menu")
	nav.visible = not in_duel
	top_bar.visible = not in_duel
	var tw := create_tween()
	tw.tween_property(shade, "color:a", 0.0 if screen == "home" else (0.82 if in_duel else 0.7), 0.35)
	current.modulate.a = 0.0
	create_tween().tween_property(current, "modulate:a", 1.0, 0.3)
	refresh_currency()
