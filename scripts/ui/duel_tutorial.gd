## Tutorial guiado y guionizado: un duelo armado (barajas en orden fijo, empiezas tú, rival con poca vida)
## que se juega en pasos numerados, siempre en el mismo orden. Cada paso pide UNA acción:
## lo demás se oscurece, una flecha y un aro dorado marcan dónde tocar, y el duelo no deja
## hacer otra cosa hasta cumplirlo (DuelScreen pregunta con allows()). Los pasos que solo
## explican algo se pasan con «Siguiente». Al final el jugador remata el duelo solo.
class_name DuelTutorial
extends Control

## Mazos en orden de robo (las primeras cartas son la mano inicial).
const PLAYER_DECK := ["salamandra", "lobo", "brasa", "llamarada", "escarabrasa", "forja", "zorro", "ciempies",
	"lobo", "salamandra", "llamarada", "escarabrasa", "zorro", "ciempies", "forja", "lobo", "calor", "salamandra",
	"zorro", "llamarada", "escarabrasa", "ciempies", "brasa", "lobo", "zorro", "forja", "salamandra", "ciempies", "calor", "escarabrasa"]
const BOT_DECK := ["luciernaga", "tortuga", "niebla", "luciernaga", "concha", "cocodrilo", "luciernaga", "tortuga",
	"niebla", "luciernaga", "cocodrilo", "tortuga", "luciernaga", "concha", "niebla", "luciernaga", "tortuga", "cocodrilo",
	"luciernaga", "niebla", "tortuga", "luciernaga", "cocodrilo", "concha", "luciernaga", "tortuga", "niebla", "luciernaga", "cocodrilo", "tortuga"]
const OPTS := {"bot": 1, "easy": ["hatch", "play", "trap"], "seed": 7, "ordered": true, "first": 0,
	"terrain": ["volcan", "pantano", "volcan"], "hp": [24, 12]}
const REWARD := 300              ## gemas por terminarlo la primera vez
const DIM := Color(0.02, 0.01, 0.04, 0.74)   ## oscuridad sobre lo que no hay que tocar

var d: DuelScreen
var panel: PanelContainer
var text_l: Label
var head_l: Label
var title_l: Label
var bar_bg: ColorRect
var bar_fill: ColorRect
var next_b: Button
var steps: Array = []            ## el guion (ver _script)
var idx := 0                     ## paso actual
var _acked := {}                 ## pasos de explicación ya pasados con «Siguiente»
var _shown := -2
var _targets: Array = []        ## Callables que devuelven un Rect2 (en coordenadas del duelo)
var _t := 0.0


func _init(duel: DuelScreen) -> void:
	d = duel
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel = DS.glass("glass", 18)
	panel.surf.apply({"glow_col": Color(DS.AMBER, 0.7), "glow": 0.8})
	panel.custom_minimum_size = Vector2(340, 0)
	panel.size.x = 340
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.visible = false
	add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(vb)
	head_l = DS.overline("Paso 1")
	vb.add_child(head_l)
	title_l = DS.text("", 26 if DS.touch else 24, DS.AMBER, "display")
	title_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_l.custom_minimum_size = Vector2(304, 0)
	vb.add_child(title_l)
	# barra de avance del tutorial
	bar_bg = ColorRect.new()
	bar_bg.color = Color(1, 1, 1, 0.14)
	bar_bg.custom_minimum_size = Vector2(304, 6)
	bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(bar_bg)
	bar_fill = ColorRect.new()
	bar_fill.color = DS.AMBER
	bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_fill.size = Vector2(0, 6)
	bar_bg.add_child(bar_fill)
	text_l = DS.text("", 19 if DS.touch else 18, DS.TEXT, "body")
	text_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_l.custom_minimum_size = Vector2(304, 0)
	vb.add_child(text_l)
	next_b = DS.btn("Siguiente", "primary", "next", 18)
	next_b.custom_minimum_size = Vector2(0, 52 if DS.touch else 46)
	next_b.pressed.connect(_ack)
	vb.add_child(next_b)
	steps = _script()


