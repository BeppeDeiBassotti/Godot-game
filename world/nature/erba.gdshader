shader_type spatial;
// Erba e fiori: colore nei vertici, un filo di vento che muove solo le punte.
uniform float wind = 0.028;
varying float shade;
void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float k = clamp(VERTEX.y * 3.0, 0.0, 1.0);
	shade = clamp(VERTEX.y * 4.0, 0.0, 1.0);
	k *= k;
	float ph = wp.x * 0.35 + wp.z * 0.27;
	VERTEX.x += (sin(TIME * 1.3 + ph) + 0.5 * sin(TIME * 2.9 + ph * 2.3)) * wind * k;
	VERTEX.z += cos(TIME * 1.1 + ph * 1.3) * wind * 0.6 * k;
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.9;
	SPECULAR = 0.12;
	// all'ombra arriva solo la luce diffusa del cielo: i fili ne prendono meno del terreno
	// (di più alla base, un po' meno in punta), così nelle zone d'ombra non restano chiari
	AO = mix(0.42, 0.68, shade);
	AO_LIGHT_AFFECT = 0.0;
}
