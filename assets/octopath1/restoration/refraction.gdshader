shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D displacement : repeat_enable;
uniform sampler2D opacity : repeat_enable;
uniform sampler2D normals : hint_normal, repeat_enable;
uniform vec2 tile = vec2(1.0);
uniform vec2 speed = vec2(0.0);
uniform vec2 mask_tile = vec2(1.0);
uniform float strength;
uniform float power;

void fragment() {
	vec2 uv = UV * tile + TIME * speed;
	vec2 normal = texture(normals, uv).rg * 2.0 - 1.0;
	float height = texture(displacement, uv).r;
	float mask = texture(opacity, UV * mask_tile).r;
	vec2 delta = normal * height * strength;
	ALBEDO = texture(screen, SCREEN_UV + delta).rgb;
	ALPHA = pow(mask, max(0.1, power));
}
