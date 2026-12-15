## Pruebas automáticas del motor de reglas. Ejecutar:
##   godot --headless --path . -s tests/run_tests.gd
extends SceneTree

var fails := 0
var passes := 0


func check(cond: bool, msg: String) -> void:
	if cond:
		passes += 1
	else:
		fails += 1
		printerr("FALLA: ", msg)


func _init() -> void:
	Data.ensure_loaded()
	test_data()
	test_decks()
	test_rules()
	test_rules2()
	test_mulligan()
	test_tutorial()
	test_rules3()
	test_balance_qa()
	test_simulation()
	print("\n%d pruebas OK, %d fallas" % [passes, fails])
	quit(1 if fails > 0 else 0)


func test_data() -> void:
	check(Data.cards.size() == 131, "hay 131 cartas (hay %d)" % Data.cards.size())
	for c in Data.cards:
		check(Data.art(c.id) != null, "ilustración de " + c.id)
		if c.type == "hechizo":
			check(Spells.get_spell(c.id) != null, "efecto del hechizo " + c.id)


func test_decks() -> void:
	for k in Data.clans:
		var d := Rules.auto_deck([k])
		check(d.size() == 30, "baraja automática de %s tiene 30 (tiene %d)" % [k, d.size()])
		check(Rules.deck_error(d) == "", "baraja de %s válida: %s" % [k, Rules.deck_error(d)])
	var mix := Rules.auto_deck(["volcan", "glaciar"])
	check(Rules.deck_error(mix) == "", "baraja de 2 facciones válida")
	check(Rules.deck_error(Rules.auto_deck(["volcan"]).slice(0, 20)) != "", "baraja de 20 es inválida")
	# editor de barajas
	var lobo3 := ["lobo", "lobo", "lobo"]
	check(Rules.can_add(lobo3, "lobo") != "", "no deja una cuarta copia")
	check(Rules.can_add(["lobo"], "lobo", {"lobo": 1}) != "", "no deja más copias de las que tienes")
	var two: Array = [Data.cards.filter(func(c): return c.clan == "volcan")[0].id, Data.cards.filter(func(c): return c.clan == "glaciar")[0].id]
	var third: String = Data.cards.filter(func(c): return c.clan == "abismo")[0].id
	check(Rules.can_add(two, third) != "", "no deja una tercera facción")
	check(Rules.can_add(two, two[0]) == "", "deja agregar de una facción que ya está")
	# límites de composición
	for k in Data.clans:
		for d2 in [Rules.auto_deck([k]), Rules.starter_deck(k)]:
			var t := Rules.type_counts(d2)
			check(t.monstruo >= GameConfig.MIN_MONSTERS and t.trampa <= GameConfig.MAX_TRAPS and t.hechizo <= GameConfig.MAX_SPELLS and t.reliquia <= GameConfig.MAX_RELICS, "composición jugable en %s: %s" % [k, t])
	var spells: Array = Data.cards.filter(func(c): return c.type == "hechizo" and c.clan == "volcan").map(func(c): return c.id)
	var many: Array = []
	for sid in spells:
		for i in GameConfig.MAX_COPIES:
			many.append(sid)
	many = many.slice(0, GameConfig.MAX_SPELLS)
	if many.size() == GameConfig.MAX_SPELLS:
		check(Rules.can_add(many, spells[0]) != "", "no deja pasar el tope de hechizos")
	var leg: Array = Data.cards.filter(func(c): return c.rar == "L")
	var lg: Array = [leg[0].id, leg[0].id]
	check(Rules.can_add(lg, leg[0].id) != "", "máximo %d copias de una Legendaria" % GameConfig.MAX_LEGEND_COPIES)
	var nomon: Array = []
	for c in Data.cards.filter(func(c): return c.type != "monstruo" and (c.clan == "volcan" or c.clan == "pantano")):
		for i in GameConfig.MAX_COPIES:
			if Rules.can_add(nomon, c.id) == "":
				nomon.append(c.id)
	check(nomon.size() <= GameConfig.DECK_SIZE - GameConfig.MIN_MONSTERS, "deja sitio para %d monstruos (%d no monstruos)" % [GameConfig.MIN_MONSTERS, nomon.size()])
	var filled := Rules.fill_deck(["lobo"])
	check(filled.size() == GameConfig.DECK_SIZE and Rules.deck_error(filled) == "", "autocompletar deja una baraja válida")
	check(Rules.deck_clans(filled)[0] == "volcan", "la facción principal se detecta")
	for k in Data.clans:
		var sd := Rules.starter_deck(k)
		check(Rules.deck_error(sd) == "", "baraja inicial de %s válida: %s" % [k, Rules.deck_error(sd)])


