## Efectos de los hechizos.
## t = tipo de objetivo: en (enemigo), em (monstruo enemigo), enface (enemigo o rival), mine (monstruo propio),
## mineEgg (huevo propio), emCria (Cría enemiga), eggLow (huevo enemigo con ≤1 turno), graveMon, none.
class_name Spells
extends RefCounted

const TARGETS := {
	"calor": "mineEgg", "llamarada": "en", "erupcion": "none", "niebla": "none", "oraculo": "none",
	"cienaga": "em", "rafaga": "eggLow", "rayo": "enface", "abrazo": "mineEgg", "marea": "em",
	"ceniza": "none", "forja": "mine", "esporas": "em", "cieno": "em", "corriente": "mine",
	"tormenta": "none", "remolino": "emCria", "sirena": "none", "ventisca": "em", "lanzahielo": "en",
	"eraglacial": "none", "semilla": "mineEgg", "furiasalvaje": "mine", "estampida": "none",
	"exhumar": "graveMon", "plaga": "none", "pacto": "none", "tormentaarena": "none", "oasis": "none",
	"simun": "em",
}


static func get_spell(id: String):
	if TARGETS.has(id):
		return {"t": TARGETS[id]}
	return null


static func best_grave_mon(q: PlayerState):
	var best = null
	for x in q.grave:
		if x.type == "monstruo" and (best == null or x.forms[2][0] + x.forms[2][1] > best.forms[2][0] + best.forms[2][1]):
			best = x
	return best


static func run(id: String, g: Game, q: PlayerState, o: PlayerState, t) -> void:
	match id:
		"calor":
			g.advance_egg(q, t, 1)
		"llamarada":
			g.hurt(t, 3, "Llamarada")
		"erupcion":
			for x in o.cols.duplicate():
				if x: g.hurt(x, 2, "Erupción")
		"niebla":
			g.draw(q)
		"oraculo":
			g.draw(q)
			if q.idx == 0 and not o.runas.is_empty():
				g.E("reveal", {"card": o.runas[g.rng.randi_range(0, o.runas.size() - 1)]})
		"cienaga":
			t.debuff += 2
			g.freeze(t)
		"rafaga":
			g.bounce(t)
		"rayo":
			if typeof(t) == TYPE_STRING and t == "face":
				g.dmg_p(o, 4, "Rayo")
			else:
				g.hurt(t, 4, "Rayo")
		"abrazo":
			t.hp += 3
			t.hp_bonus += 2   # al nacer conserva +2 de vida
		"marea":
			g.kill(t, "(Marea Negra)")
		"ceniza":
			for x in o.cols.duplicate():
				if x: g.hurt(x, 1, "Ceniza")
			g.dmg_p(o, 1, "Ceniza")
			g.draw(q)
		"forja":
			t.tmp += 2
			g.draw(q)
		"esporas":
			t.dot += 2
			g.L("%s queda infectado de esporas." % t.display_name(), o.idx)
		"cieno":
			g.bounce(t)
		"corriente":
			t.tkw.append("vuelo")
			g.draw(q)
		"tormenta":
			var ts: Array = Rules.shuffle(o.cols.filter(func(x): return x != null), g.rng).slice(0, 2)
			for x in ts:
				g.hurt(x, 2, "Tormenta")
		"remolino":
			var i = o.cols.find(t)
			o.grave.append_array(t.relics)
			var n = Ent.new(t.card, o.idx)
			n.counter = 0
			n.revived = t.revived
			o.cols[i] = n
			g.E("kill", {"e": t})
			g.E("egg", {"e": n, "slot": i})
			g.L("%s vuelve a ser huevo." % t.card.name, o.idx)
		"sirena":
			g.draw(q)
			g.draw(q)
			g.dmg_p(q, 2, "Canto de Sirena")
		"ventisca":
			g.freeze(t)
			g.draw(q)
		"lanzahielo":
			g.hurt(t, 2, "Lanza de Hielo")
			if o.cols.has(t):
				g.freeze(t)
		"eraglacial":
			for x in o.cols.duplicate():
				if x: g.hurt(x, 1, "Era Glacial")
			for x in o.mons():
				g.freeze(x)
		"semilla":
			t.hp += 2
			t.hp_bonus += 2   # conserva la vida al nacer (también si nace Alfa en el acto)
			g.advance_egg(q, t, 1)
		"furiasalvaje":
			t.bonus += 2
			t.hp += 2
			t.hp_bonus += 2
		"estampida":
			for x in q.mons():
				x.bonus += 1
				x.hp += 1
				x.hp_bonus += 1
		"exhumar":
			var c = best_grave_mon(q)
			var slot = q.cols.find(null)
			if c and slot >= 0:
				q.grave.erase(c)
				var n = Ent.new(c, q.idx)
				n.counter = maxi(n.counter, 1)
				n.shield = true   # como un huevo recién puesto
				q.cols[slot] = n
				g.E("egg", {"e": n, "slot": slot})
				g.L("%s vuelve del cementerio como huevo." % c.name, q.idx)
		"plaga":
			for x in o.cols.duplicate():
				if x: g.hurt(x, 2, "Plaga")
			for x in q.cols.duplicate():
				if x: g.hurt(x, 1, "Plaga")   # a los tuyos les hace menos
		"pacto":
			g.dmg_p(q, 3, "Pacto de Sangre")
			g.draw(q)
			g.draw(q)
		"tormentaarena":
			g.discard_rand(o, 1, "Tormenta de Arena")
			g.draw(q)
		"oasis":
			g.heal(q, 4)
		"simun":
			g.hurt(t, 3, "Simún")
			g.discard_rand(o, 1, "Simún")


