## Duelo contra el bot. Primera versión jugable: tablero 2D, mano, fases y bot.
## Flujo del turno humano: Eclosión → Robo → Principal → Batalla → Fin.
class_name DuelScreen
extends Control

const COL_X := [645.0, 955.0, 1265.0]
const ROW_Y := [150.0, 420.0]          ## fila del bot, fila del jugador
const SLOT := Vector2(260, 240)
const HAND_SCALE := 0.42

var g: Game
var me: PlayerState
var bot: PlayerState
var phase := "setup"                    ## setup, eclosion, principal, batalla, bot, fin
var selected = null                     ## carta de la mano seleccionada
var valid_targets: Array = []
var busy := false

var board: Control
var hand_box: Control
var hud: Control
var log_box: RichTextLabel
var phase_l: Label
var btn_next: Button
var btn_attack_all: Button
var me_l: Label
var bot_l: Label
var choice_box: HBoxContainer
var setup_layer: Control
var fx_layer: Control


func _ready() -> void:
	_build_layout()
	_show_setup()


# ------------------------------------------------------------------ layout
func _build_layout() -> void:
	var table := Panel.new()
	var sb := UiKit.panel_style(Color(0.05, 0.04, 0.08, 0.72), UiKit.GOLD_DARK, 26)
	table.add_theme_stylebox_override("panel", sb)
	table.position = Vector2(370, 120)
	table.size = Vector2(1170, 560)
	table.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(table)
	var mid := ColorRect.new()
	mid.color = Color(UiKit.GOLD, 0.35)
	mid.position = Vector2(400, 397)
	mid.size = Vector2(1110, 2)
	add_child(mid)

	board = Control.new()
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(board)
	hand_box = Control.new()
	hand_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hand_box.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(hand_box)

	bot_l = UiKit.label("", 18)
	bot_l.position = Vector2(24, 18)
	add_child(bot_l)
	me_l = UiKit.label("", 18)
	me_l.position = Vector2(24, 690)
	add_child(me_l)

	var logp := UiKit.glass_panel()
	logp.position = Vector2(20, 110)
	logp.size = Vector2(330, 560)
	add_child(logp)
	log_box = RichTextLabel.new()
	log_box.bbcode_enabled = true
	log_box.scroll_following = true
	log_box.custom_minimum_size = Vector2(300, 490)
	log_box.add_theme_font_size_override("normal_font_size", 15)
	logp.add_child(log_box)

	phase_l = UiKit.label("", 26, UiKit.GOLD)
	phase_l.position = Vector2(400, 40)
	add_child(phase_l)

	btn_next = UiKit.button("Continuar", true, 20)
	btn_next.position = Vector2(1300, 700)
	btn_next.custom_minimum_size = Vector2(270, 64)
	btn_next.pressed.connect(_on_next)
	add_child(btn_next)
	btn_attack_all = UiKit.button("Atacar con todos", false, 18)
	btn_attack_all.position = Vector2(1300, 780)
	btn_attack_all.custom_minimum_size = Vector2(270, 48)
	btn_attack_all.pressed.connect(_attack_all)
	add_child(btn_attack_all)
	var quit := UiKit.button("Salir", false, 16)
	quit.position = Vector2(1490, 24)
	quit.pressed.connect(func(): get_meta("main").go("home"))
	add_child(quit)

	choice_box = HBoxContainer.new()
	choice_box.position = Vector2(560, 70)
	choice_box.add_theme_constant_override("separation", 8)
	add_child(choice_box)

	fx_layer = Control.new()
	fx_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fx_layer)
	setup_layer = Control.new()
	setup_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(setup_layer)


func _show_setup() -> void:
	phase = "setup"
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	setup_layer.add_child(shade)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.position = Vector2(-330, -230)
	box.custom_minimum_size = Vector2(660, 0)
	box.add_theme_constant_override("separation", 10)
	setup_layer.add_child(box)
	var t := UiKit.label("Elige tu facción", 36, UiKit.GOLD)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)
	var gridc := GridContainer.new()
	gridc.columns = 2
	gridc.add_theme_constant_override("h_separation", 10)
	gridc.add_theme_constant_override("v_separation", 10)
	box.add_child(gridc)
	for k in Data.clans:
		var b := UiKit.button(Data.clan_names[k], false, 20)
		b.custom_minimum_size = Vector2(320, 56)
		b.tooltip_text = Data.clan_styles[k]
		b.pressed.connect(_start.bind(k))
		gridc.add_child(b)


