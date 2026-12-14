## Inicio de sesión y cuenta. A la izquierda la marca; a la derecha el formulario:
##   "Entrar" (correo y contraseña) o "Crear cuenta" (además, nombre de domador).
##   "Jugar sin cuenta" guarda solo en este equipo.
## Si ya hay sesión, muestra la cuenta, el estado de la nube y "Cerrar sesión".
class_name LoginScreen
extends Control

var mode := "entrar"                    ## entrar, crear
var form: DS.Glass
var body: VBoxContainer
var name_in: LineEdit
var email_in: LineEdit
var pass_in: LineEdit
var server_in: LineEdit
var submit: DS.Btn
var status_l: Label
var busy := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var logo := DS.logo(1.13)
	logo.position = Vector2(120, 190)
	add_child(logo)
	var pitch := DS.text("Ocho facciones. Ciento treinta y una cartas.\nTú decides cuándo nacen.", 22, Color(DS.PEARL, 0.85), "body")
	pitch.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pitch.position = Vector2(120, 590)
	pitch.size = Vector2(640, 70)
	add_child(pitch)
	DS.enter(logo, 0.1, Vector2(0, 30), 0.8)
	DS.enter(pitch, 0.4)

	form = DS.glass("glass", 34)
	form.surf.apply({"nacre": 0.9, "glow": 0.8})
	form.position = Vector2(930, 150)
	form.custom_minimum_size = Vector2(520, 0)
	add_child(form)
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	form.add_child(body)
	if Net.has_session() and not Store.profile.is_empty():
		_build_account()
	else:
		_build_form()
	DS.enter(form, 0.2, Vector2(40, 0), 0.7)


func _clear() -> void:
	for ch in body.get_children():
		body.remove_child(ch)
		ch.queue_free()


# ------------------------------------------------------------------ formulario
func _build_form() -> void:
	_clear()
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	for t in [["entrar", "Entrar"], ["crear", "Crear cuenta"]]:
		var b := DS.chip(t[1], mode == t[0], 17)
		b.pressed.connect(func():
			if mode != t[0]:
				mode = t[0]
				_build_form())
		tabs.add_child(b)
	body.add_child(tabs)
	var title := DS.text("Bienvenido de vuelta" if mode == "entrar" else "Tu nido te espera", 34, DS.TEXT, "display")
	body.add_child(title)
	body.add_child(DS.text("Entra para guardar tu colección en la nube." if mode == "entrar" else "Crea tu cuenta: tu progreso queda guardado en la nube.", 17, DS.TEXT_2))
	name_in = null
	if mode == "crear":
		name_in = _field(body, "user", "Nombre de domador", false)
		name_in.max_length = 20
	email_in = _field(body, "mail", "Correo electrónico", false)
	email_in.text = str(Store.profile.get("email", Store.settings.get("ultimo_correo", "")))
	pass_in = _field(body, "lock", "Contraseña (mínimo 8 caracteres)", true)
	pass_in.text_submitted.connect(func(_t): _submit())
	status_l = DS.text("", 16, DS.DANGER, "body_bold")
	status_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_l.custom_minimum_size = Vector2(450, 0)
	body.add_child(status_l)
	submit = DS.btn("Entrar" if mode == "entrar" else "Crear cuenta", "primary", "next" if mode == "entrar" else "plus", 22)
	submit.custom_minimum_size = Vector2(0, 62)
	submit.pressed.connect(_submit)
	body.add_child(submit)
	# separador "o"
	var sep := HBoxContainer.new()
	sep.add_theme_constant_override("separation", 12)
	for i in 3:
		if i == 1:
			sep.add_child(DS.text("o", 15, DS.TEXT_3))
		else:
			var line := ColorRect.new()
			line.color = Color(1, 1, 1, 0.12)
			line.custom_minimum_size = Vector2(0, 1)
			line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			sep.add_child(line)
	body.add_child(sep)
	var guest := DS.btn("Jugar sin cuenta", "secondary", "user", 18)   # bien visible: es la forma más rápida de empezar
	guest.tooltip_text = "Tu progreso se guarda solo en este equipo. Puedes crear una cuenta después."
	guest.custom_minimum_size = Vector2(0, 50)
	guest.pressed.connect(func():
		Store.settings["sin_cuenta"] = true
		Store.save()
		get_meta("main").go("home"))
	body.add_child(guest)
	var gnote := DS.text("Tu progreso se guarda en este equipo; puedes crear una cuenta después.", 14, DS.TEXT_3)
	gnote.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gnote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(gnote)
	# servidor (para probar en otro equipo o en el celular)
	var srv := HBoxContainer.new()
	srv.add_theme_constant_override("separation", 8)
	srv.add_child(DS.icon("cloud", 18, DS.TEXT_3))
	srv.add_child(DS.text("Servidor", 14, DS.TEXT_3))
	server_in = LineEdit.new()
	server_in.text = Net.server()
	server_in.add_theme_font_size_override("font_size", 14)
	server_in.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	server_in.text_changed.connect(func(t: String): Store.settings["servidor"] = t.strip_edges())
	srv.add_child(server_in)
	# escondido tras "Opciones avanzadas": el jugador normal no necesita ver la dirección del servidor
	srv.visible = false
	var adv := DS.btn("Opciones avanzadas", "ghost", "sliders", 13)
	adv.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	adv.pressed.connect(func(): srv.visible = not srv.visible)
	body.add_child(adv)
	body.add_child(srv)
	DS.stagger(body.get_children(), 0.05, 0.04)
	if not DS.touch:   # en el teléfono el foco abre el teclado y tapa «Jugar sin cuenta»
		(name_in if name_in else email_in).grab_focus.call_deferred()


