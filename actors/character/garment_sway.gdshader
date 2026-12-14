shader_type spatial;
// Gonna e grembiule che oscillano: l'orlo si sposta di `sway` (spazio del pezzo) e il
// resto del tessuto lo segue sempre meno man mano che sale verso la cintura.
// Facce piatte come il resto del gioco (normali dalle derivate), nessun'altra texture.

uniform vec4 albedo : source_color = vec4(0.6, 0.5, 0.4, 1.0);
uniform vec3 sway = vec3(0.0);
uniform float top_y = 0.08;
uniform float hem_y = -0.34;
uniform float ripple = 0.0;

void vertex() {
	float w = clamp((top_y - VERTEX.y) / max(top_y - hem_y, 0.001), 0.0, 1.0);
	w = w * w;
	VERTEX += sway * w;
	// l'orlo si increspa un po' quando si muove: allarga e stringe per spicchi
	float a = atan(VERTEX.x, VERTEX.z);
	VERTEX.xz *= 1.0 + ripple * w * sin(a * 3.0);
}

void fragment() {
	ALBEDO = albedo.rgb;
	ROUGHNESS = 0.9;
	NORMAL = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
}
