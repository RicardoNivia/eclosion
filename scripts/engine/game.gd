## Motor de reglas de ECLOSIÓN. No depende de la interfaz: la UI lee `ev` (eventos) y el estado.
## Port directo del motor JavaScript del prototipo web.
class_name Game
extends RefCounted

var opts: Dictionary
var bot_level = 1
var cap = GameConfig.MAX_MANA
var p: Array = []                 ## [PlayerState, PlayerState] — 0 = humano, 1 = bot
var terrain: Array = []           ## facción de cada columna
var turn_no = 0
var winner = -1                  ## -1 = sin ganador
var ev: Array = []                ## eventos para animar: {t, ...}
var first = 0
var cur = 0
var rng = RandomNumberGenerator.new()


func _init(deck_a: Array, deck_b: Array, options: Dictionary = {}) -> void:
	Data.ensure_loaded()
	opts = options
	if opts.has("seed"):
		rng.seed = opts.seed
	else:
		rng.randomize()
	bot_level = opts.get("bot", 1)
	cap = opts.get("max_mana", GameConfig.MAX_MANA)
	p = [PlayerState.new(deck_a, 0, rng), PlayerState.new(deck_b, 1, rng)]
	if opts.get("ordered", false):
		# partida guionada (tutorial): se roba en el orden de la lista, sin barajar
		for q in p:
			var ids: Array = deck_a if q.idx == 0 else deck_b
			q.deck.clear()
			for i in range(ids.size() - 1, -1, -1):
				if Data.by_id.has(ids[i]):
					q.deck.append(Data.by_id[ids[i]])
	for i in 2:
		var hp: int = opts.hp[i] if opts.has("hp") else GameConfig.HP + (GameConfig.MONO_HP if p[i].clans.size() == 1 else 0)
		if i == 1:
			hp += int(opts.get("bot_hp", 0))   # Difícil: el rival empieza con más vida
		p[i].hp = hp
		p[i].max_hp = hp
	var pool: Array = []
	for q in p:
		for k in q.clans:
			if not pool.has(k):
				pool.append(k)
	if pool.is_empty():
		pool = ["volcan"]
	# terreno justo: cada columna elige primero un jugador y luego una de sus facciones
	for i in 3:
		var tq: PlayerState = p[rng.randi_range(0, 1)]
		var ks: Array = tq.clans if not tq.clans.is_empty() else pool
		terrain.append(ks[rng.randi_range(0, ks.size() - 1)])
	if opts.has("terrain"):
		terrain = opts.terrain.duplicate()
	first = 0 if rng.randf() < 0.5 else 1
	if opts.has("first"):
		first = int(opts.first)
	cur = first
	for i in GameConfig.HAND_FIRST:
		draw(p[first], true)
	for i in GameConfig.HAND_SECOND:
		draw(p[1 - first], true)
	p[1 - first].egg_bonus = true   # compensa ir segundo: su primer huevo empieza con 1 turno
	if bot_level >= 3:
		draw(p[1], true)   # Difícil: el rival empieza con una carta más
	if opts.has("boss_egg") and Data.by_id.has(opts.boss_egg):
		var e = Ent.new(Data.by_id[opts.boss_egg], 1)
		e.counter = 1
		e.hp += 1
		p[1].cols[1] = e


# ---------------------------------------------------------------- utilidades
func E(t: String, d: Dictionary = {}) -> void:
	d.t = t
	ev.append(d)


func L(text: String, who = null) -> void:
	E("log", {"text": text, "who": who})


func opp(q: PlayerState) -> PlayerState:
	return p[1 - q.idx]


func draw(q: PlayerState, silent := false) -> void:
	if not q.deck.is_empty():
		var c = q.deck.pop_back()
		if q.hand.size() < GameConfig.MAX_HAND:
			q.hand.append(c)
		else:
			q.grave.append(c)
			if not silent:
				L(("Mano llena: %s va a tu cementerio." % c.name) if q.idx == 0 else "El rival tiene la mano llena: una carta va a su cementerio.", q.idx)
	else:
		q.fat += 1
		dmg_p(q, q.fat, "mazo vacío")


## Cambio de mano inicial (antes del primer turno): las cartas elegidas vuelven al mazo
## y se roban otras tantas. Las devueltas no pueden salir en el reemplazo. Devuelve cuántas cambió.
func mulligan(q: PlayerState, cards: Array) -> int:
	var back: Array = []
	for c in cards:
		var i: int = q.hand.find(c)
		if i >= 0:
			q.hand.remove_at(i)
			back.append(c)
	for c in back:
		draw(q, true)
	for c in back:
		q.deck.append(c)
	if not back.is_empty():
		Rules.shuffle(q.deck, rng)
	return back.size()


## Qué cartas cambia el bot: las caras (coste 3 o más) y, si no tiene monstruos, todo menos una trampa.
func bot_mulligan(q: PlayerState) -> Array:
	var out: Array = []
	var has_mon := q.hand.any(func(c): return c.type == "monstruo" and int(c.cost) <= 2)
	var traps := 0
	for c in q.hand:
		if c.type == "trampa":
			traps += 1
			if traps > (2 if has_mon else 1):
				out.append(c)
		elif int(c.cost) >= 3 or not has_mon:
			out.append(c)
	return out


