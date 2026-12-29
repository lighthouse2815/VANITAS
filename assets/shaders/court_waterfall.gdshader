shader_type spatial;
render_mode cull_disabled, blend_mix, depth_prepass_alpha;

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec2 k = vec2(127.1, 311.7);
	float a = fract(sin(dot(cell, k)) * 43758.5453);
	float b = fract(sin(dot(cell + vec2(1.0, 0.0), k)) * 43758.5453);
	float c = fract(sin(dot(cell + vec2(0.0, 1.0), k)) * 43758.5453);
	float d = fract(sin(dot(cell + vec2(1.0), k)) * 43758.5453);
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 flow = vec2(UV.x * 24.0, UV.y * 5.0 - TIME * 1.6);
	float broad = noise(flow + vec2(noise(flow * .32), 0.0));
	float fine = noise(flow * vec2(2.8, 1.7) + vec2(8.2));
	float density = smoothstep(.20, .76, broad * .68 + fine * .32);
	float edge_noise = noise(vec2(UV.y * 14.0 - TIME, 2.7)) * .055;
	float edge = smoothstep(edge_noise, .14, UV.x) * (1.0 - smoothstep(.86, 1.0 - edge_noise, UV.x));
	float foam = 1.0 - smoothstep(0.0, .08, UV.y);
	ALBEDO = mix(vec3(.18, .32, .37), vec3(.72, .81, .79), max(density, foam));
	ROUGHNESS = .64;
	SPECULAR = .14;
	ALPHA = edge * mix(.45, .92, max(density, foam));
}
