## Inicio: a la izquierda la marca y la acción principal (JUGAR); a la derecha una carta destacada
## que cambia sola, flota y sigue al mouse; abajo el progreso real del jugador.
class_name HomeScreen
extends Control

var featured: Array = []
var idx := 0
var stage: Control
var card_holder: Control
var aura: TextureRect
var name_l: Label
var meta_l: Label
var rar_chip: DS.Btn
var _tilt := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	featured = Data.cards.filter(func(c): return c.rar == "L" or c.rar == "E")
	featured.shuffle()
	_build_hero()
	_build_showcase()
	_build_stats()
	var t := Timer.new()
	t.wait_time = 6.0
	t.autostart = true
	t.timeout.connect(_next)
	add_child(t)
	_show(false)
	if Store.needs_start():
		_welcome.call_deferred()
	else:
		if Store.gift_ready():
			_pick_gift.call_deferred()


# ------------------------------------------------------------------ bienvenida y regalo diario
## Primera vez: el jugador elige 2 facciones para empezar; el resto se desbloquea una por día.
func _welcome() -> void:
	var layer := _modal()
	var p := DS.glass("glass", 28)
	p.custom_minimum_size = Vector2(820, 0)
	p.position = Vector2(get_viewport_rect().size.x / 2.0 - 410, 30 if get_viewport_rect().size.y < 860 else 60)
	layer.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	p.add_child(vb)
	vb.add_child(DS.overline("Bienvenida al nido"))
	vb.add_child(DS.text("Elige tus 2 primeras facciones", 34, DS.TEXT, "display"))
	var sub := DS.text("Recibes la baraja inicial de cada una. Cada día que vuelvas se desbloquea otra facción.", 18, DS.TEXT_2)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(sub)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	vb.add_child(grid)
	var picked: Array = []
	var go := DS.btn("Elige 2 facciones", "play", "swords", 22)
	go.custom_minimum_size = Vector2(0, 62)
	go.disabled = true
	var btns := {}
	for k in Data.clans:
		var b := DS.btn(Data.clan_names[k], "secondary", "", 19)
		b.icon = DS.icon_tex("dot", 14, Data.clan_color(k, "acc"))
		b.custom_minimum_size = Vector2(375, 64)
		b.tooltip_text = Data.clan_styles[k]
		# la descripción va a la vista bajo el botón (en táctil no hay tooltips)
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 4)
		cell.add_child(b)
		var desc := DS.text(Data.clan_styles[k], 15, DS.TEXT_2)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.custom_minimum_size = Vector2(375, 0)
		cell.add_child(desc)
		b.pressed.connect(func():
			if picked.has(k):
				picked.erase(k)
			elif picked.size() < 2:
				picked.append(k)
			for kk in btns:
				btns[kk].set_variant("primary" if picked.has(kk) else "secondary")
				for st in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_hover_pressed_color"]:
					btns[kk].add_theme_color_override(st, Color.WHITE)   # el punto conserva el color de la facción
			go.disabled = picked.size() < 2
			go.text = "Empezar con %s" % " y ".join(picked.map(func(x): return Data.clan_names[x])) if picked.size() == 2 else "Elige 2 facciones")
		btns[k] = b
		grid.add_child(cell)
	vb.add_child(go)
	go.pressed.connect(func():
		Store.choose_start(picked)
		Sfx.play("eclosion", -2.0)
		layer.queue_free()
		get_meta("main").go("home"))
	DS.pop_in(p, 0.1)


