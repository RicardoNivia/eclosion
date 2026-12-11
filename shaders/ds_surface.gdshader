// Superficie del design system de ECLOSIÓN (botones, paneles, chips, pastillas).
// Dibuja en un solo paso: resplandor exterior, relleno con degradado, bisel interior,
// borde (liso o de nácar iridiscente) y un barrido de luz al pasar el mouse.
// El rectángulo del nodo es más grande que la superficie: "pad" píxeles de margen para el resplandor.
shader_type canvas_item;

uniform vec2 size = vec2(200.0, 60.0);          // tamaño de la superficie (sin el margen)
uniform float pad = 18.0;
uniform float radius = 14.0;
uniform vec4 fill_top : source_color = vec4(0.12, 0.1, 0.22, 0.9);
uniform vec4 fill_bottom : source_color = vec4(0.06, 0.05, 0.12, 0.9);
uniform vec4 border : source_color = vec4(0.8, 0.6, 0.3, 1.0);
uniform float border_w = 1.5;
uniform float nacre = 0.0;                      // 1 = borde iridiscente animado
uniform vec4 glow_col : source_color = vec4(1.0, 0.7, 0.3, 1.0);
uniform float glow = 0.0;                       // intensidad del resplandor (0..1)
uniform float hover = 0.0;                      // 0..1, animado desde el script
uniform float press = 0.0;
uniform float shine = 1.0;                      // brillo del bisel superior
uniform float sweep = 0.0;                      // posición del barrido de luz (-1..2)
uniform float disabled = 0.0;

float sd_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + vec2(r);
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

vec3 nacre_col(float t) {
	// rosa perla → cian → lila → ámbar pálido
	vec3 a = vec3(0.98, 0.78, 0.88);
	vec3 b = vec3(0.62, 0.93, 0.98);
	vec3 c = vec3(0.79, 0.71, 1.0);
	vec3 d = vec3(1.0, 0.9, 0.66);
	t = fract(t) * 4.0;
	if (t < 1.0) return mix(a, b, t);
	if (t < 2.0) return mix(b, c, t - 1.0);
	if (t < 3.0) return mix(c, d, t - 2.0);
	return mix(d, a, t - 3.0);
}

void fragment() {
	vec2 full = size + vec2(pad * 2.0);
	vec2 px = UV * full - full * 0.5;           // píxel relativo al centro
	float r = min(radius, min(size.x, size.y) * 0.5);
	float d = sd_box(px, size * 0.5, r);
	float aa = 1.0;

	// resplandor exterior
	float g = exp(-max(d, 0.0) / (5.0 + 5.0 * hover)) * (glow * (0.55 + 0.45 * hover)) * step(0.0, d);
	vec4 col = vec4(glow_col.rgb, g * glow_col.a);

	// relleno
	float inside = clamp(0.5 - d / aa, 0.0, 1.0);
	float vy = clamp((px.y + size.y * 0.5) / size.y, 0.0, 1.0);
	vec4 f = mix(fill_top, fill_bottom, vy);
	f.rgb += hover * 0.06;
	f.rgb *= 1.0 - press * 0.18;
	// bisel: luz arriba, sombra abajo
	float bevel_top = smoothstep(-4.0, 0.0, -abs(px.y + size.y * 0.5 - 3.0)) * shine;
	f.rgb += vec3(1.0, 0.95, 0.85) * bevel_top * 0.22 * (1.0 - press);
	f.rgb = mix(f.rgb, f.rgb * 0.75, smoothstep(0.75, 1.0, vy) * 0.5);
	// brillo vítreo en la mitad superior
	f.rgb += vec3(1.0) * smoothstep(0.55, 0.0, vy) * 0.05 * shine;

	// barrido de luz diagonal
	float sx = (px.x / size.x + 0.5) + (px.y / size.y) * 0.35;
	float sw = exp(-pow((sx - sweep) * 7.0, 2.0)) * 0.35;
	f.rgb += vec3(1.0, 0.97, 0.9) * sw;

	// borde
	float bd = clamp(0.5 - (abs(d + border_w * 0.5) - border_w * 0.5) / aa, 0.0, 1.0);
	vec3 bcol = border.rgb;
	if (nacre > 0.0) {
		float ang = atan(px.y, px.x) / 6.2831 + TIME * 0.08;
		bcol = mix(bcol, nacre_col(ang), nacre);
	}
	bcol += hover * 0.15;

	vec4 surf = f;
	surf.rgb = mix(surf.rgb, bcol, bd * border.a);
	surf.a = max(f.a, bd * border.a);
	col = mix(col, surf, inside);

	// desactivado: gris y apagado
	float grey = dot(col.rgb, vec3(0.3, 0.59, 0.11));
	col.rgb = mix(col.rgb, vec3(grey) * 0.7, disabled);
	col.a *= 1.0 - disabled * 0.35;
	COLOR = col;
}