func dmg_p(q: PlayerState, n: int, src: String) -> void:
	if n <= 0:
		return
	q.hp -= n
	E("dmgp", {"p": q.idx, "n": n})
	L("%s %d de daño (%s)." % ["Recibes" if q.idx == 0 else "El rival recibe", n, src], q.idx)
	if q.hp <= 0 and winner == -1:
		winner = 1 - q.idx


func heal(q: PlayerState, n: int) -> void:
	q.hp = mini(q.max_hp, q.hp + n)
	L("%s %d de vida." % ["Recuperas" if q.idx == 0 else "El rival recupera", n], q.idx)


func atk_of(e: Ent) -> int:
	if e.egg:
		return 0
	var q: PlayerState = p[e.owner]
	var a = e.atk + e.bonus - e.debuff + e.tmp
	var c = q.cols.find(e)
	if c >= 0 and terrain[c] == e.card.clan:
		a += 1
	if e.card.clan == "volcan" and q.vinc("volcan") and e.form < 3:
		a += 1
	if e.has_kw("vuelo"):
		for x in q.mons():
			if x != e and x.form == 3 and x.card.get("alfa") == "flyAura":
				a += 1
				break
	return maxi(0, a)


func max_hp_of(e: Ent) -> int:
	return e.card.forms[e.form - 1][1] + e.hp_bonus + (alfa_hp() if e.form == 3 else 0)


## Premio por esperar al Alfa (GameConfig; las simulaciones lo cambian con opts).
func alfa_atk() -> int:
	return int(opts.get("alfa_atk", GameConfig.ALFA_ATK))


func alfa_hp() -> int:
	return int(opts.get("alfa_hp", GameConfig.ALFA_HP))


func discard_rand(o: PlayerState, n: int, src: String) -> void:
	for i in n:
		if o.hand.is_empty():
			return
		var c = o.hand.pop_at(rng.randi_range(0, o.hand.size() - 1))
		o.grave.append(c)
		L(("Descartas %s (%s)." % [c.name, src]) if o.idx == 0 else "El rival descarta una carta (%s)." % src, o.idx)


func freeze(t) -> void:
	if t == null or t.egg:
		return
	t.frozen = true
	E("freeze", {"e": t})
	L("%s queda congelado." % t.display_name(), t.owner)


func bounce(t: Ent) -> void:
	var q: PlayerState = p[t.owner]
	var i = q.cols.find(t)
	if i < 0:
		return
	q.cols[i] = null
	q.grave.append_array(t.relics)
	if q.hand.size() < GameConfig.MAX_HAND:
		q.hand.append(t.card)
	else:
		q.grave.append(t.card)
	E("return", {"e": t})
	var nm: String = t.display_name()
	L("%s vuelve a la mano." % (nm.substr(0, 1).to_upper() + nm.substr(1)), q.idx)


func kill(e: Ent, why := "") -> void:
	var q: PlayerState = p[e.owner]
	var i = q.cols.find(e)
	if i < 0:
		return
	var was_mon = not e.egg
	var crip = was_mon and e.card.clan == "cripta" and q.vinc("cripta")
	q.cols[i] = null
	E("kill", {"e": e})
	var kn: String = e.display_name()
	L(("%s destruido %s" % [kn.substr(0, 1).to_upper() + kn.substr(1), why]).strip_edges(), e.owner)
	q.grave.append_array(e.relics)
	# Revivir propio: una sola vez; Revivir de una reliquia (Cráneo Maldito): siempre (la reliquia se gasta)
	if was_mon and ((not e.revived and (e.has_kw("revivir") or (e.form == 3 and e.card.get("alfa") == "reborn"))) or e.xkw.has("revivir")):
		var n = Ent.new(e.card, q.idx)
		n.revived = true
		n.counter = 2 if e.card.get("alfa") == "reborn" else 1
		q.cols[i] = n
		E("egg", {"e": n, "slot": i})
		L("%s revive como huevo." % e.card.name, q.idx)
	else:
		var r = find_trap(q, ["tumba"]) if was_mon else null
		if r:
			fire(q, r, "%s vuelve como huevo." % e.card.name)
			var n2 = Ent.new(e.card, q.idx)
			n2.revived = e.revived
			q.cols[i] = n2
			E("egg", {"e": n2, "slot": i})
		else:
			q.grave.append(e.card)
	if was_mon:
		var o = opp(q)
		if e.card.get("death") == "face1":
			dmg_p(o, 1, e.card.name)
		if crip:
			dmg_p(o, 1, "Vínculo Cripta")
		for pl in p:
			for g in pl.mons():
				if g.card.id == "gul":
					g.bonus += 1


