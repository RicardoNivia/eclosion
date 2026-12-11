// Texto con degradado vertical y destello que lo recorre (logotipo y títulos de marca).
// Se usa en un Label: y0 y h dicen dónde empieza y cuánto mide el texto en píxeles locales.
shader_type canvas_item;

uniform vec4 top : source_color = vec4(1.0, 0.96, 0.82, 1.0);
uniform vec4 mid : source_color = vec4(1.0, 0.76, 0.33, 1.0);
uniform vec4 bottom : source_color = vec4(0.72, 0.38, 0.08, 1.0);
uniform float y0 = 0.0;
uniform float h = 100.0;
uniform float w = 600.0;
uniform float speed = 0.18;
uniform float shimmer = 1.0;

varying vec2 lp;

void vertex() {
	lp = VERTEX;
}

void fragment() {
	vec4 t = texture(TEXTURE, UV) * COLOR;
	float v = clamp((lp.y - y0) / h, 0.0, 1.0);
	vec3 c = v < 0.5 ? mix(top.rgb, mid.rgb, v * 2.0) : mix(mid.rgb, bottom.rgb, (v - 0.5) * 2.0);
	// destello diagonal que cruza cada pocos segundos
	float x = lp.x / w + v * 0.25;
	float s = fract(TIME * speed) * 2.2 - 0.6;
	c += vec3(1.0, 0.98, 0.9) * exp(-pow((x - s) * 9.0, 2.0)) * 0.7 * shimmer;
	// el contorno (color oscuro de la fuente) se conserva oscuro
	float lum = dot(COLOR.rgb, vec3(0.33));
	COLOR = vec4(mix(t.rgb, c, step(0.5, lum)), t.a);
}
