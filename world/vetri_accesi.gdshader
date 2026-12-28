shader_type spatial;
// I vetri di una stanza con la luce accesa, visti da fuori: da lontano un riquadro giallo
// pieno, da vicino si vede dentro. Sta solo sulla faccia esterna (world/luci_stanze.gd).
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_back;

uniform vec3 glow : source_color = vec3(1.0, 0.7, 0.36);
uniform float energy = 1.7;

void fragment() {
	ALBEDO = glow * energy;
	ALPHA = mix(0.22, 0.88, smoothstep(3.0, 16.0, length(VERTEX)));
}