func test_rules() -> void:
	var g := Game.new(Rules.auto_deck(["volcan"]), Rules.auto_deck(["abismo"]), {"seed": 7})
	var me: PlayerState = g.p[0]
	var c: Dictionary = Data.card("lobo")
	me.hand.append(c)
	me.mana = 5
	g.play(me, c, {"slot": 0})
	var e: Ent = me.cols[0]
	check(e != null and e.egg, "jugar un monstruo pone un huevo")
	check(e.counter == 1, "Prisa: el huevo empieza con 1 turno")
	check(e.shield, "huevo recién puesto está protegido")
	g.hatch(me, e, 1)
	check(not e.egg and e.atk == 2 and e.hp == 2, "eclosiona como Cría 2/2")
	var hp0: int = g.p[1].hp
	g.p[1].cols = [null, null, null]
	g.p[1].runas.clear()
	g.attack_one(me, 0)
	check(g.p[1].hp < hp0, "ataca directo si la columna rival está vacía")
	# Veneno contra un Alfa hace 3 de daño en vez de destruirlo
	var g2 := Game.new(Rules.auto_deck(["pantano"]), Rules.auto_deck(["volcan"]), {"seed": 3})
	var rana := Ent.new(Data.card("rana"), 0)
	g2.hatch(g2.p[0], rana, 1)
	g2.p[0].cols[0] = rana
	var toro := Ent.new(Data.card("toro"), 1)
	g2.p[1].cols[0] = toro
	g2.hatch(g2.p[1], toro, 3)
	var thp := toro.hp
	g2.p[1].runas.clear()
	g2.attack_one(g2.p[0], 0)
	check(g2.p[1].cols[0] == toro and toro.hp == thp - 3, "Veneno hace 3 de daño a un Alfa")


## Reglas del análisis de jugabilidad: Alfa al instante, Tumba, Escarcha, Incubar, ataque lateral, Cría con ímpetu.
## Ajustes de la revisión de jugabilidad: Pisotón, Maldición e Incubar.
func test_balance_qa() -> void:
	var g := Game.new(Rules.auto_deck(["volcan"]), Rules.auto_deck(["pantano"]), {"seed": 7})
	var a: PlayerState = g.p[0]
	var b: PlayerState = g.p[1]
	a.cols = [null, null, null]
	a.hand = [Data.card("zorro"), Data.card("fenix")]
	a.mana = 5
	b.runas = [Data.card("pisoton")]
	g.play(a, Data.card("zorro"), {"slot": 0})
	check(a.cols[0] == null, "Pisotón destruye un huevo Común")
	b.runas = [Data.card("pisoton")]
	var hp_egg: int = Ent.new(Data.card("fenix"), 0).hp
	g.play(a, Data.card("fenix"), {"slot": 1})
	check(a.cols[1] != null and a.cols[1].hp == hp_egg - 2, "Pisotón solo daña 2 a un huevo Legendario")
	# Incubar: un huevo con 2 turnos ya no se puede incubar
	var e := Ent.new(Data.card("toro"), 0)
	e.counter = 2
	a.cols[2] = e
	a.mana = 5
	a.incubar_done = false
	check(not g.incubar_targets(a).has(e), "Incubar no se ofrece para un huevo con 2 turnos")
	e.counter = 1
	check(g.incubar_targets(a).has(e), "Incubar sí se ofrece para un huevo con 1 turno")
	# Maldición: −1 de ataque
	var m := Ent.new(Data.card("toro"), 0)
	g.hatch(a, m, 2)
	a.cols[0] = m
	var atk0: int = g.atk_of(m)
	b.runas = [Data.card("maldicion")]
	g.trap_atk(a, m, false)
	check(g.atk_of(m) == atk0 - 1, "Maldición quita 1 de ataque")


