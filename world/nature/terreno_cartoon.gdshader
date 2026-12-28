shader_type spatial;
// Terreno e montagne: stessa tavolozza di prima, ma il verde dei prati diventa quello
// brillante da cartone animato e gli altri colori prendono un filo di vita in più.
uniform sampler2D pal : source_color, filter_nearest;
// Segni d'erba dipinti sui prati, fermi (li ha chiesti l'utente): rosso = più scuro o più chiaro
// del prato (0,5 = uguale), alfa = quanto si vede. Li disegna tools/modelli/segni_erba.py.
uniform sampler2D segni : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float forza_segni = 0.5;
// Da qui in poi sfumano, e oltre la seconda distanza non ci sono più (metri).
uniform float segni_da = 22.0;
uniform float segni_a = 60.0;

varying vec3 posto;
varying float lontano;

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

void vertex() {
	posto = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lontano = length(posto - CAMERA_POSITION_WORLD);
}

// Quanto schiarire (> 0) o scurire (< 0) il prato in questo punto. Due passate girate e di
// misura diversa, così il disegno non si ripete in modo riconoscibile.
float segno_erba() {
	float vicino = 1.0 - smoothstep(segni_da, segni_a, lontano);
	vec4 a = texture(segni, posto.xz / 2.4);
	vec4 b = texture(segni, mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * posto.xz / 4.1);
	return ((a.r - 0.5) * a.a + (b.r - 0.5) * b.a * 0.45) * forza_segni * vicino;
}

void fragment() {
	vec3 h = rgb2hsv(texture(pal, UV).rgb);
	if (h.x > 0.12 && h.x < 0.5 && h.y > 0.12) {
		h.x = mix(h.x, 0.25, 0.6);
		h.y = clamp(h.y * 1.55, 0.0, 0.85);
		h.z = clamp(h.z * 1.45 + 0.04, 0.0, 0.8);
		float segno = segno_erba();
		h.z *= 1.0 + segno;
		h.x -= segno * 0.05;
	} else {
		h.y = clamp(h.y * 1.15, 0.0, 1.0);
		h.z = clamp(h.z * 1.08, 0.0, 1.0);
	}
	ALBEDO = hsv2rgb(h);
	ROUGHNESS = 0.95;
}
