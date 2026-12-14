extends SceneTree
## Victorias por facción con el bot real (Game.simulate) y el auto_deck actual. Args: n [bot] [opts extra como k=v]
func _init():
	Data.ensure_loaded()
	var args := OS.get_cmdline_user_args()
	var n := int(args[0]) if args.size() > 0 else 30
	var bot := int(args[1]) if args.size() > 1 else 2
	var extra := {}
	for i in range(2, args.size()):
		var kv: PackedStringArray = args[i].split("=")
		extra[kv[0]] = true if kv[1] == "true" else int(kv[1])
	var ks: Array = Data.clans
	var decks := {}
	for k in ks:
		decks[k] = Rules.auto_deck([k])
	var w := {}
	var first := 0
	var tot := 0
	var rounds := 0
	for a in ks:
		w[a] = 0
	for ia in ks.size():
		for ib in ks.size():
			if ia == ib: continue
			for i in n:
				var o := {"seed": i * 131 + ia * 17 + ib, "bot": bot}
				o.merge(extra)
				var g := Game.simulate(decks[ks[ia]], decks[ks[ib]], o)
				tot += 1
				rounds += g.turn_no
				if g.winner == 0: w[ks[ia]] += 1
				else: w[ks[ib]] += 1
				if g.winner == g.first: first += 1
	var line := ""
	for k in ks:
		line += "%s %.1f  " % [k, 100.0 * w[k] / (2.0 * n * (ks.size() - 1))]
	print("bot%d %s | primero %.1f%% | rondas %.2f" % [bot, extra, 100.0 * first / tot, rounds / 2.0 / tot])
	print(line)
	quit()
