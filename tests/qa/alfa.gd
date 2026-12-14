extends SceneTree
## Uso: -s tests/qa/alfa.gd -- n [alfa_atk alfa_hp]
## Política de eclosión del jugador 0 (want0 = 1 rápido, 2, 3 esperar Alfa) frente al bot normal. Barajas mono, todas contra todas.
func _init():
	Data.ensure_loaded()
	var args := OS.get_cmdline_user_args()
	var n := int(args[0])
	var extra := {}
	if args.size() > 2: extra = {"alfa_atk": int(args[1]), "alfa_hp": int(args[2])}
	var ks: Array = Data.clans
	var decks := {}
	for k in ks: decks[k] = Rules.auto_deck([k])
	for want in [0, 1, 2, 3]:
		var w := 0
		var tot := 0
		var rounds := 0
		var seed := 0
		var perk := {}
		for a in ks:
			for b in ks:
				for r in n:
					seed += 1
					var o := {"seed": seed * 104729, "bot": 2}
					if want > 0: o["want0"] = want
					o.merge(extra, true)
					var g := Game.new(decks[a], decks[b], o)
					for qq in g.p: g.mulligan(qq, g.bot_mulligan(qq))
					var guard := 0
					while g.winner == -1 and guard < 120:
						guard += 1
						var q: PlayerState = g.p[g.cur]
						g.start_turn(q)
						if g.winner == -1: g.bot_full_turn(q)
						g.ev.clear()
						if g.winner == -1: g.end_turn()
					tot += 1
					rounds += g.turn_no
					if g.winner == 0:
						w += 1
						perk[a] = perk.get(a, 0) + 1
		var line := "want0=%d  gana %.1f%%  rondas %.2f  n=%d | " % [want, 100.0 * w / tot, rounds / 2.0 / tot, tot]
		for k in ks: line += "%s %.0f " % [k, 100.0 * perk.get(k, 0) / (8 * n)]
		print(line)
	quit()
