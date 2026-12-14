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
