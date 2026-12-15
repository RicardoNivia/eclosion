## Sonido y música. Los archivos viven en assets/audio/ (generados con tools/gen_audio.py).
## Uso desde cualquier pantalla:  Sfx.play("golpe")  ·  Sfx.music("duelo")
## Si no hay instancia (pruebas sin interfaz), las llamadas no hacen nada.
class_name Sfx
extends Node

const SOUNDS := ["clic", "carta", "poner", "grieta", "eclosion", "eclosion_alfa", "ataque", "golpe", "dano",
	"muerte", "hechizo", "trampa", "runa", "turno", "victoria", "derrota", "gacha"]
const VOICES := 10                 ## sonidos que pueden sonar a la vez
const MUSIC_DB := -9.0

static var inst: Sfx

var streams := {}
var voices: Array[AudioStreamPlayer] = []
var next_voice := 0
var music_player: AudioStreamPlayer
var music_name := ""
var _last := {}                    ## sonido -> último momento en que sonó (evita repetir el mismo en el mismo instante)


func _ready() -> void:
	inst = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b in ["Musica", "Efectos"]:
		if AudioServer.get_bus_index(b) == -1:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, b)
			AudioServer.set_bus_send(i, "Master")
	for s in SOUNDS:
		var path := "res://assets/audio/%s.wav" % s
		if ResourceLoader.exists(path):
			streams[s] = load(path)
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "Efectos"
		add_child(p)
		voices.append(p)
	music_player = AudioStreamPlayer.new()
	music_player.bus = "Musica"
	music_player.volume_db = MUSIC_DB
	add_child(music_player)
	apply_settings()


func _exit_tree() -> void:
	if inst == self:
		inst = null


## Aplica el volumen guardado (Store.settings: musica y efectos de 0 a 1).
static func apply_settings() -> void:
	for spec in [["Musica", "musica"], ["Efectos", "efectos"]]:
		var i := AudioServer.get_bus_index(spec[0])
		if i == -1:
			continue
		var v: float = float(Store.settings.get(spec[1], 1.0))
		AudioServer.set_bus_mute(i, v <= 0.01)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.01)))


## Reproduce un efecto. pitch_var agrega variación para que los golpes repetidos no suenen idénticos.
static func play(sound: String, vol_db := 0.0, pitch := 1.0, pitch_var := 0.06) -> void:
	if inst == null or not inst.streams.has(sound):
		return
	var now := Time.get_ticks_msec()
	if now - int(inst._last.get(sound, -1000)) < 40:
		return
	inst._last[sound] = now
	var p: AudioStreamPlayer = inst.voices[inst.next_voice]
	inst.next_voice = (inst.next_voice + 1) % VOICES
	p.stream = inst.streams[sound]
	p.volume_db = vol_db
	p.pitch_scale = pitch * randf_range(1.0 - pitch_var, 1.0 + pitch_var)
	p.play()


## Cambia la música de fondo con un fundido. name: "menu", "duelo" o "" para silencio.
static func music(name: String) -> void:
	if inst == null or inst.music_name == name:
		return
	inst.music_name = name
	var mp := inst.music_player
	var tw := inst.create_tween()
	if mp.playing:
		tw.tween_property(mp, "volume_db", -40.0, 0.8)
	tw.tween_callback(func():
		mp.stop()
		if name == "":
			return
		var path := "res://assets/audio/musica_%s.wav" % name
		if not ResourceLoader.exists(path):
			return
		var st: AudioStreamWAV = load(path)
		st.loop_mode = AudioStreamWAV.LOOP_FORWARD
		st.loop_begin = 0
		st.loop_end = st.data.size() / 2
		mp.stream = st
		mp.volume_db = -40.0
		mp.play())
	tw.tween_property(mp, "volume_db", MUSIC_DB, 1.5)


static var _open: Array = []   ## panel de sonido abierto y su capa (para cerrarlo al navegar)


## Cierra el panel de sonido si está abierto (main.go lo llama al cambiar de pantalla).
static func close_panel() -> void:
	for n in _open:
		if is_instance_valid(n):
			n.visible = false
	_open = []


## Botón de ajustes (ícono) que abre un panel con el volumen de la música y de los efectos (se guarda en Store).
static func settings_button(_font := 15) -> Button:
	var b := DS.icon_btn("sliders", "Ajustes de sonido", 48)
	var panel := DS.glass("glass", 20)
	panel.visible = false
	panel.top_level = true
	panel.z_index = 50
	panel.custom_minimum_size = Vector2(280, 0)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)
	vb.add_child(DS.overline("Ajustes de sonido"))
	for spec in [["musica", "Música", "sound"], ["efectos", "Efectos", "wand"]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row.add_child(DS.icon(spec[2], 20, DS.TEXT_2))
		row.add_child(DS.text(spec[1], 18, DS.TEXT, "body_bold"))
		vb.add_child(row)
		var sl := HSlider.new()
		sl.min_value = 0.0
		sl.max_value = 1.0
		sl.step = 0.05
		sl.custom_minimum_size = Vector2(240, 26)
		sl.value = float(Store.settings.get(spec[0], 1.0))
		sl.value_changed.connect(func(v: float):
			Store.settings[spec[0]] = v
			apply_settings())
		sl.drag_ended.connect(func(_changed: bool):
			Store.save()
			if spec[0] == "efectos":
				play("golpe"))
		vb.add_child(sl)
	# capa invisible detrás del panel: tocar fuera lo cierra
	var catcher := Control.new()
	catcher.top_level = true
	catcher.z_index = 49
	catcher.visible = false
	catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	catcher.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: close_panel())
	b.add_child(catcher)
	b.add_child(panel)
	b.pressed.connect(func():
		panel.visible = not panel.visible
		catcher.visible = panel.visible
		_open = [panel, catcher] if panel.visible else []
		if panel.visible:
			catcher.position = Vector2.ZERO
			catcher.size = b.get_viewport_rect().size
			panel.reset_size()
			var r := b.get_global_rect()
			var vp := b.get_viewport_rect().size
			panel.global_position = Vector2(clampf(r.position.x + r.size.x - panel.size.x, 8, vp.x - panel.size.x - 8), r.end.y + 10)
			DS.pop_in(panel))
	return b