func _start(clan: String) -> void:
	for ch in setup_layer.get_children():
		ch.queue_free()
	var mine := Rules.auto_deck([clan], Store.owned)
	if mine.size() < GameConfig.DECK_SIZE:
		mine = Rules.auto_deck([clan])
	var others: Array = Data.clans.filter(func(k): return k != clan)
	var enemy: String = others[randi() % others.size()]
	g = Game.new(mine, Rules.auto_deck([enemy]), {"bot": 1})
	me = g.p[0]
	bot = g.p[1]
	_log("[color=#e9c46a]Duelo: %s contra %s.[/color] Terrenos: %s." % [Data.clan_names[clan], Data.clan_names[enemy], ", ".join(g.terrain.map(func(k): return Data.clan_names[k]))])
	_log("Empiezas tú." if g.first == 0 else "Empieza el bot.")
	_next_turn()


# ------------------------------------------------------------------ flujo
func _next_turn() -> void:
	if _check_end():
		return
	var q: PlayerState = g.p[g.cur]
	g.start_turn(q)
	_flush()
	if _check_end():
		return
	if q.idx == 1:
		_bot_turn()
		return
	phase = "eclosion"
	if g.ready(me).is_empty():
		_to_main()
	else:
		_refresh()


func _to_main() -> void:
	if g.turn_no > 0 and me.hand.size() >= GameConfig.MAX_HAND:
		var worst = me.hand[0]
		for c in me.hand:
			if g.val(c) < g.val(worst):
				worst = c
		g.discard(me, worst)
	g.draw_phase(me)
	phase = "principal"
	_flush()
	_refresh()


func _on_next() -> void:
	if busy:
		return
	match phase:
		"eclosion":
			_to_main()
		"principal":
			phase = "batalla"
			_clear_selection()
			_refresh()
		"batalla":
			g.end_turn()
			_flush()
			_next_turn()


func _attack_all() -> void:
	if phase != "batalla" or busy:
		return
	for c in 3:
		g.attack_one(me, c)
	_flush()
	_refresh()
	_check_end()


func _bot_turn() -> void:
	busy = true
	phase = "bot"
	_refresh()
	await get_tree().create_timer(0.6).timeout
	if not is_inside_tree():
		return
	g.bot_full_turn(bot)
	_flush()
	_refresh()
	await get_tree().create_timer(0.8).timeout
	if not is_inside_tree():
		return
	busy = false
	if _check_end():
		return
	g.end_turn()
	_next_turn()


func _check_end() -> bool:
	if g == null or g.winner == -1:
		return false
	phase = "fin"
	_refresh()
	var won: bool = g.winner == 0
	Store.gems += 150 if won else 40
	Store.save()
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.65)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	setup_layer.add_child(shade)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.position = Vector2(-220, -90)
	box.custom_minimum_size = Vector2(440, 0)
	var t := UiKit.label("¡Victoria! +150 gemas" if won else "Derrota · +40 gemas", 48, UiKit.GOLD if won else Color("ff8a7a"))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)
	var again := UiKit.button("Jugar otra vez", true, 22)
	again.pressed.connect(func(): get_meta("main").go("duel"))
	box.add_child(again)
	var home := UiKit.button("Volver al inicio", false, 20)
	home.pressed.connect(func(): get_meta("main").go("home"))
	box.add_child(home)
	setup_layer.add_child(box)
	return true


# ------------------------------------------------------------------ acciones del jugador
func _on_slot_clicked(side: int, col: int) -> void:
	if busy or g == null:
		return
	var e = g.p[side].cols[col]
	if phase == "eclosion" and side == 0 and e and e.egg and e.counter >= 1 and e.counter < 3:
		_offer_hatch(e)
		return
	if phase == "principal" and selected != null:
		for t in valid_targets:
			if (t is Dictionary and side == 0 and t.slot == col) or (t is Ent and t == e):
				_play(selected, t)
				return
	if phase == "batalla" and side == 0 and e and not e.egg:
		g.attack_one(me, col)
		_flush()
		_refresh()
		_check_end()


func _offer_hatch(e: Ent) -> void:
	_clear_choices()
	for form in range(1, mini(e.counter, 2) + 1):
		var f: Array = e.card.forms[form - 1]
		var b := UiKit.button("Eclosionar como %s (%d/%d)" % [Data.FORM_NAMES[form - 1], f[0], f[1]], true, 16)
		b.pressed.connect(func():
			g.hatch(me, e, form)
			_clear_choices()
			_flush()
			if g.ready(me).is_empty():
				_to_main()
			else:
				_refresh())
		choice_box.add_child(b)
	var no := UiKit.button("Seguir incubando", false, 16)
	no.pressed.connect(_clear_choices)
	choice_box.add_child(no)