func hurt(e: Ent, n: int, src: String, combat := false, floor_n := 0) -> void:
	if n <= 0 and floor_n <= 0:
		return
	if not e.egg and e.dodge and e.has_kw("esquiva"):
		e.dodge = false
		L("%s esquiva el daño." % e.card.name, e.owner)
		return
	var q: PlayerState = p[e.owner]
	if combat and not e.egg and e.card.clan == "glaciar" and q.vinc("glaciar"):
		n = maxi(0, n - 1)
	n = maxi(n, floor_n)   # Veneno contra un Alfa: al menos 3, aun después de reducciones
	if n <= 0:
		return
	e.hp -= n
	E("dmge", {"e": e, "n": n})
	if e.hp <= 0:
		kill(e, "(%s)" % src)
		return
	if not e.egg and e.has_kw("furia"):
		e.bonus += 1


## El veneno destruye, salvo que el monstruo aún tenga su Esquiva.
func poison(e: Ent) -> void:
	if e.dodge and e.has_kw("esquiva"):
		e.dodge = false
		L("%s esquiva el veneno." % e.card.name, e.owner)
		return
	kill(e, "(veneno)")


# ---------------------------------------------------------------- trampas
func find_trap(o: PlayerState, ids: Array):
	for r in o.runas:
		if ids.has(r.id):
			return r
	return null


func fire(o: PlayerState, r: Dictionary, what: String) -> void:
	o.runas.erase(r)
	o.grave.append(r)
	E("trap", {"o": o.idx, "card": r, "what": what})
	L("%s: %s. %s" % ["Tu trampa" if o.idx == 0 else "Trampa del rival", r.name, what], "tr")
	if o.vinc("pantano"):
		draw(o)
		L("Vínculo Pantano: roba 1 carta.", o.idx)
		dmg_p(opp(o), 2, "Vínculo Pantano")


func trap_egg(q: PlayerState, e: Ent) -> bool:
	var o = opp(q)
	for r in o.runas.duplicate():
		match r.id:
			"pisoton":
				# destruye huevos Comunes y Raros; a los Épicos y Legendarios solo les hace 2 de daño
				if e.card.rar in ["C", "R"]:
					fire(o, r, "Destruye el huevo.")
					kill(e)
					return true
				fire(o, r, "2 de daño al huevo.")
				hurt(e, 2, "Pisotón")
				return true
			"geiser":
				fire(o, r, "2 de daño al huevo y al rival.")
				hurt(e, 2, "Géiser")
				dmg_p(q, 2, "Géiser")
				return true
			"emboscada":
				fire(o, r, "El huevo vuelve a la mano.")
				bounce(e)
				return true
	return false


func trap_spell(q: PlayerState, c: Dictionary) -> bool:
	var o = opp(q)
	var r = find_trap(o, ["espejo"])
	if r and cost(q, c) >= 2:   # el coste real (con el Vínculo Cielo puede ser menor)
		fire(o, r, "Cancela %s." % c.name)
		return true
	return false


func trap_hatch(q: PlayerState, e: Ent) -> void:
	var o = opp(q)
	var r = find_trap(o, ["grieta"])
	if r and not (e.form == 3 and e.card.get("alfa") == "immune"):
		fire(o, r, "3 de daño a %s." % e.display_name())
		hurt(e, 3, "Grieta")


func trap_relic(q: PlayerState, c: Dictionary, t = null) -> bool:
	var o = opp(q)
	if t is Ent and t.form == 3 and t.card.get("alfa") == "immune":
		return false   # Alfa inmune a trampas (Batirreina)
	var r = find_trap(o, ["corrienteab"])
	if r:
		fire(o, r, "Destruye %s." % c.name)
		q.grave.append(c)
		return true
	return false


## Devuelve "" (sigue), "cancel" o "dead".
func trap_atk(q: PlayerState, e: Ent, direct: bool) -> String:
	var o = opp(q)
	if e.form == 3 and e.card.get("alfa") == "immune":
		return ""
	var a = atk_of(e)
	for r in o.runas.duplicate():
		var id: String = r.id
		if id == "raices" and direct and not e.has_kw("vuelo"):
			fire(o, r, "Cancela el ataque de %s." % e.display_name())
			return "cancel"
		if id == "murohielo":
			fire(o, r, "Cancela el ataque de %s." % e.display_name())
			return "cancel"
		if a < 2:
			continue
		if GameConfig.DMG3.has(id):
			fire(o, r, "%d de daño a %s." % [GameConfig.TRAP_DMG, e.display_name()])
			hurt(e, GameConfig.TRAP_DMG, r.name)
			return "" if q.cols.has(e) else "dead"
		if id == "escarcha":
			fire(o, r, "2 de daño a %s y queda congelado." % e.display_name())
			var hp0: int = e.hp
			hurt(e, 2, r.name)
			if q.cols.has(e) and e.hp < hp0:
				freeze(e)
			return "" if q.cols.has(e) else "dead"
		if id == "maldicion":
			fire(o, r, "%s pierde 1 de ataque." % e.display_name())
			e.debuff += 1
			return "cancel" if atk_of(e) <= 0 else ""
		if id == "nube":
			fire(o, r, "%s −2 de ataque este turno." % e.display_name())
			e.tmp -= 2
			draw(o)
			return "cancel" if atk_of(e) <= 0 else ""
		if id == "arenas":
			fire(o, r, "Cancela el ataque de %s y no podrá atacar en su próximo turno." % e.display_name())
			e.frozen = true
			return "cancel"
	return ""


