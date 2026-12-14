## Tutorial guiado: un duelo armado (barajas en orden fijo, empiezas tú, rival con poca vida)
## en el que un panel dice qué hacer y un aro dorado marca dónde tocar o arrastrar.
## No sigue un guion rígido: en cada momento lee el estado del duelo y elige el consejo,
## así que si el jugador hace otra cosa el tutorial se adapta.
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
	"terrain": ["volcan", "pantano", "volcan"], "hp": [24, 14]}
const ALFA_ID := "salamandra"   ## el huevo que el tutorial enseña a esperar hasta Alfa
const GUIDE_UNTIL := 10          ## turno (g.turn_no) desde el que el jugador sigue solo
const REWARD := 300              ## gemas por terminarlo la primera vez

var d: DuelScreen
var panel: PanelContainer
var text_l: Label
var head_l: Label
var _text := ""
var _targets: Array = []        ## Callables que devuelven un Rect2 (en coordenadas del duelo)
var _t := 0.0
var _alfa_turn := -1             ## turno en que se vio nacer el primer Alfa (se explica solo ese turno)


func _init(duel: DuelScreen) -> void:
	d = duel
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel = DS.glass("glass", 18)
	panel.surf.apply({"glow_col": Color(DS.AMBER, 0.7), "glow": 0.8})
	panel.custom_minimum_size = Vector2(330, 0)
	panel.size.x = 330
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.visible = false
	add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(vb)
	head_l = DS.overline("Aprender a jugar")
	vb.add_child(head_l)
	text_l = DS.text("", 19 if DS.touch else 18, DS.TEXT, "body")
	text_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_l.custom_minimum_size = Vector2(294, 0)
	vb.add_child(text_l)


## Se llama tras cada cambio del duelo: elige el consejo y los blancos del aro.
func update() -> void:
	if not is_instance_valid(d) or d.g == null:
		return
	if get_index() != get_parent().get_child_count() - 1:
		get_parent().move_child(self, -1)   # siempre encima: el aro no debe quedar bajo otro panel
	var tip := _tip()
	_targets = tip.get("at", [])
	var txt: String = tip.get("text", "")
	if txt == _text:
		return
	_text = txt
	panel.visible = txt != ""
	if txt == "":
		return
	head_l.text = tip.get("head", "Aprender a jugar").to_upper()
	text_l.text = txt
	panel.reset_size()
	panel.position = Vector2(d._vw() - 344, d.tracker.position.y + d.tracker.size.y + 24)
	d._fit_coach(panel)
	DS.pop_in(panel, 0.0)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	if _targets.is_empty() or (is_instance_valid(d) and (d.anim or d.busy or d.ended)):
		return
	var pulse := 0.5 + 0.5 * sin(_t * 5.0)
	for f in _targets:
		var r = f.call()
		if not (r is Rect2) or r.size == Vector2.ZERO:
			continue
		var grow := 6.0 + pulse * 6.0
		var rr: Rect2 = r.grow(grow)
		var sb := StyleBoxFlat.new()
		sb.draw_center = false
		sb.set_corner_radius_all(14)
		sb.set_border_width_all(4)
		sb.border_color = Color(DS.AMBER, 0.55 + 0.45 * pulse)
		sb.shadow_color = Color(DS.AMBER, 0.35 * pulse)
		sb.shadow_size = 14
		draw_style_box(sb, rr)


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


