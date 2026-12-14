## Design system de ECLOSIÓN: "Nácar del Nido".
## Tokens (colores, tipografías, radios, tiempos), íconos vectoriales y componentes animados.
## Úsalo así:  DS.btn("Jugar", "primary", "swords")  ·  DS.glass()  ·  DS.chip("Volcán", true)
## La guía visual completa está en docs/DISENO.md.
class_name DS
extends RefCounted

# ------------------------------------------------------------------ colores
## Base: tinta índigo (fondos y superficies, de más oscuro a más claro)
const INK_900 := Color("07060d")
const INK_800 := Color("0f0b1c")
const INK_700 := Color("181233")
const INK_600 := Color("241c48")
const INK_500 := Color("342a63")
const LINE := Color("4a3d82")
## Ámbar de eclosión: la acción principal (una por pantalla)
const AMBER_100 := Color("fff4d6")
const AMBER_300 := Color("ffd27a")
const AMBER := Color("ffb547")
const AMBER_700 := Color("d9771a")
const AMBER_900 := Color("2b1503")
## Nácar: lo premium y lo raro (borde iridiscente)
const PEARL := Color("f3e9ff")
const NACRE_PINK := Color("f9c6e0")
const NACRE_CYAN := Color("a8ecf6")
const NACRE_LILAC := Color("c9b6ff")
## Estados y recursos
const MANA := Color("4fe3ff")
const LIFE := Color("3ee08f")
const DANGER := Color("ff4d5e")
const INFO := Color("9b8cff")
const GEM := Color("5ef0ff")
const GOLD_COIN := Color("ffc94a")
## Texto
const TEXT := Color("f6f0e6")
const TEXT_2 := Color("c2b8d6")
const TEXT_3 := Color("8a80a6")

# ------------------------------------------------------------------ medidas y tiempos
const R_SM := 8.0
const R_MD := 14.0
const R_LG := 22.0
const R_PILL := 999.0
const T_FAST := 0.12
const T_MED := 0.25
const T_SLOW := 0.5

const SURFACE_SHADER := preload("res://shaders/ds_surface.gdshader")
const TEXT_SHADER := preload("res://shaders/ds_text.gdshader")

## Modo táctil (teléfonos, tabletas o pantallas táctiles): botones más altos y textos chicos agrandados,
## para que se puedan tocar con el dedo y leer a distancia de teléfono.
static var touch: bool = OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
const TOUCH_MIN_H := 56.0     ## alto mínimo de botón en modo táctil
const TOUCH_MIN_CHIP_H := 46.0
const TOUCH_MIN_FONT := 16    ## ningún texto por debajo de esto en modo táctil

static var _fonts := {}
static var _icons := {}
static var _theme: Theme


# ------------------------------------------------------------------ tipografías
## kind: "brand" (logotipo), "display" (títulos), "body", "body_bold", "body_black"
static func font(kind := "body") -> Font:
	if _fonts.has(kind):
		return _fonts[kind]
	var f: Font
	match kind:
		"brand":
			f = load("res://assets/fonts/CinzelDecorative-Bold.ttf")
		"display":
			var v := FontVariation.new()
			v.base_font = load("res://assets/fonts/Cinzel.ttf")
			v.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700}
			f = v
		"body_bold":
			f = load("res://assets/fonts/AlegreyaSans-Bold.ttf")
		"body_black":
			f = load("res://assets/fonts/AlegreyaSans-ExtraBold.ttf")
		_:
			f = load("res://assets/fonts/AlegreyaSans-Medium.ttf")
	if kind.begins_with("body"):
		# Alegreya Sans trae espacios muy angostos: a tamaño chico «Ir a Batalla» se leía «Ira Batalla»
		var sv := FontVariation.new()
		sv.base_font = f
		sv.spacing_space = 2
		f = sv
	_fonts[kind] = f
	return f


