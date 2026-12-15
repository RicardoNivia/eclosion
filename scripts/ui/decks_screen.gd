## Editor de barajas.
##   Izquierda: tus barajas (nueva, copiar, borrar) y la vista grande de la carta bajo el mouse.
##   Centro: tu colección con filtros (facción, tipo, coste). Clic = agregar, clic derecho = quitar.
##   Derecha: la baraja abierta: nombre, cartas, curva de maná, facciones y si es válida para jugar.
## Los cambios se guardan solos en Store (user://save.json).
class_name DecksScreen
extends Control

var SCALE := 0.5 if DS.touch else 0.42   ## cartas más grandes en pantallas táctiles
const TYPES := [["todos", "Todo"], ["monstruo", "Monstruos"], ["hechizo", "Hechizos"], ["trampa", "Trampas"], ["reliquia", "Reliquias"]]
const OK_COL := Color("9dffb0")
const BAD_COL := Color("ff9d8a")

var cur = null                         ## baraja abierta (diccionario dentro de Store.decks)
var f_clan := "todas"
var f_type := "todos"
var f_cost := -1                       ## -1 = cualquiera; 5 = 5 o más
var f_owned := true

var deck_list: VBoxContainer
var grid: GridContainer
var preview: Control
var name_edit: LineEdit
var count_l: Label
var clans_l: Label
var curve_box: HBoxContainer
var comp_box: HBoxContainer  ## cartas por tipo con su límite
var rows: VBoxContainer
var status_l: Label
var use_btn: Button
var del_btn: Button
var filters: VBoxContainer
var badges := {}                       ## id -> {cv, badge}
var right_p: PanelContainer
var col_scroll: ScrollContainer
var center_w := 862.0                  ## ancho de la colección (crece en pantallas anchas)


func _ready() -> void:
	Store.ensure_loaded()
	_build_left()
	_build_center()
	_build_right()
	var start = Store.deck_by_id(Store.active_deck)
	if start == null and not Store.decks.is_empty():
		start = Store.decks[0]
	_open(start)
	_fill_grid()
	get_viewport().size_changed.connect(_layout)
	_layout()


## Ubica los paneles según el tamaño real de la pantalla: la baraja a la derecha,
## la colección ocupa el espacio que sobra (más columnas en pantallas anchas, más filas en 4:3).
func _layout() -> void:
	var vs := get_viewport_rect().size
	var vw := maxf(vs.x, 1600.0)
	var vh := maxf(vs.y, 900.0)
	right_p.position = Vector2(vw - 404, 90)
	right_p.size = Vector2(380, vh - 172)
	center_w = vw - 320 - 418
	filters.custom_minimum_size.x = center_w
	for r in filters.get_children():
		r.custom_minimum_size.x = center_w
	col_scroll.size.x = center_w
	var cols := maxi(1, int(center_w / (CardView.W * SCALE + 22.0)))
	if cols != grid.columns:
		grid.columns = cols
	_fit_scroll()


func _fit_scroll() -> void:
	var top := filters.position.y + filters.size.y + 10.0
	col_scroll.position.y = top
	col_scroll.size.y = maxf(900.0, get_viewport_rect().size.y) - 164.0 - top


# ------------------------------------------------------------------ construcción
func _panel(pos: Vector2, sz: Vector2) -> PanelContainer:
	var p := DS.glass("glass_flat", 18)
	p.position = pos
	p.size = sz
	add_child(p)
	return p


