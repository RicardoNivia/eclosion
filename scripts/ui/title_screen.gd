## Pantalla inicial: la portada del juego a pantalla completa, con un acercamiento lento,
## destellos que suben y "Toca para comenzar". Al tocar entra al inicio de sesión o al menú.
class_name TitleScreen
extends Control

const PORTADA := "res://assets/ui/portada.png"

var art: TextureRect
var prompt: Label
var leaving := false
var t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	var black := ColorRect.new()
	black.color = DS.INK_900
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(black)

	art = TextureRect.new()
	art.texture = load(PORTADA)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(art)

	# franja oscura abajo para que el texto se lea sobre la ilustración
	var shade := TextureRect.new()
	var gt := GradientTexture2D.new()
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	var g := Gradient.new()
	g.set_color(0, Color(DS.INK_900, 0.0))
	g.set_color(1, Color(DS.INK_900, 0.92))
	g.add_point(0.6, Color(DS.INK_900, 0.0))
	gt.gradient = g
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	# brasas que suben desde el huevo
	var sparks := CPUParticles2D.new()
	sparks.amount = 60
	sparks.lifetime = 4.0
	sparks.preprocess = 4.0
	sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	sparks.emission_rect_extents = Vector2(700, 40)
	sparks.direction = Vector2(0, -1)
	sparks.spread = 25.0
	sparks.gravity = Vector2.ZERO
	sparks.initial_velocity_min = 30.0
	sparks.initial_velocity_max = 90.0
	sparks.scale_amount_min = 1.5
	sparks.scale_amount_max = 4.0
	var ramp := Gradient.new()
	ramp.set_color(0, Color(DS.AMBER_300, 0.0))
	ramp.set_color(1, Color(DS.AMBER, 0.0))
	ramp.add_point(0.2, Color(DS.AMBER_300, 0.9))
	ramp.add_point(0.7, Color(DS.AMBER, 0.5))
	sparks.color_ramp = ramp
	add_child(sparks)
	resized.connect(func(): sparks.position = Vector2(size.x / 2.0, size.y + 20))
	sparks.position = Vector2(get_viewport_rect().size.x / 2.0, get_viewport_rect().size.y + 20)

	prompt = DS.text("TOCA PARA COMENZAR", 32, DS.AMBER_100, "display", 6)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# placa oscura detrás: sobre la portada (muy cargada) el texto solo casi no se leía
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(0.03, 0.02, 0.06, 0.72)
	plate.border_color = Color(DS.AMBER_300, 0.55)
	plate.set_border_width_all(1)
	plate.set_corner_radius_all(26)
	plate.content_margin_left = 34
	plate.content_margin_right = 34
	prompt.add_theme_stylebox_override("normal", plate)
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.offset_left = -250
	prompt.offset_right = 250
	prompt.offset_top = -110
	prompt.offset_bottom = -60
	add_child(prompt)

	var ver := DS.text("Temporada 1 · Versión de prueba", 15, Color(DS.TEXT_3, 0.9), "body")
	ver.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	ver.offset_left = -360
	ver.offset_top = -40
	ver.offset_right = -24
	ver.offset_bottom = -14
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(ver)

	# entrada: de negro a la portada, con un acercamiento suave
	art.modulate.a = 0.0
	prompt.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(art, "modulate:a", 1.0, 1.2)
	tw.tween_property(prompt, "modulate:a", 1.0, 0.6).set_delay(1.2)


func _process(delta: float) -> void:
	t += delta
	# acercamiento lento de ida y vuelta (efecto Ken Burns)
	var z := 1.03 + 0.03 * sin(t * 0.18)
	art.pivot_offset = size / 2.0
	art.scale = Vector2(z, z)
	if not leaving and t > 1.8:
		prompt.modulate.a = 0.55 + 0.45 * sin(t * 2.6)


func _gui_input(e: InputEvent) -> void:
	if (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed):
		_start()


func _unhandled_key_input(e: InputEvent) -> void:
	if e.pressed:
		_start()


func _start() -> void:
	if leaving:
		return
	leaving = true
	Sfx.play("clic")
	var flash := ColorRect.new()
	flash.color = Color(DS.AMBER_100, 0.0)
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flash)
	var tw := create_tween()
	tw.tween_property(flash, "color:a", 0.35, 0.12)
	tw.tween_property(flash, "color:a", 0.0, 0.35)
	tw.tween_callback(func():
		var main = get_meta("main")
		if Net.has_session() or Store.settings.get("sin_cuenta", false):
			main.go("home")
			if Net.has_session():
				Net.resume()
		else:
			main.go("login"))
