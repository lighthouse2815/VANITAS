shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;

void fragment() {
	vec2 point = UV * 2.0 - 1.0;
	float radius = length(point);
	float angle = abs(atan(point.x, -point.y));
	float band = smoothstep(0.55, 0.7, radius) * (1.0 - smoothstep(0.92, 1.0, radius));
	float arc = 1.0 - smoothstep(0.95, 1.3, angle);
	ALBEDO = mix(vec3(0.3, 0.65, 1.0), vec3(1.0, 0.95, 0.8), smoothstep(0.7, 0.9, radius));
	ALPHA = band * arc * 0.85;
}