func _build_left() -> void:
	var p := _panel(Vector2(24, 90), Vector2(280, 440))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	p.add_child(vb)
	vb.add_child(DS.overline("Tus barajas"))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 300)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)
	deck_list = VBoxContainer.new()
	deck_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	deck_list.add_theme_constant_override("separation", 4)
	scroll.add_child(deck_list)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	vb.add_child(hb)
	var nb := DS.btn("Nueva", "primary", "plus", 16)
	nb.custom_minimum_size = Vector2(0, 40)
	nb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nb.pressed.connect(_new_deck)
	hb.add_child(nb)
	var cb := DS.icon_btn("copy", "Copiar baraja", 40)
	cb.pressed.connect(_copy_deck)
	hb.add_child(cb)
	del_btn = DS.icon_btn("trash", "Borrar baraja", 40)
	del_btn.pressed.connect(_delete_deck)
	hb.add_child(del_btn)

	preview = Control.new()
	preview.position = Vector2(24 + (280 - CardView.W * 0.55) / 2.0, 546)
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(preview)


func _build_center() -> void:
	# filtros en tres filas: facciones · tipo y coste · colección
	filters = VBoxContainer.new()
	filters.position = Vector2(320, 90)
	filters.custom_minimum_size = Vector2(862, 0)
	filters.add_theme_constant_override("separation", 6)
	add_child(filters)
	_build_filters()

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(320, 236)
	scroll.size = Vector2(862, 500)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	col_scroll = scroll
	# la lista empieza justo debajo de los filtros (que pueden ocupar más líneas) y termina en el mismo lugar
	filters.resized.connect(_fit_scroll)
	grid = GridContainer.new()
	grid.columns = maxi(1, int(862.0 / (CardView.W * SCALE + 22.0)))
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER   # centrada en el espacio que sobra
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(grid)


func _gap(w: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, 0)
	return c


func _build_filters() -> void:
	for ch in filters.get_children():
		filters.remove_child(ch)
		ch.queue_free()
	# filas que se parten en varias líneas si no caben (en modo táctil los chips son más grandes)
	var rows: Array[HFlowContainer] = []
	for i in 3:
		var r := HFlowContainer.new()
		r.custom_minimum_size = Vector2(center_w, 0)
		r.add_theme_constant_override("h_separation", 5)
		r.add_theme_constant_override("v_separation", 5)
		filters.add_child(r)
		rows.append(r)
	for k in ["todas"] + Data.clans:
		var b := DS.chip("Todas" if k == "todas" else Data.clan_names[k], k == f_clan, 14)
		if k != "todas":
			b.icon = DS.icon_tex("dot", 10, Data.clan_color(k, "acc"))
			b.add_theme_constant_override("icon_max_width", 10)
			b.add_theme_constant_override("h_separation", 6)
		b.pressed.connect(func(): f_clan = k; _build_filters(); _fill_grid())
		rows[0].add_child(b)
	for t in TYPES:
		var b := DS.chip(t[1], t[0] == f_type, 15)
		b.pressed.connect(func(): f_type = t[0]; _build_filters(); _fill_grid())
		rows[1].add_child(b)
	rows[1].add_child(_gap(14))
	var cl := DS.overline("Coste", DS.TEXT_3, 13)
	cl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rows[1].add_child(cl)
	for c in [-1, 0, 1, 2, 3, 4, 5]:
		var b := DS.chip("Todo" if c == -1 else ("5+" if c == 5 else str(c)), c == f_cost, 15)
		b.pressed.connect(func(): f_cost = c; _build_filters(); _fill_grid())
		rows[1].add_child(b)
	var own := DS.chip("Solo mis cartas" if f_owned else "Todas las cartas", f_owned, 15, "check" if f_owned else "")
	own.tooltip_text = "Cambia entre ver solo tu colección o todas las cartas del juego."
	own.pressed.connect(func(): f_owned = not f_owned; _build_filters(); _fill_grid())
	rows[2].add_child(own)


