## Pantalla de inicio: carta destacada que rota y accesos rápidos.
class_name HomeScreen
extends Control

var featured: Array = []
var idx := 0
var holder: Control
var name_l: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	featured = Data.cards.filter(func(c): return c.rar == "L" or c.rar == "E")
	featured.shuffle()

	holder = Control.new()
	holder.set_anchors_preset(Control.PRESET_CENTER)
	holder.custom_minimum_size = Vector2(CardView.W, CardView.H)
	holder.position = Vector2(-CardView.W / 2, -CardView.H / 2 - 20)
	add_child(holder)

	name_l = UiKit.label("", 24, UiKit.GOLD)
	name_l.set_anchors_preset(Control.PRESET_CENTER)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_l.position = Vector2(-250, CardView.H / 2 - 4)
	name_l.size = Vector2(500, 36)
	add_child(name_l)

	var info := UiKit.glass_panel()
	info.position = Vector2(36, 96)
	info.custom_minimum_size = Vector2(380, 0)
	var vb := VBoxContainer.new()
	vb.add_child(UiKit.label("Temporada 1: el Despertar del Nido", 22, UiKit.GOLD))
	var d := UiKit.label("Ocho facciones, 131 cartas. Pon huevos, elige cuándo eclosionan\n(Cría, Adulto o Alfa) y destruye al rival.", 16)
	vb.add_child(d)
	vb.add_child(UiKit.label("Colección: %d de %d cartas" % [Store.owned_count(), Data.cards.size()], 18))
	info.add_child(vb)
	add_child(info)

	var t := Timer.new()
	t.wait_time = 5.0
	t.autostart = true
	t.timeout.connect(_next)
	add_child(t)
	_show()


func _next() -> void:
	idx = (idx + 1) % featured.size()
	_show()


func _show() -> void:
	for ch in holder.get_children():
		ch.queue_free()
	var c: Dictionary = featured[idx]
	var cv := CardView.new().setup(c, "brillante")
	holder.add_child(cv)
	cv.modulate.a = 0.0
	cv.scale = Vector2(0.92, 0.92)
	var tw := cv.create_tween().set_parallel()
	tw.tween_property(cv, "modulate:a", 1.0, 0.4)
	tw.tween_property(cv, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	name_l.text = "%s · %s %s" % [c.name, Data.clan_names[c.clan], Data.rarity_names[c.rar]]


func _process(_d: float) -> void:
	# leve flotación de la carta destacada
	holder.rotation = sin(Time.get_ticks_msec() / 1400.0) * 0.015