# ------------------------------------------------------------------ el guion
## Cada paso: turn (g.turn_no en que ocurre), title, text, at (blancos del aro), at_sel (blancos
## con una carta ya elegida), allow (acciones permitidas: [tipo, dato]), done (cumplido),
## need (si no se cumple, el paso se salta para no trabar el duelo), info (se pasa con «Siguiente»),
## phase (fases en que se muestra).
func _script() -> Array:
	var has := func(id: String) -> bool: return d.me.hand.any(func(c): return c.id == id)
	var egg_at := func(col: int, id: String) -> bool:
		var e = d.me.cols[col]
		return e != null and e.egg and e.card.id == id
	var waited := func(id: String) -> bool:
		for e in d.me.cols:
			if e != null and e.card.id == id and d._skip_hatch.get(e.id, -1) == d.g.turn_no:
				return true
		return false
	var past_phase := func(ph: Array) -> bool: return not (d.phase in ph)
	var end_turn := func(t: int) -> Dictionary:
		return {"turn": t, "title": "Termina el turno", "phase": ["batalla"],
			"text": "Ya no queda nada por hacer. Pulsa «Terminar turno» para que juegue el rival.",
			"at": [_btn(d.btn_next)], "allow": [["next", null]], "done": func(): return d.g.turn_no > t}
	var to_battle := func(t: int, why: String) -> Dictionary:
		return {"turn": t, "title": "A la batalla", "phase": ["principal"], "text": why + " Pulsa «Ir a Batalla».",
			"at": [_btn(d.btn_next)], "allow": [["next", null]], "done": func(): return d.phase != "principal" or d.g.turn_no > t}
	var draw_step := func(t: int, txt: String) -> Dictionary:
		return {"turn": t, "title": "Roba una carta", "phase": ["robo"], "text": txt,
			"at": [_btn(d.btn_next)], "allow": [["next", null]], "done": func(): return past_phase.call(["eclosion", "robo"]) or d.g.turn_no > t}
	return [
		# ---- turno 1: poner un huevo y una trampa
		{"turn": 0, "info": true, "title": "Tu objetivo", "at": [_btn(d.hud_bot)],
			"text": "Gana quien deje al rival en 0 de vida. Arriba está el rival: tiene 12. Abajo estás tú, con 24."},
		{"turn": 0, "info": true, "title": "Tu mano y tu maná", "at": [_hand_all(), _btn(d.hud_me)],
			"text": "Estas son tus cartas. Jugarlas cuesta maná: el número azul de cada carta. Este turno tienes 1 rombo de maná; cada turno tendrás 1 más."},
		{"turn": 0, "title": "Pon un huevo", "phase": ["principal"],
			"text": "Los monstruos entran al tablero como huevos. Arrastra a Salamandra Ígnea a la casilla marcada (o tócala y luego toca la casilla). Cuesta 1 de maná.",
			"at": [_hand_card("salamandra")], "at_sel": [_zone(0, 0)],
			"allow": [["hand", "salamandra"], ["slot", Vector2i(0, 0)]],
			"done": func(): return d.me.cols[0] != null, "need": func(): return has.call("salamandra") or d.me.cols[0] != null},
		{"turn": 0, "title": "Pon una trampa", "phase": ["principal"],
			"text": "Las trampas no cuestan maná: se esconden boca abajo en tus runas y se activan solas en el turno del rival. Toca Brasa Oculta.",
			"at": [_hand_card("brasa")], "allow": [["hand", "brasa"]],
			"done": func(): return not has.call("brasa"), "need": func(): return has.call("brasa")},
		to_battle.call(0, "Tu turno tiene fases (las ves a la derecha). Ya jugaste tus cartas."),
		{"turn": 0, "title": "Termina el turno", "phase": ["batalla"],
			"text": "Los huevos todavía no pelean: primero tienen que nacer. Pulsa «Terminar turno».",
			"at": [_btn(d.btn_next)], "allow": [["next", null]], "done": func(): return d.g.turn_no > 0},
		{"turn": 1, "title": "Turno del rival", "at": [],
			"text": "Ahora juega el rival: pone sus propios huevos arriba. Espera a que vuelva tu turno.",
			"done": func(): return d.g.turn_no > 1},
		# ---- turno 2: esperar al Alfa y otro huevo
		{"turn": 2, "info": true, "title": "Los huevos crecen", "phase": ["eclosion"], "at": [_zone(0, 0)],
			"text": "Al empezar tu turno, cada huevo suma 1 turno (los puntos bajo el huevo). Con 1 turno puede nacer como Cría; con 2, como Adulto; con 3 nace solo como Alfa, su forma más fuerte.",
			"need": func(): return egg_at.call(0, "salamandra")},
		{"turn": 2, "title": "Espera al Alfa", "phase": ["eclosion"],
			"text": "Salamandra Ígnea podría nacer ya como Cría, pero es débil. Si esperas, nace como Alfa. Pulsa «Esperar».",
			"at": [_choice("Esperar")], "allow": [["wait", "salamandra"]],
			"done": func(): return waited.call("salamandra") or past_phase.call(["eclosion"]), "need": func(): return egg_at.call(0, "salamandra")},
		draw_step.call(2, "Después de los huevos robas una carta. Pulsa «Robar carta»."),
		{"turn": 2, "title": "Otro huevo", "phase": ["principal"],
			"text": "Lobo Ceniza tiene Prisa: al nacer ataca en el mismo turno. Arrástralo a la casilla de Volcán marcada: en el terreno de su facción gana +1 de ataque.",
			"at": [_hand_card("lobo")], "at_sel": [_zone(0, 2)],
			"allow": [["hand", "lobo"], ["slot", Vector2i(0, 2)]],
			"done": func(): return d.me.cols[2] != null, "need": func(): return has.call("lobo") and d.me.cols[2] == null},
		to_battle.call(2, "Listo por este turno."),
		end_turn.call(2),
		# ---- turno 3: nacer, hechizo y atacar
		{"turn": 4, "title": "Sigue esperando", "phase": ["eclosion"],
			"text": "A Salamandra Ígnea le falta 1 turno para el Alfa. Pulsa «Esperar» otra vez.",
			"at": [_choice("Esperar")], "allow": [["wait", "salamandra"]],
			"done": func(): return waited.call("salamandra") or past_phase.call(["eclosion"]), "need": func(): return egg_at.call(0, "salamandra")},
		{"turn": 4, "title": "¡Que nazca!", "phase": ["eclosion"],
			"text": "Lobo Ceniza ya tiene 2 turnos: puede nacer como Adulto. Lo necesitamos para atacar ya. Pulsa «Adulto ya».",
			"at": [_choice("Adulto")], "allow": [["hatch", "lobo"]],
			"done": func(): return not egg_at.call(2, "lobo"), "need": func(): return egg_at.call(2, "lobo")},
		draw_step.call(4, "Pulsa «Robar carta». Tu maná sube a 3."),
		{"turn": 4, "title": "Lanza un hechizo", "phase": ["principal"],
			"text": "Los hechizos hacen efecto al instante. El rival tiene un monstruo listo para atacar: arrastra Llamarada sobre él para quitarle 3 de vida.",
			"at": [_hand_card("llamarada")], "at_sel": [_rival_mon()],
			"allow": [["hand", "llamarada"], ["slot_rival_mon", null]],
			"done": func(): return not has.call("llamarada"), "need": func(): return has.call("llamarada") and _rival_mon_col() >= 0},
		to_battle.call(4, "Ahora a pelear."),
		{"turn": 4, "title": "¡Ataca!", "phase": ["batalla"],
			"text": "Cada monstruo ataca lo que tiene justo enfrente. Si enfrente hay un huevo recién puesto (protegido) o nada, golpea directo al rival. Pulsa «Atacar con todos».",
			"at": [_btn(d.btn_attack_all)], "allow": [["attack_all", null]],
			"done": func(): return d.btn_attack_all.disabled or not d.btn_attack_all.visible},
		end_turn.call(4),
		# ---- turno 4: el Alfa, incubar y atacar
		{"turn": 6, "info": true, "title": "¡Nació un Alfa!", "at": [_zone(0, 0)],
			"text": "Salamandra Ígnea esperó 3 turnos y nació sola como Alfa: su forma más fuerte, con +1 de ataque de premio. Esperar vale la pena.",
			"need": func(): return d.me.cols[0] != null and not d.me.cols[0].egg and d.me.cols[0].form == 3},
		draw_step.call(6, "Pulsa «Robar carta»."),
		{"turn": 6, "title": "Un huevo más", "phase": ["principal"],
			"text": "Pon a Escarabrasa en la casilla libre del centro.",
			"at": [_hand_card("escarabrasa")], "at_sel": [_zone(0, 1)],
			"allow": [["hand", "escarabrasa"], ["slot", Vector2i(0, 1)]],
			"done": func(): return d.me.cols[1] != null, "need": func(): return has.call("escarabrasa") and d.me.cols[1] == null},
		{"turn": 6, "title": "Incubar", "phase": ["principal"],
			"text": "Te sobra maná. «Incubar» cuesta 2 y adelanta 1 turno a un huevo tuyo, para que nazca antes y más fuerte. Púlsalo.",
			"at": [_btn(d.btn_incubar)], "at_sel": [_zone(0, 1)], "allow": [["incubar", null], ["slot", Vector2i(0, 1)]],
			"done": func(): return d.me.incubar_done, "need": func(): return not d.g.incubar_targets(d.me).is_empty()},
		to_battle.call(6, "Tus monstruos esperan."),
		{"turn": 6, "title": "¡Ataca!", "phase": ["batalla"],
			"text": "Tu Alfa pega muy fuerte. Pulsa «Atacar con todos».",
			"at": [_btn(d.btn_attack_all)], "allow": [["attack_all", null]],
			"done": func(): return d.btn_attack_all.disabled or not d.btn_attack_all.visible},
		end_turn.call(6),
		# ---- final: el jugador remata solo
		{"turn": 8, "free": true, "title": "Ahora tú solo", "at": [],
			"text": "Ya sabes poner huevos, esperar al Alfa, usar trampas y hechizos, incubar y atacar. Remata al rival: te seguimos marcando qué conviene hacer."},
	]