func _build_right() -> void:
	var p := _panel(Vector2(1196, 90), Vector2(380, 728))
	right_p = p
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	p.add_child(vb)
	name_edit = LineEdit.new()
	name_edit.placeholder_text = "Nombre de la baraja"
	name_edit.add_theme_font_size_override("font_size", 20)
	name_edit.add_theme_color_override("font_color", UiKit.GOLD)
	name_edit.add_theme_stylebox_override("normal", UiKit.panel_style(Color(0, 0, 0, 0.35), UiKit.GOLD_DARK, 8))
	name_edit.add_theme_stylebox_override("focus", UiKit.panel_style(Color(0, 0, 0, 0.5), UiKit.GOLD, 8))
	name_edit.max_length = 28
	name_edit.text_changed.connect(func(t: String):
		if cur != null:
			cur.name = t if t.strip_edges() != "" else "Sin nombre"
			Store.save()
			_fill_deck_list())
	vb.add_child(name_edit)
	var info := HBoxContainer.new()
	vb.add_child(info)
	count_l = UiKit.label("", 20)
	count_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(count_l)
	clans_l = UiKit.label("", 15, Color(1, 1, 1, 0.8))
	info.add_child(clans_l)
	# curva de maná
	vb.add_child(DS.overline("Curva de maná", DS.TEXT_3, 13))
	curve_box = HBoxContainer.new()
	curve_box.custom_minimum_size = Vector2(0, 86)
	curve_box.add_theme_constant_override("separation", 8)
	curve_box.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(curve_box)
	# cartas por tipo, con sus límites
	comp_box = HBoxContainer.new()
	comp_box.add_theme_constant_override("separation", 6)
	vb.add_child(comp_box)
	# lista de cartas
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)
	rows = VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 3)
	scroll.add_child(rows)
	status_l = UiKit.label("", 15)
	status_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_l.custom_minimum_size = Vector2(340, 0)
	vb.add_child(status_l)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	vb.add_child(hb)
	var auto := DS.btn("Autocompletar", "secondary", "wand", 16)
	auto.tooltip_text = "Completa hasta %d cartas con las mejores de tus facciones." % GameConfig.DECK_SIZE
	auto.custom_minimum_size = Vector2(150, 40)
	auto.pressed.connect(_autofill)
	hb.add_child(auto)
	var clear := DS.btn("Vaciar", "ghost", "trash", 16)
	clear.custom_minimum_size = Vector2(80, 40)
	clear.pressed.connect(func():
		if cur != null:
			cur.cards.clear()
			_changed())
	hb.add_child(clear)
	use_btn = DS.btn("Usar en batalla", "primary", "swords", 18)
	use_btn.custom_minimum_size = Vector2(0, 46)
	use_btn.pressed.connect(func():
		if cur != null and Rules.deck_error(cur.cards) == "":
			Store.active_deck = cur.id
			Store.save()
			_refresh_deck()
			_fill_deck_list())
	vb.add_child(use_btn)


# ------------------------------------------------------------------ barajas
func _fill_deck_list() -> void:
	for ch in deck_list.get_children():
		deck_list.remove_child(ch)
		ch.queue_free()
	for d in Store.decks:
		var ok := Rules.deck_error(d.cards) == ""
		var star := "★ " if d.id == Store.active_deck else ""
		var b := DS.btn("%s%s" % [star, d.name], "chip_on" if d == cur else "ghost", "layers", 16)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.custom_minimum_size = Vector2(0, 40)
		b.clip_text = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.tooltip_text = "%d/%d cartas%s" % [d.cards.size(), GameConfig.DECK_SIZE, "" if ok else " · incompleta"]
		if not ok and d != cur:
			b.add_theme_color_override("font_color", BAD_COL)
		b.pressed.connect(func(): _open(d))
		deck_list.add_child(b)
	_disarm()


func _open(d) -> void:
	cur = d
	_disarm()
	name_edit.text = d.name if d != null else ""
	name_edit.editable = d != null
	_fill_deck_list()
	_refresh_deck()
	_update_badges()


func _disarm() -> void:
	if del_btn.has_meta("armado"):
		del_btn.remove_meta("armado")
		del_btn.set_variant("ghost")
		del_btn.tooltip_text = "Borrar baraja"


