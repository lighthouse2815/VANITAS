shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;

uniform sampler2D flow_noise : repeat_enable, filter_linear;
uniform float cursed = 0.0;
varying float phase;

void vertex() {
	phase = MODEL_MATRIX[3].x * 0.7 + MODEL_MATRIX[3].z * 0.37;
}

void fragment() {
	float time = TIME * 1.5 + phase;
	float height = 1.0 - UV.y;
	float noise = texture(flow_noise, UV * vec2(1.6, 1.2) + vec2(0.0, time * 0.45)).r;
	float center = 0.5 + sin(height * 8.0 - time * 4.0) * 0.045 * height;
	center += (noise - 0.5) * 0.12 * height;
	float width = max(0.4 * pow(1.0 - height, 0.7) * (0.7 + noise * 0.3), 0.005);
	float body = 1.0 - smoothstep(width * 0.55, width, abs(UV.x - center));
	float fade = 1.0 - smoothstep(0.75, 1.0, height + (noise - 0.5) * 0.2);
	fade *= smoothstep(0.0, 0.08, height);
	float heat = clamp(body * pow(1.0 - height, 0.65), 0.0, 1.0);
	vec3 color = mix(vec3(0.85, 0.08, 0.01), vec3(1.0, 0.48, 0.035), smoothstep(0.05, 0.55, heat));
	color = mix(color, vec3(1.0, 0.92, 0.6), smoothstep(0.55, 0.98, heat));
	color = mix(color, vec3(color.g * 0.9, color.b, color.r), cursed);
	ALBEDO = color;
	EMISSION = color * 2.2;
	ALPHA = body * fade * 0.95;
}
