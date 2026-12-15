## Piezas de interfaz del duelo (línea "Rúnica": oro y vidrio oscuro):
##   PlayerHud     — retrato, vida, gemas de maná y contadores de un jugador.
##   PhaseTracker  — fases del turno en vertical (Eclosión → Principal → Batalla → Fin).
##   Inspector     — carta en grande con su estado actual y qué hace cada palabra clave.
class_name DuelHud
extends RefCounted

const AVATAR_SHADER := """
shader_type canvas_item;
// Retrato: el huevo de la facción con sus grietas recoloreadas (como en egg3d.gdshader) y un aro.
uniform vec4 region = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec4 ring : source_color = vec4(0.91, 0.77, 0.42, 1.0);
uniform vec4 glow_src : source_color = vec4(1.0, 0.5, 0.1, 1.0);
uniform vec4 tint : source_color = vec4(1.0);
uniform float tint_mix = 0.0;
uniform float hue_w = 0.06;
uniform float val_min = 0.45;
vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1.0e-10)), d / (q.x + 1.0e-10), q.x);
}
void fragment() {
	vec2 d = UV - 0.5;
	float r = length(d);
	vec3 c = texture(TEXTURE, region.xy + UV * region.zw).rgb;
	vec3 hsv = rgb2hsv(c);
	vec3 gh = rgb2hsv(glow_src.rgb);
	float dh = abs(hsv.x - gh.x);
	dh = min(dh, 1.0 - dh);
	float m = smoothstep(hue_w, hue_w * 0.4, dh) * smoothstep(0.3, 0.55, hsv.y) * smoothstep(val_min, val_min + 0.25, hsv.z);
	float grey = dot(c, vec3(0.3, 0.59, 0.11));
	vec3 shell = mix(c, grey * tint.rgb * 2.0, tint_mix * (1.0 - m));
	c = mix(shell, ring.rgb * (0.7 + 0.8 * hsv.z), m);
	float inside = smoothstep(0.5, 0.48, r);
	float rg = smoothstep(0.035, 0.0, abs(r - 0.465));
	COLOR = vec4(mix(c, ring.rgb, rg), inside);
}
"""


static func _glass(radius := 16, border := UiKit.GOLD_DARK) -> StyleBoxFlat:
	var sb := UiKit.panel_style(Color(0.035, 0.03, 0.055, 0.86), border, radius)
	sb.set_border_width_all(2)
	sb.shadow_size = 14
	sb.shadow_color = Color(0, 0, 0, 0.55)
	return sb


# ------------------------------------------------------------------ gemas de maná
class ManaBar:
	extends Control
	var mana := 0
	var max_mana := 0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(GameConfig.MAX_MANA * 24, 24)
		size = custom_minimum_size

	func set_values(m: int, mx: int) -> void:
		mana = m
		max_mana = mx
		queue_redraw()

	func _draw() -> void:
		for i in GameConfig.MAX_MANA:
			var c := Vector2(11 + i * 24, 12)
			var pts := PackedVector2Array([c + Vector2(0, -11), c + Vector2(9, 0), c + Vector2(0, 11), c + Vector2(-9, 0)])
			if i < mana:
				draw_colored_polygon(pts, Color("5ee7ff"))
				draw_polyline(pts + PackedVector2Array([pts[0]]), Color("dffaff"), 1.5, true)
				draw_circle(c + Vector2(-2, -3), 2.5, Color(1, 1, 1, 0.8))
			elif i < max_mana:
				draw_colored_polygon(pts, Color(0.12, 0.3, 0.38, 0.9))
				draw_polyline(pts + PackedVector2Array([pts[0]]), Color("5ee7ff"), 1.5, true)
			else:
				draw_colored_polygon(pts, Color(0.08, 0.08, 0.1, 0.9))
				draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.35, 0.35, 0.4), 1.0, true)


# ------------------------------------------------------------------ escudo de vida
class HpCrest:
	extends Control
	var hp := GameConfig.HP
	var mine := true
	var flash := 0.0
	var label: Label

	func _init(is_mine: bool) -> void:
		mine = is_mine
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(64, 64)
		pivot_offset = size / 2.0
		label = UiKit.label(str(GameConfig.HP), 28, Color.WHITE)
		label.size = size
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_constant_override("outline_size", 8)
		add_child(label)

	func set_hp(v: int) -> void:
		if v < hp:
			hit()
		hp = v
		label.text = str(v)

	func hit() -> void:
		flash = 1.0
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector2(1.25, 1.25), 0.08)
		tw.tween_property(self, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)

	func _process(delta: float) -> void:
		if flash > 0.0:
			flash = maxf(0.0, flash - delta * 2.0)
			queue_redraw()

	func _draw() -> void:
		var c := size / 2.0
		var base := Color("2f9e5a") if mine else Color("b8322a")
		# escudo: punta abajo
		var pts := PackedVector2Array()
		for i in 24:
			var a := PI + TAU * i / 24.0
			var r := 27.0
			var p := c + Vector2(cos(a), sin(a)) * r
			if sin(a) > 0.0:
				p.y += sin(a) * 6.0
			pts.append(p)
		draw_colored_polygon(pts, base.darkened(0.35).lerp(Color(1, 0.2, 0.15), flash))
		draw_circle(c + Vector2(0, -4), 18, Color(base, 0.55))
		draw_polyline(pts + PackedVector2Array([pts[0]]), UiKit.GOLD, 3.0, true)


