## Tablero 3D del duelo sobre la ilustración assets/ui/tablero.png.
## La ilustración se dibuja tal cual en la pantalla (sin deformarse) sobre un plano que recibe luz y sombras;
## los huevos 3D y las cartas se colocan encima de las casillas pintadas, como en una mesa de Yu-Gi-Oh!:
## fila central = monstruos (3 columnas), fila de atrás = runas (trampas), y el mazo en su casilla.
## Se dibuja en un SubViewport a la resolución real de la pantalla y se muestra como textura detrás de la UI 2D.
## No aplica reglas: DuelScreen le pasa el estado con sync() y le avisa de ataques y golpes.
class_name Board3D
extends TextureRect

const BOARD_SHADER := preload("res://shaders/board_image.gdshader")
const ZONE_SHADER := preload("res://shaders/board_zone.gdshader")
const EGG_SHADER := preload("res://shaders/egg3d.gdshader")
const FONDO := preload("res://assets/ui/fondo.jpg")
const REVERSO := preload("res://assets/ui/reverso.jpg")

## El tablero (ilustración y casillas) viene de Boards (scripts/ui/boards.gd). Se fija antes de agregar el nodo:
##   board3d.board = Boards.pick(Store.settings.get("tablero", "azar"))
## Colocación de la ilustración en pantalla, en "alturas de pantalla" (no cambia con el ancho de la ventana):
## IMG_H = qué parte del alto ocupa; IMG_CENTER = desplazamiento de su centro respecto al centro de la pantalla.
## Las casillas se miden en píxeles sobre la imagen (IMG_SIZE).
var board: Dictionary = {}
var IMG_SIZE := Vector2(1344, 756)
var IMG_H := 0.79
var IMG_CENTER := Vector2(0.0, -0.1)
var MON_PX: Dictionary
var RUNA_PX: Dictionary
var DECK_PX: Dictionary
var BOARD_TEX: Texture2D
## Calidad reducida en teléfonos y web: sin antialiasing ni sombras, resolución 1:1 y caras de carta que
## se dibujan una vez y quedan fijas (cada una es un SubViewport).
static var low_end: bool = OS.has_feature("mobile") or OS.has_feature("web")
var ground_mat: ShaderMaterial          ## material del suelo (recibe la ilustración con los terrenos del duelo)

const CARD_ASPECT := 320.0 / 460.0
const REF_W := 1.75                     ## ancho de zona con el que se diseñaron huevos y fichas (menor = piezas más grandes)

## Diseños de huevo (assets/eggs/): textura, dónde está el huevo en la imagen y color original de sus grietas.
const EGG_STYLES := {
	"piedra": {"tex": preload("res://assets/eggs/huevo_piedra.png"), "rect": Vector4(0.226, 0.135, 0.545, 0.736), "glow": Color(1.0, 0.5, 0.12), "hue_w": 0.07, "val_min": 0.4},
	"runico": {"tex": preload("res://assets/eggs/huevo_runico.png"), "rect": Vector4(0.256, 0.128, 0.485, 0.645), "glow": Color(0.35, 0.85, 1.0), "hue_w": 0.04, "val_min": 0.68},
	"dorado": {"tex": preload("res://assets/eggs/huevo_dorado.png"), "rect": Vector4(0.22, 0.145, 0.562, 0.715), "glow": Color(0.2, 0.95, 0.95), "hue_w": 0.06, "val_min": 0.5},
}
## Diseño y tinte de cáscara por facción: [estilo, cuánto se tiñe la cáscara con el color de la facción].
const CLAN_EGG := {
	"volcan": ["piedra", 0.0], "cripta": ["piedra", 0.25], "glaciar": ["piedra", 0.3],
	"abismo": ["runico", 0.0], "pantano": ["runico", 0.6], "bosque": ["runico", 0.55],
	"dunas": ["dorado", 0.0], "cielo": ["dorado", 0.6],
}

var vp: SubViewport
var cam: Camera3D
var world: Node3D
var geo := {}            ## casilla de monstruo -> {pos: Vector3, size: Vector2} en el mundo
var runa_geo := {}       ## lado -> [{pos, size}] x5
var deck_geo := {}       ## lado -> {pos, size}
var zones := {}          ## casilla -> ShaderMaterial de la zona
var zone_labels := {}    ## casilla -> Label3D del terreno
var pieces := {}         ## casilla -> {sig, node, ...}
var piles := {}          ## lado -> {deck, deck_l, deck_n, runas, runas_n}
var _hover := -1
var _shake := 0.0
var _fov0 := 0.0


static func key(side: int, col: int) -> int:
	return side * 3 + col


func _ready() -> void:
	if board.is_empty():
		board = Boards.pick(Store.settings.get("tablero", "azar"))
	BOARD_TEX = load(board.tex)
	IMG_SIZE = board.size
	IMG_H = board.img_h
	IMG_CENTER = board.center
	MON_PX = board.mon
	RUNA_PX = board.runa
	DECK_PX = board.deck
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_DISABLED if low_end else Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.size = Vector2i(1600, 900)
	add_child(vp)
	texture = vp.get_texture()
	_build_world()
	resized.connect(_fit)
	_fit()


## La textura se renderiza a los píxeles reales de la pantalla para que se vea nítida.
func _fit() -> void:
	var s := Vector2.ONE
	if is_inside_tree():
		s = get_viewport().get_final_transform().get_scale()
	s = s.clamp(Vector2(0.5, 0.5), Vector2(1.0, 1.0) if low_end else Vector2(2.0, 2.0))
	vp.size = Vector2i(maxi(64, int(size.x * s.x)), maxi(64, int(size.y * s.y)))


# ------------------------------------------------------------------ geometría
## Punto de la ilustración (en píxeles de tablero.png) → punto del suelo 3D (y = 0) que cae justo encima.
func _img_to_world(px: Vector2) -> Vector3:
	var W := float(vp.size.x)
	var H := float(vp.size.y)
	var u := (px.x / IMG_SIZE.x - 0.5) * IMG_H * IMG_SIZE.x / IMG_SIZE.y + IMG_CENTER.x
	var v := (px.y / IMG_SIZE.y - 0.5) * IMG_H + IMG_CENTER.y
	var sp := Vector2(W / 2.0 + u * H, H / 2.0 + v * H)
	var o := cam.project_ray_origin(sp)
	var n := cam.project_ray_normal(sp)
	return o + n * (-o.y / n.y)


