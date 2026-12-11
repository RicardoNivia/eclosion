## Recorta el logo de la portada (assets/ui/portada.png) y le pone bordes transparentes suaves.
## Genera assets/ui/logo.png (logo completo) y assets/ui/logo_emblema.png (solo el huevo del emblema).
## Si cambias la portada, vuelve a correrlo:
##   godot --headless --path . -s tools/gen_logo.gd
extends SceneTree

const SRC := "res://assets/ui/portada.png"
const CROP := Rect2i(360, 20, 630, 370)     ## zona del logo dentro de la portada (1344×756)
const FEATHER := 22.0                        ## ancho del borde suave, en píxeles


func _initialize() -> void:
	var img := Image.load_from_file(ProjectSettings.globalize_path(SRC))
	var c := img.get_region(CROP)
	c.convert(Image.FORMAT_RGBA8)
	var w := c.get_width()
	var h := c.get_height()
	for y in h:
		for x in w:
			var p := Vector2(x, y)
			# franja de las letras y alas
			var d_band := _box(p, Vector2(315, 180), Vector2(288, 80), 75.0)
			# rombo del emblema (punta arriba y abajo)
			var d_dia := (absf(p.x - 313.0) / 170.0 + absf(p.y - 180.0) / 175.0 - 1.0) * 120.0
			var d := minf(d_band, d_dia)
			var a := clampf(0.5 - d / FEATHER, 0.0, 1.0)
			a = a * a * (3.0 - 2.0 * a)
			var col := c.get_pixel(x, y)
			col.a *= a
			c.set_pixel(x, y, col)
	c.save_png(ProjectSettings.globalize_path("res://assets/ui/logo.png"))

	# emblema: el huevo central, recortado en círculo
	var e := img.get_region(Rect2i(360 + 296 - 110, 20 + 168 - 110, 220, 220))
	e.convert(Image.FORMAT_RGBA8)
	for y in 220:
		for x in 220:
			var d := Vector2(x, y).distance_to(Vector2(110, 110)) - 44.0
			var a := clampf(0.5 - d / 8.0, 0.0, 1.0)
			var col := e.get_pixel(x, y)
			col.a *= a
			e.set_pixel(x, y, col)
	e.save_png(ProjectSettings.globalize_path("res://assets/ui/logo_emblema.png"))
	print("logo.png y logo_emblema.png generados")
	quit()


## distancia con signo a una caja redondeada (negativa dentro)
func _box(p: Vector2, center: Vector2, half: Vector2, r: float) -> float:
	var q := (p - center).abs() - half + Vector2(r, r)
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - r