## Cambio de mano inicial: mismo tamaño de mano y de mazo, y las cartas devueltas quedan en el mazo.
## El tutorial juega un duelo armado: mazos en orden, empieza el jugador, terreno y vidas fijos.
func test_tutorial() -> void:
	var g := Game.new(DuelTutorial.PLAYER_DECK, DuelTutorial.BOT_DECK, DuelTutorial.OPTS)
	var me: PlayerState = g.p[0]
	check(g.first == 0, "tutorial: empieza el jugador")
	check(g.terrain == DuelTutorial.OPTS.terrain, "tutorial: terreno fijo")
	check(me.hand.map(func(c): return c.id) == DuelTutorial.PLAYER_DECK.slice(0, GameConfig.HAND_FIRST), "tutorial: mano inicial en orden")
	check(me.deck.back().id == DuelTutorial.PLAYER_DECK[GameConfig.HAND_FIRST], "tutorial: la próxima carta robada es la siguiente de la lista")
	check(me.hp == 24 and g.p[1].hp == 12, "tutorial: vidas 24 y 12")
	for id in DuelTutorial.PLAYER_DECK + DuelTutorial.BOT_DECK:
		check(Data.by_id.has(id), "tutorial: la carta %s existe" % id)


func test_mulligan() -> void:
	var g := Game.new(Rules.auto_deck(["volcan"]), Rules.auto_deck(["abismo"]), {"seed": 3})
	var q: PlayerState = g.p[0]
	var n_hand: int = q.hand.size()
	var n_deck: int = q.deck.size()
	var back: Array = q.hand.slice(0, 2)
	var n := g.mulligan(q, back)
	check(n == 2 and q.hand.size() == n_hand and q.deck.size() == n_deck, "cambio de mano: misma cantidad de cartas en mano y mazo")
	check(back.all(func(c): return q.deck.has(c)), "cambio de mano: las cartas devueltas vuelven al mazo")
	check(g.mulligan(q, []) == 0 and q.hand.size() == n_hand, "cambio de mano: mantener no cambia nada")
	var b: PlayerState = g.p[1]
	var out: Array = g.bot_mulligan(b)
	check(out.all(func(c): return b.hand.has(c)), "el bot solo cambia cartas de su mano")
	g.mulligan(b, out)
	check(b.hand.size() + b.deck.size() == GameConfig.DECK_SIZE, "cambio de mano del bot: no se pierden cartas")


