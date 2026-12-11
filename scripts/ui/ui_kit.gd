## Estilos y fábricas de controles reutilizables (línea visual "Rúnica": oro, bronce y vidrio oscuro).
class_name UiKit
extends RefCounted

const GOLD := Color("e9c46a")
const GOLD_DARK := Color("8a6a2a")
const INK := Color("f4ecd8")
const GLASS := Color(0.04, 0.035, 0.06, 0.78)


static func panel_style(fill := GLASS, border := GOLD_DARK, radius := 14) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 8
	return sb


static func button(text: String, primary := false, font := 22) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", font)
	var normal := panel_style(Color("6b4a16") if primary else Color(0.06, 0.05, 0.08, 0.85), GOLD if primary else GOLD_DARK, 12)
	if primary:
		normal.bg_color = Color("a8781f")
	var hover := normal.duplicate()
	hover.bg_color = normal.bg_color.lightened(0.15)
	hover.border_color = GOLD
	var pressed := normal.duplicate()
	pressed.bg_color = normal.bg_color.darkened(0.2)
	var disabled := normal.duplicate()
	disabled.bg_color = Color(0.1, 0.1, 0.12, 0.6)
	disabled.border_color = Color(0.3, 0.3, 0.3)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("disabled", disabled)
	b.add_theme_color_override("font_color", Color("1a1206") if primary else INK)
	b.add_theme_color_override("font_hover_color", Color("1a1206") if primary else Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(0.6, 0.6, 0.6))
	b.pressed.connect(func(): Sfx.play("clic", -6.0))
	return b


static func label(text: String, size := 20, color := INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("outline_size", 4)
	return l


static func glass_panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", panel_style())
	return p
