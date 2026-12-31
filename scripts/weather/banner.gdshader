shader_type spatial;
render_mode cull_disabled;
uniform float gust;

void vertex() {
	float phase = TIME * 3.0 + NODE_POSITION_WORLD.z + UV.y * 5.0 + UV.x * 1.5;
	VERTEX.z += UV.y * gust * (0.18 + sin(phase) * 0.13);
	VERTEX.y += UV.y * (0.07 * sin(phase) + 0.11 * gust);
}

void fragment() {
	float edge = min(min(UV.x, 1.0 - UV.x), 1.0 - UV.y);
	ALBEDO = edge < 0.045 ? vec3(0.65, 0.36, 0.1) : vec3(0.31, 0.035, 0.045);
}