func _rect_to_world(r: Rect2) -> Dictionary:
	var c := r.get_center()
	var w := _img_to_world(Vector2(r.end.x, c.y)).distance_to(_img_to_world(Vector2(r.position.x, c.y)))
	var d := _img_to_world(Vector2(c.x, r.end.y)).distance_to(_img_to_world(Vector2(c.x, r.position.y)))
	return {"pos": _img_to_world(c), "size": Vector2(w, d)}


## Tamaño de carta que cabe en una zona respetando la proporción 320x460.
static func _fit_card(zone: Vector2, margin := 0.92) -> Vector2:
	var w := minf(zone.x, zone.y * CARD_ASPECT) * margin
	return Vector2(w, w / CARD_ASPECT)


# ------------------------------------------------------------------ proyección (3D → coordenadas de este control)
func to_2d(p: Vector3) -> Vector2:
	if size.x <= 0.0:
		return Vector2.ZERO
	return cam.unproject_position(p) / Vector2(vp.size) * size


func zone_rect(side: int, col: int) -> Rect2:
	var gz: Dictionary = geo[key(side, col)]
	var c: Vector3 = gz.pos
	var hx: float = gz.size.x / 2.0
	var hz: float = gz.size.y / 2.0
	var r := Rect2(to_2d(c + Vector3(-hx, 0, -hz)), Vector2.ZERO)
	for d in [Vector3(hx, 0, -hz), Vector3(-hx, 0, hz), Vector3(hx, 0, hz)]:
		r = r.expand(to_2d(c + d))
	return r


func zone_point(side: int, col: int, h := 0.6) -> Vector2:
	return to_2d(geo[key(side, col)].pos + Vector3(0, h, 0))


## Punto en pantalla de la pieza de una entidad (aunque ya haya muerto en el motor).
func ent_point(ent_id: int) -> Variant:
	for k in pieces:
		if pieces[k].id == ent_id:
			return to_2d(pieces[k].node.global_position + Vector3(0, 0.6, 0))
	return null


# ------------------------------------------------------------------ construcción de la escena
func _build_world() -> void:
	world = Node3D.new()
	vp.add_child(world)

	var env := Environment.new()
	var sky := Sky.new()
	var pano := PanoramaSkyMaterial.new()
	pano.panorama = FONDO
	pano.energy_multiplier = 0.6
	sky.sky_material = pano
	env.sky = sky
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.016, 0.014, 0.024)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.5, 0.62)
	env.ambient_light_energy = 0.5
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.0
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)

	cam = Camera3D.new()
	cam.fov = 40.0
	world.add_child(cam)
	cam.look_at_from_position(Vector3(0, 12.5, 9.5), Vector3(0, 0, 0.0))
	cam.current = true

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-62, -28, 0)
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.light_energy = 0.75
	sun.shadow_enabled = not low_end
	sun.shadow_opacity = 0.75
	sun.directional_shadow_max_distance = 40.0
	world.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-35, 150, 0)
	fill.light_color = Color(0.55, 0.75, 1.0)
	fill.light_energy = 0.3
	world.add_child(fill)

	# el suelo con la ilustración (grande: lo que queda fuera de la imagen se pinta oscuro)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(120, 120)
	ground.mesh = pm
	var gm := ShaderMaterial.new()
	gm.shader = BOARD_SHADER
	gm.set_shader_parameter("tex", BOARD_TEX)
	gm.set_shader_parameter("img_h", IMG_H)
	gm.set_shader_parameter("img_aspect", float(BOARD_TEX.get_width()) / float(BOARD_TEX.get_height()))
	gm.set_shader_parameter("img_center", IMG_CENTER)
	ground.material_override = gm
	ground_mat = gm
	world.add_child(ground)

	for side in 2:
		for col in 3:
			geo[key(side, col)] = _rect_to_world(MON_PX[side][col])
			_build_zone(side, col)
		runa_geo[side] = (RUNA_PX[side] as Array).map(func(r): return _rect_to_world(r))
		deck_geo[side] = _rect_to_world(DECK_PX[side])
		_build_piles(side)
	_build_embers()


func _build_zone(side: int, col: int) -> void:
	var gz: Dictionary = geo[key(side, col)]
	var glow := MeshInstance3D.new()
	var gm := PlaneMesh.new()
	gm.size = gz.size * 1.04
	glow.mesh = gm
	glow.position = gz.pos + Vector3(0, 0.01, 0)
	var m := ShaderMaterial.new()
	m.shader = ZONE_SHADER
	m.set_shader_parameter("aspect", gz.size.x / gz.size.y)
	m.set_shader_parameter("color", Color(0.7, 0.65, 0.55))
	m.set_shader_parameter("base", 0.35)
	glow.material_override = m
	world.add_child(glow)
	zones[key(side, col)] = m
	# nombre del terreno, en el borde que mira al centro del tablero
	var lbl := _label3d("", 30, Color(1, 1, 1, 0.6), false)
	lbl.rotation_degrees.x = -90
	var dz: float = gz.size.y / 2.0 + 0.16
	if board.get("label_in", false):
		dz = gz.size.y / 2.0 - 0.14
	lbl.position = gz.pos + Vector3(0, 0.02, -dz if side == 0 else dz)
	world.add_child(lbl)
	zone_labels[key(side, col)] = lbl


func _build_piles(side: int) -> void:
	var holder := Node3D.new()
	world.add_child(holder)
	var runas := Node3D.new()
	world.add_child(runas)
	var dg: Dictionary = deck_geo[side]
	var l := _label3d("", 34, UiKit.INK)
	var dz: float = dg.size.y / 2.0 + 0.3
	l.position = dg.pos + Vector3(0, 0.3, dz if side == 0 else -dz)
	world.add_child(l)
	piles[side] = {"deck": holder, "deck_l": l, "deck_n": -1, "runas": runas, "runas_n": -1}