## Regalo de hoy: el jugador elige qué facción desbloquear (con su descripción a la vista).
func _pick_gift() -> void:
	var layer := _modal()
	var p := DS.glass("glass", 28)
	p.surf.apply({"glow_col": Color(DS.AMBER, 0.6), "glow": 0.8})
	p.custom_minimum_size = Vector2(820, 0)
	p.position = Vector2(get_viewport_rect().size.x / 2.0 - 410, 30 if get_viewport_rect().size.y < 860 else 70)
	layer.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	p.add_child(vb)
	vb.add_child(DS.overline("Regalo de hoy"))
	vb.add_child(DS.text("Elige una facción nueva", 34, DS.TEXT, "display"))
	var sub := DS.text("Recibes su baraja inicial. Mañana podrás elegir otra.", 18, DS.TEXT_2)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(sub)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	vb.add_child(grid)
	for k in Store.locked_clans():
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 4)
		var b := DS.btn(Data.clan_names[k], "secondary", "", 19)
		b.icon = DS.icon_tex("dot", 14, Data.clan_color(k, "acc"))
		b.custom_minimum_size = Vector2(375, 60)
		b.pressed.connect(func():
			var got := Store.claim_gift(k)
			layer.queue_free()
			if got != "":
				_gift(got))
		cell.add_child(b)
		var desc := DS.text(Data.clan_styles[k], 15, DS.TEXT_2)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.custom_minimum_size = Vector2(375, 0)
		cell.add_child(desc)
		grid.add_child(cell)
	DS.pop_in(p, 0.1)


## Aviso de la facción que se desbloqueó hoy.
func _gift(k: String) -> void:
	var layer := _modal()
	var p := DS.glass("glass", 28)
	p.surf.apply({"glow_col": Color(Data.clan_color(k, "acc"), 0.7), "glow": 0.8})
	p.custom_minimum_size = Vector2(560, 0)
	p.position = Vector2(get_viewport_rect().size.x / 2.0 - 280, 240)
	layer.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_child(vb)
	vb.add_child(DS.overline("Regalo de hoy"))
	var t := DS.text("¡Nueva facción: %s!" % Data.clan_names[k], 34, Data.clan_color(k, "acc").lightened(0.3), "display")
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	var sub := DS.text("Ya tienes su baraja inicial lista. Faltan %d facciones por desbloquear." % (Data.clans.size() - Store.unlocked.size()) if Store.unlocked.size() < Data.clans.size() else "¡Ya tienes las 8 facciones!", 18, DS.TEXT_2)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)
	var ok := DS.btn("¡Genial!", "primary", "", 20)
	ok.custom_minimum_size = Vector2(0, 58)
	ok.pressed.connect(layer.queue_free)
	vb.add_child(ok)
	Sfx.play("eclosion", -2.0)
	DS.pop_in(p, 0.1)


func _modal() -> Control:
	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.z_index = 50
	add_child(layer)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.72)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(shade)
	return layer


# ------------------------------------------------------------------ marca y acción principal
func _build_hero() -> void:
	var col := VBoxContainer.new()
	col.position = Vector2(90, 84)
	col.custom_minimum_size = Vector2(560, 0)
	col.add_theme_constant_override("separation", 14)
	add_child(col)
	var logo := DS.logo(0.66)
	logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(logo)
	var season := HBoxContainer.new()
	season.alignment = BoxContainer.ALIGNMENT_CENTER
	season.add_theme_constant_override("separation", 8)
	season.add_child(DS.icon("star", 16, DS.AMBER_300))
	season.add_child(DS.overline("Temporada 1 · El Despertar del Nido", DS.AMBER_300, 15))
	col.add_child(season)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	col.add_child(gap)

	# JUGAR es el botón redondo de la barra inferior; aquí va lo que se puede ganar hoy
	col.add_child(_today_panel())
	# baraja con la que se juega
	var deck = Store.deck_by_id(Store.active_deck)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	row.add_child(DS.icon("layers", 18, DS.TEXT_2))
	row.add_child(DS.text("Baraja: " + (deck.name if deck != null else "la eliges al empezar"), 17, DS.TEXT_2, "body"))
	var change := DS.chip("Cambiar", false, 15)
	change.pressed.connect(func(): get_meta("main").go("decks"))
	row.add_child(change)
	col.add_child(row)
	var eggs := DS.btn("Abrir huevos", "secondary", "egg", 20)
	eggs.custom_minimum_size = Vector2(300, 56)
	eggs.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	eggs.pressed.connect(func(): get_meta("main").go("eggs"))
	col.add_child(eggs)
	DS.stagger(col.get_children(), 0.1, 0.07)