## Tema global: fuente, textos, barras de desplazamiento, campos, deslizadores, menús y ayudas.
static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = font("body")
	t.default_font_size = 20
	t.set_color("font_color", "Label", TEXT)
	t.set_color("font_outline_color", "Label", Color(0, 0, 0, 0.6))
	# ayudas emergentes
	var tip := flat(Color(INK_800, 0.97), LINE, R_SM)
	tip.content_margin_left = 12
	tip.content_margin_right = 12
	tip.content_margin_top = 8
	tip.content_margin_bottom = 8
	t.set_stylebox("panel", "TooltipPanel", tip)
	t.set_color("font_color", "TooltipLabel", TEXT)
	t.set_font_size("font_size", "TooltipLabel", 16)
	# barras de desplazamiento finas
	for sb in ["VScrollBar", "HScrollBar"]:
		var track := flat(Color(1, 1, 1, 0.04), Color(0, 0, 0, 0), R_PILL)
		var grab := flat(Color(AMBER, 0.45), Color(0, 0, 0, 0), R_PILL)
		var grab_h := flat(Color(AMBER, 0.8), Color(0, 0, 0, 0), R_PILL)
		for s in [track, grab, grab_h]:
			s.content_margin_left = 3
			s.content_margin_right = 3
			s.content_margin_top = 3
			s.content_margin_bottom = 3
		t.set_stylebox("scroll", sb, track)
		t.set_stylebox("grabber", sb, grab)
		t.set_stylebox("grabber_highlight", sb, grab_h)
		t.set_stylebox("grabber_pressed", sb, grab_h)
	# campos de texto
	var le := flat(Color(INK_900, 0.7), LINE, R_MD)
	le.content_margin_left = 16
	le.content_margin_right = 16
	le.content_margin_top = 10
	le.content_margin_bottom = 10
	var le_f := le.duplicate()
	le_f.border_color = AMBER
	le_f.set_border_width_all(2)
	t.set_stylebox("normal", "LineEdit", le)
	t.set_stylebox("focus", "LineEdit", le_f)
	t.set_color("font_color", "LineEdit", TEXT)
	t.set_color("font_placeholder_color", "LineEdit", TEXT_3)
	t.set_color("caret_color", "LineEdit", AMBER)
	t.set_color("selection_color", "LineEdit", Color(AMBER, 0.35))
	# deslizadores
	var sl := flat(Color(1, 1, 1, 0.1), Color(0, 0, 0, 0), R_PILL)
	sl.content_margin_top = 3
	sl.content_margin_bottom = 3
	var sl_f := flat(AMBER, Color(0, 0, 0, 0), R_PILL)
	sl_f.content_margin_top = 3
	sl_f.content_margin_bottom = 3
	t.set_stylebox("slider", "HSlider", sl)
	t.set_stylebox("grabber_area", "HSlider", sl_f)
	t.set_stylebox("grabber_area_highlight", "HSlider", sl_f)
	t.set_icon("grabber", "HSlider", icon_tex("dot", 20, AMBER_100))
	t.set_icon("grabber_highlight", "HSlider", icon_tex("dot", 22, Color.WHITE))
	# menús desplegables
	var pm := flat(Color(INK_800, 0.98), LINE, R_MD)
	pm.content_margin_left = 8
	pm.content_margin_right = 8
	pm.content_margin_top = 8
	pm.content_margin_bottom = 8
	t.set_stylebox("panel", "PopupMenu", pm)
	t.set_stylebox("hover", "PopupMenu", flat(Color(AMBER, 0.18), Color(0, 0, 0, 0), R_SM))
	t.set_color("font_color", "PopupMenu", TEXT)
	t.set_color("font_hover_color", "PopupMenu", AMBER_100)
	t.set_font_size("font_size", "PopupMenu", 18)
	_theme = t
	return t


## StyleBox plano (para cosas que no necesitan el shader).
static func flat(fill: Color, border: Color, radius := R_MD, bw := 1) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.set_border_width_all(bw if border.a > 0 else 0)
	sb.set_corner_radius_all(int(minf(radius, 200)))
	sb.anti_aliasing = true
	return sb


