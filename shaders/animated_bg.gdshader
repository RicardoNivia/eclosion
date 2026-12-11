// Fondo vivo: paneo lento, "respiración" de color, niebla que se desplaza y brillo pulsante de los huevos.
shader_type canvas_item;

uniform vec2 parallax = vec2(0.0);
uniform vec2 eggs[7];
uniform float egg_glow = 1.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) { float v = 0.0, a = 0.5; for (int i = 0; i < 5; i++) { v += a * noise(p); p *= 2.0; a *= 0.5; } return v; }

void fragment() {
	float t = TIME;
	// paneo y zoom lentos (Ken Burns) + paralaje del mouse
	float z = 1.06 + 0.03 * sin(t * 0.07);
	vec2 pan = vec2(sin(t * 0.045) * 0.015, cos(t * 0.06) * 0.01) + parallax * 0.015;
	vec2 uv = (UV - 0.5) / z + 0.5 + pan;
	vec4 c = texture(TEXTURE, uv);
	// respiración de color
	c.rgb *= 0.95 + 0.08 * sin(t * 0.2);
	// niebla en dos capas
	float fog1 = fbm(vec2(uv.x * 3.0 + t * 0.03, uv.y * 6.0));
	float fog2 = fbm(vec2(uv.x * 5.0 - t * 0.05, uv.y * 9.0 + 3.0));
	float band = smoothstep(0.45, 0.65, uv.y) * (1.0 - smoothstep(0.85, 1.0, uv.y));
	c.rgb = mix(c.rgb, vec3(0.82, 0.84, 0.95), band * smoothstep(0.45, 0.85, fog1) * 0.35);
	c.rgb = mix(c.rgb, vec3(0.75, 0.78, 0.92), band * smoothstep(0.5, 0.9, fog2) * 0.25);
	// brillo de los huevos
	for (int i = 0; i < 7; i++) {
		float d = distance(uv * vec2(1.78, 1.0), eggs[i] * vec2(1.78, 1.0));
		float pulse = 0.6 + 0.4 * sin(t * 1.4 + float(i) * 1.7);
		c.rgb += vec3(1.0, 0.82, 0.55) * smoothstep(0.07, 0.0, d) * 0.35 * pulse * egg_glow;
	}
	// viñeta
	c.rgb *= 1.0 - 0.45 * smoothstep(0.45, 0.95, distance(UV, vec2(0.5)));
	COLOR = c;
}
