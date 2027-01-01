shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;

uniform sampler2D shaft_mask : repeat_disable, filter_linear;
uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec4 light_tint : source_color = vec4(1.0, 0.88, 0.62, 0.16);
uniform float strength = 0.0;
uniform float daylight = 1.0;

void fragment() {
	float depth = texture(depth_texture, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(SCREEN_UV, depth) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, depth);
#endif
	vec4 scene = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	float intersection = clamp((-scene.z / scene.w + VERTEX.z) * 0.6, 0.0, 1.0);
	float mask = pow(texture(shaft_mask, UV).r, 1.4);
	float breathe = 0.92 + 0.08 * sin(TIME * 0.24 + UV.y * 4.0);
	ALBEDO = light_tint.rgb;
	ALPHA = mask * light_tint.a * strength * daylight * intersection * breathe;
}