# ------------------------------------------------------------------ íconos (SVG de 24x24, trazo blanco)
const ICONS := {
	"home": "<path d='M3 11l9-7 9 7'/><path d='M5 10v10h5v-6h4v6h5V10'/>",
	"swords": "<path d='M14.5 17.5L3 6V3h3l11.5 11.5'/><path d='M13 19l6-6'/><path d='M16 16l4 4'/><path d='M19 21l2-2'/><path d='M9.5 17.5L21 6V3h-3L6.5 14.5'/><path d='M11 19l-6-6'/><path d='M8 16l-4 4'/><path d='M5 21l-2-2'/>",
	"egg": "<path d='M12 2.5c-4 0-7 6.3-7 11a7 7 0 0 0 14 0c0-4.7-3-11-7-11z'/><path d='M8.5 12.5l2 2 2-3 2 2.5'/>",
	"cards": "<rect x='3' y='7' width='12' height='15' rx='2'/><path d='M8 3h11a2 2 0 0 1 2 2v13'/>",
	"layers": "<path d='M12 2l10 5-10 5L2 7z'/><path d='M2 12l10 5 10-5'/><path d='M2 17l10 5 10-5'/>",
	"gem": "<path d='M6 3h12l4 6-10 12L2 9z'/><path d='M2 9h20'/><path d='M12 21L8 9l4-6 4 6z'/>",
	"coin": "<circle cx='12' cy='12' r='9'/><path d='M12 7l2.5 5-2.5 5-2.5-5z'/>",
	"sliders": "<path d='M4 21v-7'/><path d='M4 10V3'/><path d='M12 21v-9'/><path d='M12 8V3'/><path d='M20 21v-5'/><path d='M20 12V3'/><path d='M1 14h6'/><path d='M9 8h6'/><path d='M17 16h6'/>",
	"sound": "<path d='M11 5L6 9H2v6h4l5 4z'/><path d='M15.5 8.5a5 5 0 0 1 0 7'/><path d='M19 5a10 10 0 0 1 0 14'/>",
	"plus": "<path d='M12 5v14'/><path d='M5 12h14'/>",
	"back": "<path d='M15 18l-6-6 6-6'/>",
	"next": "<path d='M5 12h14'/><path d='M13 6l6 6-6 6'/>",
	"close": "<path d='M18 6L6 18'/><path d='M6 6l12 12'/>",
	"check": "<path d='M20 6L9 17l-5-5'/>",
	"star": "<path d='M12 2l3.1 6.3 6.9 1-5 4.9 1.2 6.8L12 17.8 5.8 21l1.2-6.8-5-4.9 6.9-1z'/>",
	"flame": "<path d='M8.5 14.5A2.5 2.5 0 0 0 11 12c0-1.4-.5-2-1-3-1.1-2.1-.2-4 2-6 .5 2.5 2 4.9 4 6.5 2 1.6 3 3.5 3 5.5a7 7 0 1 1-14 0c0-1.2.4-2.3 1-3.2.3 1.6 1.4 2.7 2.5 2.7z'/>",
	"user": "<circle cx='12' cy='8' r='4'/><path d='M4 21a8 8 0 0 1 16 0'/>",
	"logout": "<path d='M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4'/><path d='M16 17l5-5-5-5'/><path d='M21 12H9'/>",
	"mail": "<rect x='2' y='4' width='20' height='16' rx='2'/><path d='M22 6l-10 7L2 6'/>",
	"lock": "<rect x='4' y='11' width='16' height='10' rx='2'/><path d='M8 11V7a4 4 0 0 1 8 0v4'/>",
	"list": "<path d='M8 6h13'/><path d='M8 12h13'/><path d='M8 18h13'/><path d='M3 6h.01'/><path d='M3 12h.01'/><path d='M3 18h.01'/>",
	"cloud": "<path d='M17.5 19H9a7 7 0 1 1 6.7-9h1.8a4.5 4.5 0 1 1 0 9z'/>",
	"shield": "<path d='M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z'/>",
	"dot": "<circle cx='12' cy='12' r='9' fill='white'/>",
	"trash": "<path d='M3 6h18'/><path d='M8 6V4h8v2'/><path d='M19 6l-1 14H6L5 6'/>",
	"copy": "<rect x='9' y='9' width='12' height='12' rx='2'/><path d='M5 15H4a1 1 0 0 1-1-1V4a1 1 0 0 1 1-1h10a1 1 0 0 1 1 1v1'/>",
	"wand": "<path d='M15 4V2'/><path d='M15 16v-2'/><path d='M8 9h2'/><path d='M20 9h2'/><path d='M17.8 11.8L19 13'/><path d='M15 9h.01'/><path d='M17.8 6.2L19 5'/><path d='M3 21l9-9'/><path d='M12.2 6.2L11 5'/>",
}


## Textura de un ícono a px de tamaño (se dibuja al doble para que se vea nítido).
static func icon_tex(name: String, px := 24, col := Color.WHITE) -> Texture2D:
	var k := "%s|%d|%s" % [name, px, col.to_html()]
	if _icons.has(k):
		return _icons[k]
	var body: String = ICONS.get(name, ICONS.dot)
	var hexc := "#" + col.to_html(false)
	var svg := "<svg xmlns='http://www.w3.org/2000/svg' width='24' height='24' viewBox='0 0 24 24' fill='none' stroke='%s' stroke-width='2' stroke-linecap='round' stroke-linejoin='round'>%s</svg>" % [hexc, body.replace("fill='white'", "fill='%s'" % hexc)]
	var img := Image.new()
	img.load_svg_from_string(svg, px * 2 / 24.0)
	var tex := ImageTexture.create_from_image(img)
	tex.set_size_override(Vector2i(px, px))
	_icons[k] = tex
	return tex


static func icon(name: String, px := 24, col := Color.WHITE) -> TextureRect:
	var r := TextureRect.new()
	r.texture = icon_tex(name, px, col)
	r.custom_minimum_size = Vector2(px, px)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


# ------------------------------------------------------------------ textos
static func text(t: String, size := 20, col := TEXT, kind := "body", outline := 0) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", font(kind))
	if touch:
		size = maxi(size, TOUCH_MIN_FONT)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if outline > 0:
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
		l.add_theme_constant_override("outline_size", outline)
	else:
		l.add_theme_constant_override("outline_size", 0)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Título con degradado de ámbar y destello (marca).
static func brand_text(t: String, size := 64, kind := "brand") -> Label:
	var l := text(t, size, Color.WHITE, kind, maxi(4, size / 9))
	l.add_theme_color_override("font_outline_color", Color(0.12, 0.05, 0.0, 0.9))
	var m := ShaderMaterial.new()
	m.shader = TEXT_SHADER
	l.material = m
	l.resized.connect(func():
		m.set_shader_parameter("y0", l.size.y * 0.18)
		m.set_shader_parameter("h", l.size.y * 0.62)
		m.set_shader_parameter("w", maxf(l.size.x, 1.0)))
	return l


