// Suelo del duelo: dibuja la ilustración del tablero (assets/ui/tablero.png) tal cual en la pantalla,
// sin deformarla por la perspectiva, pero recibiendo la luz y las sombras de las piezas 3D que están encima.
// img_h = parte del alto de la pantalla que ocupa; img_center = desplazamiento de su centro (en altos de pantalla).
shader_type spatial;

uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float img_h = 0.79;
uniform float img_aspect = 1.7778;
uniform vec2 img_center = vec2(0.0, -0.1);
uniform vec4 bg : source_color = vec4(0.02, 0.018, 0.03, 1.0);

void fragment() {
	vec2 p = (SCREEN_UV - 0.5) * vec2(VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, 1.0);
	vec2 uv = (p - img_center) / vec2(img_h * img_aspect, img_h) + 0.5;
	vec2 e = min(uv, 1.0 - uv);
	float inside = smoothstep(0.0, 0.025, min(e.x, e.y));
	vec3 c = texture(tex, clamp(uv, vec2(0.0), vec2(1.0))).rgb;
	c = mix(bg.rgb, c, inside);
	// la mayor parte del color sale como emisión (la imagen se ve igual que pintada);
	// el resto es difuso para que las sombras de huevos y cartas oscurezcan la mesa
	ALBEDO = c * 0.55;
	EMISSION = c * 0.7;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
}