# ---------------------------------------------------------------- turno
func start_turn(q: PlayerState) -> void:
	q.runa_done = false
	q.incubar_done = false
	q.turns += 1
	q.max_mana = mini(cap, q.turns + opts.get("mana_start", 0) + (opts.get("bot_mana", 0) if q.idx == 1 else 0))
	E("turn", {"p": q.idx})
	for e in q.cols:
		if e:
			e.atk_done = false
			e.frozen_now = false
			if e.frozen and not e.egg:
				e.atk_done = true
				e.frozen = false
				e.frozen_now = true   # para la interfaz: este turno no ataca por estar congelado
				L("%s está congelado: no ataca este turno." % e.display_name(), q.idx)
	for e in q.cols:
		if e and e.egg:
			e.counter += 1
			e.hp += GameConfig.EGG_GROW
			e.shield = false
	var bos = q.vinc("bosque")
	var abi = q.vinc("abismo")
	for e in q.mons():
		if e.dot:
			hurt(e, e.dot, "Esporas")
			if not q.cols.has(e):
				continue
		var mx = max_hp_of(e)
		if e.has_kw("regenera") and e.hp < mx:
			e.hp = mx
		if e.card.clan == "abismo" and abi and e.hp < mx:
			e.hp += 1
		if e.card.clan == "bosque" and bos and e.bosque < 1:
			e.bosque += 1
			e.bonus += 1
			e.hp += 1
			e.hp_bonus += 1
		if e.has_kw("crecer") and e.grow < 2:
			e.grow += 1
			e.bonus += 1
	for e in q.cols.duplicate():
		if e and e.egg and e.counter >= 3:
			hatch(q, e, 3)


## Un huevo avanza n turnos de incubación; si llega a 3, nace como Alfa en el acto.
func advance_egg(q: PlayerState, e: Ent, n: int) -> void:
	if e == null or not e.egg:
		return
	e.counter = mini(3, e.counter + n)
	if e.counter >= 3 and q.cols.has(e):
		hatch(q, e, 3)


## Poder Incubar: por INCUBAR_COST de maná, un huevo tuyo avanza 1 turno (una vez por turno).
func incubar_targets(q: PlayerState) -> Array:
	if not opts.get("incubar", GameConfig.RULE_INCUBAR) or q.incubar_done or q.mana < GameConfig.INCUBAR_COST:
		return []
	return q.cols.filter(func(x): return x != null and x.egg and x.counter < 2)   # con 2 turnos ya nace Alfa al empezar tu turno: incubarlo no serviría


func incubar(q: PlayerState, e: Ent) -> void:
	if not incubar_targets(q).has(e):
		return
	q.mana -= GameConfig.INCUBAR_COST
	q.incubar_done = true
	E("incubar", {"e": e})
	L("%s un huevo: avanza 1 turno." % ("Incubas" if q.idx == 0 else "El rival incuba"), q.idx)
	if opts.get("incubar_instant", GameConfig.INCUBAR_INSTANT):
		advance_egg(q, e, 1)
	else:
		e.counter = mini(3, e.counter + 1)   # si llega a 3, nace Alfa al empezar tu próximo turno (el rival lo ve venir)


## Huevos que el jugador puede eclosionar ya (1 o 2 turnos de incubación).
func ready(q: PlayerState) -> Array:
	return q.cols.filter(func(e): return e != null and e.egg and e.counter >= 1 and e.counter < 3)


func strongest(o: PlayerState):
	var m = o.mons()
	if m.is_empty():
		return null
	var b = m[0]
	for x in m:
		if atk_of(x) > atk_of(b):
			b = x
	return b


func _oldest_egg(cols: Array, exclude = null):
	var best = null
	for x in cols:
		if x and x.egg and x != exclude and (best == null or x.counter > best.counter):
			best = x
	return best


func hatch_fx(q: PlayerState, e: Ent, fx: String) -> void:
	var o = opp(q)
	match fx:
		"eggdmg1":
			var t = _oldest_egg(o.cols)
			if t:
				hurt(t, 1, e.card.name)
		"draw1":
			draw(q)
		"debuff1", "debuff2":
			var t = strongest(o)
			if t:
				var k = 1 if fx == "debuff1" else 2
				t.debuff += k
				L("%s pierde %d de ataque." % [t.display_name(), k], o.idx)
		"freeze1":
			freeze(strongest(o))
		"growegg":
			var best = null
			for x in q.cols:
				if x and x.egg and x != e and x.counter < 3 and (best == null or x.counter > best.counter):
					best = x
			if best:
				L("Un huevo tuyo avanza 1 turno.", q.idx)
				advance_egg(q, best, 1)
		"buffall", "buffall2":
			var k = 1 if fx == "buffall" else 2
			for x in q.mons():
				if x != e:
					x.bonus += k
					x.hp += k
					x.hp_bonus += k
			L("Tus otros monstruos +%d/+%d." % [k, k], q.idx)
		"discard1":
			discard_rand(o, 1, e.card.name)