func _ack() -> void:
	if idx < steps.size():
		_acked[idx] = true
	update()


## ¿Está terminado (o ya no tiene sentido) el paso i?
func _passed(i: int) -> bool:
	var s: Dictionary = steps[i]
	if s.get("free", false):
		return false   # el último paso acompaña hasta el final del duelo
	var t: int = s.turn
	if d.g.turn_no > t:
		return true
	if d.g.turn_no < t:
		return false   # su turno todavía no llega
	if s.has("need") and d.g.turn_no == t and not s.need.call():
		return true
	if s.get("info", false):
		return _acked.has(i)
	if s.has("done"):
		return s.done.call()
	return false


func _visible_now(s: Dictionary) -> bool:
	if s.get("free", false):
		return d.g.turn_no >= s.turn and d.g.cur == 0
	if d.g.turn_no != s.turn:
		return false
	return not s.has("phase") or d.phase in s.phase


## El duelo pregunta antes de cada acción del jugador. Fuera del guion (o en el paso final) todo vale.
func allows(kind: String, arg = null) -> bool:
	if not is_instance_valid(d) or d.g == null or idx >= steps.size():
		return true
	var s: Dictionary = steps[idx]
	if s.get("free", false) or not _visible_now(s):
		return true
	if s.get("info", false):
		_blocked(s)
		return false
	for a in s.get("allow", []):
		if a[0] == "slot_rival_mon" and kind == "slot" and arg is Vector2i and arg.x == 1 and arg.y == _rival_mon_col():
			return true
		if a[0] == kind and (a[1] == null or a[1] == arg):
			return true
	_blocked(s)
	return false