func _on_hand_clicked(c: Dictionary) -> void:
	if busy or phase != "principal":
		return
	_clear_choices()
	if c.type == "trampa":
		if g.can_runa(me, c):
			g.place_runa(me, c)
			_flush()
		else:
			_log("Solo puedes poner 1 trampa por turno (máximo 5 runas).")
		_refresh()
		return
	if g.cost(me, c) > me.mana:
		_log("No tienes maná suficiente para %s." % c.name)
		return
	var ts := g.targets(me, c)
	if ts.is_empty():
		_log("%s no tiene objetivos válidos ahora." % c.name)
		return
	selected = c
	valid_targets = ts
	# Objetivos sin casilla: "none" (sin objetivo) o "face" (el rival)
	for t in ts:
		if typeof(t) == TYPE_STRING:
			var b := UiKit.button("Lanzar %s" % c.name if t == "none" else "Al rival", true, 18)
			b.pressed.connect(func(): _play(c, t))
			choice_box.add_child(b)
	var cancel := UiKit.button("Cancelar", false, 16)
	cancel.pressed.connect(func(): _clear_selection(); _refresh())
	choice_box.add_child(cancel)
	_refresh()


func _play(c: Dictionary, t) -> void:
	g.play(me, c, t)
	_clear_selection()
	_flush()
	_refresh()
	_check_end()


func _clear_selection() -> void:
	selected = null
	valid_targets = []
	_clear_choices()


func _clear_choices() -> void:
	for ch in choice_box.get_children():
		ch.queue_free()


# ------------------------------------------------------------------ eventos y log
func _flush() -> void:
	for e in g.ev:
		match e.t:
			"log":
				var col := "#f4ecd8"
				if typeof(e.who) == TYPE_STRING and e.who == "tr":
					col = "#ffb3e6"
				elif e.who == 1:
					col = "#ff9d8a"
				elif e.who == 0:
					col = "#9dffb0"
				_log("[color=%s]%s[/color]" % [col, e.text])
			"dmgp":
				_float_text("-%d" % e.n, Vector2(180, 40 if e.p == 1 else 716), Color("ff6b5a"))
			"dmge":
				var ent: Ent = e.e
				var side := ent.owner
				var col_i: int = g.p[side].cols.find(ent)
				if col_i >= 0:
					_float_text("-%d" % e.n, Vector2(COL_X[col_i], ROW_Y[1 if side == 0 else 0] + 60), Color("ff6b5a"))
	g.ev.clear()


func _log(t: String) -> void:
	log_box.append_text(t + "\n")


func _float_text(t: String, pos: Vector2, col: Color) -> void:
	var l := UiKit.label(t, 34, col)
	l.position = pos
	fx_layer.add_child(l)
	var tw := l.create_tween().set_parallel()
	tw.tween_property(l, "position:y", pos.y - 50, 0.9)
	tw.tween_property(l, "modulate:a", 0.0, 0.9).set_delay(0.3)
	tw.chain().tween_callback(l.queue_free)


# ------------------------------------------------------------------ dibujo
func _refresh() -> void:
	if g == null:
		return
	for ch in board.get_children():
		ch.queue_free()
	for ch in hand_box.get_children():
		ch.queue_free()
	bot_l.text = "Bot · %s\nVida %d · Maná %d/%d\nMano %d · Mazo %d · Runas %d" % [Data.clan_names[bot.clan], bot.hp, bot.mana, bot.max_mana, bot.hand.size(), bot.deck.size(), bot.runas.size()]
	me_l.text = "Tú · %s\nVida %d · Maná %d/%d\nMazo %d · Runas %d" % [Data.clan_names[me.clan], me.hp, me.mana, me.max_mana, me.deck.size(), me.runas.size()]
	var names := {"eclosion": "Eclosión: toca un huevo listo para que nazca", "principal": "Fase principal: juega cartas de tu mano", "batalla": "Batalla: toca tus monstruos para atacar", "bot": "Turno del bot…", "fin": "Fin del duelo", "setup": ""}
	phase_l.text = "Turno %d · %s" % [g.turn_no + 1, names.get(phase, phase)]
	btn_next.text = {"eclosion": "Ir a la fase principal", "principal": "Ir a la batalla", "batalla": "Terminar turno"}.get(phase, "…")
	btn_next.disabled = busy or not ["eclosion", "principal", "batalla"].has(phase)
	btn_attack_all.visible = phase == "batalla"
	for side in [1, 0]:
		for col in 3:
			board.add_child(_slot_view(side, col))
	_draw_hand()


