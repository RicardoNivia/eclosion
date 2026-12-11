## Huevos (gacha): abrir 1 o 10 huevos; las cartas salen boca abajo y se voltean una por una.
class_name EggsScreen
extends Control

const SCALE := 0.38
var rng := RandomNumberGenerator.new()
var reveal: Control
var grid: GridContainer
var info: Label


func _ready() -> void:
	rng.randomize()
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.position = Vector2(-260, -140)
	box.custom_minimum_size = Vector2(520, 0)
	box.add_theme_constant_override("separation", 14)
	add_child(box)
	var t := UiKit.label("Huevos del Nido", 40, UiKit.GOLD)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)
	info = UiKit.label("", 18)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(info)
	var b1 := UiKit.button("Abrir 1 huevo · 100 gemas", false, 22)
	b1.pressed.connect(_open.bind(1))
	box.add_child(b1)
	var b10 := UiKit.button("Abrir 10 huevos · 1000 gemas", true, 22)
	b10.pressed.connect(_open.bind(10))
	box.add_child(b10)
	_update_info()

	reveal = Control.new()
	reveal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	reveal.visible = false
	add_child(reveal)


func _update_info() -> void:
	info.text = "Cada huevo trae 5 cartas. Legendaria 1,5 %% · Épica 6,5 %% · Rara 22 %% · Común 70 %%.\nLegendaria asegurada a los 40 huevos (llevas %d)." % Store.pity


func _open(n: int) -> void:
	var res := Store.open_eggs(n, rng)
	var main = get_meta("main")
	if res.is_empty():
		info.text = "No tienes gemas suficientes."
		return
	main.refresh_currency()
	_update_info()
	Sfx.play("gacha", 0.0, 1.0, 0.0)
	for ch in reveal.get_children():
		ch.queue_free()
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.04, 0.9)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	reveal.add_child(shade)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 40
	scroll.offset_right = -40
	scroll.offset_top = 96
	scroll.offset_bottom = -20
	reveal.add_child(scroll)
	grid = GridContainer.new()
	grid.columns = 5 if n == 1 else 10
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(grid)
	var s := SCALE if n > 1 else 0.7
	var i := 0
	for r in res:
		var slot := Control.new()
		slot.custom_minimum_size = Vector2(CardView.W, CardView.H) * s
		var cv := CardView.new().setup(r.c, r.fin)
		cv.scale = Vector2(s, s)
		cv.pivot_offset = Vector2(CardView.W / 2, 0)
		cv.set_face_down(true)
		slot.add_child(cv)
		if r.is_new:
			var nl := UiKit.label("¡Nueva!", 16, Color("7dffa0"))
			nl.position = Vector2(4, -4)
			slot.add_child(nl)
		grid.add_child(slot)
		cv.flip_up(0.3 + i * 0.12)
		get_tree().create_timer(0.3 + i * 0.12).timeout.connect(Sfx.play.bind("carta", -4.0))
		if r.c.rar == "L" or r.c.rar == "E":
			get_tree().create_timer(0.45 + i * 0.12).timeout.connect(Sfx.play.bind("hechizo", -2.0, 1.2 if r.c.rar == "L" else 1.0))
		i += 1
	var close := UiKit.button("Continuar", true, 22)
	close.position = Vector2(40, 24)
	close.pressed.connect(func():
		reveal.visible = false
		main.nav.visible = true
		main.top_bar.visible = true)
	reveal.add_child(close)
	var best: String = res[0].c.rar
	if best == "L":
		var big := UiKit.label("¡LEGENDARIA!", 64, UiKit.GOLD)
		big.set_anchors_preset(Control.PRESET_CENTER)
		big.position = Vector2(-260, -60)
		reveal.add_child(big)
		var tw := big.create_tween()
		tw.tween_interval(1.4)
		tw.tween_property(big, "modulate:a", 0.0, 0.6)
	main.nav.visible = false
	main.top_bar.visible = false
	reveal.visible = true
