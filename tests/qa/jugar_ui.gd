extends SceneTree
## Duelo completo por la interfaz. Args: outdir modo(novato|medio) [touch] [dificultad]
var OUT := ""
var main: Control
var n := 0
var MODE := "novato"

func _initialize() -> void:
	_run()

func shot(name: String) -> void:
	for i in 6:
		await process_frame
	n += 1
	root.get_viewport().get_texture().get_image().save_png(OUT + "%02d_%s.png" % [n, name])
	print("SHOT %02d_%s" % [n, name])

func wait(t: float) -> void:
	await create_timer(t).timeout

func find_btn(node: Node, txt: String) -> Button:
	if node is Button and node.is_visible_in_tree() and str(node.text).contains(txt):
		return node
	for ch in node.get_children():
		var b := find_btn(ch, txt)
		if b:
			return b
	return null

func press(txt: String) -> bool:
	var b := find_btn(root, txt)
	if b == null:
		print("NO BTN ", txt)
		return false
	print("PRESS ", txt)
	b.pressed.emit()
	return true

func _run() -> void:
	var a := OS.get_cmdline_user_args()
	OUT = a[0]
	MODE = a[1]
	if a.size() > 2 and a[2] == "touch":
		DS.touch = true
	root.size = Vector2i(1600, 720 if DS.touch else 900)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await wait(2.5)
	if Store.decks.is_empty():
		Store.choose_start(["volcan", "pantano"])
		print("choose_start")
	if a.size() > 3:
		Store.settings["dificultad"] = a[3]
	print("DIF ", Store.settings.get("dificultad", "(sin elegir)"))
	main.go("duel")
	await wait(1.2)
	await shot("preparar")
	press("¡A jugar!")
	await wait(2.0)
	var d = main.current
	if d.phase == "mulligan":
		await shot("mulligan")
		d._confirm_mulligan()
		await wait(2.0)
	var seen := {}
	var turns_shot := 0
	for step in 600:
		if d.g == null or d.ended:
			break
		if d._locked() or d.phase == "bot":
			await wait(0.3)
			continue
		var ph: String = d.phase
		if not seen.has(ph):
			seen[ph] = true
			await shot("fase_" + ph)
		if ph == "eclosion":
			var tries := 0
			while d.choice_box.get_child_count() == 0 and not d.g.ready(d.me).is_empty() and tries < 10 and d.phase == "eclosion":
				tries += 1
				await wait(0.3)
			if d.phase != "eclosion":
				continue
			if d.choice_box.get_child_count() > 0:
				var key := "oferta%d" % (d.g.turn_no)
				if not seen.has("oferta") or (seen.size() < 30 and not seen.has(key) and turns_shot < 3):
					seen["oferta"] = true
					seen[key] = true
					turns_shot += 1
					await shot("oferta_eclosion_r%d" % (d.g.turn_no / 2 + 1))
				var pick: Button = d.choice_box.get_child(0)
				if MODE == "medio":
					var e = null
					for x in d.g.ready(d.me):
						e = x
						break
					if e and d.g.bot_hatch(d.me, d.me.cols.find(e), e):
						pick = d.choice_box.get_child(d.choice_box.get_child_count() - 1)
						for b in d.choice_box.get_children():
							if str(b.text).begins_with("Adulto") or str(b.text).begins_with("Cría"):
								pick = b
				print("ECLOSION elige: ", pick.text)
				pick.pressed.emit()
			else:
				d._on_next()
		elif ph == "robo" or ph == "descarte":
			if ph == "descarte" and not seen.has("desc_shot"):
				seen["desc_shot"] = true
				await shot("descarte")
			d._on_next()
		elif ph == "principal":
			var act = d.g.bot_play(d.me)
			if act == null and d.g.can_runa(d.me):
				var r = d.g.bot_runa(d.me)
				if r:
					d._on_hand_clicked(r)
					await wait(0.8)
					continue
			if act != null:
				d._on_hand_clicked(act[0])
				await wait(0.2)
				if not seen.has("sel_" + act[0].type):
					seen["sel_" + act[0].type] = true
					await shot("seleccion_" + act[0].type)
				d._play(act[0], act[1])
			else:
				if MODE == "medio" and d.btn_incubar.visible and not d.btn_incubar.disabled:
					if not seen.has("incubar"):
						seen["incubar"] = true
						await shot("incubar_disponible")
					d._on_incubar()
					await wait(0.5)
					if d.selected != null and d.valid_targets.size() > 0:
						d._play(d.selected, d.valid_targets[0])
					await wait(0.6)
					continue
				d._on_next()
		elif ph == "batalla":
			if not seen.has("bat_pre"):
				seen["bat_pre"] = true
				await shot("batalla_antes")
			if MODE == "medio":
				for c in 3:
					if d._can_act(0, c) and d.g.bot_attack(d.me, c):
						d._on_slot_clicked(0, c)
						await wait(0.3)
						while d._locked() and not d.ended:
							await wait(0.3)
			else:
				d._attack_all()
				await wait(0.5)
				while d._locked() and not d.ended:
					await wait(0.3)
			if not d.ended:
				d._on_next()
		await wait(0.35)
		if step == 40:
			# inspector: tocar una casilla del rival
			for c in 3:
				if d.bot.cols[c] != null:
					d._inspect_slot(1, c)
					await shot("inspector")
					break
	await wait(2.5)
	if d.g:
		print("WINNER ", d.g.winner, " rondas ", d.g.turn_no / 2 + 1, " vida yo ", d.me.hp, " rival ", d.bot.hp)
	await shot("fin_duelo")
	quit()