# ------------------------------------------------------------------ panel de jugador
class PlayerHud:
	extends Panel
	var mine := true
	var avatar: TextureRect
	var title_l: Label
	var clan_l: Label
	var crest: HpCrest
	var mana_bar: ManaBar
	var mana_l: Label
	var stats_l: Label
	var _active := false

	func _init(is_mine: bool) -> void:
		mine = is_mine
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(276, 146)
		add_theme_stylebox_override("panel", DuelHud._glass(18))
		avatar = TextureRect.new()
		avatar.position = Vector2(12, 12)
		avatar.size = Vector2(80, 80)
		avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		avatar.stretch_mode = TextureRect.STRETCH_SCALE
		avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sh := Shader.new()
		sh.code = DuelHud.AVATAR_SHADER
		var m := ShaderMaterial.new()
		m.shader = sh
		avatar.material = m
		add_child(avatar)
		title_l = UiKit.label("TÚ" if mine else "RIVAL", 17 if DS.touch else 14, UiKit.GOLD)
		title_l.position = Vector2(104, 10)
		add_child(title_l)
		clan_l = UiKit.label("", 20 if DS.touch else 17)
		clan_l.position = Vector2(104, 26)
		clan_l.size = Vector2(98, 40)
		clan_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		clan_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		clan_l.add_theme_constant_override("line_spacing", -4)
		add_child(clan_l)
		crest = HpCrest.new(mine)
		crest.position = Vector2(202, 8)
		add_child(crest)
		mana_bar = ManaBar.new()
		mana_bar.position = Vector2(104, 72)
		add_child(mana_bar)
		mana_l = UiKit.label("", 20 if DS.touch else 15, Color("5ee7ff"))
		mana_l.position = Vector2(230, 72)
		add_child(mana_l)
		stats_l = UiKit.label("", 19 if DS.touch else 15, Color(1, 1, 1, 0.85))
		stats_l.position = Vector2(14, 108)
		add_child(stats_l)

	func set_clan(clan: String) -> void:
		clan_l.text = Data.clan_names[clan]
		var style: Array = Board3D.CLAN_EGG.get(clan, ["piedra", 0.0])
		var st: Dictionary = Board3D.EGG_STYLES[style[0]]
		avatar.texture = st.tex
		var r: Vector4 = st.rect
		# recorte cuadrado centrado en el huevo
		var side := maxf(r.z, r.w) * 0.8
		var cx := r.x + r.z / 2.0
		var cy := r.y + r.w * 0.45
		avatar.material.set_shader_parameter("region", Vector4(cx - side / 2.0, cy - side / 2.0, side, side))
		avatar.material.set_shader_parameter("ring", Data.clan_color(clan, "acc"))
		avatar.material.set_shader_parameter("glow_src", st.glow)
		avatar.material.set_shader_parameter("tint", Data.clan_color(clan, "mid"))
		avatar.material.set_shader_parameter("tint_mix", style[1])
		avatar.material.set_shader_parameter("hue_w", st.hue_w)
		avatar.material.set_shader_parameter("val_min", st.val_min)

	func update(q: PlayerState, active: bool) -> void:
		crest.set_hp(maxi(q.hp, 0))   # la vida no se muestra bajo 0
		mana_bar.set_values(q.mana, q.max_mana)
		mana_l.text = "%d/%d" % [q.mana, q.max_mana]
		stats_l.text = ("Mano %d · Mazo %d · Runas %d/%d" if DS.touch else "Mano %d   ·   Mazo %d   ·   Runas %d/%d") % [q.hand.size(), q.deck.size(), q.runas.size(), GameConfig.MAX_RUNAS]
		if active != _active:
			_active = active
			add_theme_stylebox_override("panel", DuelHud._glass(18, UiKit.GOLD if active else UiKit.GOLD_DARK))

	func crest_center() -> Vector2:
		return crest.global_position + crest.size / 2.0


