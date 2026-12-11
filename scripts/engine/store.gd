## Progreso del jugador guardado en user://save.json (gemas, oro, colección, barajas, pity).
## Más adelante esto se reemplaza por el servidor Nakama (ver docs/ARQUITECTURA.md).
class_name Store
extends RefCounted

const PATH := "user://save.json"
const EGG_PRICE := 100

static var gems := 1000
static var gold := 2500
static var pity := 0
static var owned: Dictionary = {}
static var decks: Array = []
static var active_deck := ""          ## id de la baraja elegida para jugar ("" = elegir facción)
static var settings: Dictionary = {"musica": 0.8, "efectos": 1.0}
static var _loaded := false


static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	Data.ensure_loaded()
	if FileAccess.file_exists(PATH):
		var d = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if d is Dictionary:
			gems = int(d.get("gems", gems))
			gold = int(d.get("gold", gold))
			pity = int(d.get("pity", 0))
			for k in d.get("owned", {}):
				owned[k] = int(d.owned[k])
			decks = d.get("decks", [])
			active_deck = str(d.get("active_deck", ""))
			var st = d.get("settings", {})
			if st is Dictionary:
				settings.merge(st, true)
			return
	# Primera vez: colección inicial de las 8 facciones
	for k in Data.clans:
		var dk := Rules.starter_deck(k)
		for id in dk:
			owned[id] = owned.get(id, 0) + 1
		decks.append({"id": "ini-" + k, "name": "Inicial " + Data.clan_names[k], "cards": dk})
	save()


static func save() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify({"gems": gems, "gold": gold, "pity": pity, "owned": owned, "decks": decks,
		"active_deck": active_deck, "settings": settings}))


static func deck_by_id(id: String):
	for d in decks:
		if d.id == id:
			return d
	return null


static func owned_count() -> int:
	return owned.keys().filter(func(k): return owned[k] > 0).size()


## Abre n huevos (5 cartas cada uno). Devuelve [] si no alcanza.
static func open_eggs(n: int, rng: RandomNumberGenerator) -> Array:
	ensure_loaded()
	if gems < n * EGG_PRICE:
		return []
	gems -= n * EGG_PRICE
	var res: Array = []
	for i in n:
		var r := Rules.roll_egg(pity, rng)
		pity = r.pity
		for x in r.cards:
			x.is_new = owned.get(x.c.id, 0) == 0
			owned[x.c.id] = owned.get(x.c.id, 0) + 1
			res.append(x)
	res.sort_custom(func(a, b): return Data.RARITY_ORDER[a.c.rar] < Data.RARITY_ORDER[b.c.rar])
	save()
	return res
