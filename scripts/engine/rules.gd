## Utilidades de reglas: barajar, barajas automáticas, validación y tiradas de huevos (gacha).
class_name Rules
extends RefCounted


static func shuffle(a: Array, rng: RandomNumberGenerator) -> Array:
	for i in range(a.size() - 1, 0, -1):
		var j = rng.randi_range(0, i)
		var t = a[i]
		a[i] = a[j]
		a[j] = t
	return a


## Baraja automática de 30 cartas para las facciones dadas.
## owned = colección del jugador (id -> copias) o vacío para usar todas.
## Va carta por carta de mayor a menor `peso` y pone todas sus copias deseadas (peso/10)
## antes de pasar a la siguiente; si faltan cartas, completa con las mejores restantes.
static func auto_deck(clans: Array, owned: Dictionary = {}, allow_pass := false) -> Array:
	Data.ensure_loaded()
	var use_owned = not owned.is_empty()
	var pool: Array = Data.cards.filter(func(c): return clans.has(c.clan) and (not c.get("pass", false) or (allow_pass and use_owned)) and (not use_owned or owned.get(c.id, 0) > 0))
	pool.sort_custom(func(a, b):
		if a.peso != b.peso: return a.peso > b.peso
		return a.id < b.id)
	var out: Array = []
	var tc := {"monstruo": 0, "hechizo": 0, "trampa": 0, "reliquia": 0}
	for p in [0, 1]:
		for c in pool:
			var lim: int = mini(copy_cap(c), owned.get(c.id, 0) if use_owned else GameConfig.MAX_COPIES)
			var want: int = lim if p == 1 else mini(lim, roundi(c.peso / 10.0))
			while out.count(c.id) < want and out.size() < GameConfig.DECK_SIZE:
				if c.type != "monstruo" and (tc[c.type] >= type_cap(c.type) or GameConfig.DECK_SIZE - out.size() - 1 < GameConfig.MIN_MONSTERS - tc.monstruo):
					break
				out.append(c.id)
				tc[c.type] += 1
	return out


## Constructor sencillo (sin pesos: unas 2 copias de todo). Lo usa el rival en Fácil.
static func auto_deck_simple(clans: Array, owned: Dictionary = {}, allow_pass := false) -> Array:
	Data.ensure_loaded()
	var use_owned = not owned.is_empty()
	var per: Array = []
	for k in clans:
		var l: Array = Data.cards.filter(func(c): return c.clan == k and (not c.get("pass", false) or (allow_pass and use_owned and owned.get(c.id, 0) > 0)))
		l.sort_custom(func(a, b):
			if a.n != b.n: return a.n > b.n
			if Data.TYPE_ORDER[a.type] != Data.TYPE_ORDER[b.type]: return Data.TYPE_ORDER[a.type] < Data.TYPE_ORDER[b.type]
			return int(a.rar == "L") < int(b.rar == "L"))
		per.append(l)
	var order: Array = []
	var mx = 0
	for l in per:
		mx = max(mx, l.size())
	for i in mx:
		for l in per:
			if i < l.size():
				order.append(l[i])
	var cnt = {}
	var tc := {}
	var tot = 0
	for k in range(1, GameConfig.MAX_COPIES + 1):
		if tot >= GameConfig.DECK_SIZE:
			break
		for p in [0, 1]:
			for c in order:
				if tot >= GameConfig.DECK_SIZE:
					break
				if (p == 0 and c.n < k) or (p == 1 and c.n >= k):
					continue
				var lim: int = mini(copy_cap(c), owned.get(c.id, 0) if use_owned else GameConfig.MAX_COPIES)
				if cnt.get(c.id, 0) >= mini(k, lim):
					continue
				if c.type != "monstruo":
					if tc.get(c.type, 0) >= type_cap(c.type) or GameConfig.DECK_SIZE - tot - 1 < GameConfig.MIN_MONSTERS - tc.get("monstruo", 0):
						continue
				cnt[c.id] = cnt.get(c.id, 0) + 1
				tc[c.type] = tc.get(c.type, 0) + 1
				tot += 1
	var out: Array = []
	for c in order:
		for i in cnt.get(c.id, 0):
			out.append(c.id)
	return out