# ------------------------------------------------------------------ fases del turno
class PhaseTracker:
	extends Panel
	const PHASES := [["eclosion", "Eclosión", "Nacen los huevos"], ["robo", "Robo", "Robas una carta"], ["principal", "Principal", "Juegas cartas"], ["batalla", "Batalla", "Atacan tus monstruos"], ["fin", "Fin", "Turno del rival"]]
	var header: Label
	var names: Array = []
	var subs: Array = []
	var current := -1
	var mine := true
	var t := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(206, 300)   # ancho para que «Atacan tus monstruos» quepa entero
		add_theme_stylebox_override("panel", DuelHud._glass(18))
		header = UiKit.label("", 18 if DS.touch else 15, UiKit.GOLD)
		header.position = Vector2(0, 12)
		header.size = Vector2(206, 20)
		header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(header)
		for i in PHASES.size():
			var n := UiKit.label(PHASES[i][1], 19 if DS.touch else 17)
			n.position = Vector2(50, 46 + i * 50)
			add_child(n)
			names.append(n)
			var s := UiKit.label(PHASES[i][2], 17 if DS.touch else 13, Color(1, 1, 1, 0.7))
			s.position = Vector2(50, 67 + i * 50)
			s.size = Vector2(150, 18)
			s.clip_text = true
			add_child(s)
			subs.append(s)

	func set_phase(phase: String, my_turn: bool, _turn_no: int) -> void:
		mine = my_turn
		current = -1
		for i in PHASES.size():
			if PHASES[i][0] == phase:
				current = i
		if not my_turn:
			current = PHASES.size() - 1
		header.text = "TU TURNO" if my_turn else "TURNO DEL RIVAL"   # la ronda ya se ve arriba
		header.add_theme_color_override("font_color", UiKit.GOLD if my_turn else Color("ff9d8a"))
		for i in PHASES.size():
			var col := Color(1, 1, 1, 0.4)
			if i == current:
				col = UiKit.GOLD if my_turn else Color("ff9d8a")
			elif i < current:
				col = Color(UiKit.GOLD, 0.65)
			names[i].add_theme_color_override("font_color", col)
		queue_redraw()

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var x := 28.0
		draw_line(Vector2(x, 58), Vector2(x, 58 + (PHASES.size() - 1) * 50), Color(UiKit.GOLD_DARK, 0.8), 2.0)
		for i in PHASES.size():
			var c := Vector2(x, 58 + i * 50)
			if i == current:
				var glow := 0.5 + 0.5 * sin(t * 4.0)
				var col := UiKit.GOLD if mine else Color("ff9d8a")
				draw_circle(c, 16 + glow * 3, Color(col, 0.25))
				draw_circle(c, 12, col)
				draw_circle(c, 5, Color(1, 1, 1, 0.9))
			elif i < current:
				draw_circle(c, 10, Color(UiKit.GOLD, 0.7))
			else:
				draw_circle(c, 10, Color(0.08, 0.07, 0.1))
				draw_arc(c, 10, 0, TAU, 24, Color(1, 1, 1, 0.35), 1.5, true)


# ------------------------------------------------------------------ inspector de cartas
class Inspector:
	extends Panel
	const SCALE := 0.72
	var holder: Control
	var text: RichTextLabel

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_theme_stylebox_override("panel", DuelHud._glass(18, UiKit.GOLD))
		size = Vector2(256, 520)
		holder = Control.new()
		holder.position = Vector2(13, 12)
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(holder)
		text = RichTextLabel.new()
		text.bbcode_enabled = true
		text.fit_content = true
		text.scroll_active = false
		text.position = Vector2(14, 12 + CardView.H * SCALE + 8)
		text.size = Vector2(228, 10)
		text.custom_minimum_size = Vector2(228, 0)
		text.add_theme_font_size_override("normal_font_size", 18 if DS.touch else 15)
		text.add_theme_font_size_override("bold_font_size", 19 if DS.touch else 16)
		text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(text)
		visible = false

	## Muestra una carta (boca abajo si face_down) con su texto de estado en BBCode.
	func show_card(c: Dictionary, info: String, face_down := false) -> void:
		for ch in holder.get_children():
			ch.queue_free()
		var cv := CardView.new().setup(c, null, true)   # compacta: números grandes; el texto completo va abajo
		cv.pivot_offset = Vector2.ZERO
		cv.scale = Vector2(SCALE, SCALE)
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.set_face_down(face_down)
		holder.add_child(cv)
		var body: String = c.get("text", "") if not face_down else ""
		text.text = ("[color=#f4ecd8]%s[/color]\n" % body if body != "" else "") + info
		visible = true
		# ajusta el alto del panel al texto
		await get_tree().process_frame
		if is_instance_valid(text):
			size.y = text.position.y + text.get_content_height() + 14
