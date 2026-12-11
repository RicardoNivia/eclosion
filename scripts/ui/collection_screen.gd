## Colección: filtro por facción, cartas en cuadrícula y vista ampliada al tocar una carta.
class_name CollectionScreen
extends Control

const SCALE := 0.52
var filter := "todas"
var grid: GridContainer
var zoom_layer: Control


func _ready() -> void:
	var tabs := HBoxContainer.new()
	tabs.position = Vector2(36, 90)
	tabs.add_theme_constant_override("separation", 6)
	add_child(tabs)
	for k in ["todas"] + Data.clans:
		var b := UiKit.button("Todas" if k == "todas" else Data.clan_names[k], k == filter, 16)
		b.pressed.connect(func(): filter = k; _fill())
		tabs.add_child(b)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 36
	scroll.offset_right = -36
	scroll.offset_top = 150
	scroll.offset_bottom = -96
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	grid = GridContainer.new()
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	scroll.add_child(grid)
	var cols := func(): grid.columns = maxi(1, int((get_viewport_rect().size.x - 90) / (CardView.W * SCALE + 14)))
	cols.call()
	get_viewport().size_changed.connect(cols)

	zoom_layer = Control.new()
	zoom_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	zoom_layer.visible = false
	add_child(zoom_layer)
	_fill()


func _fill() -> void:
	for ch in grid.get_children():
		ch.queue_free()
	var list: Array = Data.cards.filter(func(c): return filter == "todas" or c.clan == filter)
	list.sort_custom(func(a, b):
		if a.clan != b.clan: return Data.clans.find(a.clan) < Data.clans.find(b.clan)
		return Data.RARITY_ORDER[a.rar] < Data.RARITY_ORDER[b.rar])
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


func _zoom(cv: CardView) -> void:
	for ch in zoom_layer.get_children():
		ch.queue_free()
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.75)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: zoom_layer.visible = false)
	zoom_layer.add_child(shade)
	var big := CardView.new().setup(cv.card, "brillante")
	big.set_anchors_preset(Control.PRESET_CENTER)
	big.position = Vector2(-CardView.W * 0.75, -CardView.H * 0.75)
	big.pivot_offset = Vector2.ZERO
	big.scale = Vector2(1.5, 1.5)
	big.pressed.connect(func(_c): zoom_layer.visible = false)
	zoom_layer.add_child(big)
	zoom_layer.visible = true
