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

## Trampas que hacen 3 de daño al atacante.
const DMG3 := ["fauces", "brasa", "vendaval", "vacio", "zarzas", "trampaarena"]
