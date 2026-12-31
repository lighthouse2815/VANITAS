shader_type canvas_item;
// Source grading values with an explicitly approximate Godot LDR bloom/DOF.
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform bool enabled = true;
uniform float pixel_size = 1.0;
uniform float color_levels = 0.0;
uniform float blur_strength = 1.0;
uniform float bloom_strength = 0.28;
uniform float vignette_strength = 0.65;
uniform vec4 sharp_focus = vec4(0.5, 0.55, 0.05, 0.10);
uniform vec4 reference_saturation = vec4(1.0);
uniform vec4 reference_shadow_gamma = vec4(1.0);
uniform vec3 reference_white_balance = vec3(1.0);
uniform float reference_exposure = 1.0;
uniform float reference_bloom_threshold = 0.65;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 col = textureLod(screen_tex, uv, 0.0).rgb;
	if (enabled) {
		float actor_mask = 1.0 - smoothstep(0.85, 1.10,
			length((uv - sharp_focus.xy) / max(sharp_focus.zw, vec2(0.001))));
		if (pixel_size > 1.01) {
			vec2 grid = vec2(1.0) / (SCREEN_PIXEL_SIZE * pixel_size);
			uv = mix((floor(uv * grid) + vec2(0.5)) / grid, uv, actor_mask);
			col = textureLod(screen_tex, uv, 0.0).rgb;
		}
		float focus_y = clamp(sharp_focus.y, 0.35, 0.65);
		float dof = smoothstep(0.13, 0.42, abs(uv.y - focus_y)) * (1.0 - actor_mask) * blur_strength;
		vec3 blurred = textureLod(screen_tex, uv, 1.0 + 3.5 * dof).rgb;
		col = mix(col, blurred, clamp(dof * 0.96, 0.0, 1.0));
		vec3 bloom = max(textureLod(screen_tex, uv, 3.0).rgb - vec3(reference_bloom_threshold), vec3(0.0));
		bloom += max(textureLod(screen_tex, uv, 5.0).rgb - vec3(reference_bloom_threshold), vec3(0.0)) * 0.5;
		col += bloom * bloom_strength;
		col *= reference_white_balance * reference_exposure;
		float luma = dot(col, vec3(0.2126, 0.7152, 0.0722));
		col = mix(vec3(luma), col, reference_saturation.rgb * reference_saturation.a);
		vec3 gamma = max(reference_shadow_gamma.rgb * reference_shadow_gamma.a, vec3(0.05));
		vec3 shadows = pow(max(col, vec3(0.0)), vec3(1.0) / gamma);
		col = mix(col, shadows, 1.0 - smoothstep(0.02, 0.35, luma));
		if (color_levels > 1.0) {
			col = mix(floor(col * color_levels + vec3(0.5)) / color_levels, col, actor_mask);
		}
		float dist = length((SCREEN_UV - vec2(0.5)) * vec2(1.05, 1.25));
		float vignette = smoothstep(0.22, 0.72, dist) * vignette_strength;
		col = mix(col, col * vec3(0.55, 0.52, 0.62), vignette);
	}
	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