func hatch(q: PlayerState, e: Ent, form: int) -> void:
	e.egg = false
	e.shield = false
	e.form = form
	e.atk = e.card.forms[form - 1][0]
	e.hp = e.card.forms[form - 1][1] + e.hp_bonus   # hp_bonus: vida que conserva del huevo (Abrazo Abisal)
	if form == 3:
		# premio por esperar: el Alfa nace algo más fuerte (GameConfig o opts para simular)
		e.atk += alfa_atk()
		e.hp += alfa_hp()
	e.dodge = true
	if form == 1:
		e.tmp += int(opts.get("cria_rush", GameConfig.CRIA_RUSH))   # la Cría pega más fuerte el turno en que nace
	E("hatch", {"e": e})
	L("%s %s %d/%d." % ["Nace tu" if q.idx == 0 else "Nace del rival:", e.display_name(), atk_of(e), e.hp], q.idx)
	var o = opp(q)
	if e.card.id == "escarabrasa":
		dmg_p(o, 1, "Escarabrasa")
	if e.card.has("hfx") and e.card.hfx:
		hatch_fx(q, e, e.card.hfx)
	if form == 3:
		var al = e.card.get("alfa")
		var c = q.cols.find(e)
		match al:
			"burst2":
				var t = o.cols[c]
				if t:
					hurt(t, 2, "Salamandra Alfa")
				else:
					dmg_p(o, 2, "Salamandra Alfa")
			"draw2":
				draw(q)
				draw(q)
			"runa":
				draw(q)
			"killegg":
				var t = _oldest_egg(o.cols)
				if t:
					kill(t, "(Sombra Alfa)")
			"freezeall":
				for t in o.mons():
					freeze(t)
			"shatter":
				# el congelado se borra al empezar el turno de su dueño, así que también rompe a los débiles
				for t in o.mons():
					if t.frozen or t.hp <= 3:
						kill(t, "(se hace añicos)")
					else:
						freeze(t)
			"buffall2":
				hatch_fx(q, e, "buffall2")
			"raise":
				# el monstruo más fuerte del cementerio vuelve como huevo con 2 turnos (o a la mano si no hay columna libre)
				var best = Spells.best_grave_mon(q)
				var slot = q.cols.find(null)
				if best:
					q.grave.erase(best)
					if slot >= 0:
						var n = Ent.new(best, q.idx)
						n.counter = 2
						n.shield = true
						q.cols[slot] = n
						E("egg", {"e": n, "slot": slot})
						L("%s vuelve del cementerio como huevo con 2 turnos." % best.name, q.idx)
					elif q.hand.size() < GameConfig.MAX_HAND:
						q.hand.append(best)
						L("%s vuelve del cementerio a la mano." % best.name, q.idx)
					else:
						q.grave.append(best)
			"sphinx":
				draw(q)
				discard_rand(o, 1, "Esfinge")
				dmg_p(o, 2, "Esfinge")
			"pharaoh":
				discard_rand(o, 1, "Faraón")
				dmg_p(o, 3, "Faraón")
	trap_hatch(q, e)


func draw_phase(q: PlayerState) -> void:
	if turn_no > 0:
		for i in GameConfig.DRAW:
			draw(q)
	q.mana = q.max_mana


func discard(q: PlayerState, c: Dictionary) -> void:
	q.hand.erase(c)
	q.grave.append(c)
	L(("Descartas %s (mano llena)." % c.name) if q.idx == 0 else "El rival descarta una carta (mano llena).", q.idx)


func can_runa(q: PlayerState, c = null) -> bool:
	return not q.runa_done and q.runas.size() < GameConfig.MAX_RUNAS and (c == null or c.type == "trampa")


func place_runa(q: PlayerState, c: Dictionary) -> void:
	q.hand.erase(c)
	q.runas.append(c)
	q.runa_done = true
	E("runa", {"p": q.idx})
	L("Colocas una trampa boca abajo en tus runas." if q.idx == 0 else "El rival coloca una carta boca abajo en sus runas.", q.idx)


func cost(q: PlayerState, c: Dictionary) -> int:
	var k: int = int(c.cost)   # los monstruos cuestan según su rareza (C 1 · R 1 · E 2 · L 2, algunas 3, en data/cards.json)
	if c.type == "hechizo" and q.vinc("cielo"):
		k = maxi(0, k - 1)
	return k


## Objetivos válidos para jugar la carta c. Monstruo: [{slot}], reliquia: [Ent], hechizo: Ent / "face" / "none".
func targets(q: PlayerState, c: Dictionary) -> Array:
	var o = opp(q)
	var en: Array = o.cols.filter(func(x): return x != null)
	var em: Array = en.filter(func(x): return not x.egg)
	var out: Array = []
	if c.type == "monstruo":
		for k in 3:
			if q.cols[k] == null:
				out.append({"slot": k})
		return out
	if c.type == "reliquia":
		return q.mons()
	var sp = Spells.get_spell(c.id)
	if sp:
		match sp.t:
			"en": return en
			"em": return em
			"enface": return en + ["face"]
			"mine": return q.mons()
			"mineEgg": return q.cols.filter(func(x): return x != null and x.egg and x.counter < 3)
			"emCria": return em.filter(func(x): return x.form <= 2)
			"eggLow": return en.filter(func(x): return x.egg and x.counter <= 1)
			"graveMon": return ["none"] if q.grave.any(func(x): return x.type == "monstruo") and q.cols.has(null) else []
		return ["none"]
	return out


