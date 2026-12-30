shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;

// The supplied city atlas stores window regions in the inverted blue channel.
uniform sampler2D window_mask : filter_nearest, repeat_disable;
uniform sampler2D facade : source_color, filter_nearest, repeat_disable;
uniform float night_amount = 0.0;
uniform float visibility = 1.0;

void fragment() {
	vec4 color = texture(facade, UV);
	float window = 1.0 - texture(window_mask, UV).b;
	ALBEDO = vec3(1.0, 0.48, 0.12);
	ALPHA = window * color.a * night_amount * visibility;
}
