## Atajos de compatibilidad: las pantallas antiguas llaman a UiKit y aquí se traduce al design system (DS).
## Para código nuevo usa DS directamente (scripts/ui/ds.gd).
class_name UiKit
extends RefCounted

const GOLD := Color("ffc861")          ## = acento ámbar del design system (DS.AMBER claro)
const GOLD_DARK := Color("4a3d82")     ## = línea de borde (DS.LINE)
const INK := Color("f6f0e6")           ## = DS.TEXT
const GLASS := Color(0.07, 0.05, 0.13, 0.86)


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
	sb.shadow_size = 10
	sb.anti_aliasing = true
	return sb


## primary = acción principal (ámbar); si no, botón secundario de vidrio con borde de nácar.
static func button(text: String, primary := false, font := 22) -> Button:
	return DS.btn(text, "primary" if primary else "secondary", "", font)


static func label(text: String, size := 20, color := INK) -> Label:
	var l := DS.text(text, size, color, "body_bold" if size >= 22 else "body", 4)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	return l


static func glass_panel() -> PanelContainer:
	return DS.glass("glass_flat", 16)