func play(q: PlayerState, c: Dictionary, t) -> void:
	var o = opp(q)
	q.mana -= cost(q, c)
	q.hand.erase(c)
	if c.type == "monstruo":
		var e = Ent.new(c, q.idx)
		e.shield = true
		if opts.get("fast_eggs", false) and e.counter < 1:
			e.counter = 1
		if q.egg_bonus and e.counter == 0:
			e.counter = 1
			q.egg_bonus = false
			L("Ventaja de segundo jugador: tu primer huevo empieza con 1 turno de incubación." if q.idx == 0 else "Ventaja de segundo jugador del rival: su primer huevo empieza con 1 turno de incubación.", q.idx)
		q.cols[t.slot] = e
		E("egg", {"e": e, "slot": t.slot})
		L("%s un huevo en la columna %d." % ["Pones" if q.idx == 0 else "El rival pone", t.slot + 1], q.idx)
		trap_egg(q, e)
		return
	if c.type == "reliquia":
		if trap_relic(q, c, t):
			return
		E("relic", {"e": t, "card": c})
		L("%s %s a %s." % ["Equipas" if q.idx == 0 else "El rival equipa", c.name, t.display_name()], q.idx)
		t.relics.append(c)
		var rl: Dictionary = c.get("rl", {})
		if rl.has("atk"): t.bonus += int(rl.atk)
		if rl.has("hp"):
			t.hp += int(rl.hp)
			t.hp_bonus += int(rl.hp)
		if rl.has("kw"): t.xkw.append(rl.kw)
		if rl.has("alfaKw") and t.form == 3: t.xkw.append(rl.alfaKw)
		if rl.get("draw", false): draw(q)
		return
	E("spell", {"p": q.idx, "card": c})
	q.grave.append(c)
	L("%s %s." % ["Lanzas" if q.idx == 0 else "El rival lanza", c.name], q.idx)
	for b in q.mons():
		if b.card.id == "buho":
			b.bonus += 1   # «cada vez que lances un hechizo»: cuenta aunque una trampa lo cancele
	if trap_spell(q, c):
		return
	Spells.run(c.id, self, q, o, t)


func cleave(q: PlayerState, col: int, a: int) -> void:
	var o = opp(q)
	for k in [col - 1, col + 1]:
		# los huevos protegidos (recién puestos) no reciben el golpe
		if k >= 0 and k < 3 and o.cols[k] and not (o.cols[k].egg and o.cols[k].shield):
			hurt(o.cols[k], a, "Hidra", true)


## Columnas vecinas que puede atacar el monstruo de col: solo si enfrente no hay nadie (o un huevo protegido).
func side_targets(q: PlayerState, col: int) -> Array:
	var out: Array = []
	var e = q.cols[col]
	if e == null or e.egg or not opts.get("lateral", GameConfig.RULE_LATERAL):
		return out
	var o = opp(q)
	var f0 = o.cols[col]
	if f0 and not (f0.egg and f0.shield):
		return out
	for k in [col - 1, col + 1]:
		if k >= 0 and k < 3 and o.cols[k] and not (o.cols[k].egg and o.cols[k].shield):
			out.append(k)
	return out


## Ataca con el monstruo de col. tcol = columna vecina a atacar (ataque lateral) o -1 para lo de enfrente.
func attack_one(q: PlayerState, col: int, tcol := -1) -> void:
	var e = q.cols[col]
	if e == null or e.egg or e.atk_done or atk_of(e) <= 0 or winner != -1:
		return
	e.atk_done = true
	var o = opp(q)
	var f0 = o.cols[col]
	if tcol >= 0 and tcol != col and side_targets(q, col).has(tcol):
		f0 = o.cols[tcol]
	else:
		tcol = col
	var f = null if (f0 and f0.egg and f0.shield) else f0
	var fly: bool = e.has_kw("vuelo") and not (f and not f.egg and f.has_kw("tentaculos"))
	var direct: bool = fly or f == null
	var res = trap_atk(q, e, direct)
	if res != "" or not q.cols.has(e):
		return
	var a = atk_of(e)
	if a <= 0:
		return
	if e.relics.any(func(r): return r.get("rl", {}).get("burn", false)):
		dmg_p(o, 1, "Corona de Brasas")
	if direct:
		E("atk", {"e": e, "face": true, "col": tcol})
		dmg_p(o, a, e.card.name)
		if e.has_kw("saqueo") and not q.deck.is_empty():
			draw(q)
		if e.card.clan == "dunas" and q.vinc("dunas"):
			discard_rand(o, 1, "Vínculo Dunas")
			dmg_p(o, 1, "Vínculo Dunas")
		if e.form == 3 and e.card.get("alfa") == "cleave":
			cleave(q, tcol, a)
		return
	E("atk", {"e": e, "target": f, "col": tcol})
	var ta = atk_of(f)
	var fhp0: int = f.hp
	if e.has_kw("veneno") and not f.egg and f.form < 3:
		poison(f)
	else:
		hurt(f, a, e.card.name, true, 3 if (e.has_kw("veneno") and not f.egg) else 0)
	var fdead: bool = not o.cols.has(f)
	if not fdead and e.has_kw("congelar") and f.hp < fhp0:   # solo si de verdad lo dañó
		freeze(f)
	if e.form == 3 and e.card.get("alfa") == "cleave":
		cleave(q, tcol, a)
	var ehp0: int = e.hp
	if ta > 0 and q.cols.has(e):
		if f.has_kw("veneno") and e.form < 3:
			poison(e)
		else:
			hurt(e, ta, "contraataque", true, 3 if f.has_kw("veneno") else 0)
	# Congelar del defensor: congela al que lo dañó (o al que dañó él en el contraataque)
	if q.cols.has(e) and not e.egg and f.has_kw("congelar") and (f.hp < fhp0 or fdead or e.hp < ehp0):
		freeze(e)
	if fdead and not f.egg and q.cols.has(e) and not e.egg and e.has_kw("devorar"):
		e.bonus += 1
		e.hp += 1
		e.hp_bonus += 1
		L("%s devora y gana +1/+1." % e.card.name, q.idx)


