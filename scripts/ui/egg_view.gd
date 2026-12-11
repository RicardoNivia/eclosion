## Huevo dibujado con el color de su facción; late suavemente.
class_name EggView
extends Node2D

var clan := "volcan"


func _process(_d: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	scale = Vector2.ONE * (1.0 + sin(t * 2.2 + position.x) * 0.03)
	queue_redraw()


func _draw() -> void:
	var mid := Data.clan_color(clan, "mid")
	var acc := Data.clan_color(clan, "acc")
	var pts := PackedVector2Array()
	for i in 48:
		var a := TAU * i / 48.0
		var r := Vector2(44, 58)
		var y := sin(a) * r.y
		var x := cos(a) * r.x * (1.0 - 0.18 * (y / r.y))
		pts.append(Vector2(x, y))
	# halo
	draw_circle(Vector2.ZERO, 74, Color(acc, 0.12))
	draw_colored_polygon(pts, mid.darkened(0.2))
	draw_polyline(pts + PackedVector2Array([pts[0]]), acc, 3.0, true)
	# vetas brillantes
	draw_line(Vector2(-14, -30), Vector2(6, -8), Color(acc, 0.9), 2.0, true)
	draw_line(Vector2(6, -8), Vector2(-4, 16), Color(acc, 0.9), 2.0, true)
	draw_line(Vector2(-4, 16), Vector2(14, 34), Color(acc, 0.7), 2.0, true)
	draw_circle(Vector2(-14, -22), 7, Color(1, 1, 1, 0.25))
