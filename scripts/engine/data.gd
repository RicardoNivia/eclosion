## Datos del juego: cartas, facciones, textos y paleta. Se cargan desde data/cards.json.
class_name Data
extends RefCounted

const FORM_NAMES := ["Cría", "Adulto", "Alfa"]
const TYPE_ORDER := {"monstruo": 0, "hechizo": 1, "trampa": 2, "reliquia": 3}
const RARITY_ORDER := {"L": 0, "E": 1, "R": 2, "C": 3}
const RARITY_COLORS := {"C": Color("9aa0aa"), "R": Color("2563eb"), "E": Color("9333ea"), "L": Color("eab308")}

static var cards: Array = []
static var by_id: Dictionary = {}
static var clans: Array = []
static var clan_names: Dictionary = {}
static var clan_styles: Dictionary = {}
static var bonds: Dictionary = {}
static var rarity_names: Dictionary = {}
static var type_names: Dictionary = {}
static var keyword_names: Dictionary = {}
static var keyword_text: Dictionary = {}     ## descripción de cada palabra clave (para el inspector del duelo)
static var palette: Dictionary = {}
static var _loaded := false
static var _tex_cache: Dictionary = {}


static func ensure_loaded() -> void:
	if _loaded:
		return
	var f := FileAccess.open("res://data/cards.json", FileAccess.READ)
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	cards = d.cards
	for c in cards:
		# JSON entrega números como float: los pasamos a int
		c.cost = int(c.get("cost", 0))
		c.n = int(c.get("n", 0))
		c.peso = int(c.get("peso", c.n * 10))   # copias deseadas ×10 para auto_deck (medidas en simulación)
		if c.has("forms"):
			var fs: Array = []
			for fm in c.forms:
				fs.append([int(fm[0]), int(fm[1])])
			c.forms = fs
		if not c.has("kw"):
			c.kw = []
		by_id[c.id] = c
	clans = d.clans
	clan_names = d.clan_names
	clan_styles = d.clan_styles
	bonds = d.bonds
	rarity_names = d.rarity_names
	type_names = d.type_names
	keyword_names = d.keyword_names
	keyword_text = d.get("keyword_text", {})
	palette = d.palette
	_loaded = true


static func card(id: String) -> Dictionary:
	ensure_loaded()
	return by_id.get(id, {})


static func art(id: String) -> Texture2D:
	if _tex_cache.has(id):
		return _tex_cache[id]
	var path := "res://assets/cards/%s.jpg" % id
	var t: Texture2D = load(path) if ResourceLoader.exists(path) else null
	_tex_cache[id] = t
	return t


static func clan_color(clan: String, key: String = "mid") -> Color:
	ensure_loaded()
	return Color(palette.get(clan, {}).get(key, "#888888"))
