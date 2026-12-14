// Zona de carta del tablero 3D (hueco con forma de carta): filete fino, esquinas iluminadas con el color
// del terreno y un sello central tenue. Se vuelve dorada y late cuando la casilla es un objetivo o puede actuar;
// destella en rojo al recibir daño.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 color : source_color = vec4(1.0, 0.55, 0.2, 1.0);
uniform vec4 hi_color : source_color = vec4(1.0, 0.82, 0.42, 1.0);
uniform float active = 0.0;   // 0 = normal, 1 = objetivo o lista para actuar
uniform float hover = 0.0;
uniform float hit = 0.0;      // destello de daño (0..1)
uniform float aspect = 0.766; // ancho / fondo de la zona
uniform float base = 0.55;

float sd_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
float ln(float d, float w) { return smoothstep(w, 0.0, abs(d)); }

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * vec2(aspect, 1.0);
	vec2 b = vec2(aspect, 1.0) - 0.05;
	float d = sd_box(p, b, 0.08);
	float border = ln(d, 0.018) * 0.55;
	// esquinas en escuadra, más brillantes
	vec2 a = abs(p);
	float corner = step(b.x - 0.32, a.x) * step(b.y - 0.32, a.y);
	float bracket = ln(d, 0.03) * corner * 1.6;
	float inner = ln(d + 0.07, 0.008) * 0.35;
	// resplandor interior desde el borde
	float fill = smoothstep(-0.5, 0.0, d) * step(d, 0.0) * 0.18;
	// sello central tenue
	float r = length(p);
	float seal = (ln(r - 0.38, 0.01) + ln(abs(p.x) + abs(p.y) - 0.26, 0.01) * 0.8) * 0.35;
	float pulse = 0.7 + 0.3 * sin(TIME * 4.0);
	vec3 c = mix(color.rgb, hi_color.rgb, clamp(active, 0.0, 1.0));
	c = mix(c, vec3(1.0, 0.15, 0.08), clamp(hit, 0.0, 1.0));
	float lvl = base + hover * 0.6 + active * 0.45 * pulse + hit * 1.5;
	// casilla válida: borde dorado grueso que late y un velo dorado en todo el hueco (se distingue de lejos)
	float run = 0.5 + 0.5 * sin((p.x + p.y) * 3.0 - TIME * 3.0);
	float valid = active * (ln(d, 0.09) * (1.1 + 0.6 * run) + step(d, 0.0) * 0.22);
	float glow = border + bracket + inner + fill + seal + active * ln(d, 0.05) * 0.5 * pulse + valid;
	ALBEDO = c * (1.0 + hit);
	ALPHA = clamp(glow * lvl, 0.0, 1.0);
}
