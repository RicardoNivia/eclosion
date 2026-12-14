## Reglas numéricas del juego. Cambia aquí para ajustar el balance.
class_name GameConfig
extends RefCounted

const HP := 24
const HAND_FIRST := 4
const HAND_SECOND := 5
const MAX_HAND := 6
const MAX_RUNAS := 5
const MAX_MANA := 5
const EGG_HP := 3
const CORAZA_EGG_HP := 4
const EGG_GROW := 1
const ALFA_ATK := 1          ## ataque extra de todo monstruo que nace como Alfa
const ALFA_HP := 1           ## vida extra de todo monstruo que nace como Alfa
const DRAW := 1
const VINC := 2           ## monstruos de una facción para activar su Vínculo
const DECK_SIZE := 30
const MAX_COPIES := 3
const MAX_CLANS := 2
const MONO_HP := 3            ## vida extra para una baraja de una sola facción (el Vínculo de dos facciones es más fácil)
## Reglas de la fase 4. Incubar está activa; el ataque lateral y la Cría con ímpetu quedan apagados (se pueden encender por partida con opts para simular).
const RULE_INCUBAR := true    ## poder Incubar: por INCUBAR_COST de maná un huevo tuyo avanza 1 turno (1 vez por turno)
const INCUBAR_COST := 2
const INCUBAR_INSTANT := false ## true: si el huevo llega a 3 nace Alfa en el acto; false: nace al empezar tu próximo turno
const RULE_LATERAL := false   ## ataque lateral: si enfrente no hay nadie, puede golpear una columna vecina
const CRIA_RUSH := 0          ## ataque extra de la Cría el turno en que nace (propuesta: 1)
## Límites de composición para que toda baraja se pueda jugar.
const MIN_MONSTERS := 12      ## sin monstruos no hay huevos que defender ni con qué atacar
const MAX_SPELLS := 12
const MAX_TRAPS := 8          ## solo hay 5 runas para colocarlas
const MAX_RELICS := 4         ## necesitan monstruos en mesa
const MAX_LEGEND_COPIES := 2  ## copias de una misma Legendaria

## Trampas que dañan al atacante (TRAP_DMG de daño).
const TRAP_DMG := 2
const DMG3 := ["fauces", "brasa", "vendaval", "vacio", "zarzas", "trampaarena"]