func end_turn() -> void:
	for q in p:
		for e in q.cols:
			if e:
				e.tmp = 0
				e.tkw = []
	turn_no += 1
	cur = 1 - cur


# ---------------------------------------------------------------- bot
## Ajustes del nivel Fácil: DuelScreen pasa opts.easy = ["hatch", "play", "trap"] (simulaciones y pruebas no los usan).
func easy(q: PlayerState, k: String) -> bool:
	return q.idx == 1 and bot_level == 1 and opts.get("easy", []).has(k)


func threat(q: PlayerState, col: int) -> int:
	var o = opp(q)
	var t = o.cols[col]
	if q.cols[col] and q.cols[col].shield:
		return 0
	if t and not t.egg and not t.has_kw("vuelo"):
		return atk_of(t)
	if t and t.egg and t.counter >= 1:
		var nf := mini(t.counter + 1, 3)
		return t.card.forms[nf - 1][0] + (alfa_atk() if nf == 3 else 0)
	return 0


func bot_hatch(q: PlayerState, i: int, e: Ent) -> bool:
	var form = mini(e.counter, 3)
	if threat(q, i) >= e.hp:
		return true
	# Fácil: impaciente, casi nunca espera al Alfa
	if easy(q, "hatch") and e.card.rar != "L":
		return true
	var want = 3 if (e.card.rar == "E" or e.card.rar == "L" or e.card.kw.has("coraza")) else 2
	if e.card.clan == "volcan" or e.card.clan == "dunas":
		want = 2 if ["E", "L", "R"].has(e.card.rar) else 1
	if e.card.get("alfa"):
		want = 3   # su efecto especial está en el Alfa
	if q.hp <= 8:
		want = mini(want, 2)
	if q.idx == 0 and opts.has("want0"):
		want = int(opts.want0)   # simulaciones: política fija de eclosión para el jugador 0 (tests/qa/alfa.gd)
	return form >= want


func val(c: Dictionary) -> int:
	if c.type == "trampa":
		return -10
	if c.type == "monstruo":
		return c.forms[2][0] + c.forms[2][1]
	return 6 + c.cost


func bot_runa(q: PlayerState):
	for c in q.hand:
		if c.type == "trampa":
			return c
	return null


func bot_opts(q: PlayerState, c: Dictionary) -> Array:
	var o = opp(q)
	var out: Array = []
	var en: Array = o.cols.filter(func(x): return x != null)
	var em: Array = en.filter(func(x): return not x.egg)
	if c.type == "monstruo":
		for col in 3:
			if q.cols[col] == null:
				var sc = 10 + (2 if terrain[col] == c.clan else 0) - threat(q, col)
				if c.kw.has("vuelo"):
					sc += 1
				out.append([{"slot": col}, maxi(1, sc)])
		return out
	if c.type == "reliquia":
		for t in q.mons():
			out.append([t, 5 + t.form])
		return out
	return Spells.bot_options(c.id, self, q, o, en, em)


## Mejor jugada [carta, objetivo] o null.
func bot_play(q: PlayerState):
	var best = null
	var bs = 0.0
	var all: Array = []
	for c in q.hand:
		if c.type == "trampa" or cost(q, c) > q.mana:
			continue
		for opt in bot_opts(q, c):
			if opt[1] > 0:
				all.append([c, opt[0]])
			if opt[1] > bs:
				best = [c, opt[0]]
				bs = opt[1]
	# Fácil: a veces elige una jugada cualquiera en vez de la mejor
	if easy(q, "play") and not all.is_empty() and rng.randf() < 0.35:
		return all[rng.randi_range(0, all.size() - 1)]
	if bot_level == 0 and not all.is_empty():
		if rng.randf() < 0.3:
			return null
		return all[rng.randi_range(0, all.size() - 1)]
	return best


