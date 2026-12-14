## Estado de un jugador durante la partida.
class_name PlayerState
extends RefCounted

var idx: int
var hp = GameConfig.HP
var max_hp = GameConfig.HP
var deck: Array = []
var clans: Array = []
var clan = "volcan"
var hand: Array = []
var runas: Array = []
var grave: Array = []
var cols: Array = [null, null, null]
var mana = 0
var max_mana = 0
var turns = 0
var fat = 0
var runa_done = false
var egg_bonus = false
var incubar_done = false    ## ya usó el poder Incubar este turno


func _init(deck_ids: Array, i: int, rng: RandomNumberGenerator) -> void:
	idx = i
	for id in deck_ids:
		if Data.by_id.has(id):
			deck.append(Data.by_id[id])
	Rules.shuffle(deck, rng)
	var cnt = {}
	for c in deck:
		cnt[c.clan] = cnt.get(c.clan, 0) + 1
	clans = cnt.keys()
	clans.sort_custom(func(a, b): return cnt[a] > cnt[b])
	if not clans.is_empty():
		clan = clans[0]


func mons() -> Array:
	return cols.filter(func(e): return e != null and not e.egg)


## ¿Está activo el Vínculo de la facción? (2+ monstruos de esa facción en mesa)
func vinc(cl: String = "") -> bool:
	if cl == "":
		for k in clans:
			if vinc(k):
				return true
		return false
	return mons().filter(func(e): return e.card.clan == cl).size() >= GameConfig.VINC
