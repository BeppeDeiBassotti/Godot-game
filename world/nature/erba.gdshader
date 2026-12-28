shader_type spatial;
render_mode world_vertex_coords;
// Erba e fiori: colore nei vertici. Il vento (lo stesso degli alberi) piega le punte, il piede
// resta fermo.
#include "res://world/nature/vento.gdshaderinc"

// Di quanto si piega la punta in una raffica piena, in parti dell'altezza.
uniform float piega = 0.55;
varying float shade;

void vertex() {
	float h = max(VERTEX.y - MODEL_MATRIX[3].y, 0.0);
	shade = clamp(h * 4.0, 0.0, 1.0);
	float k = smoothstep(0.0, 0.3, h);
	vec2 p = VERTEX.xz;
	float g = raffica(p, TIME);
	float f = TIME * 5.0 + p.x * 4.0 + p.y * 3.0;
	vec2 off = DIREZIONE_VENTO * (g - 0.15 + 0.12 * sin(f)) + vec2(-DIREZIONE_VENTO.y, DIREZIONE_VENTO.x) * 0.1 * cos(f * 0.8);
	off *= piega * k * min(h, 0.5);
	VERTEX.xz += off;
	VERTEX.y -= dot(off, off) / max(h * 2.0, 0.05);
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