## Etiqueta pequeña en mayúsculas espaciadas (encabezados de sección).
static func overline(t: String, col := AMBER_300, size := 14) -> Label:
	var l := text(t.to_upper(), size, col, "body_bold")
	l.add_theme_constant_override("outline_size", 0)
	return l


# ------------------------------------------------------------------ superficie con shader
## Fondo dibujado con ds_surface.gdshader detrás de un control. Se ajusta solo al tamaño del dueño.
class Surface extends ColorRect:
	var mat: ShaderMaterial
	var pad := 18.0

	func _init(style: Dictionary) -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		show_behind_parent = true
		color = Color.WHITE
		mat = ShaderMaterial.new()
		mat.shader = DS.SURFACE_SHADER
		material = mat
		apply(style)

	func apply(style: Dictionary) -> void:
		for k in style:
			mat.set_shader_parameter(k, style[k])
		pad = float(style.get("pad", pad))
		mat.set_shader_parameter("pad", pad)

	func fit(sz: Vector2) -> void:
		position = Vector2(-pad, -pad)
		size = sz + Vector2(pad * 2.0, pad * 2.0)
		mat.set_shader_parameter("size", sz)

	func set_p(k: String, v) -> void:
		mat.set_shader_parameter(k, v)


## Estilos de superficie por variante.
static func style(variant: String) -> Dictionary:
	match variant:
		"primary", "play":
			return {"fill_top": AMBER_300, "fill_bottom": AMBER_700, "border": Color(AMBER_100, 0.95), "border_w": 1.5,
				"glow_col": Color(AMBER, 0.9), "glow": 0.75 if variant == "primary" else 1.0, "nacre": 0.0, "shine": 1.0, "radius": R_MD}
		"secondary":
			return {"fill_top": Color(INK_500, 0.92), "fill_bottom": Color(INK_700, 0.95), "border": Color(PEARL, 0.85), "border_w": 1.5,
				"glow_col": Color(NACRE_LILAC, 0.6), "glow": 0.25, "nacre": 0.9, "shine": 0.6, "radius": R_MD}
		"ghost":
			return {"fill_top": Color(1, 1, 1, 0.06), "fill_bottom": Color(1, 1, 1, 0.02), "border": Color(1, 1, 1, 0.2), "border_w": 1.0,
				"glow_col": Color(PEARL, 0.4), "glow": 0.0, "nacre": 0.0, "shine": 0.3, "radius": R_MD}
		"danger":
			return {"fill_top": Color("ff7a87"), "fill_bottom": Color("b81f35"), "border": Color("ffd0d6"), "border_w": 1.5,
				"glow_col": Color(DANGER, 0.8), "glow": 0.5, "nacre": 0.0, "shine": 0.9, "radius": R_MD}
		"chip":
			return {"fill_top": Color(1, 1, 1, 0.05), "fill_bottom": Color(1, 1, 1, 0.02), "border": Color(1, 1, 1, 0.16), "border_w": 1.0,
				"glow_col": Color(AMBER, 0.6), "glow": 0.0, "nacre": 0.0, "shine": 0.2, "radius": R_PILL}
		"chip_on":
			return {"fill_top": Color(AMBER, 0.32), "fill_bottom": Color(AMBER_700, 0.22), "border": Color(AMBER_300, 0.95), "border_w": 1.5,
				"glow_col": Color(AMBER, 0.7), "glow": 0.35, "nacre": 0.0, "shine": 0.4, "radius": R_PILL}
		"glass":
			return {"fill_top": Color(INK_600, 0.82), "fill_bottom": Color(INK_800, 0.9), "border": Color(PEARL, 0.35), "border_w": 1.0,
				"glow_col": Color(0, 0, 0, 0.6), "glow": 0.6, "nacre": 0.45, "shine": 0.35, "radius": R_LG}
		"glass_flat":
			return {"fill_top": Color(INK_700, 0.78), "fill_bottom": Color(INK_800, 0.85), "border": Color(1, 1, 1, 0.1), "border_w": 1.0,
				"glow_col": Color(0, 0, 0, 0.5), "glow": 0.4, "nacre": 0.0, "shine": 0.2, "radius": R_MD}
		"tile":
			return {"fill_top": Color(INK_500, 0.7), "fill_bottom": Color(INK_700, 0.85), "border": Color(1, 1, 1, 0.14), "border_w": 1.0,
				"glow_col": Color(0, 0, 0, 0.5), "glow": 0.35, "nacre": 0.0, "shine": 0.4, "radius": R_MD}
	return style("secondary")


