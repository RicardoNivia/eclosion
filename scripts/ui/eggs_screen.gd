## Huevos (gacha): un huevo grande en un portal de nácar, dos ofertas (1 o 10 huevos),
## el progreso hacia la Legendaria segura y las probabilidades. Al abrir, el huevo tiembla,
## se agrieta, estalla en luz y las cartas se voltean una por una.
class_name EggsScreen
extends Control

const SCALE := 0.38
const EGGS := ["res://assets/eggs/huevo_dorado.png", "res://assets/eggs/huevo_runico.png", "res://assets/eggs/huevo_piedra.png"]
const MASK_SHADER := """
shader_type canvas_item;
uniform float glow = 0.0;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float d = distance(UV, vec2(0.5));
	float a = smoothstep(0.5, 0.36, d);
	c.rgb += vec3(1.0, 0.85, 0.55) * glow * smoothstep(0.45, 0.0, d);
	COLOR = vec4(c.rgb, c.a * a);
}
"""

var rng := RandomNumberGenerator.new()
var reveal: Control
var grid: GridContainer
var egg_img: TextureRect
var egg_mat: ShaderMaterial
var portal: Control
var pity_bar: DS.Bar
var pity_l: Label
var msg_l: Label
var egg_i := 0
var opening := false


func _ready() -> void:
	rng.randomize()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var head := VBoxContainer.new()
	head.position = Vector2(0, 96)
	head.custom_minimum_size = Vector2(1600, 0)
	head.add_theme_constant_override("separation", 0)
	add_child(head)
	var ov := DS.overline("El nido", DS.AMBER_300, 15)
	ov.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_child(ov)
	var t := DS.brand_text("Huevos del Nido", 54, "display")
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_child(t)
	DS.stagger(head.get_children(), 0.05, 0.08)

	_build_portal()
	_offer(Vector2(150, 300), "1 HUEVO", "5 cartas", 1, "secondary")
	_offer(Vector2(1110, 300), "10 HUEVOS", "50 cartas de una vez", 10, "primary")
	_build_footer()

	reveal = Control.new()
	reveal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	reveal.visible = false
	add_child(reveal)
	var cycle := Timer.new()
	cycle.wait_time = 4.5
	cycle.autostart = true
	cycle.timeout.connect(_cycle_egg)
	add_child(cycle)


func _build_portal() -> void:
	portal = Control.new()
	portal.position = Vector2(800, 430)
	portal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(portal)
	var ring := PortalRing.new()
	portal.add_child(ring)
	egg_img = TextureRect.new()
	egg_img.texture = load(EGGS[0])
	egg_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	egg_img.size = Vector2(430, 430)
	egg_img.position = -egg_img.size / 2.0
	egg_img.pivot_offset = egg_img.size / 2.0
	egg_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = MASK_SHADER
	egg_mat = ShaderMaterial.new()
	egg_mat.shader = sh
	egg_img.material = egg_mat
	portal.add_child(egg_img)
	var motes := CPUParticles2D.new()
	motes.amount = 40
	motes.lifetime = 3.0
	motes.preprocess = 3.0
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	motes.emission_sphere_radius = 170.0
	motes.direction = Vector2.UP
	motes.spread = 30.0
	motes.gravity = Vector2(0, -20)
	motes.initial_velocity_min = 10.0
	motes.initial_velocity_max = 30.0
	motes.scale_amount_min = 1.5
	motes.scale_amount_max = 3.5
	var g := Gradient.new()
	g.set_color(0, Color(1, 0.9, 0.6, 0))
	g.add_point(0.3, Color(1, 0.85, 0.5, 0.9))
	g.set_color(g.get_point_count() - 1, Color(0.8, 0.7, 1, 0))
	motes.color_ramp = g
	portal.add_child(motes)
	DS.pop_in(egg_img, 0.15)


## Anillo de nácar que gira alrededor del huevo.
class PortalRing extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var t := Time.get_ticks_msec() / 1000.0
		for i in 5:
			draw_circle(Vector2.ZERO, 250.0 - i * 12.0, Color(DS.INFO, 0.03))
		draw_arc(Vector2.ZERO, 232, 0, TAU, 128, Color(DS.PEARL, 0.35), 2.0, true)
		draw_arc(Vector2.ZERO, 244, t * 0.3, t * 0.3 + PI * 0.7, 64, Color(DS.AMBER_300, 0.8), 3.0, true)
		draw_arc(Vector2.ZERO, 244, t * 0.3 + PI, t * 0.3 + PI * 1.7, 64, Color(DS.NACRE_CYAN, 0.7), 3.0, true)
		for i in 24:
			var a := -t * 0.15 + TAU * i / 24.0
			draw_circle(Vector2.from_angle(a) * 222, 2.0 if i % 3 else 3.5, Color(DS.PEARL, 0.6))


