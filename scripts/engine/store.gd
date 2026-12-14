## Progreso del jugador guardado en user://save.json (gemas, oro, colección, barajas, pity).
## Más adelante esto se reemplaza por el servidor Nakama (ver docs/ARQUITECTURA.md).
class_name Store
extends RefCounted

const PATH := "user://save.json"
const EGG_PRICE := 100
## Oro que da cada copia por encima del máximo por baraja (se convierte sola al abrir huevos)
## y oro que cuesta crear una copia de una carta.
const DUST := {"C": 5, "R": 20, "E": 100, "L": 400}
const CRAFT := {"C": 40, "R": 100, "E": 400, "L": 1600}
## Recompensas de duelo: las primeras victorias de cada día pagan completo y la primera trae un extra.
const FULL_WINS_PER_DAY := 3
const FULL_LOSSES_PER_DAY := 3
const FIRST_WIN_BONUS := 100

static var gems := 1000
static var gold := 2500
static var pity := 0
static var owned: Dictionary = {}
static var finishes: Dictionary = {}  ## id -> acabados conseguidos ("brillante", "full", "alfa")
static var daily: Dictionary = {}     ## {"day": "AAAA-MM-DD", "wins": n, "losses": n}
static var unlocked: Array = []      ## facciones desbloqueadas (las partidas antiguas tienen las 8)
static var gift_day := ""            ## último día en que se regaló una facción
static var converted_gold := 0        ## oro que dieron las copias sobrantes al cargar (para avisar una vez)
static var decks: Array = []
static var active_deck := ""          ## id de la baraja elegida para jugar ("" = elegir facción)
static var settings: Dictionary = {"musica": 0.8, "efectos": 1.0}
static var profile: Dictionary = {}   ## {name, email, user_id} cuando hay cuenta
static var _loaded := false
## Lo fija la capa de red: se llama después de cada save() para subir la partida a la nube.
static var on_saved: Callable


static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	Data.ensure_loaded()
	if FileAccess.file_exists(PATH):
		var d = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if d is Dictionary:
			from_dict(d)
			return
	# Primera vez: sin facciones; el jugador elige 2 al entrar (choose_start) y cada día se desbloquea otra.
	unlocked = []
	gift_day = _today()
	save()


## Progreso del jugador (lo que se guarda en disco y en la nube). Los ajustes del equipo no viajan a la nube.
static func to_dict(with_settings := true) -> Dictionary:
	var d := {"gems": gems, "gold": gold, "pity": pity, "owned": owned, "decks": decks, "active_deck": active_deck,
		"finishes": finishes, "daily": daily, "unlocked": unlocked, "gift_day": gift_day}
	if with_settings:
		d.settings = settings
		d.profile = profile
	return d


static func from_dict(d: Dictionary) -> void:
	gems = int(d.get("gems", gems))
	gold = int(d.get("gold", gold))
	pity = int(d.get("pity", 0))
	owned.clear()
	for k in d.get("owned", {}):
		owned[k] = int(d.owned[k])
	finishes.clear()
	var fz = d.get("finishes", {})
	if fz is Dictionary:
		for k in fz:
			finishes[k] = Array(fz[k])
	# partidas de antes de los desbloqueos: tenían las 8 facciones
	var ul = d.get("unlocked", null)
	unlocked = Array(ul) if ul is Array else Data.clans.duplicate()
	gift_day = str(d.get("gift_day", ""))
	var dy = d.get("daily", {})
	daily = dy if dy is Dictionary else {}
	_convert_extras()
	decks = d.get("decks", [])
	active_deck = str(d.get("active_deck", ""))
	var st = d.get("settings", {})
	if st is Dictionary:
		settings.merge(st, true)
	var pr = d.get("profile", null)
	if pr is Dictionary:
		profile = pr


static func save() -> void:
	if on_saved.is_valid():
		settings["t_local"] = Time.get_unix_time_from_system()
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(to_dict()))
	f.close()
	if on_saved.is_valid():
		on_saved.call()


static func player_name() -> String:
	return str(profile.get("name", "Domador")) if not profile.is_empty() else "Domador"


static func deck_by_id(id: String):
	for d in decks:
		if d.id == id:
			return d
	return null


static func owned_count() -> int:
	return owned.keys().filter(func(k): return owned[k] > 0).size()


## Copias por encima del máximo por baraja → oro (partidas guardadas antes de que existiera el oro).
static func _convert_extras() -> void:
	for id in owned:
		var extra: int = owned[id] - GameConfig.MAX_COPIES
		if extra > 0 and Data.by_id.has(id):
			var g: int = extra * DUST[Data.by_id[id].rar]
			gold += g
			converted_gold += g
			owned[id] = GameConfig.MAX_COPIES


## ¿Falta elegir las facciones iniciales?
static func needs_start() -> bool:
	return unlocked.is_empty()


## Da la baraja inicial de una facción (cartas a la colección y una baraja lista).
static func _unlock(clan: String) -> void:
	if unlocked.has(clan):
		return
	unlocked.append(clan)
	var dk := Rules.starter_deck(clan)
	for id in dk:
		owned[id] = mini(owned.get(id, 0) + 1, GameConfig.MAX_COPIES)
	decks.append({"id": "ini-" + clan, "name": "Inicial " + Data.clan_names[clan], "cards": dk})