func _build_embers() -> void:
	var p := CPUParticles3D.new()
	p.amount = 60
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(9.0, 0.1, 5.5)
	p.direction = Vector3.UP
	p.spread = 25.0
	p.gravity = Vector3(0.05, 0.12, 0)
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.35
	p.scale_amount_min = 0.3
	p.scale_amount_max = 0.8
	p.mesh = _spark_mesh(0.1)
	var g := Gradient.new()
	g.set_color(0, Color(0.7, 0.9, 1.0, 0.0))
	g.set_color(1, Color(0.6, 0.8, 1.0, 0.0))
	g.add_point(0.2, Color(0.8, 0.95, 1.0, 0.8))
	p.color_ramp = g
	world.add_child(p)


func _spark_mesh(s: float) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(s, s)
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	tex.gradient = g
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = tex
	q.material = m
	return q


# ------------------------------------------------------------------ materiales y textos
func _mat(albedo: Color, rough := 0.6, metal := 0.0, emis := Color.BLACK, e_en := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.roughness = rough
	m.metallic = metal
	if emis != Color.BLACK:
		m.emission_enabled = true
		m.emission = emis
		m.emission_energy_multiplier = e_en
	return m


var _gold_mat: StandardMaterial3D
func _gold() -> StandardMaterial3D:
	if _gold_mat == null:
		_gold_mat = _mat(Color(0.86, 0.66, 0.3), 0.3, 0.85, Color(0.45, 0.3, 0.08), 0.35)
	return _gold_mat


func _label3d(text: String, font_size := 48, col := Color.WHITE, billboard := true) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = font_size
	l.pixel_size = 0.0055
	l.outline_size = 12
	l.modulate = col
	l.outline_modulate = Color(0, 0, 0, 0.85)
	l.shaded = false
	l.double_sided = true
	if billboard:
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.render_priority = 10
		l.outline_render_priority = 9
	return l


# ------------------------------------------------------------------ estado
## Terrenos de las columnas (tiñen el borde de cada zona y su nombre).
func setup(terrain: Array, _my_clan: String, _bot_clan: String) -> void:
	if board.get("terrain_tiles", false):
		_paint_terrain(terrain)
	for side in 2:
		for col in 3:
			var clan: String = terrain[col]
			zones[key(side, col)].set_shader_parameter("color", Data.clan_color(clan, "acc"))
			var lbl: Label3D = zone_labels[key(side, col)]
			lbl.text = Data.clan_names[clan].to_upper()
			lbl.modulate = Color(Data.clan_color(clan, "acc").lightened(0.35), 0.85)


## Pinta sobre cada casilla de la ilustración el terreno de su columna (assets/ui/terrenos/<facción>.png),
## dejando a la vista el marco dorado de la casilla. Así el dibujo coincide con el nombre del terreno.
func _paint_terrain(terrain: Array) -> void:
	var img := BOARD_TEX.get_image()
	if img == null:
		return
	img = img.duplicate()
	if img.is_compressed():
		img.decompress()
	img.clear_mipmaps()
	img.convert(Image.FORMAT_RGBA8)
	var k := float(img.get_width()) / IMG_SIZE.x
	var tiles := {}
	for side in 2:
		for col in 3:
			var clan: String = terrain[col]
			var path := "res://assets/ui/terrenos/%s.png" % clan
			if not ResourceLoader.exists(path):
				continue
			if not tiles.has(clan):
				tiles[clan] = (load(path) as Texture2D).get_image()
			var quads: Dictionary = board.get("tile_quads", {})
			if quads.has(side):
				_paint_quad(img, tiles[clan], quads[side][col], k)
				continue
			var r: Rect2 = MON_PX[side][col]
			var inset := minf(r.size.x, r.size.y) * 0.075
			var inner := Rect2i(Rect2(r.position * k, r.size * k).grow(-inset * k))
			var t: Image = (tiles[clan] as Image).duplicate()
			if t.is_compressed():
				t.decompress()
			t.convert(Image.FORMAT_RGBA8)
			t.resize(inner.size.x, inner.size.y, Image.INTERPOLATE_BILINEAR)
			# bordes suaves para que se funda con la piedra de la casilla
			# y algo más oscuras, al tono de la mesa de piedra
			var fe := maxf(3.0, inner.size.x * 0.045)
			for y in inner.size.y:
				for x in inner.size.x:
					var c := t.get_pixel(x, y)
					c = Color(c.r * 0.78, c.g * 0.78, c.b * 0.8, c.a)
					var d := minf(minf(x, inner.size.x - 1 - x), minf(y, inner.size.y - 1 - y))
					if d < fe:
						c.a = d / fe
					t.set_pixel(x, y, c)
			img.blend_rect(t, Rect2i(Vector2i.ZERO, inner.size), inner.position)
	img.generate_mipmaps()
	ground_mat.set_shader_parameter("tex", ImageTexture.create_from_image(img))


## Pinta el terreno dentro del cuadrilátero q (esquinas en píxeles de IMG_SIZE: sup-izq, sup-der, inf-der, inf-izq),
## deformándolo para seguir la perspectiva de la casilla; los bordes se funden con la piedra.
func _paint_quad(img: Image, tile: Image, q: Array, k: float) -> void:
	var a: Vector2 = q[0] * k
	var b: Vector2 = q[1] * k
	var c: Vector2 = q[2] * k
	var d: Vector2 = q[3] * k
	var lo := Vector2(minf(minf(a.x, b.x), minf(c.x, d.x)), minf(minf(a.y, b.y), minf(c.y, d.y))).floor()
	var hi := Vector2(maxf(maxf(a.x, b.x), maxf(c.x, d.x)), maxf(maxf(a.y, b.y), maxf(c.y, d.y))).ceil()
	var t: Image = tile.duplicate()
	if t.is_compressed():
		t.decompress()
	t.convert(Image.FORMAT_RGBA8)
	var tw := int(hi.x - lo.x) + 1
	var th := int(hi.y - lo.y) + 1
	t.resize(tw, th, Image.INTERPOLATE_BILINEAR)
	var fe := 0.05   # ancho del borde suave, en fracción de la casilla
	for y in range(int(lo.y), int(hi.y) + 1):
		for x in range(int(lo.x), int(hi.x) + 1):
			if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
				continue
			var uv := _inv_bilinear(Vector2(x + 0.5, y + 0.5), a, b, c, d)
			if uv.x < 0.0 or uv.x > 1.0 or uv.y < 0.0 or uv.y > 1.0:
				continue
			var col := t.get_pixel(clampi(int(uv.x * (tw - 1)), 0, tw - 1), clampi(int(uv.y * (th - 1)), 0, th - 1))
			col = Color(col.r * 0.78, col.g * 0.78, col.b * 0.8, col.a)
			var edge := minf(minf(uv.x, 1.0 - uv.x), minf(uv.y, 1.0 - uv.y))
			if edge < fe:
				col.a *= edge / fe
			img.set_pixel(x, y, img.get_pixel(x, y).blend(col))


## Coordenadas (u, v) de p dentro del cuadrilátero a-b-c-d (fuera: valores < 0 o > 1).
static func _inv_bilinear(p: Vector2, a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> Vector2:
	var e := b - a
	var f := d - a
	var g := a - b + c - d
	var h := p - a
	var k2 := g.cross(f)
	var k1 := e.cross(f) + h.cross(g)
	var k0 := h.cross(e)
	if absf(k2) < 0.0001:
		if absf(k1) < 0.0001:
			return Vector2(-1, -1)
		var v0 := -k0 / k1
		var den0 := e.x + g.x * v0
		return Vector2((h.x - f.x * v0) / den0 if absf(den0) > 0.0001 else -1.0, v0)
	var w := k1 * k1 - 4.0 * k0 * k2
	if w < 0.0:
		return Vector2(-1, -1)
	w = sqrt(w)
	var ik2 := 0.5 / k2
	var v := (-k1 - w) * ik2
	var den := e.x + g.x * v
	var u := (h.x - f.x * v) / den if absf(den) > 0.0001 else -1.0
	if u < 0.0 or u > 1.0 or v < 0.0 or v > 1.0:
		v = (-k1 + w) * ik2
		den = e.x + g.x * v
		u = (h.x - f.x * v) / den if absf(den) > 0.0001 else -1.0
	return Vector2(u, v)


## Sincroniza las piezas con el estado del juego. marks: casilla -> 1 (objetivo/puede actuar).
func sync(g: Game, marks: Dictionary) -> void:
	for side in 2:
		var q: PlayerState = g.p[side]
		for col in 3:
			var k := key(side, col)
			var e = q.cols[col]
			var sig := ""
			if e != null:
				sig = ("egg:%d" if e.egg else "card:%d") % e.id
			var old = pieces.get(k)
			if old == null or old.sig != sig:
				var hatched: bool = old != null and e != null and old.id == e.id and old.sig.begins_with("egg") and not e.egg
				if old != null:
					_remove_piece(old, hatched)
					pieces.erase(k)
				if e != null:
					pieces[k] = _make_egg(e, side, col) if e.egg else _make_card(e, side, col, hatched)
			if e != null:
				_update_piece(pieces[k], e, g)
			# el nombre del terreno solo se ve en casillas vacías (si hay pieza, lo dice el inspector)
			zone_labels[k].visible = e == null
			zones[k].set_shader_parameter("active", 1.0 if marks.get(k, 0) > 0 else 0.0)
		_update_deck(side, q.deck.size())
		_update_runas(side, q.runas.size())


func set_hover(k: int) -> void:
	if _hover >= 0:
		zones[_hover].set_shader_parameter("hover", 0.0)
	_hover = k
	if k >= 0:
		zones[k].set_shader_parameter("hover", 1.0)


# ------------------------------------------------------------------ piezas
func _make_egg(e: Ent, side: int, col: int) -> Dictionary:
	var gz: Dictionary = geo[key(side, col)]
	var s: float = gz.size.x / REF_W
	var n := Node3D.new()
	n.position = gz.pos + Vector3(0, 0.04, 0)
	world.add_child(n)
	var body := Node3D.new()
	body.scale = Vector3.ONE * s
	if side == 1:
		# los huevos del rival, más bajos y adelantados, para no tapar su fila de runas
		body.scale *= 0.82
		body.position.z = 0.3 * s
	n.add_child(body)
	var nest := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.42
	tm.outer_radius = 0.7
	nest.mesh = tm
	nest.position.y = 0.06
	nest.scale.y = 0.6
	nest.material_override = _mat(Color(0.16, 0.13, 0.1), 0.6, 0.5)
	body.add_child(nest)
	var egg := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.6
	sm.height = 1.5
	sm.radial_segments = 48
	sm.rings = 24
	egg.mesh = sm
	egg.position.y = 0.78
	# reclinado hacia atrás para que la cámara (que mira desde arriba) vea su silueta de huevo
	egg.rotation.x = deg_to_rad(-32)
	var style: Array = CLAN_EGG.get(e.card.clan, ["piedra", 0.0])
	var st: Dictionary = EGG_STYLES[style[0]]
	var m := ShaderMaterial.new()
	m.shader = EGG_SHADER
	m.set_shader_parameter("tex", st.tex)
	m.set_shader_parameter("rect", st.rect)
	m.set_shader_parameter("glow_src", st.glow)
	m.set_shader_parameter("acc", Data.clan_color(e.card.clan, "acc"))
	m.set_shader_parameter("tint", Data.clan_color(e.card.clan, "mid"))
	m.set_shader_parameter("tint_mix", style[1])
	m.set_shader_parameter("hue_w", st.hue_w)
	m.set_shader_parameter("val_min", st.val_min)
	m.set_shader_parameter("seed", float(e.id % 17) * 3.7)
	m.set_shader_parameter("half_h", 0.75)
	m.set_shader_parameter("half_w", 0.62)
	egg.material_override = m
	body.add_child(egg)
	var halo := OmniLight3D.new()
	halo.light_color = Data.clan_color(e.card.clan, "acc")
	halo.light_energy = 0.6
	halo.omni_range = 1.8
	halo.position.y = 0.8
	body.add_child(halo)
	# tres marcas de incubación delante del huevo
	var pips: Array = []
	for i in 3:
		var pip := MeshInstance3D.new()
		var ps := SphereMesh.new()
		ps.radius = 0.08
		ps.height = 0.16
		pip.mesh = ps
		pip.position = Vector3((i - 1) * 0.28, 0.06, 1.1)
		body.add_child(pip)
		pips.append(pip)
	var shield := MeshInstance3D.new()
	var shm := SphereMesh.new()
	shm.radius = 0.92
	shm.height = 1.84
	shield.mesh = shm
	shield.position.y = 0.78
	var smat := _mat(Color(0.5, 0.85, 1.0, 0.12), 0.1, 0.0, Color(0.3, 0.6, 1.0), 0.5)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.rim_enabled = true
	smat.rim = 1.0
	shield.material_override = smat
	body.add_child(shield)
	var hp := _coin(Color("4ade80") if side == 0 else Color("ff5a5a"))
	hp.node.position = Vector3(0.85, 0.05, 0.95)
	body.add_child(hp.node)
	n.scale = Vector3.ONE * 0.01
	n.create_tween().tween_property(n, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_burst(n.position + Vector3(0, 0.4, 0), Data.clan_color(e.card.clan, "acc"), 18)
	Sfx.play("poner")
	return {"sig": "egg:%d" % e.id, "id": e.id, "node": n, "egg": egg, "mat": m, "pips": pips, "halo": halo,
		"shield": shield, "hp": hp, "acc": Data.clan_color(e.card.clan, "acc"), "t0": randf() * 6.0, "quake": 0.0,
		"shell": Data.clan_color(e.card.clan, "mid").lerp(Color(0.45, 0.42, 0.38), 0.5)}


func _make_card(e: Ent, side: int, col: int, hatched: bool) -> Dictionary:
	var gz: Dictionary = geo[key(side, col)]
	var csize := _fit_card(gz.size)
	var s: float = gz.size.x / REF_W
	var n := Node3D.new()
	n.position = gz.pos + Vector3(0, 0.05, 0)
	world.add_child(n)
	# la carta se dibuja con CardView en su propio SubViewport (al doble de resolución)
	var sv := SubViewport.new()
	sv.size = Vector2i(int(CardView.W * 2), int(CardView.H * 2))
	sv.transparent_bg = true
	sv.disable_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if low_end:
		# la cara no cambia: se deja de redibujar cuando ya se pintó
		get_tree().create_timer(0.8).timeout.connect(func():
			if is_instance_valid(sv):
				sv.render_target_update_mode = SubViewport.UPDATE_DISABLED)
	var cv := CardView.new().setup(e.card)
	cv.pivot_offset = Vector2.ZERO
	cv.scale = Vector2(2, 2)
	sv.add_child(cv)
	n.add_child(sv)
	var flip := Node3D.new()
	n.add_child(flip)
	var face := MeshInstance3D.new()
	var fq := QuadMesh.new()
	fq.size = csize
	face.mesh = fq
	face.rotation_degrees.x = -90
	face.position.y = 0.012
	var fm := StandardMaterial3D.new()
	fm.albedo_texture = sv.get_texture()
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	# sin luz: la carta se ve con sus colores reales (con luz quedaba deslavada)
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	face.material_override = fm
	flip.add_child(face)
	var back := MeshInstance3D.new()
	var bq := QuadMesh.new()
	bq.size = csize
	back.mesh = bq
	back.rotation_degrees.x = 90
	back.position.y = -0.012
	var bmat := StandardMaterial3D.new()
	bmat.albedo_texture = REVERSO
	bmat.roughness = 0.5
	back.material_override = bmat
	flip.add_child(back)
	var edge := MeshInstance3D.new()
	var eb := BoxMesh.new()
	# canto de la carta: más chico que la cara para que no asome por los bordes irregulares del marco
	eb.size = Vector3(csize.x * 0.84, 0.018, csize.y * 0.86)
	edge.mesh = eb
	edge.material_override = _mat(Color(0.08, 0.06, 0.05), 0.6)
	flip.add_child(edge)
	var frost := MeshInstance3D.new()
	var frq := QuadMesh.new()
	frq.size = csize
	frost.mesh = frq
	frost.rotation_degrees.x = -90
	frost.position.y = 0.03
	var frm := _mat(Color(0.6, 0.9, 1.0, 0.35), 0.1, 0.0, Color(0.4, 0.8, 1.0), 0.6)
	frm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	frost.material_override = frm
	flip.add_child(frost)

	var atk := _coin(Color("ff5a2a"))
	atk.node.scale = Vector3.ONE * s
	atk.node.position = Vector3(-csize.x / 2.0 + 0.05, 0.05, csize.y / 2.0 - 0.1 * s)
	n.add_child(atk.node)
	var hp := _coin(Color("4ade80") if side == 0 else Color("ff5a5a"))
	hp.node.scale = Vector3.ONE * s
	hp.node.position = Vector3(csize.x / 2.0 - 0.05, 0.05, csize.y / 2.0 - 0.1 * s)
	n.add_child(hp.node)
	var info := _label3d("", 30, UiKit.GOLD)
	info.position = Vector3(0, 0.3, csize.y / 2.0 + 0.1)
	n.add_child(info)

	# entrada: la carta cae boca abajo y se voltea
	flip.rotation.z = PI
	flip.position.y = 0.9
	var tw := n.create_tween()
	tw.tween_interval(0.25 if hatched else 0.0)
	tw.tween_property(flip, "rotation:z", 0.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(flip, "position:y", 0.0, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(Sfx.play.bind("poner", -6.0))
	return {"sig": "card:%d" % e.id, "id": e.id, "node": n, "flip": flip, "face": fm, "frost": frost,
		"atk": atk, "hp": hp, "info": info, "sv": sv, "acc": Data.clan_color(e.card.clan, "acc")}


func _coin(col: Color) -> Dictionary:
	var n := Node3D.new()
	var rim := MeshInstance3D.new()
	var rc := CylinderMesh.new()
	rc.top_radius = 0.3
	rc.bottom_radius = 0.3
	rc.height = 0.06
	rc.radial_segments = 28
	rim.mesh = rc
	rim.material_override = _gold()
	n.add_child(rim)
	var disc := MeshInstance3D.new()
	var dc := CylinderMesh.new()
	dc.top_radius = 0.25
	dc.bottom_radius = 0.25
	dc.height = 0.08
	dc.radial_segments = 28
	disc.mesh = dc
	disc.material_override = _mat(col.darkened(0.35), 0.35, 0.2, col, 0.9)
	n.add_child(disc)
	var l := _label3d("", 54, Color.WHITE)
	l.position.y = 0.12
	l.outline_size = 16
	n.add_child(l)
	return {"node": n, "label": l}


func _update_piece(pc: Dictionary, e: Ent, g: Game) -> void:
	if e.egg:
		var c: int = mini(e.counter, 3)
		pc.mat.set_shader_parameter("crack", c / 3.0)
		for i in 3:
			pc.pips[i].material_override = _mat(Color(0.1, 0.1, 0.1), 0.4, 0.0, pc.acc if i < c else Color(0.05, 0.05, 0.06), 2.0 if i < c else 0.2)
		pc.shield.visible = e.shield
		pc.hp.label.text = str(e.hp)
		return
	pc.atk.label.text = str(g.atk_of(e))
	pc.hp.label.text = str(e.hp)
	pc.info.text = Data.FORM_NAMES[e.form - 1] + (" · Congelado" if e.frozen or e.frozen_now else "")
	pc.frost.visible = e.frozen or e.frozen_now
	var dim: bool = e.owner == 0 and e.atk_done
	pc.face.albedo_color = Color(0.6, 0.6, 0.66) if dim else Color.WHITE
	pc.face.emission_energy_multiplier = 0.3 if dim else 1.0


func _remove_piece(pc: Dictionary, hatched: bool) -> void:
	var n: Node3D = pc.node
	pc.sig = "x"
	var tw := n.create_tween()
	if hatched:
		if not pc.get("hatched_fx", false):
			_burst(n.position + Vector3(0, 0.7, 0), pc.acc, 46)
			tw.tween_property(n, "scale", Vector3(1.35, 1.35, 1.35), 0.12)
		tw.tween_property(n, "scale", Vector3(0.01, 0.01, 0.01), 0.2)
	else:
		# muerte: la carta se levanta, se quiebra en esquirlas y se hunde
		_burst(n.position + Vector3(0, 0.3, 0), Color(1.0, 0.35, 0.25), 30)
		_shards(n.position + Vector3(0, 0.4, 0), pc.get("acc", Color(1, 0.5, 0.3)), 16)
		shake_camera(0.12)
		tw.tween_property(n, "position:y", n.position.y + 0.35, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(n, "rotation:z", randf_range(-0.35, 0.35), 0.1)
		tw.tween_property(n, "position:y", n.position.y - 0.3, 0.35)
		tw.parallel().tween_property(n, "scale", Vector3(0.01, 0.01, 0.01), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(n.queue_free)


## Mazo: pila de cartas boca abajo sobre su casilla pintada; su altura baja con las cartas que quedan.
func _update_deck(side: int, count: int) -> void:
	var info: Dictionary = piles[side]
	if info.deck_n == count:
		return
	info.deck_n = count
	var holder: Node3D = info.deck
	for ch in holder.get_children():
		ch.queue_free()
	info.deck_l.text = "Mazo %d" % count
	if count <= 0:
		return
	var dg: Dictionary = deck_geo[side]
	var cs := _fit_card(dg.size, 0.95)
	var h := 0.02 + count * 0.01
	var stack := MeshInstance3D.new()
	var sb := BoxMesh.new()
	sb.size = Vector3(cs.x, h, cs.y)
	stack.mesh = sb
	stack.position = dg.pos + Vector3(0, h / 2.0, 0)
	stack.material_override = _mat(Color(0.75, 0.68, 0.55), 0.8)
	holder.add_child(stack)
	holder.add_child(_card_back(dg.pos + Vector3(0, h + 0.003, 0), cs, false))


## Runas (trampas puestas): una carta boca abajo por casilla de la fila de atrás.
func _update_runas(side: int, count: int) -> void:
	var info: Dictionary = piles[side]
	if info.runas_n == count:
		return
	var before: int = info.runas_n
	info.runas_n = count
	var holder: Node3D = info.runas
	for ch in holder.get_children():
		ch.queue_free()
	var slots: Array = runa_geo[side]
	for i in mini(count, slots.size()):
		var rg: Dictionary = slots[i]
		var cb := _card_back(rg.pos + Vector3(0, 0.02, 0), _fit_card(rg.size), true)
		holder.add_child(cb)
		if i >= before:
			cb.position.y += 0.8
			cb.create_tween().tween_property(cb, "position:y", rg.pos.y + 0.02, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _card_back(pos: Vector3, csize: Vector2, glow: bool) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = csize
	m.mesh = q
	m.rotation_degrees = Vector3(-90, 0, 0)
	m.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = REVERSO
	mat.roughness = 0.5
	mat.emission_enabled = true
	mat.emission_texture = REVERSO
	mat.emission = Color(0.9, 0.45, 0.8) if glow else Color(0.25, 0.25, 0.25)
	mat.emission_energy_multiplier = 0.45 if glow else 1.0
	m.material_override = mat
	return m


# ------------------------------------------------------------------ efectos
func _burst(pos: Vector3, col: Color, amount: int) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = amount
	p.lifetime = 0.9
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.3
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 3.5
	p.gravity = Vector3(0, -4.0, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	p.mesh = _spark_mesh(0.22)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 0.9, 1))
	g.set_color(1, Color(col, 0))
	g.add_point(0.3, col.lightened(0.2))
	p.color_ramp = g
	p.position = pos
	world.add_child(p)
	p.emitting = true
	get_tree().create_timer(1.5).timeout.connect(p.queue_free)


func _find(ent_id: int) -> int:
	for k in pieces:
		if pieces[k].id == ent_id:
			return k
	return -1


## Ataque: la carta se eleva y se inclina, embiste con un rastro de luz y vuelve.
## La corrutina termina en el instante del impacto (para que el daño se muestre justo ahí).
func attack(ent_id: int, face: bool) -> void:
	var k := _find(ent_id)
	if k < 0 or not pieces[k].sig.begins_with("card"):
		return
	var pc: Dictionary = pieces[k]
	var n: Node3D = pc.node
	var side: int = k / 3
	var col: int = k % 3
	var home: Vector3 = geo[k].pos + Vector3(0, 0.05, 0)
	var foe: Vector3 = geo[key(1 - side, col)].pos
	var dir := (foe - home).normalized()
	if face:
		foe += dir * 1.4          # sigue de largo hacia el lado del rival
	var acc: Color = pc.get("acc", Color(1, 0.8, 0.4))
	var tilt := 0.45 if side == 0 else -0.45      # levanta el borde delantero (mira hacia la cámara)
	n.set_meta("busy", true)
	# carga: se eleva, retrocede un poco y se inclina hacia atrás
	var tw := n.create_tween().set_parallel()
	tw.tween_property(n, "position", home + Vector3(0, 0.9, 0) - dir * 0.35, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "rotation:x", tilt, 0.22)
	await tw.finished
	if not is_instance_valid(n):
		return
	# embestida con rastro
	Sfx.play("ataque")
	var trail := _trail(acc)
	n.add_child(trail)
	var hitp := foe - dir * 0.45 + Vector3(0, 0.35, 0)
	tw = n.create_tween().set_parallel()
	tw.tween_property(n, "position", hitp, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(n, "rotation:x", -tilt * 0.6, 0.13)
	await tw.finished
	if not is_instance_valid(n):
		return
	# impacto: la carta se aplasta contra el blanco y todo se congela un instante (da peso al golpe)
	Sfx.play("golpe", 0.0 if not face else 2.0)
	_impact(foe + Vector3(0, 0.25, 0), acc, 1.3 if face else 1.0)
	shake_camera(0.26 if face else 0.18)
	if face:
		punch_zoom(1.6, 0.35)
	var s0 := n.scale
	n.scale = s0 * Vector3(1.14, 1.0, 0.86)
	_knockback(key(1 - side, col), dir)
	trail.emitting = false
	get_tree().create_timer(0.6).timeout.connect(trail.queue_free)
	await get_tree().create_timer(0.085).timeout
	if not is_instance_valid(n):
		return
	var back := n.create_tween().set_parallel()
	back.tween_property(n, "scale", s0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	back.tween_property(n, "position", home, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).set_delay(0.04)
	back.tween_property(n, "rotation:x", 0.0, 0.4).set_delay(0.04)
	back.chain().tween_callback(func(): n.set_meta("busy", false))


## El defensor retrocede con el golpe y vuelve a su casilla.
func _knockback(k: int, dir: Vector3) -> void:
	if not pieces.has(k) or not geo.has(k):
		return
	var n: Node3D = pieces[k].node
	if not is_instance_valid(n) or n.get_meta("busy", false):
		return
	var p0: Vector3 = n.position
	var tw := n.create_tween()
	tw.tween_property(n, "position", p0 + dir * 0.28 + Vector3(0, 0.08, 0), 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.06)
	tw.tween_property(n, "position", p0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Acerca la cámara un momento (golpes fuertes y nacimientos Alfa).
func punch_zoom(deg: float, dur: float) -> void:
	if cam == null:
		return
	if _fov0 == 0.0:
		_fov0 = cam.fov
	var tw := create_tween()
	tw.tween_property(cam, "fov", _fov0 - deg, dur * 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(cam, "fov", _fov0, dur * 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Compatibilidad: embestida sin esperar.
func lunge(ent_id: int) -> void:
	attack(ent_id, false)


## Eclosión: el huevo tiembla cada vez más, las grietas arden, estalla en esquirlas y un pilar de luz.
## La corrutina termina cuando el huevo ya reventó; luego sync() pone la carta (que cae y se voltea).
func hatch_fx(ent_id: int, form: int) -> void:
	var k := _find(ent_id)
	if k < 0 or not pieces[k].has("egg"):
		return
	var pc: Dictionary = pieces[k]
	var n: Node3D = pc.node
	var egg: MeshInstance3D = pc.egg
	var acc: Color = pc.acc
	var alfa := form >= 3
	var dur := 1.25 if alfa else 0.95
	var c0: float = pc.mat.get_shader_parameter("crack")
	var halo: OmniLight3D = pc.halo
	for i in 3:
		get_tree().create_timer(dur * (0.05 + i * 0.3)).timeout.connect(func(): Sfx.play("grieta", -2.0 + i * 2.0, 0.9 + i * 0.15))
	var tw := n.create_tween()
	tw.tween_method(func(v: float):
		pc.quake = v
		pc.mat.set_shader_parameter("crack", lerpf(c0, 2.2, v))
		halo.light_energy = lerpf(0.6, 5.0, v * v), 0.0, 1.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	if not is_instance_valid(n):
		return
	if alfa:
		# el Alfa contiene el aliento: un instante quieto y brillando antes de estallar
		pc.quake = 0.35
		halo.light_energy = 7.0
		await get_tree().create_timer(0.22).timeout
		if not is_instance_valid(n):
			return
	# estallido
	Sfx.play("eclosion_alfa" if alfa else "eclosion", 0.0, 1.0, 0.0)
	pc.quake = 0.0
	egg.visible = false
	pc.shield.visible = false
	var center: Vector3 = egg.global_position
	_shards(center, _shell_color(pc), 34 if alfa else 22)
	_burst(center, acc, 60 if alfa else 40)
	_impact(center - Vector3(0, 0.5, 0), acc, 1.6 if alfa else 1.1)
	_flash(center, acc, 2.2 if alfa else 1.5)
	_pillar(n.position, acc, alfa)
	shake_camera(0.38 if alfa else 0.18)
	if alfa:
		punch_zoom(3.0, 0.7)
	halo.light_energy = 8.0
	n.create_tween().tween_property(halo, "light_energy", 0.0, 0.6)
	pc.hatched_fx = true


func _shell_color(pc: Dictionary) -> Color:
	return pc.get("shell", Color(0.5, 0.45, 0.4))


# ------------------------------------------------------------------ piezas de efectos
func _additive(col: Color, tex: Texture2D = null) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = col
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = false
	if tex:
		m.albedo_texture = tex
	return m


func _radial(stops: Array) -> GradientTexture2D:
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(stops.map(func(x): return x[0]))
	g.colors = PackedColorArray(stops.map(func(x): return x[1]))
	tex.gradient = g
	return tex


## Rastro de chispas que sigue a la carta mientras embiste.
func _trail(col: Color) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 60
	p.lifetime = 0.45
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.45, 0.05, 0.6)
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.5
	p.gravity = Vector3.ZERO
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	p.mesh = _spark_mesh(0.22)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 0.95, 1))
	g.set_color(1, Color(col, 0))
	g.add_point(0.25, col.lightened(0.3))
	p.color_ramp = g
	p.emitting = true
	return p


## Onda expansiva en el suelo y destello en el punto de impacto.
func _impact(pos: Vector3, col: Color, size := 1.0) -> void:
	_burst(pos, col.lightened(0.2), int(26 * size))
	var ring := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2.0, 2.0)
	ring.mesh = pm
	var m := _additive(Color(col.lightened(0.3), 1.0), _radial([[0.0, Color(1, 1, 1, 0)], [0.62, Color(1, 1, 1, 0)], [0.8, Color(1, 1, 1, 1)], [1.0, Color(1, 1, 1, 0)]]))
	ring.material_override = m
	ring.position = Vector3(pos.x, 0.06, pos.z)
	ring.scale = Vector3.ONE * 0.2
	world.add_child(ring)
	var tw := ring.create_tween().set_parallel()
	tw.tween_property(ring, "scale", Vector3.ONE * 1.6 * size, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.45)
	tw.chain().tween_callback(ring.queue_free)
	var light := OmniLight3D.new()
	light.light_color = col.lightened(0.3)
	light.light_energy = 6.0 * size
	light.omni_range = 3.0 * size
	light.position = pos + Vector3(0, 0.5, 0)
	world.add_child(light)
	var lt := light.create_tween()
	lt.tween_property(light, "light_energy", 0.0, 0.35)
	lt.tween_callback(light.queue_free)


## Esfera de luz que se expande y se apaga.
func _flash(pos: Vector3, col: Color, size: float) -> void:
	var f := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	f.mesh = sm
	var m := _additive(Color(col.lightened(0.5), 0.9))
	f.material_override = m
	f.position = pos
	f.scale = Vector3.ONE * 0.4
	world.add_child(f)
	var tw := f.create_tween().set_parallel()
	tw.tween_property(f, "scale", Vector3.ONE * size, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.4)
	tw.chain().tween_callback(f.queue_free)


## Pilar de luz que sube desde el nido (más alto y duradero para un Alfa).
func _pillar(pos: Vector3, col: Color, big: bool) -> void:
	var p := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.55
	cm.bottom_radius = 0.75
	cm.height = 6.0
	cm.cap_top = false
	cm.cap_bottom = false
	p.mesh = cm
	var tex := GradientTexture2D.new()
	tex.fill_from = Vector2(0, 1)
	tex.fill_to = Vector2(0, 0)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.15, Color(1, 1, 1, 0.9))
	tex.gradient = g
	var m := _additive(Color(col.lightened(0.35), 0.85), tex)
	p.material_override = m
	p.position = pos + Vector3(0, 3.0, 0)
	p.scale = Vector3(0.2, 1.0, 0.2)
	world.add_child(p)
	var d := 1.1 if big else 0.7
	var tw := p.create_tween().set_parallel()
	tw.tween_property(p, "scale", Vector3(1.0 if big else 0.7, 1.0, 1.0 if big else 0.7), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, d).set_delay(0.15)
	tw.chain().tween_callback(p.queue_free)
	if big:
		# anillos rúnicos que suben por el pilar
		for i in 3:
			var r := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.75
			tm.outer_radius = 0.85
			r.mesh = tm
			var rm := _additive(Color(UiKit.GOLD, 0.9))
			r.material_override = rm
			r.position = pos + Vector3(0, 0.2, 0)
			world.add_child(r)
			var rt := r.create_tween().set_parallel()
			rt.tween_property(r, "position:y", pos.y + 2.5 + i * 0.6, 0.9).set_delay(i * 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			rt.tween_property(r, "scale", Vector3.ONE * (1.6 - i * 0.25), 0.9).set_delay(i * 0.12)
			rt.tween_property(rm, "albedo_color:a", 0.0, 0.9).set_delay(i * 0.12 + 0.2)
			rt.chain().tween_callback(r.queue_free)


## Esquirlas de cáscara que saltan y caen sobre la mesa.
func _shards(pos: Vector3, col: Color, amount: int) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = amount
	p.lifetime = 1.3
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.4
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 2.5
	p.initial_velocity_max = 5.0
	p.gravity = Vector3(0, -12.0, 0)
	p.angular_velocity_min = -400.0
	p.angular_velocity_max = 400.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	p.particle_flag_rotate_y = true
	var bm := BoxMesh.new()
	bm.size = Vector3(0.16, 0.03, 0.11)
	bm.material = _mat(col, 0.6, 0.1)
	p.mesh = bm
	p.position = pos
	world.add_child(p)
	p.emitting = true
	get_tree().create_timer(1.8).timeout.connect(p.queue_free)


## Punto en pantalla del mazo de un lado (para animar cartas robadas).
func deck_point(side: int) -> Vector2:
	return to_2d(deck_geo[side].pos + Vector3(0, 0.2, 0))


## Destello rojo en la zona y temblor de la pieza de una entidad que recibe daño.
func hit(ent_id: int) -> void:
	for k in pieces:
		var pc: Dictionary = pieces[k]
		if pc.id != ent_id:
			continue
		var m: ShaderMaterial = zones[k]
		var tw := create_tween()
		tw.tween_method(func(v): m.set_shader_parameter("hit", v), 1.0, 0.0, 0.5)
		var n: Node3D = pc.node
		var x0 := n.position.x
		var st := n.create_tween()
		for i in 4:
			st.tween_property(n, "position:x", x0 + (0.09 if i % 2 == 0 else -0.09), 0.04)
		st.tween_property(n, "position:x", x0, 0.04)


## Sacude todo el tablero (imagen y piezas a la vez).
func shake_camera(strength := 0.18) -> void:
	_shake = maxf(_shake, strength)


func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for k in pieces:
		var pc: Dictionary = pieces[k]
		if pc.has("egg"):
			var c: float = pc.mat.get_shader_parameter("crack")
			var egg: MeshInstance3D = pc.egg
			var s := 1.0 + sin(t * (2.2 + c * 2.0) + pc.t0) * 0.03
			egg.scale = Vector3(s, 1.0 / s, s) * (1.0 + float(pc.quake) * 0.14)
			egg.rotation.z = sin(t * (1.3 + c * 5.0) + pc.t0) * (0.03 + c * 0.07)
			var q: float = pc.quake
			if q > 0.0:
				egg.rotation.z += sin(t * 47.0) * q * 0.22
				egg.rotation.y = sin(t * 31.0) * q * 0.15
				egg.position.x = sin(t * 53.0) * q * 0.05
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 0.8)
		position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake * 40.0
	elif position != Vector2.ZERO:
		position = Vector2.ZERO