func _blocked(s: Dictionary) -> void:
	d._toast("Sigue el paso del tutorial: %s." % s.title, Color("fff1c4"))
	DS.pop(panel)


## Se llama tras cada cambio del duelo: avanza el guion y muestra el paso actual.
func update() -> void:
	if not is_instance_valid(d) or d.g == null:
		return
	if get_index() != get_parent().get_child_count() - 1:
		get_parent().move_child(self, -1)   # siempre encima: el aro no debe quedar bajo otro panel
	while idx < steps.size() and _passed(idx):
		idx += 1
	if d.ended or idx >= steps.size():
		_targets = []
		panel.visible = false
		return
	var s: Dictionary = steps[idx]
	var vis := _visible_now(s)
	_targets = (s.get("at_sel", s.at) if d.selected != null else s.at) if vis else []
	var txt: String = s.text
	if s.get("free", false) and vis:
		var hint := _free_hint()
		_targets = hint.at
		txt = s.text + "\n\n" + hint.text
	panel.visible = vis
	if not vis or (_shown == idx and text_l.text == txt):
		return
	var fresh := _shown != idx
	_shown = idx
	var n := idx + 1
	var total := steps.size()
	head_l.text = ("Paso %d de %d" % [n, total]).to_upper()
	title_l.text = s.title
	text_l.text = txt
	next_b.visible = s.get("info", false)
	bar_fill.size.x = bar_bg.custom_minimum_size.x * float(n) / float(total)
	panel.reset_size()
	panel.position = Vector2(d._vw() - 354, d.tracker.position.y + d.tracker.size.y + 24)
	d._fit_coach(panel)
	if fresh:
		DS.pop_in(panel, 0.0)