func _slot_view(side: int, col: int) -> Control:
	var q: PlayerState = g.p[side]
	var e = q.cols[col]
	var root := Button.new()
	root.flat = true
	root.focus_mode = Control.FOCUS_NONE
	root.position = Vector2(COL_X[col] - SLOT.x / 2, ROW_Y[0 if side == 1 else 1])
	root.size = SLOT
	root.pressed.connect(_on_slot_clicked.bind(side, col))
	var clan: String = g.terrain[col]
	var is_target := false
	for t in valid_targets:
		if (t is Dictionary and side == 0 and t.slot == col) or (t is Ent and t == e):
			is_target = true
	var can_act: bool = side == 0 and e != null and ((phase == "eclosion" and e.egg and e.counter >= 1 and e.counter < 3) or (phase == "batalla" and not e.egg and not e.atk_done and g.atk_of(e) > 0))
	var sb := UiKit.panel_style(Color(Color(Data.palette[clan].css[0]), 0.7), UiKit.GOLD if (is_target or can_act) else Color(Data.clan_color(clan, "mid"), 0.8), 16)
	if is_target or can_act:
		sb.set_border_width_all(3)
	var bgp := Panel.new()
	bgp.add_theme_stylebox_override("panel", sb)
	bgp.size = SLOT
	bgp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bgp)
	var terr := UiKit.label("Terreno " + Data.clan_names[clan], 13, Color(1, 1, 1, 0.55))
	terr.position = Vector2(10, SLOT.y - 24)
	root.add_child(terr)
	if e == null:
		return root
	if e.egg:
		var egg := EggView.new()
		egg.clan = e.card.clan
		egg.position = Vector2(SLOT.x / 2, 100)
		root.add_child(egg)
		var st := UiKit.label("Incubación %d/3 · Vida %d%s" % [mini(e.counter, 3), e.hp, " · protegido" if e.shield else ""], 15)
		st.position = Vector2(12, 176)
		root.add_child(st)
		var nm := UiKit.label(e.card.name if side == 0 else "Huevo de " + Data.clan_names[e.card.clan], 15, UiKit.GOLD)
		nm.position = Vector2(12, 8)
		root.add_child(nm)
		return root
	var art := TextureRect.new()
	art.texture = Data.art(e.card.id)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.position = Vector2(8, 34)
	art.size = Vector2(SLOT.x - 16, 130)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if e.frozen:
		art.modulate = Color(0.6, 0.85, 1.2)
	root.add_child(art)
	var nm2 := UiKit.label("%s · %s" % [e.card.name, Data.FORM_NAMES[e.form - 1]], 15, UiKit.GOLD)
	nm2.position = Vector2(10, 6)
	root.add_child(nm2)
	var stats := UiKit.label("⚔ %d   ♥ %d" % [g.atk_of(e), e.hp], 24)
	stats.position = Vector2(12, 166)
	root.add_child(stats)
	var kws: Array = e.keywords().map(func(k): return Data.keyword_names.get(k, k))
	if e.frozen:
		kws.append("Congelado")
	if not kws.is_empty():
		var kl := UiKit.label(", ".join(kws), 13, Color("bfe6ff"))
		kl.position = Vector2(120, 174)
		root.add_child(kl)
	return root


func _draw_hand() -> void:
	var n := me.hand.size()
	var w := CardView.W * HAND_SCALE
	var start_x := 820.0 - (n * (w + 8)) / 2.0
	for i in n:
		var c: Dictionary = me.hand[i]
		var cv := CardView.new().setup(c)
		cv.pivot_offset = Vector2.ZERO
		cv.scale = Vector2(HAND_SCALE, HAND_SCALE)
		cv.position = Vector2(start_x + i * (w + 8), 690 if c != selected else 660)
		var playable: bool = phase == "principal" and (c.type == "trampa" and g.can_runa(me, c) or c.type != "trampa" and g.cost(me, c) <= me.mana)
		if not playable:
			cv.modulate = Color(0.55, 0.55, 0.6)
		cv.pressed.connect(func(_v): _on_hand_clicked(c))
		hand_box.add_child(cv)