## Primera vez: las dos facciones que eligió el jugador.
static func choose_start(clans: Array) -> void:
	for k in clans:
		_unlock(k)
	if not decks.is_empty():
		active_deck = decks[0].id
	gift_day = _today()
	settings["tutorial"] = "pendiente"   # su primer duelo será el tutorial guiado
	save()


## Regalo diario: si es un día nuevo y quedan facciones bloqueadas, desbloquea una al azar.
## Devuelve la facción desbloqueada o "".
## ¿Hay regalo de hoy por reclamar? (una facción nueva por día, que el jugador elige)
static func gift_ready() -> bool:
	return not needs_start() and unlocked.size() < Data.clans.size() and gift_day != _today()


## Facciones que aún no tiene.
static func locked_clans() -> Array:
	return Data.clans.filter(func(k): return not unlocked.has(k))


## Reclama el regalo de hoy desbloqueando la facción k (o una al azar si k no vale). Devuelve la facción.
static func claim_gift(k := "") -> String:
	if not gift_ready():
		return ""
	var locked := locked_clans()
	if not locked.has(k):
		k = locked[randi() % locked.size()]
	_unlock(k)
	gift_day = _today()
	save()
	return k


## Compatibilidad: regalo al azar.
static func daily_gift() -> String:
	return claim_gift()


## Cartas que se pueden conseguir en huevos (las del Pase no).
static func collectible() -> Array:
	return Data.cards.filter(func(c): return not c.get("pass", false))


static func owned_collectible() -> int:
	return collectible().filter(func(c): return owned.get(c.id, 0) > 0).size()


## ¿Se puede crear una copia de id con oro? "" si sí, o el motivo.
static func craft_error(id: String) -> String:
	var c: Dictionary = Data.by_id.get(id, {})
	if c.is_empty() or c.get("pass", false):
		return "Esta carta solo se consigue en el Pase."
	if owned.get(id, 0) >= GameConfig.MAX_COPIES:
		return "Ya tienes el máximo de copias."
	if gold < CRAFT[c.rar]:
		return "Te falta oro (cuesta %d)." % CRAFT[c.rar]
	return ""


static func craft(id: String) -> bool:
	if craft_error(id) != "":
		return false
	gold -= CRAFT[Data.by_id[id].rar]
	owned[id] = owned.get(id, 0) + 1
	save()
	return true


static func _today() -> String:
	return Time.get_date_string_from_system()


## Gemas por un duelo (las suma y guarda). Devuelve {gems, first (primera victoria del día), reduced (ya pasó el tope)}.
static func duel_prize(won: bool, hard := false) -> Dictionary:
	if daily.get("day", "") != _today():
		daily = {"day": _today(), "wins": 0, "losses": 0}
	var out := {"gems": 0, "first": false, "reduced": false}
	if won:
		daily.wins = int(daily.wins) + 1
		out.reduced = daily.wins > FULL_WINS_PER_DAY
		out.gems = 50 if out.reduced else (200 if hard else 150)
		if daily.wins == 1:
			out.first = true
			out.gems += FIRST_WIN_BONUS
	else:
		daily.losses = int(daily.losses) + 1
		out.reduced = daily.losses > FULL_LOSSES_PER_DAY
		out.gems = 10 if out.reduced else 40
	gems += out.gems
	save()
	return out


## Abre n huevos (5 cartas cada uno). Devuelve [] si no alcanza.
## Cada carta trae: c, fin, is_new, gold (oro si era una copia sobrante), new_fin (acabado nuevo).
## La tanda de 10 asegura al menos una Épica o Legendaria.
static func open_eggs(n: int, rng: RandomNumberGenerator) -> Array:
	ensure_loaded()
	if gems < n * EGG_PRICE:
		return []
	gems -= n * EGG_PRICE
	var res: Array = []
	for i in n:
		var r := Rules.roll_egg(pity, rng)
		pity = r.pity
		res.append_array(r.cards)
	if n >= 10 and not res.any(func(x): return x.c.rar == "E" or x.c.rar == "L"):
		var pool: Array = collectible().filter(func(c): return c.rar == "E")
		var k := res.size() - 1
		res[k].c = pool[rng.randi_range(0, pool.size() - 1)]
	for x in res:
		var id: String = x.c.id
		var have: int = owned.get(id, 0)
		x.is_new = have == 0
		x.gold = 0
		if have >= GameConfig.MAX_COPIES:
			x.gold = DUST[x.c.rar]
			gold += x.gold
		else:
			owned[id] = have + 1
		x.new_fin = false
		if x.fin != null:
			var f: Array = finishes.get(id, [])
			if not f.has(x.fin):
				f.append(x.fin)
				finishes[id] = f
				x.new_fin = true
	res.sort_custom(func(a, b): return Data.RARITY_ORDER[a.c.rar] < Data.RARITY_ORDER[b.c.rar])
	save()
	return res