## Último paso: qué conviene hacer en la fase actual (no bloquea nada).
func _free_hint() -> Dictionary:
	match d.phase:
		"eclosion":
			if d.choice_box.get_child_count() > 0:
				return {"text": "Elige cómo nace tu huevo.", "at": [_choice("")]}
			return {"text": "Pulsa «Ir a Robo».", "at": [_btn(d.btn_next)]}
		"robo", "descarte":
			return {"text": "Roba tu carta.", "at": [_btn(d.btn_next)]}
		"principal":
			if d.selected != null:
				return {"text": "Toca una casilla dorada.", "at": []}
			for c in d.me.hand:
				if d._playable(c):
					return {"text": "Puedes jugar %s. Cuando termines, pulsa «Ir a Batalla»." % c.name, "at": [_hand_card(c.id)]}
			return {"text": "Pulsa «Ir a Batalla».", "at": [_btn(d.btn_next)]}
		"batalla":
			if d.btn_attack_all.visible and not d.btn_attack_all.disabled:
				return {"text": "Pulsa «Atacar con todos».", "at": [_btn(d.btn_attack_all)]}
			return {"text": "Pulsa «Terminar turno».", "at": [_btn(d.btn_next)]}
	return {"text": "", "at": []}


## Toda la mano (lo que asoma de las cartas).
func _hand_all() -> Callable:
	return func():
		var r := Rect2()
		for cv in d.hand_box.get_children():
			if not (cv is Control) or not cv.visible:
				continue
			var s: float = cv.scale.x
			var cr := Rect2(cv.position + cv.pivot_offset * (1.0 - s), cv.size * s)
			cr.size.y = minf(cr.size.y, d._vh() - cr.position.y)
			cr = Rect2(d.hand_box.get_global_transform() * cr.position - get_global_position(), cr.size)
			r = cr if r.size == Vector2.ZERO else r.merge(cr)
		return r


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _rival_mon_col() -> int:
	for c in 3:
		var e = d.bot.cols[c]
		if e != null and not e.egg:
			return c
	return -1


func _rival_mon() -> Callable:
	return func():
		var c := _rival_mon_col()
		return d.board3d.zone_rect(1, c) if c >= 0 else Rect2()


func _draw() -> void:
	if _targets.is_empty() or (is_instance_valid(d) and (d.anim or d.busy or d.ended)):
		return
	var pulse := 0.5 + 0.5 * sin(_t * 5.0)
	var holes: Array[Rect2] = []
	for f in _targets:
		var r = f.call()
		if r is Rect2 and r.size != Vector2.ZERO:
			holes.append(r)
	if holes.is_empty():
		return
	_draw_dim(holes)
	for r in holes:
		var grow := 6.0 + pulse * 6.0
		var rr: Rect2 = r.grow(grow)
		var sb := StyleBoxFlat.new()
		sb.draw_center = false
		sb.set_corner_radius_all(14)
		sb.set_border_width_all(5)
		sb.border_color = Color(DS.AMBER, 0.65 + 0.35 * pulse)
		sb.shadow_color = Color(DS.AMBER, 0.45 * pulse)
		sb.shadow_size = 18
		draw_style_box(sb, rr)
	_draw_arrow(holes[0], pulse)


