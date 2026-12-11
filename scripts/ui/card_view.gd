## Dibuja una carta completa (tamaño base 320x460) a partir de su diccionario de datos.
## Uso: var cv := CardView.new(); cv.setup(Data.card("lobo")); add_child(cv); cv.scale = Vector2(.5, .5)
class_name CardView
extends Control

const W := 320.0
const H := 460.0
const FOIL_SHADER := preload("res://shaders/foil.gdshader")
const MARCO := preload("res://assets/ui/marco.jpg")
const REVERSO := preload("res://assets/ui/reverso.jpg")

signal pressed(card_view: CardView)

var card: Dictionary = {}
var face_down := false
var finish = null              ## null, "brillante", "full", "alfa"
var count := 0                 ## copias (colección); 0 = no mostrar
var dim := false               ## carta no poseída
var _back: TextureRect
var _hover := false


func setup(c: Dictionary, fin = null) -> CardView:
	card = c
	finish = fin
	custom_minimum_size = Vector2(W, H)
	size = Vector2(W, H)
	pivot_offset = Vector2(W, H) / 2
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	return self


func _build() -> void:
	for ch in get_children():
		ch.queue_free()
	var clan: String = card.clan
	var dark := Data.clan_color(clan, "dark")
	var mid := Data.clan_color(clan, "mid")
	var acc := Data.clan_color(clan, "acc")
	var rar_col: Color = Data.RARITY_COLORS[card.rar]

	# Fondo con degradado de la facción
	var bg := Panel.new()
	bg.position = Vector2(14, 14)
	bg.size = Vector2(W - 28, H - 28)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(card.get("_css0", Data.palette[clan].css[0]))
	sb.border_color = mid
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	bg.add_theme_stylebox_override("panel", sb)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	# Barra de título
	var title := _box(Vector2(26, 26), Vector2(W - 52, 40), mid.darkened(0.25), acc.darkened(0.2))
	add_child(title)
	var name_l := _label(card.name, 19, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	name_l.position = Vector2(60, 26)
	name_l.size = Vector2(W - 120, 40)
	name_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(name_l)

	# Coste
	var cost_c := _box(Vector2(30, 31), Vector2(30, 30), Color("1b6fd1"), Color("bfe6ff"), 15)
	add_child(cost_c)
	var cost_l := _label(str(1 if card.type == "monstruo" else card.cost), 17, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	cost_l.position = Vector2(30, 31)
	cost_l.size = Vector2(30, 30)
	cost_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(cost_l)
	# Gema de rareza
	add_child(_box(Vector2(W - 58, 35), Vector2(22, 22), rar_col, rar_col.lightened(0.5), 4))

	# Ilustración
	var art := TextureRect.new()
	art.texture = Data.art(card.id)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.position = Vector2(28, 72)
	art.size = Vector2(W - 56, 205)
	art.clip_contents = true
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if finish == "brillante" or finish == "alfa" or card.rar in ["E", "L"]:
		var m := ShaderMaterial.new()
		m.shader = FOIL_SHADER
		m.set_shader_parameter("strength", 0.55 if finish else 0.3)
		art.material = m
	add_child(art)

	# Línea de tipo
	var type_l := _label("%s %s · %s" % [Data.type_names[card.type], Data.rarity_names[card.rar], Data.clan_names[clan]], 12, acc.lightened(0.3), HORIZONTAL_ALIGNMENT_CENTER)
	type_l.position = Vector2(28, 279)
	type_l.size = Vector2(W - 56, 20)
	add_child(type_l)

	var y := 302.0
	if card.type == "monstruo":
		for i in 3:
			var f: Array = card.forms[i]
			var row := _box(Vector2(30, y), Vector2(W - 60, 24), mid.darkened(0.45 - i * 0.1), mid, 6)
			add_child(row)
			var fl := _label(Data.FORM_NAMES[i], 13, acc.lightened(0.2))
			fl.position = Vector2(40, y + 2)
			add_child(fl)
			var st := _label("%d / %d" % [f[0], f[1]], 15, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
			st.position = Vector2(110, y + 1)
			st.size = Vector2(100, 22)
			add_child(st)
			var tl := _label("%d turno%s" % [i + 1, "" if i == 0 else "s"], 11, Color(1, 1, 1, 0.6), HORIZONTAL_ALIGNMENT_RIGHT)
			tl.position = Vector2(W - 140, y + 4)
			tl.size = Vector2(98, 18)
			add_child(tl)
			y += 27
	# Texto de reglas
	var tb := _box(Vector2(30, y + 2), Vector2(W - 60, H - y - 36), dark.lerp(Color.BLACK, 0.3), mid.darkened(0.2), 6)
	add_child(tb)
	var txt := _label(card.text if card.text != "" else "Sin habilidad especial.", 13, Color(1, 1, 1, 0.92), HORIZONTAL_ALIGNMENT_CENTER)
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	txt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	txt.position = Vector2(38, y + 4)
	txt.size = Vector2(W - 76, H - y - 40)
	add_child(txt)

	# Marco ornamental (imagen generada) como NinePatch
	var frame := NinePatchRect.new()
	frame.texture = MARCO
	frame.patch_margin_left = 84
	frame.patch_margin_right = 84
	frame.patch_margin_top = 98
	frame.patch_margin_bottom = 98
	frame.draw_center = false
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# El NinePatch se dibuja a 1/5 de escala para que el borde quede fino (~17 px)
	frame.size = Vector2(W, H) * 5.0
	frame.scale = Vector2(0.2, 0.2)
	add_child(frame)

	if count > 0:
		var cnt := _label("x%d" % count, 18, Color("ffd27a"), HORIZONTAL_ALIGNMENT_CENTER)
		cnt.position = Vector2(W / 2 - 30, H - 30)
		cnt.size = Vector2(60, 24)
		add_child(cnt)

	_back = TextureRect.new()
	_back.texture = REVERSO
	_back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_back.stretch_mode = TextureRect.STRETCH_SCALE
	_back.size = Vector2(W, H)
	_back.visible = face_down
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_back)
	modulate = Color(0.35, 0.35, 0.4) if dim else Color.WHITE


func set_face_down(v: bool) -> void:
	face_down = v
	if _back:
		_back.visible = v


## Voltea la carta con una animación (de reverso a frente).
func flip_up(delay := 0.0) -> void:
	var tw := create_tween()
	tw.tween_interval(delay)
	tw.tween_property(self, "scale:x", 0.0, 0.18).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func(): set_face_down(false))
	tw.tween_property(self, "scale:x", scale.y, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		pressed.emit(self)
		accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_ENTER:
		_hover = true
		queue_redraw()
	elif what == NOTIFICATION_MOUSE_EXIT:
		_hover = false
		queue_redraw()


func _draw() -> void:
	if _hover:
		draw_rect(Rect2(Vector2(4, 4), size - Vector2(8, 8)), Color(1, 0.85, 0.4, 0.9), false, 4.0)


func _box(pos: Vector2, sz: Vector2, fill: Color, border: Color, radius := 8) -> Panel:
	var p := Panel.new()
	p.position = pos
	p.size = sz
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _label(t: String, sz: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 3)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
