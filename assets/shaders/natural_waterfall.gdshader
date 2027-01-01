shader_type spatial;
render_mode cull_disabled, blend_mix, depth_prepass_alpha;

uniform sampler2D flow_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D foam_tex : source_color, repeat_enable, filter_linear_mipmap;
uniform float daylight : hint_range(0.0, 1.0) = 1.0;
uniform float flow_direction = 1.0;

void fragment() {
	// GLTF inverts Blender V: positive scroll moves from the lip to the basin.
	vec2 flow = vec2(UV.x * 2.6, UV.y * 3.0 + TIME * 1.15 * flow_direction);
	float broad = texture(flow_tex, flow).r;
	float fine = texture(flow_tex, flow * vec2(1.8, 1.35) + vec2(0.27, TIME * 0.32 * flow_direction)).g;
	float density = smoothstep(0.24, 0.82, broad * 0.65 + fine * 0.35);
	float edge = smoothstep(0.0, 0.10, UV.x) * (1.0 - smoothstep(0.90, 1.0, UV.x));
	float basin = 1.0 - smoothstep(0.02, 0.18, UV.y);
	float froth = texture(foam_tex, flow * vec2(0.7, 0.45)).r;
	float whitewater = max(density * 0.85, basin * froth);
	ALBEDO = mix(vec3(0.07, 0.22, 0.25), vec3(0.68, 0.80, 0.77), whitewater);
	EMISSION = vec3(0.07, 0.12, 0.13) * whitewater * mix(0.035, 0.15, daylight);
	ROUGHNESS = 0.46;
	SPECULAR = 0.32;
	ALPHA = edge * mix(0.42, 0.92, whitewater);
}
