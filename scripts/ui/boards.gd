## Tableros del duelo. Cada uno es una ilustración (assets/ui/tableros/ o assets/ui/) con sus casillas medidas en píxeles.
## Para agregar uno: pon la imagen, copia una entrada y mide las casillas (lado 0 = tú, abajo; lado 1 = rival, arriba):
##   mon:  3 casillas de monstruos por lado · runa: 5 casillas de trampas por lado · deck: el mazo de cada lado.
##   img_h: qué parte del alto de la pantalla ocupa la imagen; center: desplazamiento de su centro (en altos de pantalla).
## El duelo elige uno al azar o el que el jugador fijó en la configuración del duelo (Store.settings.tablero).
class_name Boards
extends RefCounted

const LIST := [
	{
		# Mesa rúnica de piedra (assets/ui/tableros/mesa_runas.png, 1344×756): casillas de lava, tormenta y abismo.
		"id": "mesa_runas", "name": "Mesa Rúnica", "en_azar": true,
		"tex": "res://assets/ui/tableros/mesa_runas.png", "size": Vector2(1344, 756), "img_h": 0.95, "center": Vector2(0.0, -0.1),
		"mon": {0: [Rect2(405, 348, 152, 148), Rect2(593, 348, 155, 150), Rect2(790, 348, 165, 154)],
				1: [Rect2(420, 200, 140, 118), Rect2(600, 200, 142, 122), Rect2(780, 200, 135, 120)]},
		"runa": {0: [Rect2(398, 533, 84, 87), Rect2(515, 533, 85, 87), Rect2(633, 533, 84, 87), Rect2(750, 533, 82, 87), Rect2(865, 533, 83, 87)],
				1: [Rect2(468, 131, 64, 50), Rect2(554, 131, 62, 50), Rect2(641, 131, 62, 50), Rect2(726, 131, 62, 50), Rect2(812, 131, 62, 50)]},
		"deck": {0: Rect2(1075, 345, 95, 95), 1: Rect2(1030, 222, 90, 84)},
		"label_in": true,   # las filas están juntas: el nombre del terreno va dentro de la casilla
		"terrain_tiles": true,   # cada casilla se pinta con el terreno de su facción (assets/ui/terrenos/)
		# interior de cada casilla en la ilustración (en perspectiva): esquinas sup-izq, sup-der, inf-der, inf-izq
		"tile_quads": {
			0: [[Vector2(417, 355), Vector2(546, 355), Vector2(540, 494), Vector2(393, 494)],
				[Vector2(607, 355), Vector2(744, 355), Vector2(748, 494), Vector2(601, 494)],
				[Vector2(799, 355), Vector2(928, 355), Vector2(950, 494), Vector2(801, 494)]],
			1: [[Vector2(444, 206), Vector2(558, 206), Vector2(551, 313), Vector2(433, 313)],
				[Vector2(613, 207), Vector2(729, 207), Vector2(734, 312), Vector2(611, 312)],
				[Vector2(785, 206), Vector2(899, 206), Vector2(918, 313), Vector2(786, 313)]],
		},
	},
	{
		"id": "nido", "name": "Mesa del Nido", "en_azar": false,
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
	# "Al azar" usa solo los tableros marcados con en_azar; si ninguno está disponible, cualquiera
	var pool := all.filter(func(x): return x.get("en_azar", true))
	if pool.is_empty():
		pool = all
	return pool[randi() % pool.size()]