func _cycle_egg() -> void:
	if opening:
		return
	egg_i = (egg_i + 1) % EGGS.size()
	var tw := egg_img.create_tween()
	tw.tween_property(egg_img, "modulate:a", 0.0, 0.35)
	tw.tween_callback(func(): egg_img.texture = load(EGGS[egg_i]))
	tw.tween_property(egg_img, "modulate:a", 1.0, 0.45)


func _offer(pos: Vector2, title: String, sub: String, n: int, variant: String) -> void:
	var p := DS.glass("glass" if variant == "primary" else "glass_flat", 24)
	p.position = pos
	p.custom_minimum_size = Vector2(340, 0)
	if variant == "primary":
		p.surf.apply({"nacre": 1.0, "glow_col": Color(DS.AMBER, 0.6), "glow": 0.6})
	add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	p.add_child(vb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.add_child(DS.icon("egg", 34, DS.AMBER_300 if variant == "primary" else DS.PEARL))
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", -2)
	tv.add_child(DS.text(title, 28, DS.TEXT, "display"))
	tv.add_child(DS.text(sub, 16, DS.TEXT_2))
	row.add_child(tv)
	vb.add_child(row)
	var odds := DS.text("Al menos una Rara en cada huevo.", 15, DS.TEXT_3)
	odds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(odds)
	var b := DS.btn("Abrir   %s" % DS.thousands(n * Store.EGG_PRICE), variant, "gem", 22)
	b.custom_minimum_size = Vector2(0, 62)
	b.pressed.connect(_open.bind(n))
	vb.add_child(b)
	DS.enter(p, 0.2 + (0.1 if n > 1 else 0.0), Vector2(-40 if n == 1 else 40, 0), 0.6)


func _build_footer() -> void:
	var p := DS.glass("glass_flat", 18)
	p.position = Vector2(150, 650)
	p.custom_minimum_size = Vector2(1300, 0)
	add_child(p)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 30)
	p.add_child(hb)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(520, 0)
	left.add_theme_constant_override("separation", 6)
	hb.add_child(left)
	var lr := HBoxContainer.new()
	lr.add_theme_constant_override("separation", 8)
	lr.add_child(DS.icon("star", 18, Data.RARITY_COLORS.L.lightened(0.3)))
	pity_l = DS.text("", 18, DS.TEXT, "body_bold")
	lr.add_child(pity_l)
	left.add_child(lr)
	pity_bar = DS.Bar.new(10)
	pity_bar.col_a = Data.RARITY_COLORS.L.lightened(0.25)
	pity_bar.col_b = DS.AMBER_700
	left.add_child(pity_bar)
	msg_l = DS.text("", 16, DS.DANGER, "body_bold")
	left.add_child(msg_l)
	var odds := HBoxContainer.new()
	odds.add_theme_constant_override("separation", 10)
	odds.alignment = BoxContainer.ALIGNMENT_END
	odds.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for r in [["L", "1,5 %"], ["E", "6,5 %"], ["R", "22 %"], ["C", "70 %"]]:
		var c := DS.chip("%s  %s" % [Data.rarity_names[r[0]], r[1]], false, 15)
		var col: Color = Data.RARITY_COLORS[r[0]]
		c.surf.apply({"border": col.lightened(0.35), "fill_top": Color(col, 0.22), "fill_bottom": Color(col, 0.08)})
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		odds.add_child(c)
	hb.add_child(odds)
	_update_info()
	DS.enter(p, 0.35)


func _update_info() -> void:
	var left := 40 - Store.pity
	pity_l.text = "Legendaria asegurada en %d huevo%s" % [left, "" if left == 1 else "s"]
	pity_bar.set_value(Store.pity / 40.0)


func _process(_d: float) -> void:
	if opening or not is_instance_valid(egg_img):
		return
	var t := Time.get_ticks_msec() / 1000.0
	egg_img.position.y = -egg_img.size.y / 2.0 + sin(t * 1.4) * 10.0
	egg_img.rotation = sin(t * 0.9) * 0.03


# ------------------------------------------------------------------ apertura
func _open(n: int) -> void:
	if opening:
		return
	if Store.gems < n * Store.EGG_PRICE:
		msg_l.text = "Te faltan %s gemas." % DS.thousands(n * Store.EGG_PRICE - Store.gems)
		DS.pop(msg_l)
		Sfx.play("clic", -2.0, 0.6, 0.0)
		return
	msg_l.text = ""
	opening = true
	var main = get_meta("main")
	# el huevo tiembla y se agrieta
	Sfx.play("grieta", 0.0, 0.9)
	var tw := egg_img.create_tween()
	for i in 10:
		var a := 0.04 + i * 0.012
		tw.tween_property(egg_img, "rotation", a if i % 2 == 0 else -a, 0.06)
	tw.parallel().tween_method(func(v): egg_mat.set_shader_parameter("glow", v), 0.0, 1.6, 0.6)
	tw.parallel().tween_property(egg_img, "scale", Vector2(1.12, 1.12), 0.6)
	tw.tween_callback(func(): Sfx.play("grieta", 2.0, 1.2))
	await tw.finished
	if not is_inside_tree():
		return
	var res := Store.open_eggs(n, rng)
	main.refresh_currency()
	_update_info()
	_flash()
	egg_img.scale = Vector2.ONE
	egg_img.rotation = 0
	egg_mat.set_shader_parameter("glow", 0.0)
	opening = false
	_show_results(res, n)