## Panel «Hoy»: victorias con premio completo y bono de primera victoria (Store.duel_prize).
func _today_panel() -> Control:
	var today := Time.get_date_string_from_system()
	var wins: int = int(Store.daily.get("wins", 0)) if Store.daily.get("day", "") == today else 0
	var p := DS.glass("glass", 20)
	p.custom_minimum_size = Vector2(440, 0)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	p.add_child(vb)
	vb.add_child(DS.overline("Hoy en el nido"))
	var first := DS.text("Primera victoria del día: +%d gemas" % Store.FIRST_WIN_BONUS if wins == 0 else "Primera victoria del día: ya cobrada", 19, DS.TEXT if wins == 0 else DS.TEXT_3, "body_bold")
	vb.add_child(first)
	var full := mini(wins, Store.FULL_WINS_PER_DAY)
	vb.add_child(DS.text("Victorias con premio completo: %d / %d" % [full, Store.FULL_WINS_PER_DAY], 17, DS.TEXT_2))
	var bar := DS.Bar.new(8)
	bar.set_value(float(full) / Store.FULL_WINS_PER_DAY)
	vb.add_child(bar)
	var hint := DS.text("Pulsa JUGAR abajo para empezar un duelo.", 15, DS.AMBER_300, "body")
	vb.add_child(hint)
	return p


# ------------------------------------------------------------------ carta destacada
func _build_showcase() -> void:
	stage = Control.new()
	stage.position = Vector2(1040, 120)
	stage.size = Vector2(420, 640)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stage)
	aura = TextureRect.new()
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 256
	gt.height = 256
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.55))
	g.set_color(1, Color(1, 1, 1, 0))
	gt.gradient = g
	aura.texture = gt
	aura.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	aura.size = Vector2(720, 720)
	aura.position = Vector2(210 - 360, 250 - 360)
	aura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(aura)
	# rayos de luz que giran detrás de la carta
	var rays := Rays.new()
	rays.position = Vector2(210, 250)
	stage.add_child(rays)
	card_holder = Control.new()
	card_holder.size = Vector2(CardView.W, CardView.H)
	card_holder.position = Vector2(210 - CardView.W / 2.0, 250 - CardView.H / 2.0)
	card_holder.pivot_offset = card_holder.size / 2.0
	card_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(card_holder)
	var plate := VBoxContainer.new()
	plate.position = Vector2(0, 500)
	plate.custom_minimum_size = Vector2(420, 0)
	plate.add_theme_constant_override("separation", 4)
	stage.add_child(plate)
	rar_chip = DS.chip("", true, 14)
	rar_chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rar_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(rar_chip)
	name_l = DS.text("", 34, DS.TEXT, "display", 6)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plate.add_child(name_l)
	meta_l = DS.text("", 17, DS.TEXT_2, "body")
	meta_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plate.add_child(meta_l)
	var nav := HBoxContainer.new()
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	nav.add_theme_constant_override("separation", 12)
	var prev := DS.icon_btn("back", "Anterior", 40)
	prev.pressed.connect(func(): idx = (idx - 2 + featured.size()) % featured.size(); _next())
	nav.add_child(prev)
	var nx := DS.icon_btn("next", "Siguiente", 40)
	nx.pressed.connect(_next)
	nav.add_child(nx)
	plate.add_child(nav)
	DS.enter(stage, 0.25, Vector2(40, 0), 0.7)


## Rayos de luz suaves que giran (detrás de la carta destacada).
class Rays extends Control:
	var col := Color(1, 0.8, 0.4)

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var t := Time.get_ticks_msec() / 1000.0
		for i in 12:
			var a := t * 0.12 + TAU * i / 12.0
			var w := 0.09
			var pts := PackedVector2Array([Vector2.ZERO, Vector2.from_angle(a - w) * 420, Vector2.from_angle(a + w) * 420])
			draw_colored_polygon(pts, Color(col, 0.045))


func _next() -> void:
	idx = (idx + 1) % featured.size()
	_show(true)


