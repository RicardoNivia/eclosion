## Reglas numéricas del juego. Cambia aquí para ajustar el balance.
class_name GameConfig
extends RefCounted

const HP := 20
const HAND_FIRST := 4
const HAND_SECOND := 5
const MAX_HAND := 6
const MAX_RUNAS := 5
const MAX_MANA := 5
const EGG_HP := 3
const CORAZA_EGG_HP := 4
const EGG_GROW := 1
const DRAW := 1
const VINC := 2           ## monstruos de una facción para activar su Vínculo
const DECK_SIZE := 30
const MAX_COPIES := 3
const MAX_CLANS := 2
## Límites de composición para que toda baraja se pueda jugar.
const MIN_MONSTERS := 12      ## sin monstruos no hay huevos que defender ni con qué atacar
const MAX_SPELLS := 12
const MAX_TRAPS := 8          ## solo hay 5 runas para colocarlas
const MAX_RELICS := 4         ## necesitan monstruos en mesa
const MAX_LEGEND_COPIES := 2  ## copias de una misma Legendaria

## Trampas que hacen 3 de daño al atacante.
const DMG3 := ["fauces", "brasa", "vendaval", "vacio", "zarzas", "trampaarena"]
