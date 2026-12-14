## Dibuja una carta completa (tamaño base 320x460) a partir de su diccionario de datos.
## Uso: var cv := CardView.new(); cv.setup(Data.card("lobo")); add_child(cv); cv.scale = Vector2(.5, .5)
class_name CardView
extends Control

const W := 320.0
const H := 460.0
const FOIL_SHADER := preload("res://shaders/foil.gdshader")
const MARCO := preload("res://assets/ui/marco.jpg")
const REVERSO := preload("res://assets/ui/reverso.jpg")
const INK_DEEP := Color(0.05, 0.045, 0.08)   ## fondo oscuro base para cajas de texto

signal pressed(card_view: CardView)

var card: Dictionary = {}
var face_down := false
var finish = null              ## null, "brillante", "full", "alfa"
var count := 0                 ## copias (colección); 0 = no mostrar
var dim := false               ## carta no poseída
var _back: TextureRect
var _hover := false
var compact := false           ## carta que se verá chica (mano, cuadrículas): letra grande y menos detalle

## Por debajo de esta escala conviene el modo compacto (la letra normal queda en menos de 8 px).
const COMPACT_BELOW := 0.75


func setup(c: Dictionary, fin = null, small := false) -> CardView:
	card = c
	finish = fin
	compact = small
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

	var fr = Marcos.for_clan(clan, Vector2(W, H))
	if fr != null:
		_build_framed(fr, mid, acc, rar_col)
	else:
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

		# Encabezado: estandarte biselado con la gema de maná y la gema de rareza (ver CardHeader)
		var head := CardHeader.new()
		head.setup(card)
		add_child(head)

		# Ilustración
		var art := TextureRect.new()
		art.texture = Data.art(card.id)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.position = Vector2(28, 76)
		art.size = Vector2(W - 56, 201)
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
				var row := _box(Vector2(30, y), Vector2(W - 60, 24), mid.lerp(INK_DEEP, 0.62 - i * 0.08), mid, 6)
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
		# siempre oscuro (algunas facciones, como Cielo, tienen colores claros y el texto blanco no se leería)
		var tb := _box(Vector2(30, y + 2), Vector2(W - 60, H - y - 36), dark.lerp(INK_DEEP, 0.78), mid.darkened(0.2), 6)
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