# ------------------------------------------------------------------ qué decir en cada momento
func _tip() -> Dictionary:
	var g := d.g
	var me := d.me
	if d.ended:
		return {}
	if g.turn_no >= GUIDE_UNTIL:
		if g.turn_no <= GUIDE_UNTIL + 1 and g.cur == 0:
			return {"head": "Ya lo tienes", "text": "Eso es lo básico. Termina el duelo a tu manera: el rival está casi sin vida."}
		return {}
	if d.phase == "bot" or g.cur != 0:
		if g.turn_no <= 3:
			return {"head": "Turno del rival", "text": "Ahora juega el rival. Sus huevos y monstruos están arriba; los tuyos, abajo. Cuando termine, vuelve tu turno."}
		return {}
	var alfa: Ent = null
	for e in me.cols:
		if e != null and not e.egg and e.form >= 3:
			alfa = e
	if alfa != null and _alfa_turn < 0:
		_alfa_turn = g.turn_no
	if alfa != null and _alfa_turn == g.turn_no and d.phase in ["eclosion", "robo"]:
		return {"head": "¡Nació un Alfa!", "text": "Tu %s esperó 3 turnos y nació como Alfa: su forma más fuerte, con +1 de ataque de premio por esperar. Pulsa «Robar carta»." % alfa.card.name, "at": [_btn(d.btn_next)]}
	match d.phase:
		"eclosion":
			if d.choice_box.get_child_count() > 0 and d._offer_e != null:
				var e: Ent = d._offer_e
				if e.card.id == ALFA_ID and e.counter < 3:
					return {"head": "Eclosión", "text": "Tu %s tiene %d turno%s. Podría nacer ya, pero si esperas, al tercer turno nace como Alfa, su forma más fuerte. Esta vez pulsa «Esperar»." % [e.card.name, e.counter, "" if e.counter == 1 else "s"], "at": [_choice("Esperar")]}
				var kw: Array = e.card.get("kw", [])
				var why := "Tiene Prisa: puede atacar este mismo turno." if kw.has("prisa") else "Un monstruo nacido ya puede pelear."
				return {"head": "Eclosión", "text": "Este huevo ya puede nacer. %s Elige la forma más fuerte que tengas." % why, "at": [_last_choice()]}
			var pending: Array = g.ready(me).filter(func(x): return d._skip_hatch.get(x.id, -1) != g.turn_no)
			if not pending.is_empty():
				return {"head": "Eclosión", "text": "Al empezar tu turno, cada huevo suma 1 turno de incubación. Con 1 turno puede nacer como Cría; con 2, como Adulto; con 3 nace solo como Alfa."}
			return {"head": "Eclosión", "text": "Tus huevos ya decidieron. Pulsa «Ir a Robo».", "at": [_btn(d.btn_next)]}
		"robo":
			return {"head": "Robo", "text": "Cada turno robas una carta y tu maná sube 1 (los rombos azules, hasta 5). Pulsa «Robar carta».", "at": [_btn(d.btn_next)]}
		"descarte":
			return {"head": "Mano llena", "text": "Solo puedes tener 6 cartas. Toca la que quieras soltar.", "at": []}
		"principal":
			return _tip_main()
		"batalla":
			if not d.btn_attack_all.disabled:
				return {"head": "Batalla", "text": "Cada monstruo ataca lo que tiene justo enfrente. Si la columna del rival está vacía o su huevo está protegido, golpea directo al rival. Pulsa «Atacar con todos».", "at": [_btn(d.btn_attack_all)]}
			var fought := false
			for e in me.cols:
				if e != null and not e.egg:
					fought = true
			if fought:
				return {"head": "Fin del turno", "text": "Tus monstruos ya atacaron. Pulsa «Terminar turno».", "at": [_btn(d.btn_next)]}
			return {"head": "Fin del turno", "text": "Los huevos todavía no pelean: primero tienen que nacer. Pulsa «Terminar turno».", "at": [_btn(d.btn_next)]}
	return {}


func _tip_main() -> Dictionary:
	var g := d.g
	var me := d.me
	var mine := 0
	var free_cols: Array = []
	for c in 3:
		if me.cols[c] != null:
			mine += 1
		else:
			free_cols.append(c)
	# carta ya elegida: falta tocar dónde va
	if d.selected != null:
		var at: Array = []
		for t in d.valid_targets:
			if t is Dictionary and t.has("slot"):
				at.append(_zone(0, t.slot))
			elif t is Ent:
				var side := 0 if me.cols.has(t) else 1
				at.append(_zone(side, g.p[side].cols.find(t)))
		return {"head": "Elige dónde", "text": "Ahora toca una casilla dorada del tablero.", "at": at}
	var monster = _first_playable("monstruo")
	if monster != null and mine < 2 and not free_cols.is_empty():
		var pre := "Objetivo: dejar al rival en 0 de vida. " if g.turn_no == 0 else ""
		var terr := ""
		if g.terrain[free_cols[0]] == monster.clan:
			terr = " En una columna de su terreno gana +1 de ataque."
		return {"head": "Pon un huevo", "text": "%sArrastra a %s a una casilla vacía de tu lado: entra como huevo y queda protegido un turno. Cuesta %d de maná.%s" % [pre, monster.name, g.cost(me, monster), terr], "at": [_hand_card(monster.id), _zone(0, free_cols[0])]}
	var trap = _first_playable("trampa")
	if trap != null:
		return {"head": "Trampas", "text": "Las trampas se esconden en tus runas y se activan solas en el turno del rival. Toca %s para ponerla (no cuesta maná)." % trap.name, "at": [_hand_card(trap.id)]}
	var spell = _first_playable("hechizo")
	if spell != null and spell.id == "llamarada":
		return {"head": "Hechizos", "text": "Los hechizos hacen efecto al instante. Arrastra Llamarada sobre un huevo o monstruo del rival para quitarle 3 de vida.", "at": [_hand_card(spell.id)]}
	if d.btn_incubar.visible and not d.btn_incubar.disabled:
		return {"head": "Incubar", "text": "Te sobra maná: «Incubar» adelanta 1 turno a uno de tus huevos para que nazca antes y más fuerte.", "at": [_btn(d.btn_incubar)]}
	if monster != null and not free_cols.is_empty():
		return {"head": "Otro huevo", "text": "Aún puedes poner a %s en otra columna vacía." % monster.name, "at": [_hand_card(monster.id), _zone(0, free_cols[0])]}
	var any = _first_playable("")
	if any != null:
		return {"head": "Tu mano", "text": "Todavía puedes jugar %s. Mantén pulsada una carta para leer qué hace." % any.name, "at": [_hand_card(any.id)]}
	return {"head": "A la batalla", "text": "Ya no te queda nada útil por jugar. Pulsa «Ir a Batalla».", "at": [_btn(d.btn_next)]}


func _first_playable(type: String):
	for c in d.me.hand:
		if (type == "" or c.type == type) and d._playable(c):
			return c
	return null
