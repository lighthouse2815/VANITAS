shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;

uniform sampler2D flame_atlas : source_color, repeat_disable, filter_linear;
uniform float play_rate = 0.7;
uniform bool night_only = false;
uniform float daylight = 1.0;

void fragment() {
	// The supplied atlas contains eight columns and four rows of flame frames.
	float frame = floor(mod(TIME * play_rate * 32.0, 32.0));
	vec2 cell = vec2(mod(frame, 8.0), floor(frame / 8.0));
	float flame = texture(flame_atlas, (UV + cell) / vec2(8.0, 4.0)).r;
	vec3 warm = mix(vec3(1.0, 0.32, 0.055), vec3(1.0, 0.88, 0.5), flame);
	ALBEDO = warm * 1.8;
	ALPHA = flame * (night_only ? 1.0 - daylight : 1.0);
}