## Encabezado de la carta: estandarte con los colores de la facción, borde dorado biselado,
## gema de maná tallada (izquierda), gema de rareza en rombo (derecha) y el nombre con la tipografía de la marca.
class CardHeader extends Control:
	const GOLD_HI := Color("fff0bf")
	const GOLD := Color("e2b45a")
	const GOLD_LO := Color("7a5418")
	var card: Dictionary
	var mid: Color
	var dark: Color
	var acc: Color
	var rar: Color
	var name_size := 20

	func setup(c: Dictionary) -> void:
		card = c
		mid = Data.clan_color(c.clan, "mid")
		dark = Data.clan_color(c.clan, "dark")
		acc = Data.clan_color(c.clan, "acc")
		rar = Data.RARITY_COLORS[c.rar]
		position = Vector2(0, 0)
		size = Vector2(CardView.W, 84)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		# el nombre se achica hasta caber entre las dos gemas
		var f := DS.font("display")
		name_size = 21
		while name_size > 12 and f.get_string_size(c.name, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x > CardView.W - 150:
			name_size -= 1

	## Forma del estandarte: rectángulo con las puntas cortadas en diagonal.
	func _banner(x0: float, y0: float, x1: float, y1: float, cut: float) -> PackedVector2Array:
		var ym := (y0 + y1) / 2.0
		return PackedVector2Array([Vector2(x0 + cut, y0), Vector2(x1 - cut, y0), Vector2(x1, ym), Vector2(x1 - cut, y1),
			Vector2(x0 + cut, y1), Vector2(x0, ym)])

	func _grad(pts: PackedVector2Array, top: Color, bottom: Color, y0: float, y1: float) -> void:
		var cols := PackedColorArray()
		for p in pts:
			cols.append(top.lerp(bottom, clampf((p.y - y0) / (y1 - y0), 0, 1)))
		draw_polygon(pts, cols)

	func _draw() -> void:
		var W := CardView.W
		var y0 := 24.0
		var y1 := 70.0
		# sombra
		draw_colored_polygon(_banner(20, y0 + 4, W - 20, y1 + 5, 16), Color(0, 0, 0, 0.45))
		# marco dorado (dos capas: brillo arriba, oscuro abajo)
		var outer := _banner(18, y0 - 2, W - 18, y1 + 2, 17)
		_grad(outer, GOLD_HI, GOLD_LO, y0 - 2, y1 + 2)
		var inner := _banner(22, y0 + 1.5, W - 22, y1 - 1.5, 15)
		draw_colored_polygon(inner, Color(0.08, 0.05, 0.02))
		# cuerpo del estandarte con los colores de la facción
		var body := _banner(24, y0 + 3, W - 24, y1 - 3, 14)
		_grad(body, mid.lightened(0.18), dark.darkened(0.25), y0 + 3, y1 - 3)
		# franja de brillo y veta central
		var gl := _banner(30, y0 + 5, W - 30, (y0 + y1) / 2.0, 10)
		draw_colored_polygon(gl, Color(1, 1, 1, 0.08))
		draw_line(Vector2(60, y1 - 7), Vector2(W - 60, y1 - 7), Color(acc, 0.35), 1.5, true)
		draw_line(Vector2(40, y0 + 4.5), Vector2(W - 40, y0 + 4.5), Color(1, 1, 1, 0.3), 1.0, true)
		# remates dorados a los lados del nombre
		for sx in [-1.0, 1.0]:
			var cx: float = W / 2.0 + sx * (W / 2.0 - 84)
			var cy: float = y0 - 2
			draw_colored_polygon(PackedVector2Array([Vector2(cx - 6, cy), Vector2(cx, cy - 6), Vector2(cx + 6, cy), Vector2(cx, cy + 6)]), GOLD)
		var top := Vector2(W / 2.0, y0 - 3)
		draw_colored_polygon(PackedVector2Array([top + Vector2(-14, 0), top + Vector2(0, -9), top + Vector2(14, 0), top + Vector2(0, 7)]), GOLD_HI)
		draw_colored_polygon(PackedVector2Array([top + Vector2(-7, 0), top + Vector2(0, -4), top + Vector2(7, 0), top + Vector2(0, 3)]), acc)
		# nombre
		var f := DS.font("display")
		var tw := f.get_string_size(card.name, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x
		var base := Vector2(W / 2.0 - tw / 2.0, (y0 + y1) / 2.0 + name_size * 0.36)
		draw_string_outline(f, base + Vector2(0, 2), card.name, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size, 6, Color(0, 0, 0, 0.55))
		draw_string_outline(f, base, card.name, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size, 4, Color(0.1, 0.05, 0.02, 0.9))
		draw_string(f, base, card.name, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size, Color("fff6e0"))
		_mana_gem(Vector2(44, (y0 + y1) / 2.0), 25.0)
		_rarity_gem(Vector2(W - 44, (y0 + y1) / 2.0), 15.0)

	## Gema de maná: engaste dorado de 8 lados y cristal cian tallado con el coste.
	func _mana_gem(c: Vector2, r: float) -> void:
		var n := 8
		var ring := PackedVector2Array()
		var gem := PackedVector2Array()
		for i in n:
			var a := TAU * i / n + PI / 8
			ring.append(c + Vector2.from_angle(a) * r)
			gem.append(c + Vector2.from_angle(a) * (r - 5))
		draw_colored_polygon(PackedVector2Array(Array(ring).map(func(p): return p + Vector2(0, 3))), Color(0, 0, 0, 0.5))
		_grad(ring, GOLD_HI, GOLD_LO, c.y - r, c.y + r)
		# facetas: triángulos desde el centro, más claros arriba a la izquierda
		var light := Vector2(-0.6, -0.8)
		for i in n:
			var p0 := gem[i]
			var p1 := gem[(i + 1) % n]
			var nrm := ((p0 + p1) / 2.0 - c).normalized()
			var k := clampf(0.5 + 0.5 * nrm.dot(light), 0, 1)
			var col := Color("0b4f9e").lerp(Color("6fe9ff"), k)
			draw_colored_polygon(PackedVector2Array([c, p0, p1]), col)
		var table := PackedVector2Array()
		for i in n:
			table.append(c + (gem[i] - c) * 0.55)
		draw_colored_polygon(table, Color("2b9be8"))
		draw_polyline(table + PackedVector2Array([table[0]]), Color(1, 1, 1, 0.35), 1.0, true)
		draw_circle(c + Vector2(-7, -8), 3.0, Color(1, 1, 1, 0.75))
		var cost := str(card.cost)
		var f := DS.font("body_black")
		var fs := 26
		var w := f.get_string_size(cost, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var base := c + Vector2(-w / 2.0, fs * 0.36)
		draw_string_outline(f, base, cost, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0.02, 0.1, 0.25, 0.95))
		draw_string(f, base, cost, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)

	## Gema de rareza: rombo tallado en el color de la rareza, con engaste dorado.
	func _rarity_gem(c: Vector2, r: float) -> void:
		var outer := PackedVector2Array([c + Vector2(0, -r - 4), c + Vector2(r + 3, 0), c + Vector2(0, r + 4), c + Vector2(-r - 3, 0)])
		draw_colored_polygon(PackedVector2Array(Array(outer).map(func(p): return p + Vector2(0, 3))), Color(0, 0, 0, 0.5))
		_grad(outer, GOLD_HI, GOLD_LO, c.y - r, c.y + r)
		var g := [c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]
		var shades := [rar.lightened(0.55), rar.lightened(0.1), rar.darkened(0.4), rar.lightened(0.25)]
		for i in 4:
			draw_colored_polygon(PackedVector2Array([c, g[i], g[(i + 1) % 4]]), shades[i])
		var t := PackedVector2Array([c + Vector2(0, -r * 0.45), c + Vector2(r * 0.45, 0), c + Vector2(0, r * 0.45), c + Vector2(-r * 0.45, 0)])
		draw_colored_polygon(t, rar.lightened(0.3))
		draw_circle(c + Vector2(-3, -5), 2.0, Color(1, 1, 1, 0.85))


## Carta con el marco ilustrado de su facción (ver Marcos): arte detrás del marco, estadísticas sobre
## el borde inferior del arte, nombre en el estandarte, gemas de coste y rareza, y texto en la losa.
func _build_framed(fr: Dictionary, mid: Color, acc: Color, rar_col: Color) -> void:
	var art_r: Rect2 = fr.art
	# fondo oscuro de la carta (se ve por los huecos del marco)
	var base := _box(art_r.position, art_r.size, INK_DEEP, Color(0, 0, 0, 0), 4)
	add_child(base)
	var art := TextureRect.new()
	art.texture = Data.art(card.id)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.position = art_r.position - Vector2(3, 3)
	art.size = art_r.size + Vector2(6, 6)
	art.clip_contents = true
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if finish == "brillante" or finish == "alfa" or card.rar in ["E", "L"]:
		var m := ShaderMaterial.new()
		m.shader = FOIL_SHADER
		m.set_shader_parameter("strength", 0.55 if finish else 0.3)
		art.material = m
	add_child(art)

	var frame := TextureRect.new()
	frame.texture = fr.tex
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	frame.size = Vector2(W, H)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)

	# estadísticas de las 3 formas, en una franja sobre el borde inferior del arte
	if card.type == "monstruo":
		var strip_h := 54.0 if compact else 30.0
		var strip := HBoxContainer.new()
		strip.add_theme_constant_override("separation", 4)
		strip.alignment = BoxContainer.ALIGNMENT_CENTER
		strip.position = Vector2(art_r.position.x + 8, art_r.end.y - strip_h - 8)
		strip.size = Vector2(art_r.size.x - 16, strip_h)
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(strip)
		for i in 3:
			var f: Array = card.forms[i]
			var pill := PanelContainer.new()
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(INK_DEEP, 0.82)
			sb.border_color = Color(mid.lightened(0.25), 0.9)
			sb.set_border_width_all(1)
			sb.set_corner_radius_all(8)
			sb.content_margin_left = 6
			sb.content_margin_right = 6
			pill.add_theme_stylebox_override("panel", sb)
			pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var hb := HBoxContainer.new()
			hb.alignment = BoxContainer.ALIGNMENT_CENTER
			hb.add_theme_constant_override("separation", 4)
			if not compact:
				hb.add_child(_label(Data.FORM_NAMES[i], 10, acc.lightened(0.35)))
			# en compacto solo los números, grandes (el orden ya dice Cría · Adulto · Alfa)
			# el Alfa se muestra con su premio por esperar (GameConfig.ALFA_ATK/ALFA_HP), igual que nace en la mesa
			var fa: int = f[0] + (GameConfig.ALFA_ATK if i == 2 else 0)
			var fh: int = f[1] + (GameConfig.ALFA_HP if i == 2 else 0)
			hb.add_child(_label("%d/%d" % [fa, fh], 32 if compact else 14, Color("ffd27a") if i == 2 and (compact or GameConfig.ALFA_ATK + GameConfig.ALFA_HP > 0) else Color.WHITE))
			pill.add_child(hb)
			strip.add_child(pill)

	# texto de reglas sobre una placa translúcida para que se lea en cualquier marco
	var tr: Rect2 = fr.text
	var type_txt := "%s %s · %s" % [Data.type_names[card.type], Data.rarity_names[card.rar], Data.clan_names[card.clan]]
	var body_r := tr.grow(-4)
	if compact:
		pass   # sin línea de tipo: a tamaño chico no se leería
	elif fr.has("band"):
		var band: Rect2 = fr.band
		var tl := _fit_label(type_txt, 12, Color("fff0bf"), band.size.x - 12)
		tl.position = band.position
		tl.size = band.size
		tl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		add_child(tl)
	else:
		# sin franja propia: la línea de tipo va al pie del arte, sobre un degradado oscuro
		var low := art_r.end.y - (46.0 if card.type == "monstruo" else 8.0)
		var shade := TextureRect.new()
		var gt := GradientTexture2D.new()
		gt.fill_from = Vector2(0, 0)
		gt.fill_to = Vector2(0, 1)
		var gr := Gradient.new()
		gr.set_color(0, Color(0, 0, 0, 0))
		gr.set_color(1, Color(0, 0, 0, 0.75))
		gt.gradient = gr
		shade.texture = gt
		shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shade.position = Vector2(art_r.position.x, art_r.end.y - 80)
		shade.size = Vector2(art_r.size.x, 80)
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(shade)
		move_child(shade, art.get_index() + 1)
		var tl2 := _fit_label(type_txt, 11, Color("ffe7b0"), art_r.size.x - 16)
		tl2.position = Vector2(art_r.position.x, low - 18)
		tl2.size = Vector2(art_r.size.x, 16)
		add_child(tl2)
	var plate := _box(body_r.position, body_r.size, Color(0, 0, 0, 0.42), Color(0, 0, 0, 0), 6)
	add_child(plate)
	var txt_s: String = card.text if card.text != "" else "Sin habilidad especial."
	var f := DS.font("body")
	var fs := 34 if compact else 13
	var fs_min := 26 if compact else 9
	while fs > fs_min and f.get_multiline_string_size(txt_s, HORIZONTAL_ALIGNMENT_CENTER, body_r.size.x - 10, fs).y > body_r.size.y - 2:
		fs -= 1
	var txt := _label(txt_s, fs, Color(1, 1, 1, 0.96), HORIZONTAL_ALIGNMENT_CENTER)
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if compact:
		# si no cabe, se corta con «…»: el texto completo está en la carta ampliada
		txt.max_lines_visible = maxi(1, int((body_r.size.y - 4) / (f.get_height(fs) + 2)))
		txt.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		txt.add_theme_constant_override("outline_size", 6)
	txt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	txt.position = body_r.position + Vector2(5, 0)
	txt.size = body_r.size - Vector2(10, 0)
	txt.clip_text = true
	add_child(txt)

	var ov := FrameOverlay.new()
	ov.setup(card)
	ov.fr = fr
	ov.big = compact
	ov.size = Vector2(W, H)
	add_child(ov)


## Nombre y gemas sobre el marco ilustrado (reutiliza las gemas de CardHeader).
class FrameOverlay extends CardHeader:
	var fr: Dictionary
	var big := false   ## modo compacto: nombre más grande
	func _draw() -> void:
		var nr: Rect2 = fr.name
		if fr.plate:
			draw_style_box(_plate(), nr)
		var f := DS.font("display")
		var fs := 38 if big else 20
		while fs > (16 if big else 10) and f.get_string_size(card.name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > nr.size.x - 10:
			fs -= 1
		var tw := f.get_string_size(card.name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var base := Vector2(nr.get_center().x - tw / 2.0, nr.get_center().y + fs * 0.36)
		draw_string_outline(f, base + Vector2(0, 2), card.name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0, 0, 0, 0.6))
		draw_string_outline(f, base, card.name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0.1, 0.05, 0.02, 0.95))
		draw_string(f, base, card.name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("fff6e0"))
		var m: Vector3 = fr.mana
		_mana_gem(Vector2(m.x, m.y), 30.0 if big else clampf(m.z * 0.85, 18.0, 24.0))
		var r: Vector3 = fr.rar
		_rarity_gem(Vector2(r.x, r.y), clampf(r.z * 0.75, 9.0, 13.0))

	func _plate() -> StyleBoxFlat:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.03, 0.03, 0.06, 0.7)
		sb.set_corner_radius_all(10)
		return sb


func set_face_down(v: bool) -> void:
	face_down = v
	if _back:
		_back.visible = v


## Voltea la carta con una animación (de reverso a frente).
func flip_up(delay := 0.0) -> void:
	var tw := create_tween()
	tw.tween_interval(delay)
	tw.tween_property(self, "scale:x", 0.0, 0.18).set_trans(Tween.TRANS_SINE)
	# el ancho final se lee al voltear (no al empezar): la carta puede estar creciendo mientras tanto
	tw.tween_callback(func():
		set_face_down(false)
		create_tween().tween_property(self, "scale:x", scale.y, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))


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


## Etiqueta centrada que achica su letra hasta caber en "width".
func _fit_label(t: String, sz: int, col: Color, width: float) -> Label:
	var f := DS.font("body")
	while sz > 8 and f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > width:
		sz -= 1
	var l := _label(t, sz, col, HORIZONTAL_ALIGNMENT_CENTER)
	l.add_theme_font_override("font", f)
	return l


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
