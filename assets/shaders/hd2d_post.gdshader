shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_nearest;

uniform bool enabled = true;
uniform float pixel_size = 2.0;          // 1.0 = HD, 2.0 = 640x400
uniform float blur_strength = 1.0;       // 0.0 = off, 1.0 = subtle tilt-shift
uniform float bloom_strength = 0.14;
uniform float vignette_strength = 0.28;
uniform float dither_strength = 0.022;
uniform float color_levels = 28.0;       // 0 = disabled, e.g. 28.0 = subtle JRPG banding
uniform float split_tone_amount = 1.0;   // faded down slightly at night to keep deep contrast
uniform vec3 shadow_tint : source_color = vec3(0.10, 0.12, 0.22);
uniform vec3 highlight_tint : source_color = vec3(1.04, 0.96, 0.84);
// Center and radii in screen UV: retain native sprite detail inside this area.
uniform vec4 sharp_focus = vec4(-10.0, -10.0, 0.01, 0.01);

float bayer4(vec2 p) {
	ivec2 ip = ivec2(mod(floor(p), 4.0));
	int idx = ip.y * 4 + ip.x;
	const float m[16] = float[16](
		0.0,  8.0,  2.0, 10.0,
		12.0, 4.0, 14.0,  6.0,
		3.0, 11.0,  1.0,  9.0,
		15.0, 7.0, 13.0,  5.0
	);
	return (m[idx] / 16.0) - 0.5;
}

vec2 snap_uv(vec2 uv, vec2 vp_size) {
	if (pixel_size <= 1.01) {
		return uv;
	}
	vec2 grid = vp_size / pixel_size;
	return (floor(uv * grid) + vec2(0.5)) / grid;
}

vec3 sample_soft_blur(vec2 uv, vec2 texel, float radius) {
	vec3 sum = texture(screen_tex, uv).rgb * 0.24;
	sum += texture(screen_tex, uv + vec2( radius,  0.0) * texel).rgb * 0.11;
	sum += texture(screen_tex, uv + vec2(-radius,  0.0) * texel).rgb * 0.11;
	sum += texture(screen_tex, uv + vec2( 0.0,  radius) * texel).rgb * 0.11;
	sum += texture(screen_tex, uv + vec2( 0.0, -radius) * texel).rgb * 0.11;
	sum += texture(screen_tex, uv + vec2( radius,  radius) * texel * 0.7).rgb * 0.08;
	sum += texture(screen_tex, uv + vec2(-radius,  radius) * texel * 0.7).rgb * 0.08;
	sum += texture(screen_tex, uv + vec2( radius, -radius) * texel * 0.7).rgb * 0.08;
	sum += texture(screen_tex, uv + vec2(-radius, -radius) * texel * 0.7).rgb * 0.08;
	return sum;
}

vec3 sample_bloom(vec2 uv, vec2 texel) {
	float r1 = 5.0;
	float r2 = 10.0;
	vec3 acc = vec3(0.0);
	acc += max(texture(screen_tex, uv + vec2( r1,  0.0) * texel).rgb - vec3(0.84), vec3(0.0));
	acc += max(texture(screen_tex, uv + vec2(-r1,  0.0) * texel).rgb - vec3(0.84), vec3(0.0));
	acc += max(texture(screen_tex, uv + vec2( 0.0,  r1) * texel).rgb - vec3(0.84), vec3(0.0));
	acc += max(texture(screen_tex, uv + vec2( 0.0, -r1) * texel).rgb - vec3(0.84), vec3(0.0));
	acc += max(texture(screen_tex, uv + vec2( r2,  r2) * texel * 0.7).rgb - vec3(0.86), vec3(0.0));
	acc += max(texture(screen_tex, uv + vec2(-r2,  r2) * texel * 0.7).rgb - vec3(0.86), vec3(0.0));
	acc += max(texture(screen_tex, uv + vec2( r2, -r2) * texel * 0.7).rgb - vec3(0.86), vec3(0.0));
	acc += max(texture(screen_tex, uv + vec2(-r2, -r2) * texel * 0.7).rgb - vec3(0.86), vec3(0.0));
	return acc * 0.14 * vec3(1.08, 0.94, 0.74);
}

void fragment() {
	vec2 vp_size = vec2(1.0) / SCREEN_PIXEL_SIZE;
	if (!enabled) {
		COLOR = texture(screen_tex, SCREEN_UV);
	} else {
		float actor_mask = 1.0 - smoothstep(0.85, 1.10,
			length((SCREEN_UV - sharp_focus.xy) / max(sharp_focus.zw, vec2(0.001))));
		vec2 uv = mix(snap_uv(SCREEN_UV, vp_size), SCREEN_UV, actor_mask);
		vec3 col = texture(screen_tex, uv).rgb;

		if (blur_strength > 0.001) {
			float top_mask = 1.0 - smoothstep(0.0, 0.22, SCREEN_UV.y);
			float bot_mask = smoothstep(0.84, 1.0, SCREEN_UV.y);
			float dof = clamp(max(top_mask, bot_mask * 0.70), 0.0, 1.0) * blur_strength * (1.0 - actor_mask);
			if (dof > 0.01) {
				vec3 blurred = sample_soft_blur(uv, SCREEN_PIXEL_SIZE, 1.8 + 5.4 * dof);
				col = mix(col, blurred, dof * 0.72);
			}
		}

		if (bloom_strength > 0.001) {
			col += sample_bloom(uv, SCREEN_PIXEL_SIZE) * bloom_strength * (1.0 - actor_mask);
		}

		float lum = dot(col, vec3(0.299, 0.587, 0.114));
		float shadow_w = 1.0 - smoothstep(0.03, 0.36, lum);
		float high_w = smoothstep(0.50, 0.95, lum);
		col = mix(col, max(col, shadow_tint * (0.42 + 0.58 * lum * 1.8)), shadow_w * 0.50 * split_tone_amount);
		col *= mix(vec3(1.0), highlight_tint, high_w * 0.40 * split_tone_amount);
		col = pow(clamp(col, 0.0, 1.0), vec3(1.06));

		float l2 = dot(col, vec3(0.299, 0.587, 0.114));
		col = mix(vec3(l2), col, 1.10);

		vec2 dither_coord = (pixel_size > 1.01) ? floor(SCREEN_UV * (vp_size / pixel_size)) : FRAGCOORD.xy;
		float d = bayer4(dither_coord) * dither_strength * (1.0 - actor_mask);
		if (color_levels > 1.0) {
			vec3 reduced = floor((col + vec3(d)) * color_levels + vec3(0.5)) / color_levels;
			col = mix(reduced, col, actor_mask);
		} else {
			col += vec3(d * 0.35);
		}

		if (vignette_strength > 0.001) {
			vec2 centered = SCREEN_UV - vec2(0.5);
			float dist = length(centered * vec2(1.05, 1.25));
			float vig = smoothstep(0.46, 0.96, dist);
			col = mix(col, col * vec3(0.55, 0.52, 0.62), vig * vignette_strength);
		}

		COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
	}
}