func _new_deck() -> void:
	var d := {"id": "b%d" % Time.get_ticks_usec(), "name": "Baraja nueva", "cards": []}
	Store.decks.append(d)
	Store.save()
	_open(d)
	name_edit.grab_focus()
	name_edit.select_all()


func _copy_deck() -> void:
	if cur == null:
		return
	var d: Dictionary = cur.duplicate(true)
	d.id = "b%d" % Time.get_ticks_usec()
	d.name = (cur.name + " (copia)").left(28)
	Store.decks.append(d)
	Store.save()
	_open(d)


## Borrar pide confirmación: el primer toque cambia el texto, el segundo borra.
func _delete_deck() -> void:
	if cur == null:
		return
	if not del_btn.has_meta("armado"):
		del_btn.set_meta("armado", true)
		del_btn.set_variant("danger")
		del_btn.tooltip_text = "Toca otra vez para borrar"
		DS.pop(del_btn)
		return
	var i: int = Store.decks.find(cur)
	Store.decks.erase(cur)
	if Store.active_deck == cur.id:
		Store.active_deck = ""
	Store.save()
	_open(Store.decks[mini(i, Store.decks.size() - 1)] if not Store.decks.is_empty() else null)


# ------------------------------------------------------------------ colección
func _visible_cards() -> Array:
	var out: Array = Data.cards.filter(func(c):
		if f_clan != "todas" and c.clan != f_clan:
			return false
		if f_type != "todos" and c.type != f_type:
			return false
		if f_cost >= 0 and (int(c.cost) != f_cost if f_cost < 5 else int(c.cost) < 5):
			return false
		if f_owned and Store.owned.get(c.id, 0) <= 0:
			return false
		return true)
	out.sort_custom(func(a, b):
		if a.clan != b.clan: return Data.clans.find(a.clan) < Data.clans.find(b.clan)
		if int(a.cost) != int(b.cost): return int(a.cost) < int(b.cost)
		return a.name < b.name)
	return out


func _fill_grid() -> void:
	for ch in grid.get_children():
		grid.remove_child(ch)
		ch.queue_free()
	badges.clear()
	var list := _visible_cards()
	if list.is_empty():
		var l := UiKit.label("No hay cartas con estos filtros.", 18, Color(1, 1, 1, 0.6))
		grid.add_child(l)
		return
	for c in list:
		var slot := Control.new()
		slot.custom_minimum_size = Vector2(CardView.W, CardView.H) * SCALE
		var cv := CardView.new()
		cv.count = Store.owned.get(c.id, 0)
		cv.setup(c, null, SCALE < CardView.COMPACT_BELOW)
		cv.pivot_offset = Vector2.ZERO
		cv.scale = Vector2(SCALE, SCALE)
		cv.pressed.connect(func(_v): _add(c.id))
		cv.gui_input.connect(func(ev):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
				_remove(c.id))
		cv.mouse_entered.connect(_preview.bind(c))
		slot.add_child(cv)
		# insignia "en la baraja"
		var badge := PanelContainer.new()
		var sb := UiKit.panel_style(Color(0.08, 0.06, 0.02, 0.92), UiKit.GOLD, 10)
		sb.content_margin_left = 8
		sb.content_margin_right = 8
		sb.content_margin_top = 1
		sb.content_margin_bottom = 1
		badge.add_theme_stylebox_override("panel", sb)
		badge.position = Vector2(CardView.W * SCALE - 34, -8)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bl := UiKit.label("", 15, UiKit.GOLD)
		badge.add_child(bl)
		slot.add_child(badge)
		grid.add_child(slot)
		badges[c.id] = {"cv": cv, "badge": badge, "label": bl}
	_update_badges()


