shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

uniform sampler2D primary_texture : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D secondary_texture : source_color, repeat_enable, filter_linear_mipmap;
uniform float texture_scale : hint_range(0.01, 2.0) = 0.25;
uniform float blend_amount : hint_range(0.0, 1.0) = 0.25;
varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = world_position.xz * texture_scale;
	vec3 first = texture(primary_texture, uv).rgb;
	vec3 second = texture(secondary_texture, uv).rgb;
	float variation = sin(world_position.x * 0.55) * sin(world_position.z * 0.43) * 0.12;
	float weight = clamp(blend_amount + variation, 0.0, 1.0);
	ALBEDO = mix(first, second, weight);
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
}
