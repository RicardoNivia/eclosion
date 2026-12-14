extends SceneTree
## Políticas de jugador humano contra cada dificultad. Uso: -s sim.gd -- N
var MUL := false

func _initialize() -> void:
	Data.ensure_loaded()
	var N := 160
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		N = int(a[0])
	var g0 = Game.new(Rules.starter_deck("volcan"), Rules.starter_deck("cielo"), {})
	MUL = g0.has_method("mulligan")
	var difs := {
		"facil": {"bot": 1, "clans": 1, "easy": ["hatch", "play", "trap"], "simple": true, "bot_hp": 0},
		"normal": {"bot": 2, "clans": 1, "bot_hp": 0},
		"dificil": {"bot": 3, "clans": 2, "bot_hp": 3},
	}
	for mode in ["alfa", "listo", "dorado", "novato", "medio"]:
		var line := "MODO %-7s" % mode
		for dk in difs:
			var dif: Dictionary = difs[dk]
			var wins := 0
			var rounds := 0
			for i in N:
				var clan: String = Data.clans[i % 8]
				var mine := Rules.starter_deck(clan)
				var others: Array = Data.clans.filter(func(k): return k != clan)
				seed(i * 13 + 5)
				others.shuffle()
				var ec: Array = others.slice(0, dif.clans)
				var ed: Array = Rules.auto_deck_simple(ec) if dif.get("simple", false) else Rules.auto_deck(ec)
				var g := Game.new(mine, ed, {"bot": dif.bot, "easy": dif.get("easy", []), "bot_hp": dif.bot_hp, "seed": i * 7 + 1})
				var me: PlayerState = g.p[0]
				var bot: PlayerState = g.p[1]
				if MUL:
					if mode == "medio":
						g.mulligan(me, g.bot_mulligan(me))
					g.mulligan(bot, g.bot_mulligan(bot))
				var guard := 0
				while g.winner == -1 and guard < 80:
					guard += 1
					var q: PlayerState = g.p[g.cur]
					g.start_turn(q)
					if g.winner != -1:
						break
					if q.idx == 1:
						g.bot_full_turn(q)
					else:
						_human(g, me, mode)
					if g.winner != -1:
						break
					g.end_turn()
				if g.winner == 0:
					wins += 1
				rounds += g.turn_no / 2 + 1
			line += "  %s %3.0f%% (%.1f r)" % [dk, 100.0 * wins / N, float(rounds) / N]
		print(line)
	quit()

func _human(g: Game, me: PlayerState, mode: String) -> void:
	for i in 3:
		var e = me.cols[i]
		if e == null or not e.egg or e.counter < 1 or e.counter >= 3:
			continue
		match mode:
			"listo":
				g.hatch(me, e, mini(e.counter, 2))
			"dorado", "novato":
				if g.threat(me, i) >= e.hp:
					g.hatch(me, e, mini(e.counter, 2))
			"medio":
				if g.bot_hatch(me, i, e):
					g.hatch(me, e, mini(e.counter, 2))
	if me.hand.size() >= GameConfig.MAX_HAND and g.turn_no > 0:
		var w: Dictionary = me.hand[0]
		for c in me.hand:
			if g.val(c) < g.val(w):
				w = c
		g.discard(me, w)
	g.draw_phase(me)
	var k := 0
	while g.winner == -1 and k < 12:
		k += 1
		var a = null
		if mode == "novato":
			# juega algo legal al azar (trampa incluida si puede)
			var opts: Array = []
			for c in me.hand:
				if c.type == "trampa":
					if g.can_runa(me, c):
						opts.append([c, null])
					continue
				if g.cost(me, c) > me.mana:
					continue
				for t in g.targets(me, c):
					opts.append([c, t])
			if not opts.is_empty():
				a = opts[g.rng.randi_range(0, opts.size() - 1)]
		else:
			a = g.bot_play(me)
			if a == null and g.can_runa(me):
				var r = g.bot_runa(me)
				if r:
					a = [r, null]
		if a == null:
			if mode == "medio" and g.has_method("bot_incubar") and g.bot_incubar(me):
				continue
			break
		if a[0].type == "trampa":
			g.place_runa(me, a[0])
		else:
			g.play(me, a[0], a[1])
	for c in 3:
		var e = me.cols[c]
		if g.winner == -1 and e != null and not e.egg and not e.atk_done and g.atk_of(e) > 0:
			if mode == "medio" and g.bot_level >= 2 and not g.bot_attack(me, c):
				continue
			g.attack_one(me, c)
