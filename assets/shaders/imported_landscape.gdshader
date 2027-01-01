shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

uniform sampler2D grass_texture : source_color, repeat_enable, filter_linear;
uniform sampler2D road_texture : source_color, repeat_enable, filter_linear;
uniform sampler2D cliff_texture : source_color, repeat_enable, filter_linear;
uniform sampler2D ground_texture : source_color, repeat_enable, filter_linear;
uniform float texture_scale = 0.25;
varying vec3 source_position;
varying vec3 source_normal;

void vertex() {
	source_position = VERTEX;
	source_normal = NORMAL;
}

vec3 projected_color(sampler2D source, vec3 weights) {
	vec3 p = source_position * texture_scale;
	return texture(source, p.zy).rgb * weights.x
		+ texture(source, p.xz).rgb * weights.y
		+ texture(source, p.xy).rgb * weights.z;
}

void fragment() {
	vec3 projection = pow(abs(normalize(source_normal)), vec3(4.0));
	projection /= max(dot(projection, vec3(1.0)), 0.001);
	vec4 weights = max(COLOR, vec4(0.0));
	weights /= max(dot(weights, vec4(1.0)), 0.001);
	ALBEDO = projected_color(grass_texture, projection) * weights.r
		+ projected_color(road_texture, projection) * weights.g
		+ projected_color(cliff_texture, projection) * weights.b
		+ projected_color(ground_texture, projection) * weights.a;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
