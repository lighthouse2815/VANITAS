shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform sampler2D cloud_tex : repeat_enable, filter_linear_mipmap;
uniform vec4 haze_tint : source_color = vec4(0.62, 0.70, 0.68, 0.08);

void fragment() {
	float cloud = texture(cloud_tex, UV * vec2(3.0, 1.0) + vec2(TIME * 0.0012, 0.0)).r;
	float edge = smoothstep(0.0, 0.12, UV.x) * (1.0 - smoothstep(0.88, 1.0, UV.x));
	edge *= smoothstep(0.0, 0.25, UV.y) * (1.0 - smoothstep(0.7, 1.0, UV.y));
	ALBEDO = haze_tint.rgb;
	ALPHA = (0.30 + cloud * 0.70) * edge * haze_tint.a;
}
