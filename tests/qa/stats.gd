extends SceneTree
## QA: estadísticas instrumentadas. Args: modo n [k=v opts]
## modos: stats (mono+pares, round robin), cards (barajas al azar, pendiente por copia), mvp (mono vs pares)

var ex := {}


func play_game(da: Array, db: Array, o: Dictionary) -> Dictionary:
	var g := Game.new(da, db, o)
	if g.has_method("mulligan") and o.get("mulligan", true):
		for qq in g.p:
			g.mulligan(qq, g.bot_mulligan(qq))
	var st := []
	for i in 2:
		st.append({"waste": 0, "tn": 0, "alfa": 0, "hat": 0, "inc": 0, "inc_after": {1: 0, 2: 0, 3: 0}, "dead": 0, "inc_alfa": 0})
	var minlead := [0, 0]   # peor desventaja de vida de cada jugador
	var guard := 0
	var inc_eggs := {}
	while g.winner == -1 and guard < 120:
		guard += 1
		var q: PlayerState = g.p[g.cur]
		g.start_turn(q)
		var pre := {}
		for x in q.cols:
			if x != null and x.egg: pre[x.id] = x.counter
		if g.winner == -1:
			g.bot_full_turn(q)
		var acted := false
		for e in g.ev:
			match e.t:
				"hatch":
					var en: Ent = e.e
					st[en.owner].hat += 1
					if en.form == 3:
						st[en.owner].alfa += 1
						if inc_eggs.has(en.id): st[en.owner].inc_alfa += 1
				"incubar":
					st[q.idx].inc += 1
					var pc: int = clampi(int(pre.get(e.e.id, 0)) + 1, 1, 3)
					st[q.idx].inc_after[pc] += 1
					inc_eggs[e.e.id] = true
					acted = true
				"spell", "relic", "runa", "atk":
					acted = true
				"egg":
					if e.e.owner == q.idx: acted = true
		if g.winner == -1:
			st[q.idx].tn += 1
			st[q.idx].waste += q.mana
			if not acted and q.turns > 1: st[q.idx].dead += 1
		for i in 2:
			minlead[i] = mini(minlead[i], g.p[i].hp - g.p[1 - i].hp)
		g.ev.clear()
		if g.winner == -1:
			g.end_turn()
	return {"g": g, "st": st, "minlead": minlead}


func base_opts(seed: int) -> Dictionary:
	var o := {"seed": seed, "bot": 2}
	o.merge(ex, true)
	return o


func _init():
	Data.ensure_loaded()
	var args := OS.get_cmdline_user_args()
	var mode: String = args[0] if args.size() > 0 else "stats"
	var n := int(args[1]) if args.size() > 1 else 10
	for i in range(2, args.size()):
		var kv: PackedStringArray = args[i].split("=")
		ex[kv[0]] = true if kv[1] == "true" else (false if kv[1] == "false" else int(kv[1]))
	if int(ex.get("glac", 0)) >= 1:
		Data.by_id["yeti"].forms[2] = [4, 8]
		Data.by_id["foca"].forms[1] = [3, 4]
		Data.by_id["sierpe"].forms[2] = [5, 7]
	if int(ex.get("glac", 0)) >= 2:
		Data.by_id["loboescarcha"].forms[2] = [5, 5]
	if int(ex.get("crip", 0)) >= 1:
		Data.by_id["dragonhueso"].forms[2] = [4, 6]
	if int(ex.get("bos", 0)) >= 1:
		Data.by_id["hongo"].forms = [[1, 3], [2, 4], [3, 5]]
		Data.by_id["ciervo"].forms = [[2, 3], [3, 4], [4, 6]]
	if int(ex.get("cheap", 0)) >= 1:
		Data.by_id["tormenta"].cost = 3
		Data.by_id["cienaga"].cost = 1
	match mode:
		"stats": stats(n)
		"cards": cards(n)
	quit()