func test_rules2() -> void:
	var g := Game.new(Rules.auto_deck(["volcan"]), Rules.auto_deck(["abismo"]), {"seed": 11})
	var me: PlayerState = g.p[0]
	g.p[1].runas.clear()
	check(me.hp == GameConfig.HP + GameConfig.MONO_HP, "baraja de una facción empieza con %d de vida" % (GameConfig.HP + GameConfig.MONO_HP))
	var egg := Ent.new(Data.card("toro"), 0)
	egg.counter = 2
	me.cols[0] = egg
	Spells.run("calor", g, me, g.p[1], egg)
	check(not egg.egg and egg.form == 3, "Calor del Nido sobre un huevo con 2 turnos: nace Alfa al instante")
	# Tumba: el monstruo vuelve como huevo a su columna
	me.runas = [Data.card("tumba")]
	g.kill(egg)
	check(me.cols[0] != null and me.cols[0].egg, "Tumba: vuelve como huevo a su columna")
	# Escarcha ya no cancela el ataque
	var g2 := Game.new(Rules.auto_deck(["volcan"]), Rules.auto_deck(["glaciar"]), {"seed": 5})
	var a: PlayerState = g2.p[0]
	var b: PlayerState = g2.p[1]
	b.runas = [Data.card("escarcha")]
	var m := Ent.new(Data.card("toro"), 0)
	g2.hatch(a, m, 3)
	m.hp = 20
	a.cols[1] = m
	b.cols = [null, null, null]
	var hp0: int = b.hp
	g2.attack_one(a, 1)
	check(b.hp < hp0 and m.frozen, "Escarcha daña y congela, pero el ataque sigue")
	# reglas en estudio: apagadas por defecto, se encienden con opts
	check(g2.side_targets(a, 0).is_empty(), "ataque lateral apagado por defecto")
	a.cols[2] = Ent.new(Data.card("toro"), 0)
	a.mana = 5
	check(GameConfig.RULE_INCUBAR == (not g2.incubar_targets(a).is_empty()), "Incubar sigue a GameConfig.RULE_INCUBAR")
	var g3 := Game.new(Rules.auto_deck(["volcan"]), Rules.auto_deck(["abismo"]), {"seed": 2, "incubar": true, "lateral": true, "cria_rush": 1})
	var p0: PlayerState = g3.p[0]
	var p1: PlayerState = g3.p[1]
	p1.runas.clear()
	var e2 := Ent.new(Data.card("toro"), 0)
	e2.counter = 1
	p0.cols[2] = e2
	p0.mana = 5
	g3.incubar(p0, e2)
	check(e2.counter == 2 and p0.mana == 5 - GameConfig.INCUBAR_COST and g3.incubar_targets(p0).is_empty(), "Incubar avanza el huevo, cuesta maná y es 1 vez por turno")
	var c3 := Ent.new(Data.card("toro"), 0)
	p0.cols[0] = c3
	g3.hatch(p0, c3, 1)
	check(g3.atk_of(c3) >= c3.card.forms[0][0] + 1, "Cría con +1 de ataque el turno en que nace")
	var t := Ent.new(Data.card("lobo"), 1)
	g3.hatch(p1, t, 2)
	p1.cols = [null, t, null]
	check(g3.side_targets(p0, 0) == [1], "ataque lateral: con la columna de enfrente vacía puede golpear la vecina")
	var thp: int = t.hp
	g3.attack_one(p0, 0, 1)
	check(not p1.cols.has(t) or t.hp < thp, "el ataque lateral golpea a la columna vecina")


## Errores de reglas que encontró el agente veterano (revisión de e011fb9).
func _duel(a: String, b: String) -> Game:
	var g := Game.new(Rules.auto_deck([a]), Rules.auto_deck([b]), {"seed": 3})
	for q in g.p:
		q.runas.clear()
		q.cols = [null, null, null]
	return g


func _born(g: Game, side: int, id: String, form: int, col: int) -> Ent:
	var e := Ent.new(Data.card(id), side)
	g.p[side].cols[col] = e
	g.hatch(g.p[side], e, form)
	return e


