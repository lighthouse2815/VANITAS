shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;

void fragment() {
	vec2 grid = vec2(256.0, 26.0);
	vec2 puv = floor(UV * grid) / grid;
	vec2 point = puv * vec2(128.0, 13.0);
	float t_step = floor(TIME * 3.0) * 0.32;
	float w1 = sin(point.x * 1.1 + t_step + sin(point.y * 1.8));
	float w2 = sin(point.y * 2.2 - t_step * 0.8 + cos(point.x * 0.7));
	float wave = (w1 * 0.6 + w2 * 0.4) * 0.5 + 0.5;
	float band = floor(wave * 4.0) / 3.0;
	vec3 deep = vec3(0.032, 0.13, 0.185);
	vec3 mid = vec3(0.075, 0.245, 0.305);
	vec3 foam = vec3(0.22, 0.45, 0.48);
	ALBEDO = mix(deep, mix(mid, foam, smoothstep(0.65, 1.0, band)), band);
	vec2 cell = floor(UV * vec2(190.0, 22.0));
	float h = fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
	float twinkle = sin(TIME * 2.6 + h * 18.0);
	float sparkle = step(0.96, h) * step(0.78, twinkle);
	EMISSION = vec3(0.9, 0.82, 0.56) * sparkle * 0.48;
	ROUGHNESS = 0.48;
	SPECULAR = 0.16;
}