func _update_badges() -> void:
	var ids: Array = cur.cards if cur != null else []
	for id in badges:
		var b: Dictionary = badges[id]
		var n := ids.count(id)
		b.badge.visible = n > 0
		b.label.text = "×%d" % n
		var can := cur != null and Rules.can_add(ids, id, Store.owned) == ""
		var owned: int = Store.owned.get(id, 0)
		b.cv.modulate = Color.WHITE if (can or n > 0) else (Color(0.35, 0.35, 0.4) if owned == 0 else Color(0.6, 0.6, 0.66))


func _preview(c: Dictionary) -> void:
	for ch in preview.get_children():
		ch.queue_free()
	var cv := CardView.new().setup(c)
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cv.pivot_offset = Vector2.ZERO
	cv.scale = Vector2(0.55, 0.55)
	preview.add_child(cv)


# ------------------------------------------------------------------ editar
func _add(id: String) -> void:
	if cur == null:
		_new_deck()
	var why := Rules.can_add(cur.cards, id, Store.owned)
	if why != "":
		_status(why, BAD_COL)
		Sfx.play("clic", -2.0, 0.6, 0.0)
		return
	cur.cards.append(id)
	Sfx.play("carta", -4.0)
	_changed()


func _remove(id: String) -> void:
	if cur == null or not cur.cards.has(id):
		return
	cur.cards.erase(id)
	Sfx.play("carta", -6.0, 0.8)
	_changed()


func _autofill() -> void:
	if cur == null:
		_new_deck()
	var clans: Array = Rules.deck_clans(cur.cards)
	if clans.is_empty():
		clans = [f_clan] if f_clan != "todas" else [Data.clans[0]]
	var filled := Rules.fill_deck(cur.cards, Store.owned, clans)
	if filled.size() == cur.cards.size():
		_status("No hay más cartas de tu colección que se puedan agregar.", BAD_COL)
		return
	cur.cards.assign(filled)
	Sfx.play("hechizo", -6.0)
	_changed()


func _changed() -> void:
	Store.save()
	_refresh_deck()
	_update_badges()
	_fill_deck_list()


func _status(t: String, col: Color) -> void:
	status_l.text = t
	status_l.add_theme_color_override("font_color", col)