## Opciones del bot: [[objetivo, puntuación], ...]
static func bot_options(id: String, g: Game, q: PlayerState, o: PlayerState, en: Array, em: Array) -> Array:
	var out: Array = []
	match id:
		"calor", "semilla":
			for t in q.cols:
				if t and t.egg and t.counter < 3: out.append([t, 6 + 2 * t.counter])
		"llamarada":
			for t in en:
				if t.hp <= 3: out.append([t, 8 + (t.counter * 2 if t.egg else t.form)])
		"erupcion":
			# vale la pena si mata algo y golpea a varios (antes exigía dos muertes y casi nunca se usaba)
			var k = en.filter(func(t): return t.hp <= 2).size()
			if k >= 1 and en.size() >= 2: out.append(["none", 4 + 3 * k + en.size()])
		"niebla", "oraculo":
			out.append(["none", 3 if q.hand.size() < 6 else 0])
		"cienaga":
			for t in em:
				if g.atk_of(t) >= 3: out.append([t, 6])
		"rafaga":
			for t in en:
				if t.egg and t.counter == 1: out.append([t, 7])
		"rayo":
			for t in en:
				if t.hp <= 4: out.append([t, 8 + (t.counter * 2 if t.egg else t.form * 2)])
			if o.hp <= 4: out.append(["face", 50])
			elif out.is_empty() and q.mana >= 5: out.append(["face", 4])
		"abrazo":
			for col in 3:
				var t = q.cols[col]
				if t and t.egg and g.threat(q, col) >= t.hp: out.append([t, 7])
				elif t and t.egg and t.hp_bonus == 0: out.append([t, 5 + t.counter])
		"marea":
			for t in em:
				if t.form >= 2: out.append([t, 8 + t.form * 2])
		"ceniza":
			out.append(["none", 4 + 3 * en.filter(func(t): return t.hp <= 1).size()])
		"forja":
			for t in q.mons():
				if not t.atk_done and not t.frozen: out.append([t, 4 + t.form])
		"esporas":
			for t in em:
				if t.hp >= 2 and not t.dot: out.append([t, 4 + t.form])
		"cieno":
			for t in em:
				if t.form >= 2: out.append([t, 7 + t.form])
		"corriente":
			for t in q.mons():
				if not t.atk_done and not t.has_kw("vuelo") and o.cols[q.cols.find(t)]: out.append([t, 4])
		"tormenta":
			if en.size() >= 2: out.append(["none", 5 + 2 * en.filter(func(t): return t.hp <= 2).size()])
		"remolino":
			for t in em:
				if t.form == 1: out.append([t, 6])
				elif t.form == 2: out.append([t, 8])
		"sirena":
			if q.hp > 8 and q.hand.size() <= 4: out.append(["none", 4])
		"ventisca":
			for t in em:
				if not t.frozen and g.atk_of(t) >= 2: out.append([t, 4 + g.atk_of(t)])
		"lanzahielo":
			for t in en:
				var sc = 0
				if t.hp <= 2: sc = 8 + (t.counter * 2 if t.egg else t.form)
				elif not t.egg and g.atk_of(t) >= 3: sc = 5
				out.append([t, sc])
		"eraglacial":
			if em.size() >= 2: out.append(["none", 6 + 2 * em.size()])
		"furiasalvaje":
			for t in q.mons(): out.append([t, 6 + t.form])
		"estampida":
			if q.mons().size() >= 2: out.append(["none", 3 + 3 * q.mons().size()])
		"exhumar":
			if best_grave_mon(q) and q.cols.has(null): out.append(["none", 7])
		"plaga":
			var k = func(pl, d): return pl.cols.filter(func(t): return t != null and t.hp <= d).size()
			var s: int = 4 * (k.call(o, 2) - k.call(q, 1))   # a los tuyos solo les hace 1
			if s >= 4: out.append(["none", s])
		"pacto":
			if q.hp > 10 and q.hand.size() <= 4: out.append(["none", 4])
		"tormentaarena":
			if o.hand.size() >= 2: out.append(["none", 5])
		"oasis":
			if q.hp <= 15: out.append(["none", 4 + (q.max_hp - q.hp) / 2.0])
		"simun":
			for t in em: out.append([t, 9 + t.form if t.hp <= 3 else 4])
	return out
