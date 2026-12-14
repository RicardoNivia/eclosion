extends SceneTree
## Recalcula el campo `peso` de cada carta (lo usan Rules.auto_deck y starter_deck).
## Para cada facción arma su mejor baraja de una facción por ascenso de colinas: prueba cambiar
## una copia por otra, juega contra las 8 barajas de una facción (bot Normal, mismas semillas para
## comparar) y se queda con el cambio si gana más. Luego peso = copias × 10 (+ desempate) y lo escribe
## en data/cards.json.
##
## Uso:  godot --headless --path . -s tools/gen_peso.gd -- [partidas_por_rival] [rondas] [escribir]
##       (por defecto 40 8 1). Con escribir = 0 solo muestra el resultado.

var N := 40          ## partidas contra cada rival por evaluación
var ROUNDS := 8      ## pasadas de mejora por facción
var CAND := 24       ## cambios probados por pasada


func _init() -> void:
	Data.ensure_loaded()
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: N = int(a[0])
	if a.size() > 1: ROUNDS = int(a[1])
	var write := a.size() < 3 or a[2] != "0"
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261214
	var opp := {}
	for k in Data.clans:
		opp[k] = Rules.auto_deck([k])
	var best := {}
	for k in Data.clans:
		var deck: Array = opp[k].duplicate()
		var score := _eval(deck, opp)
		print("%-8s inicio %.1f%%" % [k, score])
		var pool: Array = Data.cards.filter(func(c): return c.clan == k and not c.get("pass", false))
		for r in ROUNDS:
			var tried := {}
			var top_deck: Array = []
			var top := score
			for i in CAND:
				var out_id: String = deck[rng.randi_range(0, deck.size() - 1)]
				var add: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
				var key: String = out_id + ">" + str(add.id)
				if add.id == out_id or tried.has(key):
					continue
				tried[key] = true
				var d2: Array = deck.duplicate()
				d2.erase(out_id)
				d2.append(add.id)
				if Rules.deck_error(d2) != "":
					continue
				var s2 := _eval(d2, opp)
				if s2 > top:
					top = s2
					top_deck = d2
			# solo se acepta una mejora clara (con las mismas semillas el ruido es menor)
			if top_deck.is_empty() or top < score + 0.6:
				continue
			deck = top_deck
			score = top
			print("  pasada %d: %.1f%%" % [r + 1, score])
		best[k] = deck
		opp[k] = deck   # las facciones siguientes ya se miden contra la baraja mejorada
	# peso = copias × 10; desempate por el peso anterior (hasta +4, no cambia las copias)
	var peso := {}
	for c in Data.cards:
		if c.get("pass", false) and not best.has(c.clan):
			continue
		var copies: int = best[c.clan].count(c.id) if best.has(c.clan) else 0
		var old: int = int(c.get("peso", 0))
		peso[c.id] = copies * 10 + mini(4, old / 10) if copies > 0 else mini(4, old / 10)
	for k in Data.clans:
		var line := "%-8s " % k
		for id in _uniq(best[k]):
			line += "%s×%d " % [id, best[k].count(id)]
		print(line)
	if write:
		_write(peso)
		print("peso escrito en data/cards.json")
	quit()


func _eval(deck: Array, opp: Dictionary) -> float:
	var wins := 0
	var tot := 0
	for o in opp:
		for i in N:
			var g := Game.simulate(deck, opp[o], {"seed": 7919 * i + 31 * tot, "bot": 2})
			tot += 1
			if g.winner == 0:
				wins += 1
	return 100.0 * wins / tot


func _uniq(a: Array) -> Array:
	var out: Array = []
	for x in a:
		if not out.has(x):
			out.append(x)
	return out


## Reemplaza solo los números de "peso" en el JSON, sin reordenar ni reformatear el archivo.
func _write(peso: Dictionary) -> void:
	var f := FileAccess.open("res://data/cards.json", FileAccess.READ)
	var lines := f.get_as_text().split("\n")
	f.close()
	var cur := ""
	var re := RegEx.create_from_string("^(\\s*)\"id\": \"([^\"]+)\"")
	var rp := RegEx.create_from_string("^(\\s*)\"peso\": -?\\d+(,?)\\s*$")
	for i in lines.size():
		var m := re.search(lines[i])
		if m:
			cur = m.get_string(2)
		var mp := rp.search(lines[i])
		if mp and peso.has(cur):
			lines[i] = "%s\"peso\": %d%s" % [mp.get_string(1), peso[cur], mp.get_string(2)]
	f = FileAccess.open("res://data/cards.json", FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
