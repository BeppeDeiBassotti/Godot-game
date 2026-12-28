// Il vento della valle, uguale per erba, cespugli e alberi: raffiche che attraversano il paese
// tutte nella stessa direzione. Dipende solo dal posto e dal tempo, quindi la forma vicina e
// quella lontana di una pianta si muovono insieme.
const vec2 DIREZIONE_VENTO = vec2(0.86, 0.5);

// Quanto soffia adesso in un punto (metri nel mondo): 0 calma, 1 raffica piena.
float raffica(vec2 p, float t) {
	float a = dot(p, DIREZIONE_VENTO);
	float g = sin(a * 0.16 - t * 1.1 + sin(p.y * 0.09 + p.x * 0.05) * 1.6);
	g += 0.55 * sin(a * 0.37 - t * 1.9 + p.y * 0.12);
	return smoothstep(-1.2, 1.4, g);
}
