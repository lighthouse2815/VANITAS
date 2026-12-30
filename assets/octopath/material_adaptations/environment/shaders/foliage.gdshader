shader_type spatial;
render_mode cull_disabled, diffuse_lambert;

uniform sampler2D albedo_texture : source_color, repeat_enable, filter_nearest_mipmap;
uniform sampler2D opacity_texture : repeat_enable, filter_nearest_mipmap;
uniform float alpha_cutoff : hint_range(0.0, 1.0) = 0.333;

void fragment() {
	ALBEDO = texture(albedo_texture, UV).rgb;
	ALPHA = texture(opacity_texture, UV).r;
	ALPHA_SCISSOR_THRESHOLD = alpha_cutoff;
	ROUGHNESS = 0.85;
	SPECULAR = 0.12;
}
