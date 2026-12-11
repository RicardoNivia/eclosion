// Brillo holográfico que recorre la ilustración (cartas Épicas, Legendarias y acabados especiales).
shader_type canvas_item;

uniform float strength : hint_range(0.0, 1.0) = 0.35;
uniform float speed = 0.35;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float band = UV.x * 0.8 + UV.y * 0.6 - fract(TIME * speed) * 2.2 + 0.3;
	float shine = smoothstep(0.0, 0.18, band) * (1.0 - smoothstep(0.18, 0.36, band));
	vec3 rainbow = 0.5 + 0.5 * cos(6.2831 * (UV.x + UV.y + TIME * 0.1) + vec3(0.0, 2.1, 4.2));
	c.rgb = mix(c.rgb, c.rgb + rainbow * 0.6, shine * strength);
	COLOR = c;
}
