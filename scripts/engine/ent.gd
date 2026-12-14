## Una entidad en el tablero: empieza como huevo y eclosiona en Cría, Adulto o Alfa.
class_name Ent
extends RefCounted

static var _next_id := 1

var id: int
var card: Dictionary
var owner: int
var egg := true
var counter := 0          ## turnos de incubación (0..3)
var hp := 0
var atk := 0
var form := 0             ## 0 = huevo, 1 = Cría, 2 = Adulto, 3 = Alfa
var bonus := 0
var debuff := 0
var relics: Array = []
var atk_done := false
var xkw: Array = []       ## palabras clave extra (reliquias)
var tkw: Array = []       ## palabras clave de este turno
var tmp := 0              ## ataque temporal de este turno
var frozen := false
var frozen_now := false   ## no ataca este turno por estar congelado (solo para mostrarlo)
var dodge := true         ## Esquiva disponible
var grow := 0
var revived := false
var dot := 0              ## daño por turno (Esporas)
var hp_bonus := 0
var bosque := 0            ## +1/+1 acumulado por el Vínculo Bosque (máx. 1)
var shield := false       ## huevo recién puesto: protegido hasta el siguiente turno de su dueño


func _init(c: Dictionary, own: int) -> void:
	id = _next_id
	_next_id += 1
	card = c
	owner = own
	counter = 1 if c.kw.has("prisa") else 0
	hp = GameConfig.CORAZA_EGG_HP if c.kw.has("coraza") else GameConfig.EGG_HP


func has_kw(k: String) -> bool:
	return card.kw.has(k) or xkw.has(k) or tkw.has(k)


func keywords() -> Array:
	var out: Array = []
	for k in card.kw + xkw + tkw:
		if not out.has(k):
			out.append(k)
	return out


func display_name() -> String:
	if egg:
		return ("huevo de " + card.name) if owner == 0 else "huevo enemigo"
	return "%s (%s)" % [card.name, Data.FORM_NAMES[form - 1]]
