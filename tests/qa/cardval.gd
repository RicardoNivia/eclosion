extends SceneTree
## Valor por copia de cartas: baraja de su facción con 3 copias contra la misma sin ella, vs las 8 facciones.
## Args: n id1 id2 ...
func _init():
	Data.ensure_loaded()
	var args := OS.get_cmdline_user_args()
	var n := int(args[0])
	var opp := {}
	for k in Data.clans:
		opp[k] = Rules.auto_deck([k])
	for ai in range(1, args.size()):
		var id: String = args[ai]
		var c: Dictionary = Data.by_id[id]
		var k: String = c.clan
		var w: Array = Rules.auto_deck([k]).filter(func(x): return x != id)
		var pool: Array = Data.cards.filter(func(x): return x.clan == k and x.id != id and not x.get("pass", false))
		pool.sort_custom(func(a, b): return int(a.get("peso", 0)) > int(b.get("peso", 0)))
		for p in pool:
			while w.size() < 30 and w.count(p.id) < 3:
				w.append(p.id)
		w.sort_custom(func(a, b): return int(Data.by_id[a].get("peso", 0)) > int(Data.by_id[b].get("peso", 0)))
		var with: Array = w.slice(0, 27) + [id, id, id]
		var res := []
		for deck in [w, with]:
			var wins := 0
			var tot := 0
			for o in opp:
				for i in n:
					var g := Game.simulate(deck, opp[o], {"seed": i * 613 + tot, "bot": 2})
					tot += 1
					if g.winner == 0: wins += 1
			res.append(100.0 * wins / tot)
		print("%-14s %-8s sin %5.1f  con %5.1f  por copia %+5.1f" % [id, k, res[0], res[1], (res[1] - res[0]) / 3.0])
	quit()
