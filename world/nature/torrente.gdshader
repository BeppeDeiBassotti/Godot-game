shader_type spatial;
render_mode cull_back;
// Acqua del torrente, stile cartone low-poly: trasparente dove è bassa, turchese scura nelle
// pozze, sfaccettata, con schiuma a macchie nette che scorre a valle, sulle rive, attorno ai
// sassi e sui salti. UV = (di traverso in metri, lungo la corrente in metri); COLOR.r = salto.
uniform vec3 shallow : source_color = vec3(0.45, 0.80, 0.70);
uniform vec3 deep : source_color = vec3(0.10, 0.46, 0.50);
uniform vec3 foam_color : source_color = vec3(0.93, 0.98, 0.98);
uniform float flow = 0.9;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
varying vec3 world_pos;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	float t = TIME * flow;
	float rough = 0.022 + 0.05 * COLOR.r;
	VERTEX.y += (sin(UV.y * 1.9 - t * 2.6 + UV.x * 1.3) + sin(UV.y * 3.1 - t * 3.7 - UV.x * 2.2)) * rough;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// facce piane: la normale è quella del triangolo mosso
	vec3 face = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	NORMAL = dot(face, VIEW) < 0.0 ? -face : face;
	// quanta acqua c'è sotto, in verticale
	float raw = texture(depth_tex, SCREEN_UV).r;
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, raw, 1.0);
	vec3 floor_pos = (INV_VIEW_MATRIX * vec4(behind.xyz / behind.w, 1.0)).xyz;
	float water = max(world_pos.y - floor_pos.y, 0.0);
	float t = TIME * flow;
	vec2 p = vec2(UV.x * 1.5, UV.y * 0.55 - t * (0.75 + COLOR.r));
	float n = noise(p) * 0.6 + noise(p * 2.3 + 7.0) * 0.4;
	float k = clamp(water / 0.55, 0.0, 1.0);
	vec3 body = mix(shallow, deep, floor(k * 5.0 + n) / 5.0);
	// righe chiare di corrente, lunghe e rade
	float streak = noise(vec2(UV.x * 3.4, UV.y * 0.32 - t * 0.8)) * 0.65 + n * 0.35;
	// macchie a bordo netto, ma ammorbidite da lontano: niente sfarfallio
	float aa = clamp(fwidth(streak) * 1.2, 0.004, 0.25);
	float foam = smoothstep(0.735 - aa, 0.735 + aa, streak);
	foam = mix(foam, 0.06, smoothstep(0.35, 0.9, max(fwidth(UV.x * 3.4), fwidth(UV.y * 0.7))));
	// orlo sulle rive e attorno ai sassi, che respira
	foam = max(foam, step(water, 0.05 + 0.12 * n * n + 0.02 * sin(t * 1.7 + UV.y)));
	// i salti
	float edge = 0.86 - COLOR.r * 0.42;
	vec2 q = vec2(UV.x * 1.9, UV.y * 0.8 - t * 1.6);
	float fall = noise(q);
	float an = clamp(fwidth(fall) * 1.2, 0.004, 0.3);
	float spray = smoothstep(edge - an, edge + an, fall);
	// da lontano le macchie sono più piccole di un pixel: al loro posto la tinta media
	spray = mix(spray, 1.0 - edge, smoothstep(0.35, 0.9, max(fwidth(q.x), fwidth(q.y))));
	foam = max(foam, spray * step(0.01, COLOR.r));
	ALBEDO = mix(body, foam_color, foam);
	ALPHA = mix(mix(0.25, 0.72, k), 0.95, foam);
	ROUGHNESS = mix(0.18, 0.8, foam);
	SPECULAR = 0.5;
}