# ------------------------------------------------------------------ botón
## Botón del design system: superficie con shader, ícono opcional, rebote al pasar y al presionar,
## barrido de luz y chispas al hacer clic en los principales.
class Btn extends Button:
	var variant := "secondary"
	var surf: Surface
	var _hover := 0.0
	var _press := 0.0
	var _tw: Tween
	var _idle := 0.0
	var _base_glow := 0.0

	func _init(t := "", v := "secondary", icon_name := "", font_size := 20) -> void:
		text = t
		variant = v
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var empty := StyleBoxEmpty.new()
		empty.content_margin_left = 22
		empty.content_margin_right = 22
		empty.content_margin_top = 10
		empty.content_margin_bottom = 10
		if v.begins_with("chip"):
			empty.content_margin_left = 16
			empty.content_margin_right = 16
			empty.content_margin_top = 6
			empty.content_margin_bottom = 6
		for s in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
			add_theme_stylebox_override(s, empty)
		add_theme_font_override("font", DS.font("body_black" if v in ["primary", "play", "danger"] else "body_bold"))
		if DS.touch:
			font_size = maxi(font_size, DS.TOUCH_MIN_FONT + 1)
			custom_minimum_size.y = DS.TOUCH_MIN_CHIP_H if v.begins_with("chip") else DS.TOUCH_MIN_H
		add_theme_font_size_override("font_size", font_size)
		add_theme_constant_override("h_separation", 10)
		add_theme_constant_override("icon_max_width", int(font_size * 1.1))
		surf = Surface.new(DS.style(v))
		add_child(surf)
		set_variant(v)
		if icon_name != "":
			set_icon_name(icon_name)
		resized.connect(_on_resized)
		mouse_entered.connect(func(): _anim_hover(true))
		mouse_exited.connect(func(): _anim_hover(false))
		button_down.connect(func(): _anim_press(true))
		button_up.connect(func(): _anim_press(false))
		pressed.connect(_on_pressed)

	func set_variant(v: String) -> void:
		variant = v
		var st := DS.style(v)
		surf.apply(st)
		_base_glow = float(st.glow)
		var dark: bool = v in ["primary", "play"]
		var fc := DS.AMBER_900 if dark else (DS.AMBER_100 if v == "chip_on" else DS.TEXT)
		add_theme_color_override("font_color", fc)
		add_theme_color_override("font_hover_color", fc if dark else Color.WHITE)
		add_theme_color_override("font_pressed_color", fc)
		add_theme_color_override("font_hover_pressed_color", fc)
		add_theme_color_override("font_disabled_color", Color(DS.TEXT_3, 0.8))
		add_theme_color_override("icon_normal_color", fc)
		add_theme_color_override("icon_hover_color", fc if dark else Color.WHITE)
		add_theme_color_override("icon_pressed_color", fc)
		add_theme_color_override("icon_hover_pressed_color", fc)
		add_theme_color_override("icon_disabled_color", Color(DS.TEXT_3, 0.8))
		add_theme_constant_override("outline_size", 0)
		surf.set_p("disabled", 1.0 if disabled else 0.0)

	func set_icon_name(n: String) -> void:
		icon = DS.icon_tex(n, int(get_theme_font_size("font_size") * 1.1), Color.WHITE)

	func _on_resized() -> void:
		surf.fit(size)
		pivot_offset = size / 2.0

	func _notification(what: int) -> void:
		if what == NOTIFICATION_READY or what == NOTIFICATION_ENTER_TREE:
			if DS.touch:
				# también si la pantalla fijó un alto menor después de crearlo
				var mh := DS.TOUCH_MIN_CHIP_H if variant.begins_with("chip") else DS.TOUCH_MIN_H
				custom_minimum_size.y = maxf(custom_minimum_size.y, mh)
				if text == "":
					custom_minimum_size.x = maxf(custom_minimum_size.x, mh)
			_on_resized.call_deferred()

	func _process(delta: float) -> void:
		surf.set_p("disabled", 1.0 if disabled else 0.0)
		# barrido de luz periódico en las acciones principales
		if variant in ["primary", "play"] and not disabled:
			_idle += delta
			var period := 3.2 if variant == "primary" else 2.4
			var t := fmod(_idle, period)
			surf.set_p("sweep", -0.5 + t * 2.2 if t < 1.0 else -1.0)
			if variant == "play":
				surf.set_p("glow", _base_glow * (0.75 + 0.25 * sin(_idle * 3.0)) + _hover * 0.3)

	func _anim_hover(on: bool) -> void:
		if disabled:
			return
		if on:
			Sfx.play("clic", -18.0, 1.6, 0.05)
		if _tw:
			_tw.kill()
		_tw = create_tween().set_parallel()
		var s := 1.04 if on else 1.0
		if variant.begins_with("chip"):
			s = 1.03 if on else 1.0
		_tw.tween_property(self, "scale", Vector2(s, s), DS.T_MED).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_tw.tween_method(func(v): _hover = v; surf.set_p("hover", v); surf.set_p("glow", _base_glow + v * 0.35), _hover, 1.0 if on else 0.0, DS.T_MED)
		if on and not variant in ["primary", "play"]:
			_tw.tween_method(func(v): surf.set_p("sweep", v), -0.4, 1.6, 0.5)

	func _anim_press(down: bool) -> void:
		if disabled:
			return
		var tw := create_tween().set_parallel()
		var s := 0.95 if down else (1.04 if is_hovered() else 1.0)
		tw.tween_property(self, "scale", Vector2(s, s), 0.08 if down else 0.3).set_trans(Tween.TRANS_BACK if not down else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_method(func(v): _press = v; surf.set_p("press", v), _press, 1.0 if down else 0.0, 0.08)

	func _on_pressed() -> void:
		Sfx.play("clic", -6.0)
		if variant in ["primary", "play", "danger"]:
			DS.sparks(self, size / 2.0, DS.AMBER_300 if variant != "danger" else DS.DANGER, 22 if variant == "play" else 12)


## Atajos para crear botones.
static func btn(t: String, variant := "secondary", icon_name := "", font_size := 20) -> Btn:
	return Btn.new(t, variant, icon_name, font_size)


static func chip(t: String, on := false, font_size := 16, icon_name := "") -> Btn:
	return Btn.new(t, "chip_on" if on else "chip", icon_name, font_size)


## Botón redondo solo con ícono.
static func icon_btn(icon_name: String, tip := "", px := 46) -> Btn:
	var b := Btn.new("", "ghost", "", 20)
	b.icon = icon_tex(icon_name, int(px * 0.46), Color.WHITE)
	b.add_theme_constant_override("icon_max_width", int(px * 0.46))
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(px, px)
	b.tooltip_text = tip
	b.surf.apply({"radius": px / 2.0})
	var empty := StyleBoxEmpty.new()
	for s in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		b.add_theme_stylebox_override(s, empty)
	return b


# ------------------------------------------------------------------ paneles
## Panel de vidrio con borde de nácar. Sus hijos se acomodan con los márgenes dados.
## La superficie se dibuja como el estilo del propio panel (StyleBoxTexture + shader), así el contenedor
## no la mueve como a un hijo más; expand_margin deja espacio para el resplandor.
class Glass extends PanelContainer:
	var surf: SurfaceRef
	var box: StyleBoxTexture

	func _init(variant := "glass", margin := 22) -> void:
		var st := DS.style(variant)
		var pad := 18.0
		box = StyleBoxTexture.new()
		box.texture = DS.white_tex()
		box.set_expand_margin_all(pad)
		box.set_content_margin_all(margin)
		add_theme_stylebox_override("panel", box)
		var m := ShaderMaterial.new()
		m.shader = DS.SURFACE_SHADER
		material = m
		surf = SurfaceRef.new(m)
		surf.apply(st)
		surf.apply({"pad": pad})
		resized.connect(_sync_size)

	func _sync_size() -> void:
		(material as ShaderMaterial).set_shader_parameter("size", size)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_READY or what == NOTIFICATION_ENTER_TREE:
			_sync_size.call_deferred()

	## Cambia los márgenes interiores (izquierda, arriba, derecha, abajo).
	func margins(l: float, t: float, r: float, b: float) -> void:
		box.content_margin_left = l
		box.content_margin_top = t
		box.content_margin_right = r
		box.content_margin_bottom = b


## Acceso a los parámetros de la superficie de un Glass (misma interfaz que Surface).
class SurfaceRef extends RefCounted:
	var mat: ShaderMaterial

	func _init(m: ShaderMaterial) -> void:
		mat = m

	func apply(style: Dictionary) -> void:
		for k in style:
			mat.set_shader_parameter(k, style[k])

	func set_p(k: String, v) -> void:
		mat.set_shader_parameter(k, v)


static var _white: ImageTexture
static func white_tex() -> Texture2D:
	if _white == null:
		var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		_white = ImageTexture.create_from_image(img)
	return _white


static func glass(variant := "glass", margin := 22) -> Glass:
	return Glass.new(variant, margin)


## Pastilla de recurso (gemas, oro): ícono, cantidad y botón "+" opcional.
class Pill extends Glass:
	var value_l: Label
	var _shown := -1

	func _init(icon_name: String, col: Color, plus_target: Callable = Callable()) -> void:
		super._init("glass_flat", 0)
		margins(10, 6, 8 if plus_target.is_valid() else 18, 6)
		surf.apply({"radius": DS.R_PILL, "border": Color(col, 0.45)})
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(hb)
		var ic := DS.icon(icon_name, 24, col)
		hb.add_child(ic)
		value_l = DS.text("0", 22, DS.TEXT, "body_black")
		value_l.custom_minimum_size = Vector2(56, 0)
		hb.add_child(value_l)
		if plus_target.is_valid():
			var p := DS.icon_btn("plus", "Conseguir más", 30)
			p.pressed.connect(plus_target)
			hb.add_child(p)

	## Cambia la cantidad contando hacia el nuevo valor.
	func set_value(v: int) -> void:
		if _shown < 0:
			_shown = v
			value_l.text = DS.thousands(v)
			return
		var from := _shown
		_shown = v
		if from == v:
			return
		var tw := create_tween()
		tw.tween_method(func(x: float): value_l.text = DS.thousands(int(x)), float(from), float(v), 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		DS.pop(value_l, 1.2)


static func thousands(v: int) -> String:
	var s := str(absi(v))
	var out := ""
	while s.length() > 3:
		out = "." + s.right(3) + out
		s = s.left(s.length() - 3)
	return ("-" if v < 0 else "") + s + out


# ------------------------------------------------------------------ progreso
## Barra de progreso con degradado y brillo que corre.
class Bar extends Control:
	var value := 0.0
	var col_a := DS.AMBER_300
	var col_b := DS.AMBER_700
	var _shown := 0.0

	func _init(h := 10.0) -> void:
		custom_minimum_size = Vector2(80, h)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_value(v: float, animate := true) -> void:
		value = clampf(v, 0.0, 1.0)
		if not animate:
			_shown = value
			queue_redraw()
			return
		create_tween().tween_method(func(x): _shown = x; queue_redraw(), _shown, value, 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var r := size.y / 2.0
		draw_style_box(DS.flat(Color(1, 1, 1, 0.08), Color(0, 0, 0, 0), r), Rect2(Vector2.ZERO, size))
		var w := size.x * _shown
		if w < 1.0:
			return
		var sb := DS.flat(col_a, Color(0, 0, 0, 0), r)
		draw_style_box(sb, Rect2(0, 0, maxf(w, size.y), size.y))
		var t := fmod(Time.get_ticks_msec() / 1000.0, 2.4) / 2.4
		var x := -40.0 + t * (w + 80.0)
		if x < w:
			draw_rect(Rect2(clampf(x, 0, w), 1, clampf(24.0, 0, w - clampf(x, 0, w)), size.y * 0.4), Color(1, 1, 1, 0.35))
		draw_rect(Rect2(0, size.y * 0.55, maxf(w - r * 0.5, 0), size.y * 0.45), Color(col_b, 0.55))


## Anillo de progreso con número al centro.
class Ring extends Control:
	var value := 0.0
	var col := DS.AMBER
	var thickness := 8.0
	var _shown := 0.0

	func _init(px := 96.0) -> void:
		custom_minimum_size = Vector2(px, px)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_value(v: float) -> void:
		value = clampf(v, 0.0, 1.0)
		create_tween().tween_method(func(x): _shown = x; queue_redraw(), 0.0, value, 1.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	func _draw() -> void:
		var c := size / 2.0
		var r := minf(size.x, size.y) / 2.0 - thickness
		draw_arc(c, r, 0, TAU, 64, Color(1, 1, 1, 0.08), thickness, true)
		if _shown > 0.0:
			draw_arc(c, r, -PI / 2, -PI / 2 + TAU * _shown, 64, col, thickness, true)
			var end := c + Vector2.from_angle(-PI / 2 + TAU * _shown) * r
			draw_circle(end, thickness * 0.9, Color(DS.AMBER_100, 0.9))


# ------------------------------------------------------------------ emblema de marca
## El emblema de ECLOSIÓN: un huevo de nácar con una grieta de luz, rodeado por las 8 facciones
## que orbitan despacio. Late y su grieta respira.
class Emblem extends Control:
	var px := 160.0
	var t := 0.0

	func _init(p := 160.0) -> void:
		px = p
		custom_minimum_size = Vector2(p, p)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var c := size / 2.0
		var s := px / 160.0
		var beat := 1.0 + sin(t * 2.0) * 0.02
		# halo
		for i in 6:
			draw_circle(c, (72.0 - i * 7.0) * s * beat, Color(DS.AMBER, 0.025 + i * 0.012))
		# anillo rúnico con las 8 facciones
		draw_arc(c, 68 * s, 0, TAU, 96, Color(DS.PEARL, 0.25), 1.5 * s, true)
		draw_arc(c, 61 * s, 0, TAU, 96, Color(DS.AMBER_300, 0.35), 1.0 * s, true)
		var n := Data.clans.size() if Data.clans.size() > 0 else 8
		for i in n:
			var a := t * 0.25 + TAU * i / n
			var p := c + Vector2.from_angle(a) * 68 * s
			var col := Data.clan_color(Data.clans[i], "acc") if Data.clans.size() > i else DS.AMBER
			draw_circle(p, 5.5 * s, Color(col, 0.25))
			draw_circle(p, 3.2 * s, col)
		# huevo
		var pts := PackedVector2Array()
		for i in 64:
			var a := TAU * i / 64.0
			var y := sin(a)
			var x := cos(a) * (1.0 - 0.2 * y)
			pts.append(c + Vector2(x * 34, y * 46) * s * beat + Vector2(0, 2 * s))
		var cols := PackedColorArray()
		for p in pts:
			var v := clampf((p.y - (c.y - 46 * s)) / (92 * s), 0, 1)
			cols.append(DS.PEARL.lerp(Color("7d6bc4"), v).lerp(Color("3a2c6e"), v * v))
		draw_polygon(pts, cols)
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color(DS.AMBER_100, 0.85), 2.0 * s, true)
		# brillo de nácar
		draw_circle(c + Vector2(-12, -20) * s, 8 * s, Color(1, 1, 1, 0.35))
		# grieta de luz
		var g := 0.6 + 0.4 * sin(t * 3.1)
		var crack := PackedVector2Array([Vector2(-26, -4), Vector2(-12, 4), Vector2(-4, -8), Vector2(6, 6), Vector2(16, -4), Vector2(28, 2)])
		for i in crack.size():
			crack[i] = c + crack[i] * s * beat
		draw_polyline(crack, Color(DS.AMBER, 0.35 * g), 9.0 * s, true)
		draw_polyline(crack, Color(DS.AMBER_300, 0.9), 3.0 * s, true)
		draw_polyline(crack, Color(1, 1, 1, g), 1.2 * s, true)


## Logotipo completo: emblema + ECLOSIÓN + lema.
static func logo(size := 1.0, _with_tag := true) -> Control:
	## Logo oficial, recortado de la portada por tools/gen_logo.gd (assets/ui/logo.png, 630×370).
	var tr := TextureRect.new()
	tr.texture = load("res://assets/ui/logo.png")
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(630, 370) * 0.9 * size
	tr.size = tr.custom_minimum_size
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# brillo que respira, como si el huevo latiera
	var tw := tr.create_tween().set_loops()
	tw.tween_property(tr, "self_modulate", Color(1.12, 1.08, 1.0), 1.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(tr, "self_modulate", Color.WHITE, 1.6).set_trans(Tween.TRANS_SINE)
	return tr


## Marca compacta para barras: el huevo del emblema + nombre.
static func logo_small() -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 4)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var em := TextureRect.new()
	em.texture = load("res://assets/ui/logo_emblema.png")
	em.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	em.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	em.custom_minimum_size = Vector2(62, 62)
	em.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(em)
	var w := brand_text("ECLOSIÓN", 30)
	w.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hb.add_child(w)
	return hb


# ------------------------------------------------------------------ animaciones
## Entrada: aparece subiendo desde abajo (o desde "from") con un retraso.
static func enter(n: CanvasItem, delay := 0.0, from := Vector2(0, 26), dur := 0.5) -> void:
	if not is_instance_valid(n):
		return
	n.modulate.a = 0.0
	var tw := n.create_tween()
	tw.tween_interval(delay)
	if n is Control:
		var c := n as Control
		tw.tween_callback(func():
			var target := c.position
			c.position = target + from
			c.create_tween().tween_property(c, "position", target, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT))
	tw.tween_property(n, "modulate:a", 1.0, dur * 0.8)


## Entrada escalonada de varios elementos (los hijos de un contenedor, por ejemplo).
static func stagger(nodes: Array, delay := 0.0, step := 0.06, from := Vector2(0, 22)) -> void:
	var i := 0
	for n in nodes:
		if n is CanvasItem:
			# dentro de contenedores la posición la fija el contenedor: solo se anima la opacidad y la escala
			if n is Control and n.get_parent() is Container:
				pop_in(n, delay + i * step)
			else:
				enter(n, delay + i * step, from)
			i += 1


## Aparece creciendo desde 0.85 con rebote.
static func pop_in(c: Control, delay := 0.0) -> void:
	c.modulate.a = 0.0
	var tw := c.create_tween()
	tw.tween_interval(delay)
	tw.tween_callback(func():
		c.pivot_offset = c.size / 2.0
		c.scale = Vector2(0.86, 0.86))
	tw.tween_property(c, "modulate:a", 1.0, 0.25)
	tw.parallel().tween_property(c, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Pequeño salto de escala (para avisar que algo cambió).
static func pop(c: Control, amount := 1.15) -> void:
	c.pivot_offset = c.size / 2.0
	var tw := c.create_tween()
	tw.tween_property(c, "scale", Vector2(amount, amount), 0.1)
	tw.tween_property(c, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Chispas que saltan desde un punto de un control.
static func sparks(parent: Control, at: Vector2, col: Color, amount := 14) -> void:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = amount
	p.lifetime = 0.6
	p.position = at
	p.spread = 180.0
	p.initial_velocity_min = 120.0
	p.initial_velocity_max = 260.0
	p.gravity = Vector2(0, 300)
	p.scale_amount_min = 2.0
	p.scale_amount_max = 4.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = parent.size * Vector2(0.4, 0.2)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 0.95, 1))
	g.set_color(1, Color(col, 0))
	p.color_ramp = g
	p.z_index = 10
	parent.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)
