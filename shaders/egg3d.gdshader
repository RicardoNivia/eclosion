// Huevo 3D con el diseño pintado de assets/eggs/ proyectado sobre la cáscara.
// Las grietas o runas de la imagen (las zonas del color glow_src) se tiñen con el color de la facción (acc)
// y brillan más con la incubación (crack 0..1). tint_mix acerca el color de la cáscara al de la facción.
shader_type spatial;

uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 rect = vec4(0.226, 0.135, 0.545, 0.736);   // dónde está el huevo en la imagen (x, y, ancho, alto)
uniform vec4 glow_src : source_color = vec4(1.0, 0.5, 0.1, 1.0);
uniform vec4 acc : source_color = vec4(1.0, 0.55, 0.0, 1.0);
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float tint_mix = 0.0;
uniform float hue_w = 0.06;     // qué tan parecido debe ser el tono al de las grietas
uniform float val_min = 0.45;   // brillo mínimo para contar como grieta
uniform float crack = 0.0;
uniform float seed = 0.0;
uniform float half_h = 0.625;
uniform float half_w = 0.52;

varying vec3 lp;

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1.0e-10)), d / (q.x + 1.0e-10), q.x);
}

void vertex() {
	// punta más estrecha arriba: forma de huevo
	float y = VERTEX.y / half_h;
	VERTEX.xz *= 1.0 - 0.17 * y;
	lp = VERTEX;
}

void fragment() {
	vec2 uv = vec2(0.5 + lp.x / (2.0 * half_w), 0.5 - lp.y / (2.0 * half_h));
	uv = clamp(uv, vec2(0.01), vec2(0.99));
	vec3 col = texture(tex, rect.xy + uv * rect.zw).rgb;
	vec3 hsv = rgb2hsv(col);
	vec3 gh = rgb2hsv(glow_src.rgb);
	float dh = abs(hsv.x - gh.x);
	dh = min(dh, 1.0 - dh);
	float lum = hsv.z;
	float m = smoothstep(hue_w, hue_w * 0.4, dh) * smoothstep(0.3, 0.55, hsv.y) * smoothstep(val_min, val_min + 0.25, hsv.z);
	// cáscara teñida hacia la facción (sin tocar las grietas)
	float grey = dot(col, vec3(0.3, 0.59, 0.11));
	vec3 shell = mix(col, grey * tint.rgb * 2.0, tint_mix * (1.0 - m));
	// grietas con el color de la facción
	vec3 glowc = acc.rgb * (0.6 + 0.8 * lum);
	vec3 albedo = mix(shell, glowc, m);
	float pulse = 0.5 + 0.5 * sin(TIME * (2.0 + crack * 2.5) + seed);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	ALBEDO = albedo;
	ROUGHNESS = mix(0.55, 0.3, m);
	SPECULAR = 0.55;
	EMISSION = acc.rgb * (m * (0.35 + 2.6 * crack) * (0.6 + 0.4 * pulse) + fres * 0.3 * (0.6 + 0.4 * pulse));
}
