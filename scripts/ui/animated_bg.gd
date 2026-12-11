## Fondo animado del juego: paisaje con shader (paneo, niebla, huevos que brillan),
## brasas y polvo mágico subiendo, pájaros cruzando el cielo y paralaje con el mouse.
class_name AnimatedBg
extends Control

const FONDO := preload("res://assets/ui/fondo.jpg")
const SHADER := preload("res://shaders/animated_bg.gdshader")
## Posición de los huevos de los nidos en la imagen (0..1)
const EGGS := [Vector2(.092, .471), Vector2(.171, .521), Vector2(.421, .683), Vector2(.603, .614), Vector2(.61, .786), Vector2(.774, .709), Vector2(.815, .72)]

var dimmed := false
var _img: TextureRect
var _mat: ShaderMaterial
var _par := Vector2.ZERO
var _birds: Array = []
var _bird_layer: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_img = TextureRect.new()
	_img.texture = FONDO
	_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_img.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("eggs", PackedVector2Array(EGGS))
	_img.material = _mat
	add_child(_img)

	# Brasas y polvo mágico
	for spec in [[Color(1, .7, .35, .9), 70, 2.6], [Color(.7, .85, 1, .8), 40, 2.0], [Color(.85, .7, 1, .8), 30, 1.8]]:
		var pt := CPUParticles2D.new()
		pt.amount = spec[1]
		pt.lifetime = 9.0
		pt.preprocess = 9.0
		pt.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		pt.direction = Vector2(0, -1)
		pt.spread = 25.0
		pt.gravity = Vector2(0, -6)
		pt.initial_velocity_min = 18.0
		pt.initial_velocity_max = 45.0
		pt.scale_amount_min = spec[2] * 0.6
		pt.scale_amount_max = spec[2] * 1.4
		pt.color = spec[0]
		var ramp := Gradient.new()
		ramp.set_color(0, Color(1, 1, 1, 0))
		ramp.add_point(0.2, Color(1, 1, 1, 1))
		ramp.set_color(ramp.get_point_count() - 1, Color(1, 1, 1, 0))
		pt.color_ramp = ramp
		pt.name = "Particles"
		add_child(pt)

	# Pájaros (capa propia encima del paisaje)
	_bird_layer = Control.new()
	_bird_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bird_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bird_layer.draw.connect(_draw_birds)
	add_child(_bird_layer)
	for i in 5:
		_birds.append({"x": -100.0 - i * 160.0, "y": randf_range(0.08, 0.3), "v": randf_range(30, 55), "z": randf_range(6, 12), "o": randf() * 6.0})

	if dimmed:
		var shade := ColorRect.new()
		shade.color = Color(0.03, 0.03, 0.05, 0.78)
		shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(shade)
	resized.connect(_on_resized)
	_on_resized()


func _on_resized() -> void:
	for ch in get_children():
		if ch is CPUParticles2D:
			ch.position = Vector2(size.x / 2, size.y + 10)
			ch.emission_rect_extents = Vector2(size.x / 2, 10)


func _process(delta: float) -> void:
	var vp := get_viewport_rect().size
	if vp.x > 0:
		var target := get_viewport().get_mouse_position() / vp - Vector2(0.5, 0.5)
		_par = _par.lerp(target, delta * 2.0)
		_mat.set_shader_parameter("parallax", -_par)
	for b in _birds:
		b.x += b.v * delta
		if b.x > size.x + 80:
			b.x = -80.0
			b.y = randf_range(0.08, 0.3)
	_bird_layer.queue_redraw()


func _draw_birds() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for b in _birds:
		var p := Vector2(b.x, b.y * size.y)
		var z: float = b.z
		var f := sin(t * 7.0 + b.o) * z * 0.6
		var pts := PackedVector2Array([p + Vector2(-z, -f), p + Vector2(-z * 0.5, -z * 0.4), p, p + Vector2(z * 0.5, -z * 0.4), p + Vector2(z, -f)])
		_bird_layer.draw_polyline(pts, Color(0.08, 0.06, 0.1, 0.75), 1.6, true)
