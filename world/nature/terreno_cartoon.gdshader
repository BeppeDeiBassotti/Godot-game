shader_type spatial;
// Terreno e montagne: stessa tavolozza di prima, ma il verde dei prati diventa quello
// brillante da cartone animato e gli altri colori prendono un filo di vita in più.
uniform sampler2D pal : source_color, filter_nearest;

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv2rgb(vec3 c) {
	vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
	return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

void fragment() {
	vec3 h = rgb2hsv(texture(pal, UV).rgb);
	if (h.x > 0.12 && h.x < 0.5 && h.y > 0.12) {
		h.x = mix(h.x, 0.25, 0.6);
		h.y = clamp(h.y * 1.55, 0.0, 0.85);
		h.z = clamp(h.z * 1.45 + 0.04, 0.0, 0.8);
	} else {
		h.y = clamp(h.y * 1.15, 0.0, 1.0);
		h.z = clamp(h.z * 1.08, 0.0, 1.0);
	}
	ALBEDO = hsv2rgb(h);
	ROUGHNESS = 0.95;
}
