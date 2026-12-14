## Colección: encabezado con progreso, filtros por facción (chips con su color), cuadrícula de cartas
## y vista ampliada al tocar una carta.
class_name CollectionScreen
extends Control

var SCALE := 0.7 if DS.touch else 0.58   ## cartas más grandes en pantallas táctiles
var filter := "todas"
var only_missing := false
var prog_l: Label
var prog_bar: DS.Bar
var grid: GridContainer
var zoom_layer: Control
var chips: HBoxContainer
var count_l: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var head := HBoxContainer.new()
	head.position = Vector2(60, 92)
	head.custom_minimum_size = Vector2(1480, 0)
	head.add_theme_constant_override("separation", 24)
	add_child(head)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", -6)
	tv.add_child(DS.overline("Tu colección"))
	tv.add_child(DS.brand_text("Bestiario", 46, "display"))
	head.add_child(tv)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	var prog := VBoxContainer.new()
	prog.custom_minimum_size = Vector2(320, 0)
	prog.alignment = BoxContainer.ALIGNMENT_CENTER
	var pr := HBoxContainer.new()
	pr.add_child(DS.text("Descubiertas", 16, DS.TEXT_2))
	var spc := Control.new()
	spc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pr.add_child(spc)
	prog_l = DS.text("", 18, DS.TEXT, "body_black")
	pr.add_child(prog_l)
	prog.add_child(pr)
	prog_bar = DS.Bar.new(10)
	prog.add_child(prog_bar)
	var hint := DS.text("Las copias de más se vuelven oro; con oro creas las que te faltan.", 13, DS.TEXT_3)
	prog.add_child(hint)
	head.add_child(prog)
	_update_progress()

	chips = HBoxContainer.new()
	chips.position = Vector2(60, 186)
	chips.add_theme_constant_override("separation", 8)
	add_child(chips)
	_build_chips()
	count_l = DS.text("", 15, DS.TEXT_3)
	count_l.position = Vector2(1300, 196)
	count_l.size = Vector2(240, 24)
	count_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(count_l)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 60
	scroll.offset_right = -50
	scroll.offset_top = 244
	scroll.offset_bottom = -170
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	grid = GridContainer.new()
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	scroll.add_child(grid)
	var cols := func(): grid.columns = maxi(1, int((get_viewport_rect().size.x - 120) / (CardView.W * SCALE + 16)))
	cols.call()
	get_viewport().size_changed.connect(cols)

	zoom_layer = Control.new()
	zoom_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	zoom_layer.visible = false
	add_child(zoom_layer)
	DS.stagger([head, chips], 0.05, 0.08)
	_fill()


func _build_chips() -> void:
	for ch in chips.get_children():
		chips.remove_child(ch)
		ch.queue_free()
	for k in ["todas"] + Data.clans:
		var b := DS.chip("Todas" if k == "todas" else Data.clan_names[k], k == filter, 16)
		if k != "todas":
			b.icon = DS.icon_tex("dot", 12, Data.clan_color(k, "acc"))
			b.add_theme_constant_override("icon_max_width", 12)
		b.pressed.connect(func(): filter = k; _build_chips(); _fill())
		chips.add_child(b)
	var miss := DS.chip("Me faltan", only_missing, 16)
	miss.pressed.connect(func(): only_missing = not only_missing; _build_chips(); _fill())
	chips.add_child(miss)


func _fill() -> void:
	for ch in grid.get_children():
		grid.remove_child(ch)
		ch.queue_free()
	var list: Array = Data.cards.filter(func(c): return (filter == "todas" or c.clan == filter) and (not only_missing or Store.owned.get(c.id, 0) < GameConfig.MAX_COPIES))
	list.sort_custom(func(a, b):
		if a.clan != b.clan: return Data.clans.find(a.clan) < Data.clans.find(b.clan)
		return Data.RARITY_ORDER[a.rar] < Data.RARITY_ORDER[b.rar])
	var have := list.filter(func(c): return Store.owned.get(c.id, 0) > 0).size()
	count_l.text = "%d de %d en esta vista" % [have, list.size()]
	var i := 0
	for c in list:
		var slot := Control.new()
		slot.custom_minimum_size = Vector2(CardView.W, CardView.H) * SCALE
		var cv := CardView.new()
		cv.count = Store.owned.get(c.id, 0)
		cv.dim = cv.count == 0
		cv.setup(c, _best_finish(c.id) if cv.count > 0 else null, SCALE < CardView.COMPACT_BELOW)
		cv.pivot_offset = Vector2.ZERO
		cv.scale = Vector2(SCALE, SCALE)
		cv.pressed.connect(_zoom)
		slot.add_child(cv)
		grid.add_child(slot)
		if i < 24:
			DS.pop_in(slot, 0.02 * i)
		i += 1


