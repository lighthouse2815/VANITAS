shader_type spatial;
render_mode depth_draw_never;

uniform float wetness;
uniform float rain;
uniform sampler2D patches : repeat_enable, filter_linear_mipmap;
varying vec3 world;
varying float upward;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	upward = (MODEL_NORMAL_MATRIX * NORMAL).y;
}

void fragment() {
	float basin = texture(patches, world.xz * 0.025).r;
	float water = smoothstep(0.68, 0.74, basin + wetness * 0.24) * smoothstep(0.9, 0.99, upward);
	if (water < 0.01) { discard; }
	vec2 cell = world.xz * 1.35;
	float seed = fract(sin(dot(floor(cell), vec2(17.3, 73.1))) * 4123.7);
	vec2 center = 0.32 + vec2(seed, fract(seed * 23.7)) * 0.36;
	float age = fract(TIME * (0.7 + seed) + seed * 19.0);
	float radius = length(fract(cell) - center);
	float ring = 1.0 - smoothstep(0.0, 0.035, abs(radius - age * 0.32));
	ring *= (1.0 - age) * rain;
	ALBEDO = vec3(0.09, 0.16, 0.22);
	EMISSION = vec3(0.41, 0.56, 0.68) * ring;
	ROUGHNESS = 0.09;
	SPECULAR = 0.92;
	ALPHA = water * wetness * (0.56 + 0.4 * ring);
}