func _show(animate: bool) -> void:
	var c: Dictionary = featured[idx]
	var acc := Data.clan_color(c.clan, "acc")
	create_tween().tween_property(aura, "modulate", Color(acc, 0.9), 0.6)
	for r in stage.get_children():
		if r is Rays:
			r.col = acc.lightened(0.3)
	var swap := func():
		for ch in card_holder.get_children():
			ch.queue_free()
		var cv := CardView.new().setup(c, "brillante")
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_holder.add_child(cv)
		name_l.text = c.name
		meta_l.text = "%s · %s" % [Data.clan_names[c.clan], Data.type_names[c.type]]
		rar_chip.text = Data.rarity_names[c.rar].to_upper()
		rar_chip.surf.apply({"border": Data.RARITY_COLORS[c.rar].lightened(0.3), "fill_top": Color(Data.RARITY_COLORS[c.rar], 0.35), "glow_col": Data.RARITY_COLORS[c.rar]})
	if not animate:
		swap.call()
		return
	# volteo: se cierra, cambia y se abre con rebote
	var tw := card_holder.create_tween()
	tw.tween_property(card_holder, "scale:x", 0.0, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(swap)
	tw.tween_property(card_holder, "scale:x", 1.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play("carta", -8.0)


func _process(delta: float) -> void:
	if not is_instance_valid(card_holder):
		return
	var t := Time.get_ticks_msec() / 1000.0
	var vp := get_viewport_rect().size
	var m := (get_viewport().get_mouse_position() / vp - Vector2(0.5, 0.5)) if vp.x > 0 else Vector2.ZERO
	_tilt = _tilt.lerp(m, delta * 3.0)
	card_holder.rotation = _tilt.x * 0.08 + sin(t * 0.9) * 0.012
	card_holder.position.y = 250 - CardView.H / 2.0 + sin(t * 1.3) * 8.0 + _tilt.y * 14.0
	card_holder.position.x = 210 - CardView.W / 2.0 + _tilt.x * 18.0
	aura.scale = Vector2.ONE * (1.0 + sin(t * 1.7) * 0.04)


# ------------------------------------------------------------------ progreso del jugador
func _build_stats() -> void:
	var row := HBoxContainer.new()
	row.position = Vector2(90, 660)
	row.add_theme_constant_override("separation", 14)
	add_child(row)
	var owned := Store.owned_collectible()
	var total := Store.collectible().size()   # sin las cartas del Pase
	var ready := Store.decks.filter(func(d): return Rules.deck_error(d.cards) == "").size()
	row.add_child(_tile_ring("Colección", "%d/%d" % [owned, total], float(owned) / total))
	row.add_child(_tile_bar("Legendaria segura", "en %d huevos" % (40 - Store.pity), Store.pity / 40.0))
	row.add_child(_tile_num("Barajas listas", str(ready), "layers"))
	DS.stagger(row.get_children(), 0.45, 0.08)


func _tile(title: String) -> Array:
	var p := DS.glass("tile", 14)
	p.custom_minimum_size = Vector2(176, 96)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	p.add_child(vb)
	vb.add_child(DS.overline(title, DS.TEXT_3, 12))
	return [p, vb]


func _tile_ring(title: String, value: String, v: float) -> Control:
	var t := _tile(title)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	var ring := DS.Ring.new(46)
	ring.thickness = 5
	ring.set_value(v)
	hb.add_child(ring)
	var l := DS.text(value, 22, DS.TEXT, "body_black")
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hb.add_child(l)
	t[1].add_child(hb)
	return t[0]


func _tile_bar(title: String, value: String, v: float) -> Control:
	var t := _tile(title)
	t[1].add_child(DS.text(value, 20, DS.TEXT, "body_black"))
	var bar := DS.Bar.new(9)
	bar.col_a = DS.NACRE_LILAC
	bar.col_b = DS.INFO
	bar.set_value(v)
	t[1].add_child(bar)
	return t[0]


func _tile_num(title: String, value: String, icn: String) -> Control:
	var t := _tile(title)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	hb.add_child(DS.icon(icn, 28, DS.MANA))
	hb.add_child(DS.text(value, 30, DS.TEXT, "body_black"))
	t[1].add_child(hb)
	return t[0]
