shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

uniform sampler2D albedo_texture : source_color, filter_nearest, repeat_enable;
uniform vec4 albedo_tint : source_color = vec4(1.0);
uniform float texture_scale = 0.28;
uniform float pixels_per_tile = 64.0;
uniform float color_levels = 12.0;
uniform float roughness = 0.72;
uniform float specular_strength = 0.16;
uniform int pattern_mode : hint_enum("None", "Roof tiles", "Timber grain", "Grass flecks") = 0;

varying vec3 world_position;
varying vec3 world_normal;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

vec3 pixel_sample(vec2 uv) {
	vec2 snapped_uv = (floor(uv * pixels_per_tile) + vec2(0.5)) / pixels_per_tile;
	vec3 color = texture(albedo_texture, snapped_uv).rgb;
	return floor(color * color_levels + vec3(0.5)) / color_levels;
}

void fragment() {
	vec3 n = normalize(world_normal);
	vec3 weights = pow(abs(n), vec3(4.0));
	weights /= max(weights.x + weights.y + weights.z, 0.0001);
	vec3 color_x = pixel_sample(world_position.zy * texture_scale);
	vec3 color_y = pixel_sample(world_position.xz * texture_scale);
	vec3 color_z = pixel_sample(world_position.xy * texture_scale);
	ALBEDO = (color_x * weights.x + color_y * weights.y + color_z * weights.z) * albedo_tint.rgb;
	if (pattern_mode == 1) {
		vec2 roof_uv = world_position.xz * vec2(3.0, 2.0);
		roof_uv.x += mod(floor(roof_uv.y), 2.0) * 0.5;
		vec2 cell = fract(roof_uv);
		float edge = step(0.94, cell.x) + step(0.96, cell.y);
		float seam = clamp(edge, 0.0, 1.0);
		ALBEDO *= mix(0.58, 1.0, 1.0 - seam * 0.5);
	}
	if (pattern_mode == 2) {
		float grain = step(0.78, fract((world_position.x + world_position.y * 0.37) * 5.0));
		ALBEDO *= mix(0.88, 1.0, grain);
	}
	if (pattern_mode == 3) {
		vec2 cell = floor(world_position.xz * 3.0);
		float fleck = fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
		float cluster = step(0.64, fleck);
		float light_pixel = step(0.92, fract(cell.x * 0.29 + cell.y * 0.17));
		ALBEDO *= mix(0.78, 1.14, max(cluster * 0.7, light_pixel));
	}
	ROUGHNESS = roughness;
	SPECULAR = specular_strength;
}

void light() {
	float diffuse = max(dot(NORMAL, LIGHT), 0.0);
	float stepped_diffuse = floor(diffuse * 4.0 + 0.5) / 4.0;
	// Keep spatial falloff and shadows smooth across the stylized surface.
	// Godot applies ALBEDO when combining diffuse light with the material.
	DIFFUSE_LIGHT += LIGHT_COLOR * stepped_diffuse * ATTENUATION / PI;
	float highlight = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), mix(72.0, 8.0, roughness));
	SPECULAR_LIGHT += LIGHT_COLOR * highlight * specular_strength * SPECULAR_AMOUNT * ATTENUATION / PI;
}