func _update_progress() -> void:
	var total := Store.collectible().size()
	var have := Store.owned_collectible()
	prog_l.text = "%d / %d" % [have, total]
	prog_bar.set_value(float(have) / total)


## El mejor acabado conseguido de una carta (alfa > full > brillante), o null.
func _best_finish(id: String):
	var f: Array = Store.finishes.get(id, [])
	for k in ["alfa", "full", "brillante"]:
		if f.has(k):
			return k
	return null


func _zoom(cv: CardView) -> void:
	for ch in zoom_layer.get_children():
		ch.queue_free()
	var shade := ColorRect.new()
	shade.color = Color(DS.INK_900, 0.82)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: zoom_layer.visible = false)
	zoom_layer.add_child(shade)
	var c: Dictionary = cv.card
	var big := CardView.new().setup(c, _best_finish(c.id))
	big.position = Vector2(560 - CardView.W / 2.0, 410 - CardView.H / 2.0)
	big.pivot_offset = Vector2(CardView.W, CardView.H) / 2.0
	big.scale = Vector2(1.2, 1.2)
	big.pressed.connect(func(_c): zoom_layer.visible = false)
	zoom_layer.add_child(big)
	big.create_tween().tween_property(big, "scale", Vector2(1.38, 1.38), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# detalle: copias, acabados y crear con oro
	var p := DS.glass("glass", 22)
	p.position = Vector2(860, 250)
	p.custom_minimum_size = Vector2(440, 0)
	zoom_layer.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	p.add_child(vb)
	vb.add_child(DS.overline(Data.rarity_names[c.rar]))
	var name_l := DS.text(c.name, 30, DS.TEXT, "display")
	name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(name_l)
	var n: int = Store.owned.get(c.id, 0)
	vb.add_child(DS.text("Tienes %d de %d copias" % [n, GameConfig.MAX_COPIES], 19, DS.TEXT_2, "body_bold"))
	var fins: Array = Store.finishes.get(c.id, [])
	var fnames := {"brillante": "Brillante", "full": "Arte completo", "alfa": "Alfa"}
	vb.add_child(DS.text("Acabados: " + (", ".join(fins.map(func(f): return fnames.get(f, f))) if not fins.is_empty() else "ninguno todavía"), 17, DS.TEXT_3))
	if c.get("pass", false):
		vb.add_child(DS.text("Se consigue en el Pase de temporada.", 17, DS.AMBER_300, "body_bold"))
	else:
		var err := Store.craft_error(c.id)
		var mk := DS.btn("Crear copia  ·  %s oro" % DS.thousands(Store.CRAFT[c.rar]), "primary", "plus", 19)
		mk.custom_minimum_size = Vector2(0, 58)
		mk.disabled = err != ""
		vb.add_child(mk)
		var why := DS.text(err, 15, DS.DANGER if err != "" else DS.TEXT_3)
		vb.add_child(why)
		var oro := DS.text("El oro sale de las copias que pasan de %d: cada carta repetida de más se convierte en oro." % GameConfig.MAX_COPIES, 15, DS.TEXT_3)
		oro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(oro)
		mk.pressed.connect(func():
			if Store.craft(c.id):
				Sfx.play("eclosion", -4.0)
				var main = get_meta("main") if has_meta("main") else null
				if main and main.has_method("refresh_currency"):
					main.refresh_currency()
				_update_progress()
				_fill()
				_zoom(cv))
	DS.pop_in(p, 0.1)
	Sfx.play("carta", -4.0)
	zoom_layer.visible = true