func _refresh_deck() -> void:
	for ch in rows.get_children():
		rows.remove_child(ch)
		ch.queue_free()
	for ch in curve_box.get_children():
		curve_box.remove_child(ch)
		ch.queue_free()
	for ch in comp_box.get_children():
		comp_box.remove_child(ch)
		ch.queue_free()
	if cur == null:
		count_l.text = ""
		clans_l.text = ""
		_status("Crea una baraja con «Nueva».", Color(1, 1, 1, 0.7))
		use_btn.disabled = true
		return
	var ids: Array = cur.cards
	var n := ids.size()
	count_l.text = "%d / %d cartas" % [n, GameConfig.DECK_SIZE]
	count_l.add_theme_color_override("font_color", OK_COL if n == GameConfig.DECK_SIZE else UiKit.INK)
	clans_l.text = " · ".join(Rules.deck_clans(ids).map(func(k): return Data.clan_names[k]))

	# curva de maná: barras de 0 a 5+
	var curve := [0, 0, 0, 0, 0, 0]
	for id in ids:
		curve[mini(int(Data.by_id[id].cost), 5)] += 1
	var top := maxi(1, curve.max())
	for i in 6:
		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_END
		col.custom_minimum_size = Vector2(40, 86)
		col.add_theme_constant_override("separation", 2)
		var num := UiKit.label(str(curve[i]) if curve[i] > 0 else "", 12, Color(1, 1, 1, 0.8))
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(num)
		var bar := ColorRect.new()
		bar.color = Color("5ee7ff") if curve[i] > 0 else Color(1, 1, 1, 0.08)
		bar.custom_minimum_size = Vector2(30, maxf(3.0, 50.0 * curve[i] / top))
		bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(bar)
		var lab := UiKit.label("5+" if i == 5 else str(i), 13, UiKit.GOLD)
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(lab)
		curve_box.add_child(col)

	# cartas por tipo: monstruos con mínimo, el resto con máximo
	var tc := Rules.type_counts(ids)
	for ty in ["monstruo", "hechizo", "trampa", "reliquia"]:
		var mon: bool = ty == "monstruo"
		var lim: int = GameConfig.MIN_MONSTERS if mon else Rules.type_cap(ty)
		var bad: bool = tc[ty] < lim if mon else tc[ty] > lim
		var full: bool = not mon and tc[ty] == lim
		var cell := VBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_constant_override("separation", 0)
		cell.mouse_filter = Control.MOUSE_FILTER_PASS
		cell.tooltip_text = ("Mínimo %d %s." if mon else "Máximo %d %s.") % [lim, Rules.TYPE_PLURAL[ty]]
		var col := BAD_COL if bad else (DS.AMBER if full else (OK_COL if mon else UiKit.INK))
		var num := UiKit.label(("%d / %d+" if mon else "%d / %d") % [tc[ty], lim], 15, col)
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(num)
		var nm := UiKit.label(Rules.TYPE_PLURAL[ty].capitalize(), 12, Color(1, 1, 1, 0.65))
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(nm)
		comp_box.add_child(cell)

	# filas de la lista: coste · nombre · copias (clic para quitar una)
	var uniq: Array = []
	for id in ids:
		if not uniq.has(id):
			uniq.append(id)
	uniq.sort_custom(func(a, b):
		var ca: Dictionary = Data.by_id[a]
		var cb: Dictionary = Data.by_id[b]
		if int(ca.cost) != int(cb.cost): return int(ca.cost) < int(cb.cost)
		return ca.name < cb.name)
	for id in uniq:
		rows.add_child(_row(Data.by_id[id], ids.count(id)))

	var err := Rules.deck_error(ids)
	if err == "":
		var active: bool = Store.active_deck == cur.id
		_status("Lista para jugar." + (" Es tu baraja de batalla." if active else ""), OK_COL)
	else:
		_status(err, BAD_COL)
	use_btn.disabled = err != "" or Store.active_deck == cur.id
	use_btn.text = "Baraja de batalla ★" if Store.active_deck == cur.id else "Usar en batalla"


func _row(c: Dictionary, n: int) -> Control:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 32)
	b.tooltip_text = "Clic para quitar una copia."
	var acc := Data.clan_color(c.clan, "acc")
	var sb := UiKit.panel_style(Color(Data.clan_color(c.clan, "dark").lerp(CardView.INK_DEEP, 0.7), 0.9), Color(acc, 0.5), 6)  # oscuro siempre: Cielo tiene "dark" casi blanco
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	sb.content_margin_left = 6
	sb.shadow_size = 0
	var hov := sb.duplicate()
	hov.border_color = UiKit.GOLD
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", hov)
	b.add_theme_stylebox_override("pressed", hov)
	b.pressed.connect(func(): _remove(c.id))
	b.mouse_entered.connect(_preview.bind(c))
	var hb := HBoxContainer.new()
	hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hb.offset_left = 6
	hb.offset_right = -8
	hb.add_theme_constant_override("separation", 8)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(hb)
	var cost := UiKit.label(str(c.cost), 16, Color("5ee7ff"))
	cost.custom_minimum_size = Vector2(18, 0)
	cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hb.add_child(cost)
	var name_l := UiKit.label(c.name, 15, Data.RARITY_COLORS[c.rar].lightened(0.45) if c.rar != "C" else UiKit.INK)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hb.add_child(name_l)
	var t := UiKit.label(Data.type_names[c.type], 12, Color(1, 1, 1, 0.5))
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hb.add_child(t)
	var cnt := UiKit.label("×%d" % n, 16, UiKit.GOLD)
	cnt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hb.add_child(cnt)
	for ch in hb.get_children():
		ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b
