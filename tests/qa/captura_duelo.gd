extends SceneTree
## Captura del duelo en la fase principal (con consejo) y con casillas válidas marcadas.
## Uso: --path <copia> --rendering-driver opengl3 --resolution 1600x900 -s tests/qa/captura_duelo.gd -- <carpeta_salida/> [touch]
var OUT := ""
var tag := ""
func _initialize() -> void:
	_run()
func _shot(name: String) -> void:
	for i in 8:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(OUT + tag + name + ".png")
	print("captura ", tag + name)
func _run() -> void:
	var args := OS.get_cmdline_user_args()
	OUT = args[0] if args.size() > 0 else "user://"
	if args.size() > 1 and args[1] == "touch":
		DS.touch = true
		tag = "t_"
	root.size = Vector2i(1600, 900)
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await create_timer(1.5).timeout
	Store.settings["tuto"] = {}
	main.go("duel")
	await create_timer(0.5).timeout
	main.current._start("volcan")
	await create_timer(1.0).timeout
	var d = main.current
	d._confirm_mulligan()
	await create_timer(1.0).timeout
	for t in 30:
		if d.phase == "principal" and d.g.cur == 0:
			break
		if not d._locked() and d.phase in ["eclosion", "robo", "descarte"] and d.g.cur == 0:
			d._on_next()
		await create_timer(0.6).timeout
	print("fase ", d.phase)
	await _shot("b_principal_coach")
	var mon = null
	for c in d.me.hand:
		if c.type == "monstruo":
			mon = c
	if mon:
		d._on_hand_clicked(mon)
	await _shot("b_casillas")
	quit()
