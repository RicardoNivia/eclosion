## Marcos de carta por facción (assets/ui/marcos/<facción>.png, 864×1152, ya recortados por tools/gen_marcos.gd).
## Cada entrada dice, en píxeles de la imagen del marco, dónde va cada cosa:
##   art: ventana del arte (la mide tools/gen_marcos.gd) · name: estandarte del nombre (plate = poner fondo oscuro)
##   band: franja para la línea de tipo (si no hay, va arriba del texto) · text: losa del texto de reglas
##   mana / rar: centro y radio de la gema de coste y de la gema de rareza.
## Si una facción no tiene marco propio se usa "generico"; si tampoco existe, la carta usa el diseño clásico.
class_name Marcos
extends RefCounted

const SIZE := Vector2(864, 1152)
const DIR := "res://assets/ui/marcos/"

const LAYOUT := {
	"volcan": {"art": Rect2(168, 218, 542, 439), "name": Rect2(150, 645, 580, 75), "text": Rect2(170, 735, 530, 260),
		"mana": Vector3(165, 205, 58), "rar": Vector3(712, 228, 40)},
	"pantano": {"art": Rect2(129, 208, 581, 618), "name": Rect2(260, 140, 380, 75), "text": Rect2(170, 862, 525, 140),
		"mana": Vector3(160, 190, 48), "rar": Vector3(705, 190, 38)},
	"cielo": {"art": Rect2(184, 228, 496, 646), "name": Rect2(290, 140, 310, 75), "text": Rect2(192, 918, 482, 92),
		"mana": Vector3(160, 205, 58), "rar": Vector3(705, 195, 42)},
	"abismo": {"art": Rect2(198, 216, 467, 590), "name": Rect2(230, 226, 400, 66), "plate": true, "text": Rect2(178, 878, 510, 128),
		"mana": Vector3(160, 180, 56), "rar": Vector3(695, 170, 40)},
	"glaciar": {"art": Rect2(160, 225, 544, 641), "name": Rect2(260, 105, 380, 72), "text": Rect2(165, 900, 535, 115),
		"mana": Vector3(135, 165, 55), "rar": Vector3(715, 150, 40)},
	"generico": {"art": Rect2(164, 228, 533, 393), "name": Rect2(140, 648, 590, 65), "text": Rect2(170, 740, 525, 265),
		"mana": Vector3(160, 190, 58), "rar": Vector3(705, 183, 42)},
	"bosque": {"art": Rect2(163, 205, 540, 439), "name": Rect2(310, 655, 380, 72), "text": Rect2(170, 760, 525, 250),
		"mana": Vector3(165, 170, 55), "rar": Vector3(712, 168, 40)},
	"cripta": {"art": Rect2(201, 244, 512, 403), "name": Rect2(270, 135, 370, 80), "band": Rect2(160, 665, 560, 80),
		"text": Rect2(195, 795, 490, 195), "mana": Vector3(160, 152, 52), "rar": Vector3(712, 168, 38)},
	"dunas": {"art": Rect2(184, 238, 498, 402), "name": Rect2(270, 115, 400, 80), "band": Rect2(130, 660, 620, 75),
		"text": Rect2(180, 775, 515, 225), "mana": Vector3(150, 140, 52), "rar": Vector3(727, 165, 38)},
}

static var _cache := {}


## El marco de una facción escalado al tamaño de la carta, o null si no hay ninguno.
static func for_clan(clan: String, card_size: Vector2):
	var key := "%s@%s" % [clan, card_size]
	if _cache.has(key):
		return _cache[key]
	var res = null
	for id in [clan, "generico"]:
		if LAYOUT.has(id) and ResourceLoader.exists(DIR + id + ".png"):
			res = _scaled(id, card_size)
			break
	_cache[key] = res
	return res


static func _scaled(id: String, card_size: Vector2) -> Dictionary:
	var L: Dictionary = LAYOUT[id]
	var k := card_size / SIZE
	var r := func(rc: Rect2) -> Rect2: return Rect2(rc.position * k, rc.size * k)
	var g := func(v: Vector3) -> Vector3: return Vector3(v.x * k.x, v.y * k.y, v.z * (k.x + k.y) / 2.0)
	var out := {
		"id": id, "tex": load(DIR + id + ".png"),
		"art": r.call(L.art), "name": r.call(L.name), "text": r.call(L.text),
		"mana": g.call(L.mana), "rar": g.call(L.rar), "plate": L.get("plate", false),
	}
	if L.has("band"):
		out["band"] = r.call(L.band)
	return out
