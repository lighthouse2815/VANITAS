shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

uniform sampler2D base_texture : source_color, repeat_enable;
uniform sampler2D opacity_texture : repeat_enable;
uniform vec2 tile = vec2(1.0);
uniform vec2 scroll = vec2(0.0);
uniform vec2 mask_tile = vec2(1.0);
uniform vec2 mask_scroll = vec2(0.0);
uniform float mask_turns = 0.0;
uniform float opacity_power = 1.0;
uniform bool use_particle_color = false;

void fragment() {
	vec3 base = texture(base_texture, UV * tile + TIME * scroll).rgb;
	float angle = mask_turns * 6.2831853;
	vec2 centered = UV * mask_tile - vec2(0.5);
	vec2 rotated = vec2(cos(angle) * centered.x - sin(angle) * centered.y,
		sin(angle) * centered.x + cos(angle) * centered.y);
	float mask = texture(opacity_texture, rotated + vec2(0.5) + TIME * mask_scroll).r;
	ALBEDO = base;
	ALPHA = pow(clamp(mask, 0.0, 1.0), opacity_power) * max(base.r, max(base.g, base.b));
	if (use_particle_color) {
		ALBEDO *= COLOR.rgb;
		ALPHA *= COLOR.a;
	}
}