## Oscurece toda la pantalla menos los huecos: parte la pantalla en celdas por los bordes
## de los huecos y pinta solo las celdas que no caen dentro de ninguno.
func _draw_dim(holes: Array[Rect2]) -> void:
	var full := Rect2(Vector2.ZERO, size)
	var xs := [0.0, size.x]
	var ys := [0.0, size.y]
	var hs: Array[Rect2] = []
	for r in holes:
		var h := r.grow(10.0).intersection(full)
		if h.size == Vector2.ZERO:
			continue
		hs.append(h)
		xs.append_array([h.position.x, h.end.x])
		ys.append_array([h.position.y, h.end.y])
	xs.sort()
	ys.sort()
	for i in xs.size() - 1:
		for j in ys.size() - 1:
			var cell := Rect2(xs[i], ys[j], xs[i + 1] - xs[i], ys[j + 1] - ys[j])
			if cell.size.x <= 0.0 or cell.size.y <= 0.0:
				continue
			var mid := cell.get_center()
			var inside := false
			for h in hs:
				if h.has_point(mid):
					inside = true
					break
			if not inside:
				draw_rect(cell, DIM)


## Flecha dorada que rebota señalando el primer blanco (desde arriba, o desde abajo si no cabe).
func _draw_arrow(r: Rect2, pulse: float) -> void:
	var up := r.position.y > 120.0
	var bob := pulse * 12.0
	var tip := Vector2(r.get_center().x, (r.position.y - 16.0 - bob) if up else (r.end.y + 16.0 + bob))
	var dir := -1.0 if up else 1.0
	var w := 22.0
	var h := 30.0
	var head := PackedVector2Array([tip, tip + Vector2(-w, dir * h), tip + Vector2(-w * 0.4, dir * h),
		tip + Vector2(-w * 0.4, dir * (h + 26.0)), tip + Vector2(w * 0.4, dir * (h + 26.0)),
		tip + Vector2(w * 0.4, dir * h), tip + Vector2(w, dir * h)])
	var shadow := PackedVector2Array()
	for v in head:
		shadow.append(v + Vector2(0, 3))
	draw_colored_polygon(shadow, Color(0, 0, 0, 0.5))
	draw_colored_polygon(head, DS.AMBER)
	var outline := head.duplicate()
	outline.append(head[0])
	draw_polyline(outline, Color("fff1c4"), 2.0, true)


# ------------------------------------------------------------------ blancos del aro
func _local(c: Control) -> Rect2:
	if not is_instance_valid(c) or not c.is_visible_in_tree():
		return Rect2()
	var r := c.get_global_rect()
	var inv := get_global_transform().affine_inverse()
	return Rect2(inv * r.position, r.size)


func _btn(b: Control) -> Callable:
	return func(): return _local(b) if b.visible and not (b is BaseButton and b.disabled) else Rect2()


func _hand_card(id: String) -> Callable:
	return func():
		var i := -1
		for j in d.me.hand.size():
			if d.me.hand[j].id == id:
				i = j
				break
		if i < 0 or i >= d.hand_box.get_child_count():
			return Rect2()
		var cv: Control = d.hand_box.get_child(i)
		# la carta está escalada desde el pie: solo se marca la parte que asoma
		var s := cv.scale.x
		var r := Rect2(cv.position + cv.pivot_offset * (1.0 - s), cv.size * s)
		r.size.y = minf(r.size.y, d._vh() - r.position.y)
		return Rect2(d.hand_box.get_global_transform() * r.position - get_global_position(), r.size)


func _zone(side: int, col: int) -> Callable:
	return func(): return d.board3d.zone_rect(side, col)


func _choice(prefix: String) -> Callable:
	return func():
		for b in d.choice_box.get_children():
			if str(b.get("text")).begins_with(prefix):
				return _local(b)
		return Rect2()


func _last_choice() -> Callable:
	return func():
		var best: Control = null
		for b in d.choice_box.get_children():
			if b.get("text") != null and not str(b.text).begins_with("Esperar"):
				best = b
		return _local(best) if best != null else Rect2()