func stats(n: int) -> void:
	var ks: Array = Data.clans
	var decks := {}
	for k in ks:
		decks[k] = Rules.auto_deck([k])
	for i in ks.size():
		for j in range(i + 1, ks.size()):
			decks[ks[i] + "+" + ks[j]] = Rules.auto_deck([ks[i], ks[j]])
	var names: Array = decks.keys()
	var w := {}
	var gp := {}
	for k in names:
		w[k] = 0
		gp[k] = 0
	var tot := 0
	var first := 0
	var rounds := 0
	var waste := 0.0
	var tns := 0
	var alfa := 0
	var hat := 0
	var inc := 0
	var incaf := {1: 0, 2: 0, 3: 0}
	var inc_alfa := 0
	var dead := 0
	var comeback := 0
	var mono_vs_pair := [0, 0]
	var short := 0
	var long := 0
	var clanw := {}
	var clang := {}
	var seed := 0
	for a in names:
		for b in names:
			if a == b: continue
			for r in n:
				seed += 1
				var res := play_game(decks[a], decks[b], base_opts(seed * 7919))
				var g: Game = res.g
				tot += 1
				gp[a] += 1
				gp[b] += 1
				var wn: String = a if g.winner == 0 else b
				w[wn] += 1
				if g.winner == g.first: first += 1
				rounds += g.turn_no
				if g.turn_no / 2.0 <= 4.5: short += 1
				if g.turn_no / 2.0 >= 9: long += 1
				if res.minlead[g.winner] <= -6: comeback += 1
				for s in res.st:
					waste += s.waste
					tns += s.tn
					alfa += s.alfa
					hat += s.hat
					inc += s.inc
					inc_alfa += s.inc_alfa
					dead += s.dead
					for k in incaf: incaf[k] += s.inc_after[k]
				var am: bool = not a.contains("+")
				var bm: bool = not b.contains("+")
				if am != bm:
					mono_vs_pair[1] += 1
					if (am and g.winner == 0) or (bm and g.winner == 1): mono_vs_pair[0] += 1
				for pair in [[a, 0], [b, 1]]:
					for k in pair[0].split("+"):
						clang[k] = clang.get(k, 0) + 1
						if g.winner == pair[1]: clanw[k] = clanw.get(k, 0) + 1
	print("opts %s  partidas %d" % [ex, tot])
	print("primero %.1f%% | rondas %.2f | <=4.5 rondas %.1f%% | >=9 rondas %.1f%% | remontadas(-6) %.1f%%" % [100.0 * first / tot, rounds / 2.0 / tot, 100.0 * short / tot, 100.0 * long / tot, 100.0 * comeback / tot])
	print("mana sobrante/turno %.2f | turnos muertos %.1f%% | alfa %.1f%% de eclosiones | incubar/turno %.2f  (contador tras incubar 1:%d 2:%d 3:%d) | alfas por incubar %d" % [waste / tns, 100.0 * dead / tns, 100.0 * alfa / max(1, hat), float(inc) / tns, incaf[1], incaf[2], incaf[3], inc_alfa])
	print("mono vs pareja: mono gana %.1f%%" % (100.0 * mono_vs_pair[0] / max(1, mono_vs_pair[1])))
	var line := "mono: "
	for k in ks:
		line += "%s %.1f  " % [k, 100.0 * w[k] / gp[k]]
	print(line)
	line = "facción (todas las barajas): "
	for k in ks:
		line += "%s %.1f  " % [k, 100.0 * clanw.get(k, 0) / clang[k]]
	print(line)
	var pr: Array = names.filter(func(x): return x.contains("+"))
	pr.sort_custom(func(x, y): return w[x] * gp[y] > w[y] * gp[x])
	line = "parejas: "
	for k in pr:
		line += "%s %.0f  " % [k, 100.0 * w[k] / gp[k]]
	print(line)


## Baraja mono al azar y legal.
func rand_deck(clan: String, rng: RandomNumberGenerator) -> Array:
	var pool: Array = Data.cards.filter(func(c): return c.clan == clan and not c.get("pass", false))
	var out: Array = []
	var guard := 0
	while out.size() < GameConfig.DECK_SIZE and guard < 2000:
		guard += 1
		var c: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
		if Rules.can_add(out, c.id) == "":
			out.append(c.id)
	return out


func cards(n: int) -> void:
	var ks: Array = Data.clans
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var autod := {}
	for k in ks:
		autod[k] = Rules.auto_deck([k])
	# por carta: sum copies, sum copies^2, sum win, sum copies*win, games (por facción)
	var S := {}
	for c in Data.cards:
		S[c.id] = {"n": 0, "x": 0.0, "xx": 0.0, "y": 0.0, "xy": 0.0}
	var fw := {}
	var only: String = str(ex.get("only", ""))
	for k in ks:
		if only != "" and str(ks.find(k)) != only: continue
		for i in n:
			var d := rand_deck(k, rng)
			var ok: String = ks[rng.randi_range(0, ks.size() - 1)]
			while ok == k: ok = ks[rng.randi_range(0, ks.size() - 1)]
			var res := play_game(d, autod[ok], base_opts(rng.randi()))
			var win := 1.0 if res.g.winner == 0 else 0.0
			fw[k] = fw.get(k, 0.0) + win
			var pool: Array = Data.cards.filter(func(c): return c.clan == k and not c.get("pass", false))
			for c in pool:
				var x := float(d.count(c.id))
				var s: Dictionary = S[c.id]
				s.n += 1
				s.x += x
				s.xx += x * x
				s.y += win
				s.xy += x * win
	var rows: Array = []
	for c in Data.cards:
		var s: Dictionary = S[c.id]
		if s.n == 0: continue
		var mx: float = s.x / s.n
		var my: float = s.y / s.n
		var vx: float = s.xx / s.n - mx * mx
		var slope: float = (s.xy / s.n - mx * my) / max(vx, 0.001)
		rows.append([c.id, c.clan, c.type, c.rar, slope * 100.0, c.peso])
	rows.sort_custom(func(a, b): return a[4] > b[4])
	for k in fw:
		print("%s baraja al azar gana %.1f%%" % [k, 100.0 * fw[k] / n])
	for r in rows:
		print("%-14s %-8s %-9s %s  %+5.1f pts/copia  peso %d" % r)
