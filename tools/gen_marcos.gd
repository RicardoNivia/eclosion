## Prepara los marcos de carta: toma assets/ui/marcos/src/<facción>.png (864×1152, fondo oscuro liso),
## vuelve transparente el fondo de afuera y la ventana del arte (relleno por inundación desde las esquinas y
## desde el centro de la ventana) y escribe assets/ui/marcos/<facción>.png. Imprime la caja de la ventana del
## arte medida, para Marcos.LAYOUT (scripts/ui/marcos.gd).
##   godot --headless --path . -s tools/gen_marcos.gd
extends SceneTree

const SRC := "res://assets/ui/marcos/src/"
const OUT := "res://assets/ui/marcos/"
const TOL := 0.085          ## cuánto puede diferir un píxel del color de fondo para considerarse fondo
## punto dentro de la ventana del arte de cada marco (en píxeles de la imagen)
const WINDOW_SEED := {
	"volcan": Vector2i(432, 420), "pantano": Vector2i(432, 500), "cielo": Vector2i(432, 520),
	"abismo": Vector2i(450, 500), "glaciar": Vector2i(432, 500), "generico": Vector2i(432, 420),
	"bosque": Vector2i(432, 400), "cripta": Vector2i(432, 430), "dunas": Vector2i(432, 420),
}


func _initialize() -> void:
	for id in WINDOW_SEED:
		var path := ProjectSettings.globalize_path(SRC + id + ".png")
		if not FileAccess.file_exists(path):
			continue
		var img := Image.load_from_file(path)
		img.convert(Image.FORMAT_RGBA8)
		var w := img.get_width()
		var h := img.get_height()
		var mask := PackedByteArray()
		mask.resize(w * h)
		# fondo exterior, desde las 4 esquinas
		for p in [Vector2i(2, 2), Vector2i(w - 3, 2), Vector2i(2, h - 3), Vector2i(w - 3, h - 3)]:
			_fill(img, mask, p, 1)
		# ventana del arte
		var box := _fill(img, mask, WINDOW_SEED[id], 2)
		# aplica el recorte con un borde suave de 1 píxel
		for y in h:
			for x in w:
				var i := y * w + x
				var c := img.get_pixel(x, y)
				if mask[i] != 0:
					c.a = 0.0
				elif (x > 0 and mask[i - 1] != 0) or (x < w - 1 and mask[i + 1] != 0) or (y > 0 and mask[i - w] != 0) or (y < h - 1 and mask[i + w] != 0):
					c.a = 0.5
				img.set_pixel(x, y, c)
		img.save_png(ProjectSettings.globalize_path(OUT + id + ".png"))
		print("%s  art=Rect2(%d, %d, %d, %d)" % [id, box.position.x, box.position.y, box.size.x, box.size.y])
	quit()


## Relleno por inundación (4 vecinos) desde p: marca con "tag" los píxeles parecidos al color de partida.
## Devuelve la caja que cubre lo marcado.
func _fill(img: Image, mask: PackedByteArray, p: Vector2i, tag: int) -> Rect2i:
	var w := img.get_width()
	var h := img.get_height()
	var ref := img.get_pixel(p.x, p.y)
	var stack := [p]
	var x0 := p.x
	var x1 := p.x
	var y0 := p.y
	var y1 := p.y
	while not stack.is_empty():
		var q: Vector2i = stack.pop_back()
		if q.x < 0 or q.y < 0 or q.x >= w or q.y >= h:
			continue
		var i := q.y * w + q.x
		if mask[i] != 0:
			continue
		var c := img.get_pixel(q.x, q.y)
		if maxf(absf(c.r - ref.r), maxf(absf(c.g - ref.g), absf(c.b - ref.b))) > TOL:
			continue
		mask[i] = tag
		x0 = mini(x0, q.x)
		x1 = maxi(x1, q.x)
		y0 = mini(y0, q.y)
		y1 = maxi(y1, q.y)
		stack.append(Vector2i(q.x + 1, q.y))
		stack.append(Vector2i(q.x - 1, q.y))
		stack.append(Vector2i(q.x, q.y + 1))
		stack.append(Vector2i(q.x, q.y - 1))
	return Rect2i(x0, y0, x1 - x0 + 1, y1 - y0 + 1)
