shader_type spatial;
render_mode cull_disabled;

void fragment() {
	vec2 point = UV * vec2(140.0, 14.0);
	float ripples = sin(point.x * 1.3 + TIME * 1.2 + sin(point.y * 2.1)) * sin(point.y * 2.0 - TIME * 0.8);
	ALBEDO = mix(vec3(0.045, 0.17, 0.21), vec3(0.15, 0.36, 0.39), ripples * 0.5 + 0.5);
	ROUGHNESS = 0.25;
	METALLIC = 0.15;
	NORMAL_MAP = vec3(0.5 + ripples * 0.06, 0.5 + cos(point.y + TIME) * 0.06, 1.0);
}
