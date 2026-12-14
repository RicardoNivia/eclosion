## Captura pantallas del juego (requiere pantalla, p. ej. xvfb-run):
##   xvfb-run -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 -s tests/screenshots.gd
extends SceneTree


func _initialize() -> void:
	_run()


func _shot(name: String) -> void:
	for i in 8:
		await process_frame
	var img := root.get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute("res://docs/screenshots")
	img.save_png("res://docs/screenshots/%s.png" % name)
	print("captura ", name)


func _run() -> void:
	root.size = Vector2i(1600, 900)
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await create_timer(1.5).timeout
	await _shot("inicio")
	main.go("collection")
	await create_timer(0.8).timeout
	await _shot("coleccion")
	main.go("eggs")
	await create_timer(0.5).timeout
	Store.gems = 5000
	main.current._open(10)
	await create_timer(0.25).timeout
	await _shot("huevos_reverso")
	await create_timer(3.5).timeout
	await _shot("huevos")
	main.go("duel")
	await create_timer(0.5).timeout
	main.current._start("volcan")
	await create_timer(1.0).timeout
	var d = main.current
	if d.phase == "mulligan":
		d._confirm_mulligan()   # mantiene la mano inicial
		await create_timer(0.5).timeout
	# juega unos turnos automáticos para ver el tablero lleno
	for k in 6:
		if d.g.winner != -1:
			break
		if d.phase == "eclosion":
			d._on_next()   # eclosión → robo
		if d.phase == "robo":
			d._on_next()   # roba y pasa a la fase principal
		if d.phase == "principal":
			var a = d.g.bot_play(d.me)
			while a != null and d.g.winner == -1:
				d._play(a[0], a[1])
				a = d.g.bot_play(d.me)
			d._on_next()
		if d.phase == "batalla":
			d._attack_all()
			d._on_next()
		await create_timer(2.2).timeout
	await _shot("duelo")
	quit()
