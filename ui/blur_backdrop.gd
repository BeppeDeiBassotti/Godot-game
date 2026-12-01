class_name BlurBackdrop
extends ColorRect
## Lo sfondo delle finestre a tutto schermo (inventario, vista 3D): la visuale del
## giocatore leggermente sfocata e scurita, così si capisce che il mondo è lì dietro.

const SHADER := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float blur = 2.2;
uniform vec4 tint : source_color = vec4(0.03, 0.04, 0.05, 0.5);
void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * 3.0;
	vec3 c = textureLod(screen_tex, SCREEN_UV, blur).rgb * 0.4;
	c += textureLod(screen_tex, SCREEN_UV + vec2(px.x, px.y), blur).rgb * 0.15;
	c += textureLod(screen_tex, SCREEN_UV + vec2(-px.x, px.y), blur).rgb * 0.15;
	c += textureLod(screen_tex, SCREEN_UV + vec2(px.x, -px.y), blur).rgb * 0.15;
	c += textureLod(screen_tex, SCREEN_UV + vec2(-px.x, -px.y), blur).rgb * 0.15;
	COLOR = vec4(mix(c, tint.rgb, tint.a), 1.0);
}
"""

static var _shader: Shader


func _init(darkness := 0.5) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	mat.set_shader_parameter(&"tint", Color(0.03, 0.04, 0.05, darkness))
	material = mat
