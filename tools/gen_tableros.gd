## Arma los tableros de facción a partir de la hoja vertical (assets/ui/tableros/src/hoja_facciones.jpg, 2688×1512,
## 5 paneles). Cada panel se recorta, se centra nítido en una mesa horizontal de 2400×1350 y los lados se rellenan
## con el mismo paisaje reflejado, difuminado y oscurecido. Escribe assets/ui/tableros/<id>.jpg e imprime las
## casillas medidas (para Boards.LIST en scripts/ui/boards.gd).
##   godot --headless --path . -s tools/gen_tableros.gd
extends SceneTree

const SRC := "res://assets/ui/tableros/src/hoja_facciones.jpg"
const OUT_W := 2400
const OUT_H := 1350
const PANEL_W := 537.6            ## ancho de cada panel en la hoja
const CROP_X := 16                ## margen para quitar el filete dorado entre paneles
const CROP_W := 506
const CROP_Y := 36                ## quita el arco dorado de arriba
const CROP_H := 1380              ## y corta antes del rótulo con el nombre
## Por panel: id y centros de las 3 columnas de casillas (en píxeles de la hoja, desde el borde del panel).
## Filas: arriba (rival) y abajo (tú), en píxeles de la hoja.
const PANELS := [
	{"id": "pantano", "cols": [164, 272, 374]},
	{"id": "bosque", "cols": [164, 276, 388]},
	{"id": "cripta", "cols": [164, 278, 394]},
	{"id": "dunas", "cols": [148, 262, 374]},
	{"id": "cielo", "cols": [164, 284, 408]},
]
const ROWS := [580, 976]          ## y de la fila del rival y de la tuya
const TILE := Vector2(108, 92)    ## tamaño de una casilla en la hoja


func _initialize() -> void:
	var sheet := Image.load_from_file(ProjectSettings.globalize_path(SRC))
	var s := float(OUT_H) / CROP_H
	var pw := int(round(CROP_W * s))
	var x0 := OUT_W / 2 - pw / 2
	for i in PANELS.size():
		var p: Dictionary = PANELS[i]
		var px := int(i * PANEL_W) + CROP_X
		var panel := sheet.get_region(Rect2i(px, CROP_Y, CROP_W, CROP_H))
		panel.convert(Image.FORMAT_RGBA8)
		panel.resize(pw, OUT_H, Image.INTERPOLATE_LANCZOS)
		# fondo: el panel reflejado a ambos lados, muy difuminado
		var bg := Image.create(OUT_W, OUT_H, false, Image.FORMAT_RGBA8)
		var flipped := panel.duplicate()
		flipped.flip_x()
		for k in range(-4, 5):
			var src: Image = flipped if k % 2 != 0 else panel
			bg.blit_rect(src, Rect2i(0, 0, pw, OUT_H), Vector2i(x0 + k * pw, 0))
		# difuminado suave: se reduce a la mitad varias veces y se vuelve a agrandar paso a paso
		for n in 5:
			bg.resize(bg.get_width() / 2, bg.get_height() / 2, Image.INTERPOLATE_BILINEAR)
		for n in 5:
			bg.resize(bg.get_width() * 2, bg.get_height() * 2, Image.INTERPOLATE_BILINEAR)
		bg.resize(OUT_W, OUT_H, Image.INTERPOLATE_BILINEAR)
		# oscurece más cuanto más lejos del centro
		for y in OUT_H:
			for x in OUT_W:
				var d := absf(x - OUT_W / 2.0) / (OUT_W / 2.0)
				var k := lerpf(0.62, 0.22, clampf(d, 0.0, 1.0))
				var c := bg.get_pixel(x, y)
				bg.set_pixel(x, y, Color(c.r * k, c.g * k, c.b * k, 1.0))
		# panel nítido encima, con los bordes laterales fundidos
		var fe := 36.0
		for y in OUT_H:
			for x in pw:
				var a := clampf(minf(x, pw - 1 - x) / fe, 0.0, 1.0)
				a = a * a * (3.0 - 2.0 * a)
				var c := panel.get_pixel(x, y)
				var b := bg.get_pixel(x0 + x, y)
				bg.set_pixel(x0 + x, y, b.lerp(c, a))
		bg.convert(Image.FORMAT_RGB8)
		var out := ProjectSettings.globalize_path("res://assets/ui/tableros/%s.jpg" % p.id)
		bg.save_jpg(out, 0.9)
		# casillas en coordenadas de la imagen final
		var mon := {}
		for side in 2:
			var row_y: float = (ROWS[1 - side] - CROP_Y) * s
			var arr := []
			for cx in p.cols:
				var c := Vector2(x0 + (cx - CROP_X) * s, row_y)
				var sz := TILE * s * (0.92 if side == 1 else 1.0)
				arr.append("Rect2(%d, %d, %d, %d)" % [c.x - sz.x / 2, c.y - sz.y / 2, sz.x, sz.y])
			mon[side] = arr
		print("%s  mon0=[%s]  mon1=[%s]" % [p.id, ", ".join(mon[0]), ", ".join(mon[1])])
	quit()
