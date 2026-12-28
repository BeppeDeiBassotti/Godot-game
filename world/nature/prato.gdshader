shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
// L'erba del prato: fili piatti, colorati sul posto. Alla base hanno il colore del terreno su
// cui stanno (INSTANCE_CUSTOM, da Meadow), in punta un verde più chiaro; prendono la luce come
// il terreno (la sua normale), così il prato è un tutt'uno anche all'ombra.
// Vertice: COLOR.r = altezza lungo il filo (0 piede, 1 punta), COLOR.g = tono del filo.
#include "res://world/nature/vento.gdshaderinc"

uniform vec3 punta = vec3(0.34, 0.62, 0.1);
// Quanto la punta va verso il colore `punta` invece che verso un terreno più chiaro.
uniform float mescola = 0.5;
// Quanto è scuro il piede rispetto al terreno.
uniform float piede = 0.76;
// Di quanto si piega la punta in una raffica piena, in parti dell'altezza.
uniform float piega = 0.6;

varying vec3 suolo;
varying float luce;

void vertex() {
	suolo = INSTANCE_CUSTOM.rgb;
	NORMAL = normalize(MODEL_MATRIX[1].xyz);
	vec2 p = VERTEX.xz;
	float h = max(VERTEX.y - MODEL_MATRIX[3].y, 0.0);
	float g = raffica(p, TIME);
	float f = TIME * 5.0 + p.x * 4.0 + p.y * 3.0;
	vec2 off = DIREZIONE_VENTO * (g - 0.15 + 0.12 * sin(f)) + vec2(-DIREZIONE_VENTO.y, DIREZIONE_VENTO.x) * 0.1 * cos(f * 0.8);
	off *= piega * COLOR.r * h;
	VERTEX.xz += off;
	VERTEX.y -= dot(off, off) / max(h * 2.0, 0.05);
	luce = g * COLOR.r;
}

void fragment() {
	vec3 cima = mix(suolo * 1.35, punta, mescola) * mix(0.8, 1.2, COLOR.g);
	ALBEDO = mix(suolo * piede, cima, smoothstep(0.0, 1.0, COLOR.r)) * (1.0 + 0.14 * luce);
	// i fili sono piatti e si vedono da due lati: la luce è sempre quella del terreno
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
	AO = mix(0.6, 0.95, COLOR.r);
	AO_LIGHT_AFFECT = 0.0;
}