func test_rules3() -> void:
	# vida máxima del Alfa incluye su premio: Regenera lo devuelve a su tope
	var g := _duel("pantano", "volcan")
	var tor := _born(g, 0, "tortuga", 3, 0)
	var full: int = tor.hp
	check(g.max_hp_of(tor) == full, "vida máxima del Alfa incluye el +%d de premio" % GameConfig.ALFA_HP)
	tor.hp -= 3
	g.start_turn(g.p[0])
	check(tor.hp == full, "Regenera devuelve al Alfa a toda su vida")
	# Cráneo Maldito: revive aunque el monstruo ya haya revivido
	g = _duel("cripta", "volcan")
	var esq := _born(g, 0, "esqueleto", 2, 1)
	esq.revived = true
	g.p[0].mana = 5
	g.play(g.p[0], Data.card("craneo"), esq)
	g.kill(esq)
	check(g.p[0].cols[1] != null and g.p[0].cols[1].egg, "Cráneo Maldito revive a un monstruo que ya revivió")
	g.kill(g.p[0].cols[1])
	check(g.p[0].cols[1] == null, "sin la reliquia ya no vuelve a revivir")
	# Veneno contra un Alfa de Glaciar con Vínculo: al menos 3
	g = _duel("pantano", "glaciar")
	var ser := _born(g, 0, "serpiente", 2, 0)
	var yeti := _born(g, 1, "yeti", 3, 0)
	_born(g, 1, "mamut", 1, 1)
	var y0: int = yeti.hp
	g.attack_one(g.p[0], 0)
	check(y0 - yeti.hp >= 3 or not g.p[1].cols.has(yeti), "Veneno hace al menos 3 a un Alfa aunque Glaciar reduzca el daño")
	# congelado visible el turno que no ataca
	g = _duel("volcan", "glaciar")
	var lob := _born(g, 0, "lobo", 2, 0)
	g.freeze(lob)
	g.start_turn(g.p[0])
	check(lob.frozen_now and lob.atk_done, "el congelado se ve en el turno en que no ataca")
	g.end_turn()
	g.end_turn()
	g.start_turn(g.p[0])
	check(not lob.frozen_now and not lob.atk_done, "al turno siguiente ya ataca y no se ve congelado")
	# Batirreina Alfa ignora Corriente Abisal
	g = _duel("abismo", "abismo")
	var bat := _born(g, 0, "batirreina", 3, 0)
	g.p[1].runas = [Data.card("corrienteab")]
	g.p[0].mana = 5
	g.play(g.p[0], Data.card("colmillo"), bat)
	check(bat.relics.size() == 1 and g.p[1].runas.size() == 1, "Batirreina Alfa conserva su reliquia contra Corriente Abisal")
	# Búho cuenta el hechizo aunque Espejo lo cancele
	g = _duel("cielo", "cielo")
	var buho := _born(g, 0, "buho", 2, 0)
	var a0: int = g.atk_of(buho)
	_born(g, 1, "lobo", 1, 1)
	g.p[1].runas = [Data.card("espejo")]
	g.p[0].mana = 5
	g.play(g.p[0], Data.card("llamarada"), g.p[1].cols[1])
	check(g.atk_of(buho) == a0 + 1, "Búho gana ataque aunque Espejo cancele el hechizo")
	# Semilla: la vida que da se conserva si el huevo nace Alfa
	g = _duel("bosque", "volcan")
	var egg := Ent.new(Data.card("oso"), 0)
	egg.counter = 2
	g.p[0].cols[0] = egg
	Spells.run("semilla", g, g.p[0], g.p[1], egg)
	check(not egg.egg and egg.hp == egg.card.forms[2][1] + GameConfig.ALFA_HP + 2, "Semilla: el Alfa nace con los +2 de vida")


func test_simulation() -> void:
	var wins := {}
	var n := 0
	var errs := 0
	for a in Data.clans:
		wins[a] = 0
	for i in 160:
		var a: String = Data.clans[i % 8]
		var b: String = Data.clans[(i / 8 + 1 + i) % 8]
		if a == b:
			continue
		var g := Game.simulate(Rules.auto_deck([a]), Rules.auto_deck([b]), {"seed": i})
		if g.winner == -1:
			errs += 1
		elif g.winner == 0:
			wins[a] += 1
		n += 1
	check(errs < n * 0.05, "las simulaciones terminan con ganador (%d sin ganador de %d)" % [errs, n])
	print("Simulaciones: ", n, " partidas, victorias como jugador 1 por facción: ", wins)