func _field(parent: Control, icn: String, ph: String, secret: bool) -> LineEdit:
	var box := DS.glass("glass_flat", 0)
	box.margins(16, 4, 10, 4)
	box.surf.apply({"radius": DS.R_MD, "border": Color(1, 1, 1, 0.16)})
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	box.add_child(hb)
	hb.add_child(DS.icon(icn, 22, DS.TEXT_3))
	var le := LineEdit.new()
	le.placeholder_text = ph
	le.secret = secret
	le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	le.custom_minimum_size = Vector2(0, 50)
	le.add_theme_font_size_override("font_size", 20)
	var empty := StyleBoxEmpty.new()
	le.add_theme_stylebox_override("normal", empty)
	le.add_theme_stylebox_override("focus", empty)
	le.focus_entered.connect(func(): box.surf.apply({"border": DS.AMBER_300, "glow_col": Color(DS.AMBER, 0.5), "glow": 0.4}))
	le.focus_exited.connect(func(): box.surf.apply({"border": Color(1, 1, 1, 0.16), "glow": 0.4}))
	hb.add_child(le)
	parent.add_child(box)
	return le


func _submit() -> void:
	if busy:
		return
	var email := email_in.text.strip_edges()
	var pw := pass_in.text
	if not email.contains("@") or not email.contains("."):
		_error("Escribe un correo válido.")
		return
	if pw.length() < 8:
		_error("La contraseña debe tener al menos 8 caracteres.")
		return
	if mode == "crear" and (name_in.text.strip_edges().length() < 3):
		_error("El nombre de domador debe tener al menos 3 letras.")
		return
	busy = true
	submit.disabled = true
	submit.text = "Conectando…"
	status_l.text = ""
	Store.settings["ultimo_correo"] = email
	var r := await Net.login_email(email, pw, mode == "crear", name_in.text if name_in else "")
	if not is_inside_tree():
		return
	busy = false
	submit.disabled = false
	submit.text = "Entrar" if mode == "entrar" else "Crear cuenta"
	if not r.ok:
		_error(r.error)
		return
	Store.settings["sin_cuenta"] = false
	Store.save()
	Sfx.play("eclosion", -6.0)
	get_meta("main").go("home")


func _error(t: String) -> void:
	status_l.text = t
	Sfx.play("clic", -2.0, 0.6, 0.0)
	var x := form.position.x
	var tw := form.create_tween()
	for i in 4:
		tw.tween_property(form, "position:x", x + (8 if i % 2 == 0 else -8), 0.05)
	tw.tween_property(form, "position:x", x, 0.05)


# ------------------------------------------------------------------ cuenta
func _build_account() -> void:
	_clear()
	body.add_child(DS.overline("Tu cuenta"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var av := Panel.new()
	av.custom_minimum_size = Vector2(72, 72)
	av.add_theme_stylebox_override("panel", DS.flat(DS.INK_500, DS.AMBER_300, DS.R_PILL, 2))
	var ic := DS.icon("user", 40, DS.AMBER_100)
	ic.position = Vector2(16, 16)
	av.add_child(ic)
	row.add_child(av)
	var tv := VBoxContainer.new()
	tv.add_child(DS.text(Store.player_name(), 32, DS.TEXT, "display"))
	tv.add_child(DS.text(str(Store.profile.get("email", "")), 17, DS.TEXT_2))
	row.add_child(tv)
	body.add_child(row)
	var st := HBoxContainer.new()
	st.add_theme_constant_override("separation", 8)
	var dot := DS.icon("dot", 12, DS.TEXT_3)
	st.add_child(dot)
	var st_l := DS.text("Comprobando el servidor…", 17, DS.TEXT_2)
	st.add_child(st_l)
	body.add_child(st)
	var info := DS.text("Tu colección, barajas y gemas se guardan en la nube cada vez que cambian.", 16, DS.TEXT_3)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size = Vector2(450, 0)
	body.add_child(info)
	var back := DS.btn("Volver al juego", "primary", "back", 20)
	back.custom_minimum_size = Vector2(0, 58)
	back.pressed.connect(func(): get_meta("main").go("home"))
	body.add_child(back)
	var out := DS.btn("Cerrar sesión", "ghost", "logout", 18)
	out.custom_minimum_size = Vector2(0, 48)
	out.pressed.connect(func():
		Net.logout()
		mode = "entrar"
		_build_form())
	body.add_child(out)
	DS.stagger(body.get_children(), 0.05, 0.05)
	var ok := await Net.ping()
	if not is_instance_valid(st_l):
		return
	st_l.text = "Conectado: partida guardada en la nube" if ok else "Servidor sin conexión: se guarda en este equipo y se sube al volver"
	dot.texture = DS.icon_tex("dot", 12, DS.LIFE if ok else DS.DANGER)