## Colección inicial por facción: las mejores cartas según `peso`, hasta 3 comunes, 2 raras, 1 épica y ninguna legendaria.
static func starter_deck(clan: String) -> Array:
	Data.ensure_loaded()
	var cap = {"C": 3, "R": 2, "E": 1, "L": 0}
	var pool: Array = Data.cards.filter(func(c): return c.clan == clan and not c.get("pass", false))
	pool.sort_custom(func(a, b):
		if a.peso != b.peso: return a.peso > b.peso
		return a.id < b.id)
	var out: Array = []
	for p in [0, 1]:
		for c in pool:
			var lim: int = cap[c.rar] if p == 0 else mini(copy_cap(c), 1 if c.rar == "L" else 3)
			while out.count(c.id) < lim and out.size() < GameConfig.DECK_SIZE and can_add(out, c.id) == "":
				out.append(c.id)
	return out


## Colección inicial anterior (todas las comunes); solo para comparar en simulación.
static func starter_deck_old(clan: String) -> Array:
	Data.ensure_loaded()
	var rk = {"C": 0, "R": 1, "E": 2, "L": 3}
	var cap = {"C": 3, "R": 2, "E": 1, "L": 0}
	var pool: Array = Data.cards.filter(func(c): return c.clan == clan and not c.get("pass", false))
	pool.sort_custom(func(a, b):
		if rk[a.rar] != rk[b.rar]: return rk[a.rar] < rk[b.rar]
		if Data.TYPE_ORDER[a.type] != Data.TYPE_ORDER[b.type]: return Data.TYPE_ORDER[a.type] < Data.TYPE_ORDER[b.type]
		return a.n > b.n)
	var out: Array = []
	for p in [0, 1]:
		for c in pool:
			var lim: int = mini(mini(c.n, 3), 1 if c.rar == "L" else 3) if p == 1 else mini(c.n, cap[c.rar])
			var have = out.count(c.id)
			while have < lim and out.size() < GameConfig.DECK_SIZE and can_add(out, c.id) == "":
				out.append(c.id)
				have += 1
	return out


## Máximo de cartas de un tipo en una baraja (-1 = sin tope).
static func type_cap(type: String) -> int:
	match type:
		"hechizo": return GameConfig.MAX_SPELLS
		"trampa": return GameConfig.MAX_TRAPS
		"reliquia": return GameConfig.MAX_RELICS
	return -1


## Máximo de copias de una carta en una baraja.
static func copy_cap(c: Dictionary) -> int:
	return GameConfig.MAX_LEGEND_COPIES if c.rar == "L" else GameConfig.MAX_COPIES


## Cuántas cartas de cada tipo tiene la baraja.
static func type_counts(ids: Array) -> Dictionary:
	var t := {"monstruo": 0, "hechizo": 0, "trampa": 0, "reliquia": 0}
	for id in ids:
		t[Data.by_id[id].type] += 1
	return t


const TYPE_PLURAL := {"monstruo": "monstruos", "hechizo": "hechizos", "trampa": "trampas", "reliquia": "reliquias"}


## Devuelve "" si la baraja es válida, o el motivo del error.
static func deck_error(ids: Array) -> String:
	Data.ensure_loaded()
	if ids.size() != GameConfig.DECK_SIZE:
		return "La baraja debe tener %d cartas (tiene %d)." % [GameConfig.DECK_SIZE, ids.size()]
	var cnt = {}
	var cl = {}
	for id in ids:
		cnt[id] = cnt.get(id, 0) + 1
		cl[Data.by_id[id].clan] = true
	if cl.size() > GameConfig.MAX_CLANS:
		return "Máximo %d facciones por baraja." % GameConfig.MAX_CLANS
	for id in cnt:
		var cap := copy_cap(Data.by_id[id])
		if cnt[id] > cap:
			return "Máximo %d copias de %s." % [cap, Data.by_id[id].name]
	var t := type_counts(ids)
	if t.monstruo < GameConfig.MIN_MONSTERS:
		return "Necesita al menos %d monstruos (tiene %d)." % [GameConfig.MIN_MONSTERS, t.monstruo]
	for ty in ["hechizo", "trampa", "reliquia"]:
		if t[ty] > type_cap(ty):
			return "Máximo %d %s por baraja (tiene %d)." % [type_cap(ty), TYPE_PLURAL[ty], t[ty]]
	return ""


