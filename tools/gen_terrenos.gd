## Genera las casillas de terreno por facción (assets/ui/terrenos/<facción>.png).
## Volcán, Cielo y Abismo salen de las casillas pintadas de la Mesa Rúnica; Pantano, Bosque, Cripta y Dunas
## de la columna central de la hoja de tableros por facción; Glaciar es la casilla de tormenta helada.
## Uso: godot --headless --path . -s tools/gen_terrenos.gd
extends SceneTree

const SIZE := Vector2i(192, 192)
const MESA := "res://assets/ui/tableros/mesa_runas.png"
const HOJA := "res://assets/ui/tableros/src/hoja_facciones.jpg"

## Recortes de origen: [imagen, Rect2i en píxeles de esa imagen].
const SRC := {
	"volcan": [MESA, Rect2i(425, 366, 112, 112)],
	"cielo": [MESA, Rect2i(615, 368, 112, 112)],
	"abismo": [MESA, Rect2i(815, 370, 116, 116)],
	"pantano": [HOJA, Rect2i(220, 600, 90, 90)],
	"bosque": [HOJA, Rect2i(757, 640, 100, 100)],
	"cripta": [HOJA, Rect2i(1304, 650, 86, 86)],
	"dunas": [HOJA, Rect2i(1840, 650, 86, 86)],
	"glaciar": [MESA, Rect2i(615, 368, 112, 112)],
}


func _initialize() -> void:
	var out_dir := "res://assets/ui/terrenos"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var cache := {}
	for clan in SRC:
		var path: String = SRC[clan][0]
		if not cache.has(path):
			cache[path] = Image.load_from_file(ProjectSettings.globalize_path(path))
		var src: Image = cache[path]
		var img := src.get_region(SRC[clan][1])
		img.convert(Image.FORMAT_RGBA8)
		img.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_CUBIC)
		if clan == "glaciar":
			_frost(img)
		img.save_png(ProjectSettings.globalize_path("%s/%s.png" % [out_dir, clan]))
		print("terreno ", clan)
	quit()


## Convierte la tormenta en hielo: sin color, aclarado y teñido de azul glaciar.
func _frost(img: Image) -> void:
	var ice := Color(0.62, 0.86, 1.0)
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			var l := c.get_luminance()
			l = pow(l, 0.8)
			var o := Color(ice.r * (0.35 + l * 0.9), ice.g * (0.35 + l * 0.85), ice.b * (0.4 + l * 0.75))
			img.set_pixel(x, y, o.clamp())
