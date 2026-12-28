shader_type spatial;
render_mode world_vertex_coords;
// Alberi e cespugli: colore nei vertici. L'alfa del vertice dice quanto si piega col vento
// (0 al piede del tronco, di più verso la cima: lo scrive NatureShapes._sway).
#include "res://world/nature/vento.gdshaderinc"

// Di quanto si sposta la cima di un albero alto in una raffica piena (metri).
uniform float piega = 0.34;
// Il tremolio dei singoli ciuffi (metri).
uniform float tremolio = 0.05;

void vertex() {
	vec2 p = VERTEX.xz;
	float g = raffica(p, TIME);
	float onda = sin(TIME * 1.6 + p.x * 0.21 + p.y * 0.17);
	vec2 off = DIREZIONE_VENTO * (g * 0.8 + onda * 0.2 - 0.2) * piega;
	float f = TIME * 3.1 + p.x * 1.3 + p.y * 1.1 + VERTEX.y * 0.9;
	float t = tremolio * (0.35 + 0.65 * g);
	VERTEX += vec3(off.x + sin(f) * t, cos(f * 0.8) * t * 0.7, off.y + cos(f * 1.1) * t) * COLOR.a;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
}
