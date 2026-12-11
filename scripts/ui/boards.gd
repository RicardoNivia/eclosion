## Tableros del duelo. Cada uno es una ilustración (assets/ui/tableros/ o assets/ui/) con sus casillas medidas en píxeles.
## Para agregar uno: pon la imagen, copia una entrada y mide las casillas (lado 0 = tú, abajo; lado 1 = rival, arriba):
##   mon:  3 casillas de monstruos por lado · runa: 5 casillas de trampas por lado · deck: el mazo de cada lado.
##   img_h: qué parte del alto de la pantalla ocupa la imagen; center: desplazamiento de su centro (en altos de pantalla).
## El duelo elige uno al azar o el que el jugador fijó en la configuración del duelo (Store.settings.tablero).
class_name Boards
extends RefCounted

const LIST := [
	{
		"id": "nido", "name": "Mesa del Nido",
		"tex": "res://assets/ui/tablero.png", "size": Vector2(1344, 756), "img_h": 0.79, "center": Vector2(0.0, -0.1),
		"mon": {0: [Rect2(512, 400, 88, 100), Rect2(630, 400, 87, 100), Rect2(745, 400, 87, 100)],
				1: [Rect2(530, 180, 77, 75), Rect2(635, 180, 77, 75), Rect2(730, 180, 78, 75)]},
		"runa": {0: [Rect2(385, 513, 87, 107), Rect2(505, 513, 90, 107), Rect2(625, 513, 92, 107), Rect2(745, 513, 92, 107), Rect2(865, 513, 92, 107)],
				1: [Rect2(445, 100, 77, 70), Rect2(540, 100, 75, 70), Rect2(637, 100, 75, 70), Rect2(730, 100, 76, 70), Rect2(822, 100, 78, 70)]},
		"deck": {0: Rect2(250, 510, 107, 118), 1: Rect2(347, 95, 78, 75)},
	},
]


## Tableros cuya imagen existe en el proyecto.
static func available() -> Array:
	return LIST.filter(func(b): return ResourceLoader.exists(b.tex))


static func by_id(id: String):
	for b in available():
		if b.id == id:
			return b
	return null


## El tablero para un duelo: el preferido si existe; si no (o si es "azar"), uno al azar.
static func pick(pref := "azar") -> Dictionary:
	var b = by_id(pref)
	if b != null:
		return b
	var all := available()
	return all[randi() % all.size()]
