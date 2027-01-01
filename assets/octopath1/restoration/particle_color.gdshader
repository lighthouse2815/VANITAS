shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

uniform sampler2D color_curve : filter_linear, repeat_disable;
uniform sampler2D base_texture : source_color;
uniform float lifetime;

void fragment() {
	float age = fract(TIME / lifetime);
	vec4 color = texture(color_curve, vec2(age, 0.5));
	ALBEDO = texture(base_texture, UV).rgb * color.rgb;
	ALPHA = color.a;
}
