extends SceneTree
## Victorias de cada baraja automática (8 de una facción + 28 parejas) contra todas las demás. Args: n
func _init():
	Data.ensure_loaded()
	var args := OS.get_cmdline_user_args()
	var n := int(args[0]) if args.size() > 0 else 6
	var ks: Array = Data.clans
	var decks := []
	for i in ks.size():
		decks.append([ks[i]])
		for j in range(i + 1, ks.size()):
			decks.append([ks[i], ks[j]])
	var built := decks.map(func(d): return Rules.auto_deck(d))
	var w := []
	w.resize(decks.size()); w.fill(0)
	var t := []
	t.resize(decks.size()); t.fill(0)
	for a in decks.size():
		for b in decks.size():
			if a == b: continue
			for i in n:
				var g := Game.simulate(built[a], built[b], {"seed": i * 977 + a * 31 + b, "bot": 2})
				t[a] += 1; t[b] += 1
				if g.winner == 0: w[a] += 1
				elif g.winner == 1: w[b] += 1
	var rows := []
	for a in decks.size():
		rows.append([100.0 * w[a] / t[a], "+".join(decks[a])])
	rows.sort_custom(func(x, y): return x[0] > y[0])
	for r in rows.slice(0, 6) + ["..."] + rows.slice(rows.size() - 4):
		print(r if r is String else "%5.1f  %s" % r)
	quit()