func bot_attack(q: PlayerState, col: int) -> bool:
	if bot_level < 2:
		return true
	var e = q.cols[col]
	if e == null or e.egg:
		return true
	var o = opp(q)
	var f = o.cols[col]
	if f == null or f.egg or (e.has_kw("vuelo") and not f.has_kw("tentaculos")):
		return true
	var a = atk_of(e)
	var ta = atk_of(f)
	var kills: bool = a >= f.hp or e.has_kw("veneno")
	var dies: bool = ta >= e.hp or (f.has_kw("veneno") and e.form < 3)
	if kills and dies:
		# intercambio: solo si lo que destruye vale al menos lo que pierde
		return f.card.forms[2][0] + f.form >= e.card.forms[2][0] + e.form
	if kills:
		return true
	return not dies


## Juega el turno completo del bot (sin animaciones). Útil para simulaciones y tests.
## La interfaz usa los mismos pasos por separado para animar cada jugada.
func bot_full_turn(q: PlayerState) -> void:
	bot_hatch_phase(q)
	bot_prepare(q)
	for k in 12:
		if winner != -1 or not bot_main_step(q):
			break
	for c in 3:
		bot_attack_step(q, c)


## Paso 1: eclosiona los huevos que le conviene.
func bot_hatch_phase(q: PlayerState) -> void:
	for i in 3:
		bot_hatch_one(q, i)


## Eclosiona el huevo de la columna i si le conviene. Devuelve true si eclosionó.
func bot_hatch_one(q: PlayerState, i: int) -> bool:
	var e = q.cols[i]
	if e and e.egg and e.counter >= 1 and e.counter < 3 and bot_hatch(q, i, e):
		hatch(q, e, mini(e.counter, 3))
		return true
	return false


## Paso 2: descarta si tiene la mano llena, roba y pone una trampa.
func bot_prepare(q: PlayerState) -> void:
	if turn_no > 0 and q.hand.size() >= GameConfig.MAX_HAND:
		# la trampa que va a poner este turno no es la peor carta
		var keep = bot_runa(q) if can_runa(q) else null
		var worst = null
		for c in q.hand:
			if c == keep:
				continue
			if worst == null or val(c) < val(worst):
				worst = c
		if worst != null:
			discard(q, worst)
	draw_phase(q)
	if can_runa(q) and not q.hand.is_empty() and not (easy(q, "trap") and rng.randf() < 0.5):
		var r = bot_runa(q)
		if r:
			place_runa(q, r)


## Paso 3: juega una carta. Devuelve false si ya no quiere jugar nada.
func bot_main_step(q: PlayerState) -> bool:
	var a = bot_play(q)
	if a == null:
		return bot_incubar(q)
	play(q, a[0], a[1])
	return true


## Usa Incubar si le sobra maná: el huevo más avanzado.
func bot_incubar(q: PlayerState) -> bool:
	var ts := incubar_targets(q)
	if ts.is_empty() or bot_level == 0:
		return false
	var best = null
	for e in ts:
		if best == null or e.counter > best.counter:
			best = e
	incubar(q, best)
	return true


## Columna a la que conviene atacar (ataque lateral) o -1 para lo de enfrente.
func bot_side(q: PlayerState, col: int) -> int:
	var ts := side_targets(q, col)
	if ts.is_empty() or bot_level < 1:
		return -1
	var e: Ent = q.cols[col]
	var o: PlayerState = opp(q)
	var a := atk_of(e)
	var best := -1
	var bs := 0
	for k in ts:
		var f: Ent = o.cols[k]
		var sc := 0
		if f.egg:
			if a >= f.hp and f.counter >= 1:
				sc = 3 + f.counter * 2 + (f.card.forms[2][0] + f.card.forms[2][1]) / 3
		else:
			var kills: bool = a >= f.hp or (e.has_kw("veneno") and f.form < 3)
			var dies: bool = atk_of(f) >= e.hp or (f.has_kw("veneno") and e.form < 3)
			if kills and not dies:
				sc = 4 + atk_of(f)
		if sc > bs and sc > a:
			bs = sc
			best = k
	return best


## Paso 4: ataca con la columna c si le conviene. Devuelve true si atacó.
func bot_attack_step(q: PlayerState, c: int) -> bool:
	if winner == -1 and bot_attack(q, c):
		attack_one(q, c, bot_side(q, c))
		return true
	return false


## Simula una partida bot contra bot. Devuelve la partida terminada.
static func simulate(deck_a: Array, deck_b: Array, options: Dictionary = {}) -> Game:
	var g = Game.new(deck_a, deck_b, options)
	if options.get("mulligan", true):
		for q in g.p:
			g.mulligan(q, g.bot_mulligan(q))
	var guard = 0
	while g.winner == -1 and guard < 120:
		guard += 1
		var q: PlayerState = g.p[g.cur]
		g.start_turn(q)
		if g.winner != -1:
			break
		g.bot_full_turn(q)
		g.ev.clear()
		if g.winner == -1:
			g.end_turn()
	return g
