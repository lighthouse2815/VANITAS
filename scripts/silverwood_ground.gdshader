shader_type spatial;
uniform sampler2D grass : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D trail : source_color, repeat_enable, filter_linear_mipmap;
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec3 moss = texture(grass, world * 0.18).rgb;
	vec3 sand = texture(trail, world * 0.21).rgb;
	float bend = (sin(world.x * 0.48) + 0.42 * sin(world.x * 0.93)) * smoothstep(3.0, 10.0, abs(world.x));
	float distance_to_path = abs(world.y - 3.0 - bend);
	if (world.x > 3.0) {
		distance_to_path = min(distance_to_path, length(world - clamp(world, vec2(7,-2), vec2(19,1))));
		distance_to_path = min(distance_to_path, length(world - vec2(24,clamp(world.y,-9.0,3.0))));
	}
	float edge = smoothstep(0.5, 1.9, distance_to_path + (moss.g - 0.26) * 2.0 + 0.16 * sin(world.x * 2.7));
	ALBEDO = mix(sand, moss, edge);
	ROUGHNESS = 0.95;
}
