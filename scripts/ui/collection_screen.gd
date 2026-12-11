## Colección: encabezado con progreso, filtros por facción (chips con su color), cuadrícula de cartas
## y vista ampliada al tocar una carta.
class_name CollectionScreen
extends Control

const SCALE := 0.5
var filter := "todas"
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
	var owned := Store.owned_count()
	var pr := HBoxContainer.new()
	pr.add_child(DS.text("Descubiertas", 16, DS.TEXT_2))
	var spc := Control.new()
	spc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pr.add_child(spc)
	pr.add_child(DS.text("%d / %d" % [owned, Data.cards.size()], 18, DS.TEXT, "body_black"))
	prog.add_child(pr)
	var bar := DS.Bar.new(10)
	bar.set_value(float(owned) / Data.cards.size())
	prog.add_child(bar)
	head.add_child(prog)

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


func _fill() -> void:
	for ch in grid.get_children():
		grid.remove_child(ch)
		ch.queue_free()
	var list: Array = Data.cards.filter(func(c): return filter == "todas" or c.clan == filter)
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
		cv.setup(c)
		cv.pivot_offset = Vector2.ZERO
		cv.scale = Vector2(SCALE, SCALE)
		cv.pressed.connect(_zoom)
		slot.add_child(cv)
		grid.add_child(slot)
		if i < 24:
			DS.pop_in(slot, 0.02 * i)
		i += 1


func _zoom(cv: CardView) -> void:
	for ch in zoom_layer.get_children():
		ch.queue_free()
	var shade := ColorRect.new()
	shade.color = Color(DS.INK_900, 0.82)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: zoom_layer.visible = false)
	zoom_layer.add_child(shade)
	var big := CardView.new().setup(cv.card, "brillante")
	big.set_anchors_preset(Control.PRESET_CENTER)
	big.position = Vector2(-CardView.W / 2.0, -CardView.H / 2.0)
	big.pivot_offset = Vector2(CardView.W, CardView.H) / 2.0
	big.scale = Vector2(1.2, 1.2)
	big.pressed.connect(func(_c): zoom_layer.visible = false)
	zoom_layer.add_child(big)
	big.create_tween().tween_property(big, "scale", Vector2(1.5, 1.5), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play("carta", -4.0)
	zoom_layer.visible = true