func _flash() -> void:
	var r := ColorRect.new()
	r.color = Color(1, 0.95, 0.85, 0.9)
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_parent().get_parent().add_child(r)
	var tw := r.create_tween()
	tw.tween_property(r, "color:a", 0.0, 0.6)
	tw.tween_callback(r.queue_free)


func _show_results(res: Array, n: int) -> void:
	var main = get_meta("main")
	Sfx.play("gacha", 0.0, 1.0, 0.0)
	for ch in reveal.get_children():
		ch.queue_free()
	var shade := ColorRect.new()
	shade.color = Color(DS.INK_900, 0.94)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	reveal.add_child(shade)
	var title := DS.brand_text("¡Tus cartas!", 44, "display")
	title.position = Vector2(0, 26)
	title.size = Vector2(1600, 60)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reveal.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 60
	scroll.offset_right = -60
	scroll.offset_top = 110
	scroll.offset_bottom = -100
	reveal.add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	grid = GridContainer.new()
	grid.columns = 5 if n == 1 else 10
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	center.add_child(grid)
	var s := SCALE if n > 1 else 0.62
	var i := 0
	for r in res:
		var slot := Control.new()
		slot.custom_minimum_size = Vector2(CardView.W, CardView.H) * s
		var glow := Panel.new()
		var col: Color = Data.RARITY_COLORS[r.c.rar]
		var sb := DS.flat(Color(0, 0, 0, 0), Color(col, 0.0), 12)
		sb.shadow_color = Color(col, 0.0)
		sb.shadow_size = 18
		glow.add_theme_stylebox_override("panel", sb)
		glow.size = slot.custom_minimum_size
		glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(glow)
		var cv := CardView.new().setup(r.c, r.fin)
		cv.scale = Vector2(s, s)
		cv.pivot_offset = Vector2(CardView.W / 2, 0)
		cv.set_face_down(true)
		slot.add_child(cv)
		var delay := 0.3 + i * (0.12 if n > 1 else 0.25)
		cv.flip_up(delay)
		get_tree().create_timer(delay).timeout.connect(Sfx.play.bind("carta", -4.0))
		if r.c.rar != "C":
			# brillo del color de la rareza al voltearse
			get_tree().create_timer(delay + 0.2).timeout.connect(func():
				var tw := glow.create_tween()
				tw.tween_property(sb, "shadow_color", Color(col, 0.85), 0.3)
				tw.parallel().tween_property(sb, "border_color", Color(col.lightened(0.3), 1.0), 0.3))
			if r.c.rar == "L" or r.c.rar == "E":
				get_tree().create_timer(delay + 0.15).timeout.connect(Sfx.play.bind("hechizo", -2.0, 1.2 if r.c.rar == "L" else 1.0))
		if r.is_new:
			var nl := DS.chip("NUEVA", true, 12)
			nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			nl.position = Vector2(6, -10)
			nl.modulate.a = 0.0
			slot.add_child(nl)
			nl.create_tween().tween_property(nl, "modulate:a", 1.0, 0.3).set_delay(delay + 0.3)
		grid.add_child(slot)
		i += 1
	var close := DS.btn("Continuar", "primary", "check", 22)
	close.custom_minimum_size = Vector2(260, 60)
	close.position = Vector2(800 - 130, 820)
	close.pressed.connect(func():
		reveal.visible = false
		main.nav.visible = true
		main.top_bar.visible = true)
	reveal.add_child(close)
	var best: String = res[0].c.rar
	if best == "L" or best == "E":
		var big := DS.brand_text("¡LEGENDARIA!" if best == "L" else "¡ÉPICA!", 80)
		big.size = Vector2(1600, 120)
		big.position = Vector2(0, 360)
		big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		big.pivot_offset = big.size / 2.0
		big.scale = Vector2(0.5, 0.5)
		reveal.add_child(big)
		var tw := big.create_tween()
		tw.tween_property(big, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(1.0)
		tw.tween_property(big, "modulate:a", 0.0, 0.6)
		tw.tween_callback(big.queue_free)
	main.nav.visible = false
	main.top_bar.visible = false
	reveal.visible = true
	reveal.modulate.a = 0.0
	reveal.create_tween().tween_property(reveal, "modulate:a", 1.0, 0.3)
