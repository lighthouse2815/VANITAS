shader_type sky;

uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform vec3 horizon : source_color;
uniform float cover;

void sky() {
	vec2 uv = EYEDIR.xz / max(0.08, EYEDIR.y + 0.16);
	uv = uv * 0.23 + vec2(TIME * 0.004, 0.0);
	float cloud = texture(clouds, uv).r;
	float mask = smoothstep(0.52 - cover * 0.35, 0.74 - cover * 0.22, cloud);
	vec3 tint = mix(vec3(1.32), vec3(0.53, 0.6, 0.68), cover);
	COLOR = horizon * mix(vec3(1.0), tint, mask);
}