## Un huevo = 5 cartas. Probabilidades: L 1,5 % · E 6,5 % · R 22 % · C 70 %.
## Siempre al menos una Rara; Legendaria garantizada a los 40 huevos sin una (pity).
## Devuelve {cards: [{c, fin}], pity}
static func roll_egg(pity: int, rng: RandomNumberGenerator) -> Dictionary:
	Data.ensure_loaded()
	var rars: Array = []
	for i in 5:
		var x = rng.randf() * 100.0
		rars.append("L" if x < 1.5 else "E" if x < 8.0 else "R" if x < 30.0 else "C")
	if rars.all(func(r): return r == "C"):
		rars[4] = "R"
	pity += 1
	if rars.has("L"):
		pity = 0
	elif pity >= 40:
		rars[4] = "L"
		pity = 0
	var out: Array = []
	for r in rars:
		var pool: Array = Data.cards.filter(func(c): return c.rar == r and not c.get("pass", false))
		var c: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
		var y = rng.randf() * 100.0
		var fin = null
		if (r == "E" or r == "L") and rng.randf() < 0.06:
			fin = "alfa"
		elif y < 2.5:
			fin = "full"
		elif y < 11.5:
			fin = "brillante"
		out.append({"c": c, "fin": fin})
	return {"cards": out, "pity": pity}


## ¿Se puede agregar la carta id a la baraja ids? Devuelve "" si sí, o el motivo si no.
## owned = colección del jugador (vacío = sin límite de copias poseídas).
static func can_add(ids: Array, id: String, owned: Dictionary = {}) -> String:
	Data.ensure_loaded()
	if not Data.by_id.has(id):
		return "Esa carta no existe."
	var c: Dictionary = Data.by_id[id]
	if ids.size() >= GameConfig.DECK_SIZE:
		return "La baraja ya tiene %d cartas." % GameConfig.DECK_SIZE
	var n := ids.count(id)
	if n >= copy_cap(c):
		return "Máximo %d copias de %s." % [copy_cap(c), c.name]
	if not owned.is_empty() and n >= int(owned.get(id, 0)):
		return "Solo tienes %d de %s." % [int(owned.get(id, 0)), c.name]
	var cl := {}
	for x in ids:
		cl[Data.by_id[x].clan] = true
	if not cl.has(c.clan) and cl.size() >= GameConfig.MAX_CLANS:
		return "Máximo %d facciones por baraja." % GameConfig.MAX_CLANS
	var t := type_counts(ids)
	if c.type != "monstruo":
		if t[c.type] >= type_cap(c.type):
			return "Máximo %d %s por baraja." % [type_cap(c.type), TYPE_PLURAL[c.type]]
		if GameConfig.DECK_SIZE - ids.size() - 1 < GameConfig.MIN_MONSTERS - t.monstruo:
			return "Deja espacio para monstruos: la baraja necesita al menos %d." % GameConfig.MIN_MONSTERS
	return ""


## Facciones de una baraja, de la que más cartas tiene a la que menos.
static func deck_clans(ids: Array) -> Array:
	Data.ensure_loaded()
	var cnt := {}
	for id in ids:
		var k: String = Data.by_id[id].clan
		cnt[k] = cnt.get(k, 0) + 1
	var out := cnt.keys()
	out.sort_custom(func(a, b): return cnt[a] > cnt[b])
	return out


## Completa una baraja hasta DECK_SIZE con cartas de sus facciones (o de clans si está vacía).
static func fill_deck(ids: Array, owned: Dictionary = {}, clans: Array = []) -> Array:
	var out := ids.duplicate()
	var ks := deck_clans(out)
	if ks.is_empty():
		ks = clans
	if ks.is_empty():
		return out
	for id in auto_deck(ks.slice(0, GameConfig.MAX_CLANS), owned):
		if out.size() >= GameConfig.DECK_SIZE:
			break
		if can_add(out, id, owned) == "":
			out.append(id)
	# si aún falta (colección corta), prueba con cualquier carta poseída de esas facciones
	for c in Data.cards:
		if out.size() >= GameConfig.DECK_SIZE:
			break
		if ks.has(c.clan) and not c.get("pass", false):
			while out.size() < GameConfig.DECK_SIZE and can_add(out, c.id, owned) == "":
				out.append(c.id)
	return out
