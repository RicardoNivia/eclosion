## Huevos (gacha): un huevo grande en un portal de nácar, dos ofertas (1 o 10 huevos),
## el progreso hacia la Legendaria segura y las probabilidades.
## Al abrir: el huevo tiembla y se agrieta con el color de la mejor rareza del sobre (con rayos si hay
## Épica o Legendaria), estalla en pedazos, las cartas vuelan a su lugar boca abajo y se voltean de la
## menos rara a la más rara, cada rareza con su efecto. La mejor carta (Épica o Legendaria) tiene su propia
## presentación al centro: haz de luz, anuncio de la facción y volteo con estallido. Tocar revela todo.
class_name EggsScreen
extends Control

const SCALE := 0.27                    ## escala de las cartas al abrir 10 huevos (50 cartas caben sin desplazar)
const EGGS := ["res://assets/eggs/huevo_dorado.png", "res://assets/eggs/huevo_runico.png", "res://assets/eggs/huevo_piedra.png"]
const MASK_SHADER := """
shader_type canvas_item;
uniform float glow = 0.0;
uniform vec3 glow_col = vec3(1.0, 0.85, 0.55);
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float d = distance(UV, vec2(0.5));
	float a = smoothstep(0.5, 0.36, d);
	c.rgb += glow_col * glow * smoothstep(0.45, 0.0, d);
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
var skip := false                      ## el jugador tocó para revelar todo
var fx: Control                        ## capa de efectos sobre la revelación
var _cur_banner: Control


## Todo se dibuja en un lienzo de 1600×900 que se escala y se centra (así se ve igual en 4:3, 16:9 y 20:9).
const VIEW := Vector2(1600, 900)
var view: Control


func _ready() -> void:
	rng.randomize()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	view = Control.new()
	view.size = VIEW
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(view)
	resized.connect(_fit_view)
	_fit_view.call_deferred()
	var head := VBoxContainer.new()
	head.position = Vector2(0, 96)
	head.custom_minimum_size = Vector2(1600, 0)
	head.add_theme_constant_override("separation", 0)
	view.add_child(head)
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
	view.add_child(reveal)
	var cycle := Timer.new()
	cycle.wait_time = 4.5
	cycle.autostart = true
	cycle.timeout.connect(_cycle_egg)
	add_child(cycle)


func _fit_view() -> void:
	var vs := size if size.x > 0 else get_viewport_rect().size
	var k := minf(vs.x / VIEW.x, vs.y / VIEW.y)
	view.scale = Vector2(k, k)
	view.position = (vs - VIEW * k) / 2.0


## Velo que cubre también las franjas fuera del lienzo.
static func _wide(c: Control) -> void:
	c.offset_left = -2000
	c.offset_right = 2000
	c.offset_top = -2000
	c.offset_bottom = 2000


func _build_portal() -> void:
	portal = Control.new()
	portal.position = Vector2(800, 430)
	portal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.add_child(portal)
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
	view.add_child(p)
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
	var odds := DS.text("Al menos una Rara en cada huevo. Legendaria en ~7 % de los huevos." if n == 1 else "Al menos una Rara por huevo y una Épica o mejor asegurada en la tanda.", 15, DS.TEXT_3)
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
	view.add_child(p)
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
	var per := DS.text("Por carta:", 15, DS.TEXT_3, "body_bold")
	odds.add_child(per)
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
## Rango de rareza: 0 Común, 1 Rara, 2 Épica, 3 Legendaria.
static func _rank(rar: String) -> int:
	return 3 - int(Data.RARITY_ORDER[rar])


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
	var res := Store.open_eggs(n, rng)
	main.refresh_currency()
	_update_info()
	var best := _rank(res[0].c.rar)
	var col: Color = Data.RARITY_COLORS[res[0].c.rar].lightened(0.25) if best > 0 else DS.AMBER_100
	egg_mat.set_shader_parameter("glow_col", Vector3(col.r, col.g, col.b))

	# 1) se carga: tiembla cada vez más, brilla y se agrieta con el color de lo mejor que trae
	var crack := Crack.new()
	crack.col = col
	portal.add_child(crack)
	var rays: Rays = null
	if best >= 2:
		rays = Rays.new()
		rays.col = col
		rays.modulate.a = 0.0
		portal.add_child(rays)
		portal.move_child(rays, 0)
		rays.create_tween().tween_property(rays, "modulate:a", 1.0, 0.6)
	Sfx.play("grieta", 0.0, 0.9)
	var steps := 14 + best * 4
	var tw := egg_img.create_tween()
	for i in steps:
		var k := float(i) / steps
		var a := 0.02 + k * 0.09
		tw.tween_property(egg_img, "rotation", a if i % 2 == 0 else -a, 0.05)
		tw.parallel().tween_property(egg_img, "position:x", -egg_img.size.x / 2.0 + (6.0 if i % 2 == 0 else -6.0) * k, 0.05)
	tw.parallel().tween_method(func(v): egg_mat.set_shader_parameter("glow", v), 0.0, 1.4 + best * 0.3, steps * 0.05)
	tw.parallel().tween_property(egg_img, "scale", Vector2(1.1, 1.1), steps * 0.05)
	tw.parallel().tween_property(crack, "progress", 1.0, steps * 0.05)
	tw.parallel().tween_callback(func(): Sfx.play("grieta", 2.0, 1.15)).set_delay(steps * 0.025)
	await tw.finished
	if not is_inside_tree():
		return

	# 2) estalla: el huevo se rompe en pedazos que salen volando, destello y onda del color
	var center := portal.global_position
	_shatter()
	crack.queue_free()
	egg_img.visible = false
	_flash(col, 0.55 + best * 0.12)
	_ring(self, center, col, 300.0, 0.7)
	_burst(self, center, col, 60 + best * 30, 420.0 + best * 80.0, 1.1)
	Sfx.play("eclosion_alfa" if best >= 3 else "eclosion", 0.0, 1.0, 0.0)
	if rays:
		var tr := rays.create_tween()
		tr.tween_property(rays, "modulate:a", 0.0, 0.5)
		tr.tween_callback(rays.queue_free)
	await get_tree().create_timer(0.45).timeout
	if not is_inside_tree():
		return
	await _show_results(res, n)
	# el huevo vuelve a su lugar
	egg_img.visible = true
	egg_img.scale = Vector2.ONE
	egg_img.rotation = 0
	egg_mat.set_shader_parameter("glow", 0.0)
	opening = false


func _flash(col := Color(1, 0.95, 0.85), alpha := 0.9) -> void:
	var r := ColorRect.new()
	r.color = Color(col.lightened(0.5), alpha)
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_parent().get_parent().add_child(r)
	var tw := r.create_tween()
	tw.tween_property(r, "color:a", 0.0, 0.6)
	tw.tween_callback(r.queue_free)


## Rompe el huevo en cuñas con su propia textura que salen volando girando y caen.
func _shatter() -> void:
	var tex: Texture2D = egg_img.texture
	var k := Vector2(tex.get_size()) / egg_img.size
	var pieces := 12
	var R := 175.0
	for i in pieces:
		var a0 := TAU * i / pieces + randf_range(-0.08, 0.08)
		var a1 := TAU * (i + 1) / pieces + randf_range(-0.08, 0.08)
		var pts := PackedVector2Array([Vector2.ZERO])
		for j in 5:
			var a := lerpf(a0, a1, j / 4.0)
			pts.append(Vector2.from_angle(a) * R * randf_range(0.85, 1.05))
		var uv := PackedVector2Array()
		for p in pts:
			uv.append((p + egg_img.size / 2.0) * k)
		var poly := Polygon2D.new()
		poly.polygon = pts
		poly.uv = uv
		poly.texture = tex
		poly.material = egg_mat.duplicate()
		poly.material.set_shader_parameter("glow", 0.6)
		portal.add_child(poly)
		var mid := (a0 + a1) / 2.0
		var dir := Vector2.from_angle(mid)
		var dist := randf_range(260.0, 420.0)
		var t := poly.create_tween().set_parallel()
		t.tween_property(poly, "position", dir * dist + Vector2(0, 180), 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(poly, "rotation", randf_range(-3.0, 3.0), 0.9)
		t.tween_property(poly, "scale", Vector2(0.6, 0.6), 0.9)
		t.tween_property(poly, "modulate:a", 0.0, 0.5).set_delay(0.4)
		t.chain().tween_callback(poly.queue_free)


## Onda expansiva: un anillo que crece y se desvanece.
func _ring(parent: Node, pos: Vector2, col: Color, radius := 160.0, dur := 0.6) -> void:
	var r := Ring.new()
	r.col = col
	r.radius = radius
	r.global_position = pos
	parent.add_child(r)
	r.global_position = pos
	var tw := r.create_tween()
	tw.tween_property(r, "t", 1.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_callback(r.queue_free)


## Chispas que estallan desde un punto.
func _burst(parent: Node, pos: Vector2, col: Color, amount := 40, speed := 300.0, life := 0.9) -> void:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = amount
	p.lifetime = life
	p.spread = 180.0
	p.gravity = Vector2(0, 260)
	p.initial_velocity_min = speed * 0.35
	p.initial_velocity_max = speed
	p.damping_min = 60.0
	p.damping_max = 120.0
	p.scale_amount_min = 2.0
	p.scale_amount_max = 5.0
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.add_point(0.25, col.lightened(0.3))
	g.set_color(g.get_point_count() - 1, Color(col, 0.0))
	p.color_ramp = g
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	get_tree().create_timer(life + 0.3).timeout.connect(p.queue_free)


func _show_results(res: Array, n: int) -> void:
	var main = get_meta("main")
	skip = false
	for ch in reveal.get_children():
		ch.queue_free()
	var shade := ColorRect.new()
	shade.color = Color(DS.INK_900, 0.94)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_wide(shade)
	shade.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			skip = true)
	reveal.add_child(shade)
	var title := DS.brand_text("¡Tus cartas!", 44, "display")
	title.position = Vector2(0, 26)
	title.size = Vector2(1600, 60)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reveal.add_child(title)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.offset_top = 100
	cc.offset_bottom = -96
	cc.mouse_filter = Control.MOUSE_FILTER_PASS
	reveal.add_child(cc)
	grid = GridContainer.new()
	grid.columns = 5 if n == 1 else 10
	grid.add_theme_constant_override("h_separation", 14 if n == 1 else 12)
	grid.add_theme_constant_override("v_separation", 14 if n == 1 else 10)
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	cc.add_child(grid)
	fx = Control.new()
	fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reveal.add_child(fx)
	var s := SCALE if n > 1 else 0.62
	var items := []
	for r in res:
		var slot := Control.new()
		slot.custom_minimum_size = Vector2(CardView.W, CardView.H) * s
		slot.mouse_filter = Control.MOUSE_FILTER_PASS
		var aura := Aura.new()
		aura.col = Data.RARITY_COLORS[r.c.rar]
		aura.size = slot.custom_minimum_size
		aura.visible = false
		slot.add_child(aura)
		var cv := CardView.new().setup(r.c, r.fin, s < CardView.COMPACT_BELOW)
		cv.scale = Vector2(s, s)
		cv.pivot_offset = Vector2(CardView.W / 2, CardView.H / 2)
		# escala desde el centro: se corre para que la carta encogida llene su casilla
		cv.position = cv.pivot_offset * (s - 1.0)
		cv.set_face_down(true)
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.modulate.a = 0.0
		slot.add_child(cv)
		grid.add_child(slot)
		items.append({"r": r, "slot": slot, "cv": cv, "aura": aura, "s": s})

	var close := DS.btn("Revelar todo", "secondary", "next", 20)
	close.custom_minimum_size = Vector2(260, 60)
	close.position = Vector2(800 - 130, 820)
	reveal.add_child(close)
	# las lambdas copian las variables locales: un diccionario sí se comparte
	var st := {"done": false}
	close.pressed.connect(func():
		if not st.done:
			skip = true
			return
		reveal.visible = false
		main.nav.visible = true
		main.top_bar.visible = true)

	main.nav.visible = false
	main.top_bar.visible = false
	reveal.visible = true
	reveal.modulate.a = 0.0
	reveal.create_tween().tween_property(reveal, "modulate:a", 1.0, 0.25)
	await get_tree().process_frame
	await get_tree().process_frame
	Sfx.play("gacha", 0.0, 1.0, 0.0)

	# las cartas salen del centro (donde estaba el huevo) y vuelan boca abajo a su lugar
	var origin := Vector2(800, 430)
	var i := 0
	for it in items:
		var cv: CardView = it.cv
		var home := cv.position
		var slot: Control = it.slot
		cv.position = origin - slot.global_position - cv.pivot_offset
		cv.rotation_degrees = randf_range(-40, 40)
		var d := (0.0 if skip else i * (0.03 if n > 1 else 0.08))
		var t := cv.create_tween().set_parallel()
		t.tween_property(cv, "modulate:a", 1.0, 0.1).set_delay(d)
		t.tween_property(cv, "position", home, 0.45).set_delay(d).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		t.tween_property(cv, "rotation_degrees", 0.0, 0.45).set_delay(d).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		i += 1
	await _wait(0.5 + items.size() * (0.03 if n > 1 else 0.08))

	# se voltean de la menos rara a la más rara
	var order := items.duplicate()
	order.sort_custom(func(a, b): return _rank(a.r.c.rar) < _rank(b.r.c.rar))
	# la mejor carta del sobre (si es Épica o mejor) tiene su propia presentación, como en los sobres de FIFA
	var star = order.back() if _rank(order.back().r.c.rar) >= 2 else null
	var groups := {0: [], 1: [], 2: [], 3: []}
	for it in order:
		if it != star:
			groups[_rank(it.r.c.rar)].append(it)
	if n > 1:
		# con muchas cartas, Comunes y Raras se voltean en oleada; Épicas y Legendarias una por una
		await _wave(groups[0], 0.02)
		await _wave(groups[1], 0.06)
		for it in groups[2] + groups[3]:
			await _reveal_one(it, n)
	else:
		for it in groups[0] + groups[1] + groups[2] + groups[3]:
			await _reveal_one(it, n)
	if star != null and is_inside_tree():
		await _reveal_one(star, n, true)
	# por si se tocó para revelar todo a mitad de una animación: todas boca arriba y en su sitio
	for it in items:
		it.cv.set_face_down(false)
		it.cv.modulate.a = 1.0
		it.cv.rotation_degrees = 0.0
		it.cv.scale = Vector2(it.s, it.s)
		if _rank(it.r.c.rar) >= 2:
			it.aura.visible = true
		_tag_chip(it.slot, it.r, 0.0)
	st.done = true
	# ya reveladas: tocar una carta la muestra en grande (en la tanda de 10 son pequeñas)
	for it in items:
		it.slot.mouse_filter = Control.MOUSE_FILTER_STOP
		it.slot.gui_input.connect(func(ev):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				_zoom_card(reveal, it.r.c, it.r.fin))
	_summary(res)
	if n > 1:
		var tip := DS.text("Toca una carta para verla en grande.", 16, DS.TEXT_3)
		tip.position = Vector2(0, 84)
		tip.size = Vector2(1600, 20)
		tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		reveal.add_child(tip)
	close.text = "Continuar"
	close.set_variant("primary")
	DS.pop(close)


## Muestra una carta en grande sobre el revelado; un toque en cualquier lado la cierra.
func _zoom_card(parent: Control, c: Dictionary, fin) -> void:
	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(layer)
	var shade := ColorRect.new()
	shade.color = Color(DS.INK_900, 0.85)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_wide(shade)
	shade.gui_input.connect(func(ev): if ev is InputEventMouseButton and ev.pressed: layer.queue_free())
	layer.add_child(shade)
	var big := CardView.new().setup(c, fin)
	var vs := VIEW   # la carta ampliada vive dentro del lienzo
	var k := minf(1.35, (vs.y - 120.0) / CardView.H)
	big.position = vs / 2.0 - Vector2(CardView.W, CardView.H) / 2.0
	big.scale = Vector2(k * 0.85, k * 0.85)
	big.pressed.connect(func(_c): layer.queue_free())
	layer.add_child(big)
	big.create_tween().tween_property(big, "scale", Vector2(k, k), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play("carta", -6.0)


## Voltea un grupo de cartas en oleada (cada una un poco después de la anterior) con su efecto.
func _wave(list: Array, step: float) -> void:
	if list.is_empty():
		return
	var i := 0
	for it in list:
		get_tree().create_timer(0.0 if skip else i * step).timeout.connect(_quick_flip.bind(it))
		i += 1
	await _wait(list.size() * step + 0.45)


func _quick_flip(it: Dictionary) -> void:
	if not is_instance_valid(it.cv) or not it.cv.face_down:
		return
	var pos: Vector2 = it.slot.global_position + it.slot.size / 2.0
	var col: Color = Data.RARITY_COLORS[it.r.c.rar]
	if skip:
		it.cv.set_face_down(false)
	else:
		it.cv.flip_up(0.0)
	if _rank(it.r.c.rar) == 1:
		_ring(fx, pos, col.lightened(0.35), 70.0, 0.45)
		_burst(fx, pos, col.lightened(0.4), 10, 150.0, 0.6)
		Sfx.play("runa", -10.0, 1.3)
	else:
		Sfx.play("carta", -12.0)
	_tag_chip(it.slot, it.r, 0.15)


## Resumen al terminar: cartas nuevas, acabados nuevos y oro por copias sobrantes.
func _summary(res: Array) -> void:
	var nuevas := res.filter(func(r): return r.is_new).size()
	var fins := res.filter(func(r): return r.get("new_fin", false)).size()
	var oro := 0
	var sobr := 0
	for r in res:
		if r.get("gold", 0) > 0:
			oro += r.gold
			sobr += 1
	var parts: Array = ["%d nueva%s" % [nuevas, "" if nuevas == 1 else "s"]]
	if fins > 0:
		parts.append("%d acabado%s nuevo%s" % [fins, "" if fins == 1 else "s", "" if fins == 1 else "s"])
	if sobr > 0:
		parts.append("%d copia%s de más → +%d oro" % [sobr, "" if sobr == 1 else "s", oro])
	var l := DS.text("  ·  ".join(parts), 20, DS.TEXT, "body_bold")
	l.position = Vector2(0, 776)
	l.size = Vector2(1600, 30)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reveal.add_child(l)
	DS.pop_in(l, 0.0)


## Espera que se corta si el jugador tocó para revelar todo.
func _wait(t: float) -> void:
	var left := t
	while left > 0.0 and not skip and is_inside_tree():
		await get_tree().process_frame
		left -= get_process_delta_time()


func _reveal_one(it: Dictionary, n: int, star := false) -> void:
	var r: Dictionary = it.r
	var cv: CardView = it.cv
	var slot: Control = it.slot
	var rank := _rank(r.c.rar)
	var col: Color = Data.RARITY_COLORS[r.c.rar]
	var pos := slot.global_position + slot.size / 2.0
	if skip:
		cv.set_face_down(false)
		cv.scale = Vector2(it.s, it.s)
		if rank >= 2:
			it.aura.visible = true
		_tag_chip(slot, r, 0.0)
		return
	if star or rank == 3:
		await _walkout(it, pos, col, rank)
		_tag_chip(slot, r, 0.15)
		return
	match rank:
		0:
			cv.flip_up(0.0)
			Sfx.play("carta", -6.0)
			_burst(fx, pos, Color(0.85, 0.85, 0.9), 10, 120.0, 0.5)
			await _wait(0.1 if n > 1 else 0.22)
		1:
			cv.flip_up(0.0)
			Sfx.play("runa", -4.0, 1.2)
			await _wait(0.2)
			_ring(fx, pos, col.lightened(0.35), 110.0, 0.5)
			_burst(fx, pos, col.lightened(0.4), 24, 220.0, 0.7)
			await _wait(0.18 if n > 1 else 0.3)
		2:
			# se carga de energía: vibra y brilla antes de voltearse
			it.aura.visible = true
			it.aura.modulate.a = 0.0
			var tw := cv.create_tween()
			tw.tween_property(it.aura, "modulate:a", 1.0, 0.5)
			for k in 8:
				tw.parallel().tween_property(cv, "rotation_degrees", 3.0 if k % 2 == 0 else -3.0, 0.06).set_delay(k * 0.06)
			Sfx.play("hechizo", -2.0, 0.9)
			await _wait(0.55)
			cv.rotation_degrees = 0.0
			cv.flip_up(0.0)
			await _wait(0.2)
			_ring(fx, pos, col.lightened(0.3), 170.0, 0.6)
			_burst(fx, pos, col.lightened(0.35), 50, 340.0, 0.9)
			Sfx.play("eclosion", -2.0, 1.1)
			_banner("¡ÉPICA!", col.lightened(0.45), r.c.name, 0.9)
			await _wait(0.6)
	_tag_chip(slot, r, 0.15)


## Presentación de la mejor carta (estilo sobres de FIFA): pantalla oscura, baja un haz de luz del color
## de la rareza, se anuncia la facción, aparece la carta boca abajo, tiembla y se voltea con un estallido.
## Al final vuelve a su lugar en la cuadrícula.
func _walkout(it: Dictionary, pos: Vector2, col: Color, rank: int) -> void:
	var r: Dictionary = it.r
	var legend := rank >= 3
	var clan_col := Data.clan_color(r.c.clan, "acc")
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.0)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_wide(dim)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.add_child(dim)
	var stage := Control.new()
	stage.position = Vector2(800, 430)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.add_child(stage)
	it.cv.modulate.a = 0.0

	# 1) haz de luz que cae del cielo
	var beam := TextureRect.new()
	var gt := GradientTexture2D.new()
	gt.fill_from = Vector2(0, 0.5)
	gt.fill_to = Vector2(1, 0.5)
	var g := Gradient.new()
	g.set_color(0, Color(col, 0.0))
	g.add_point(0.5, Color(col.lightened(0.5), 0.45))
	g.set_color(g.get_point_count() - 1, Color(col, 0.0))
	gt.gradient = g
	beam.texture = gt
	beam.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	beam.size = Vector2(200, 1000)
	beam.position = Vector2(-100, -1500)
	beam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(beam)
	var rays := Rays.new()
	rays.col = col.lightened(0.3)
	rays.power = 1.3 if legend else 0.9
	rays.modulate.a = 0.0
	stage.add_child(rays)
	Sfx.play("hechizo", 0.0, 0.7)
	var t1 := create_tween().set_parallel()
	t1.tween_property(dim, "color:a", 0.82, 0.35)
	t1.tween_property(beam, "position:y", -560.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await _wait(0.5)
	_ring(fx, stage.global_position, col.lightened(0.3), 260.0, 0.6)
	rays.create_tween().tween_property(rays, "modulate:a", 1.0, 0.5)

	# 2) se anuncia la facción
	var clan_box := VBoxContainer.new()
	clan_box.size = Vector2(800, 150)
	clan_box.position = Vector2(-400, -75)
	clan_box.alignment = BoxContainer.ALIGNMENT_CENTER
	clan_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ov := DS.overline("Facción", DS.TEXT_2, 18)
	ov.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clan_box.add_child(ov)
	var cl := DS.brand_text(Data.clan_names[r.c.clan].to_upper(), 64)
	cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cl.add_theme_color_override("font_color", clan_col.lightened(0.45))
	cl.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.04, 0.95))
	cl.add_theme_constant_override("outline_size", 14)
	clan_box.add_child(cl)
	clan_box.pivot_offset = clan_box.size / 2.0
	clan_box.scale = Vector2(1.4, 1.4)
	clan_box.modulate.a = 0.0
	stage.add_child(clan_box)
	Sfx.play("runa", 0.0, 0.8)
	var t2 := clan_box.create_tween()
	t2.tween_property(clan_box, "modulate:a", 1.0, 0.25)
	t2.parallel().tween_property(clan_box, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t2.tween_interval(0.7 if legend else 0.45)
	t2.tween_property(clan_box, "modulate:a", 0.0, 0.25)
	await _wait(1.3 if legend else 1.05)
	clan_box.queue_free()

	# 3) la carta aparece boca abajo, tiembla y se voltea
	var big := CardView.new().setup(r.c, r.fin)
	big.mouse_filter = Control.MOUSE_FILTER_IGNORE
	big.pivot_offset = Vector2(CardView.W, CardView.H) / 2.0
	big.position = -big.pivot_offset
	big.set_face_down(true)
	big.scale = Vector2(0.2, 0.2)
	stage.add_child(big)
	var t3 := big.create_tween()
	t3.tween_property(big, "scale", Vector2(1.05, 1.05), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await _wait(0.5)
	var shakes := 14 if legend else 8
	var sh := big.create_tween()
	for k in shakes:
		var a := 1.0 + k * 0.35
		sh.tween_property(big, "rotation_degrees", a if k % 2 == 0 else -a, 0.05)
	sh.tween_property(big, "rotation_degrees", 0.0, 0.05)
	await _wait(shakes * 0.05 + 0.05)
	big.flip_up(0.0)
	await _wait(0.2)
	_flash(col, 0.75 if legend else 0.45)
	_ring(fx, stage.global_position, col.lightened(0.3), 420.0 if legend else 300.0, 0.8)
	_burst(fx, stage.global_position, col.lightened(0.3), 140 if legend else 70, 600.0 if legend else 420.0, 1.4)
	Sfx.play("eclosion_alfa" if legend else "eclosion", 0.0, 1.0, 0.0)
	_banner("¡LEGENDARIA!" if legend else "¡ÉPICA!", col.lightened(0.4), r.c.name, 1.6 if legend else 1.1)
	beam.create_tween().tween_property(beam, "modulate:a", 0.0, 0.8)
	await _wait(1.9 if legend else 1.4)

	# 4) vuelve a su lugar
	var target := pos - stage.global_position - big.pivot_offset
	var back := create_tween().set_parallel()
	back.tween_property(big, "position", target, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	back.tween_property(big, "scale", Vector2(it.s, it.s), 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	back.tween_property(dim, "color:a", 0.0, 0.45)
	back.tween_property(rays, "modulate:a", 0.0, 0.3)
	await back.finished
	it.cv.set_face_down(false)
	it.cv.modulate.a = 1.0
	it.aura.visible = true
	stage.queue_free()
	dim.queue_free()
	_ring(fx, pos, col.lightened(0.3), 120.0, 0.5)


## Rótulo grande (¡ÉPICA!, ¡LEGENDARIA!) con el nombre de la carta debajo.
func _banner(t: String, col: Color, sub: String, hold: float) -> void:
	# un rótulo nuevo reemplaza al anterior (si salen dos Épicas seguidas no se montan)
	if is_instance_valid(_cur_banner):
		_cur_banner.queue_free()
	var box := VBoxContainer.new()
	_cur_banner = box
	box.size = Vector2(1600, 170)
	box.position = Vector2(0, 640)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", -6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.add_child(box)
	var big := DS.brand_text(t, 72)
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	big.add_theme_color_override("font_color", col)
	box.add_child(big)
	var sl := DS.text(sub, 28, DS.TEXT, "display", 6)
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sl)
	box.pivot_offset = box.size / 2.0
	box.scale = Vector2(0.6, 0.6)
	box.modulate.a = 0.0
	var tw := box.create_tween()
	tw.tween_property(box, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(box, "modulate:a", 1.0, 0.2)
	tw.tween_interval(hold)
	tw.tween_property(box, "modulate:a", 0.0, 0.4)
	tw.tween_callback(box.queue_free)


## Etiqueta sobre la carta revelada: NUEVA, o el oro que dio si era una copia sobrante.
## (Las Comunes sobrantes no llevan etiqueta: su oro se suma en el resumen final.)
func _tag_chip(slot: Control, r: Dictionary, delay: float) -> void:
	if slot.has_meta("tag"):
		return
	slot.set_meta("tag", true)
	if r.is_new:
		_new_chip(slot, delay)
	elif r.get("gold", 0) >= 20:
		_new_chip(slot, delay, "+%d oro" % r.gold)


func _new_chip(slot: Control, delay: float, text := "NUEVA") -> void:
	var nl: Control
	if slot.size.x < 150.0:
		# cartas chicas (tanda de 10): una estrella o el oro, pequeños, en la esquina
		if text == "NUEVA":
			nl = DS.icon("star", 26, DS.AMBER)
			nl.tooltip_text = "Nueva"
		else:
			nl = DS.text(text.replace(" oro", ""), 13, DS.AMBER_300, "body_black", 4)
		nl.position = Vector2(slot.size.x - 24, -8)
	else:
		nl = DS.chip(text, text == "NUEVA", 12)
		nl.position = Vector2(6, -10)
	nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nl.modulate.a = 0.0
	slot.add_child(nl)
	nl.create_tween().tween_property(nl, "modulate:a", 1.0, 0.3).set_delay(delay)


## Grietas que crecen desde el centro del huevo (progress 0 → 1).
class Crack extends Node2D:
	var col := Color.WHITE
	var progress := 0.0:
		set(v):
			progress = v
			queue_redraw()
	var lines := []

	func _init() -> void:
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		for i in 7:
			var a := TAU * i / 7.0 + rng.randf_range(-0.3, 0.3)
			var pts := [Vector2.from_angle(a) * 12.0]
			var p: Vector2 = pts[0]
			for j in 7:
				a += rng.randf_range(-0.5, 0.5)
				p += Vector2.from_angle(a) * rng.randf_range(16.0, 26.0)
				pts.append(p)
			lines.append(pts)

	func _draw() -> void:
		for pts in lines:
			var n := int(ceil(progress * (pts.size() - 1)))
			if n < 1:
				continue
			var seg := PackedVector2Array(pts.slice(0, n + 1))
			draw_polyline(seg, Color(col, 0.35), 9.0, true)
			draw_polyline(seg, col.lightened(0.4), 3.5, true)
			draw_polyline(seg, Color(1, 1, 1, 0.9), 1.2, true)


## Anillo de onda expansiva.
class Ring extends Node2D:
	var col := Color.WHITE
	var radius := 160.0
	var t := 0.0:
		set(v):
			t = v
			queue_redraw()

	func _draw() -> void:
		var r := 20.0 + (radius - 20.0) * t
		var a := 1.0 - t
		draw_arc(Vector2.ZERO, r, 0, TAU, 96, Color(col, 0.35 * a), 18.0 * (1.0 - t) + 2.0, true)
		draw_arc(Vector2.ZERO, r, 0, TAU, 96, Color(col.lightened(0.5), 0.9 * a), 3.0, true)


## Rayos de luz que giran.
class Rays extends Node2D:
	var col := Color(1, 0.85, 0.4)
	var power := 1.0

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var t := Time.get_ticks_msec() / 1000.0
		for i in 18:
			var a := t * 0.35 + TAU * i / 18.0
			var w := 0.035 + 0.02 * sin(t * 1.7 + i * 1.3)
			var L := 480.0 + 60.0 * sin(t + i)
			var pts := PackedVector2Array([Vector2.ZERO, Vector2.from_angle(a - w) * L, Vector2.from_angle(a + w) * L])
			var c0 := Color(col, 0.16 * power)
			var c1 := Color(col, 0.0)
			draw_polygon(pts, PackedColorArray([c0, c1, c1]))
		# halo central suave
		for k in 6:
			draw_circle(Vector2.ZERO, 40.0 + k * 26.0, Color(col, 0.035 * power))


## Aura que late alrededor de las cartas Épicas y Legendarias ya reveladas.
class Aura extends Control:
	var col := Color.WHITE

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var t := Time.get_ticks_msec() / 1000.0
		var pulse := 0.5 + 0.5 * sin(t * 3.0)
		for i in 6:
			var g := 2.0 + i * 3.0 + pulse * 2.0
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0, 0, 0, 0)
			sb.border_color = Color(col.lightened(0.2), (0.32 - i * 0.05) * (0.6 + 0.4 * pulse))
			sb.set_border_width_all(3)
			sb.set_corner_radius_all(int(12 + g))
			draw_style_box(sb, Rect2(-Vector2(g, g), size + Vector2(g, g) * 2.0))
