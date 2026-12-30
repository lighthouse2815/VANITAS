shader_type spatial;
render_mode cull_disabled, blend_mix, depth_prepass_alpha;
uniform bool fade_uv_edges = true;
uniform float opacity : hint_range(0.0, 1.0) = 0.97;
varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_position.xz;
	float ripple = sin(p.x * 2.3 + p.y * 1.9 - TIME * .7)
		* sin(p.y * 3.4 - p.x * .8 - TIME * .4);
	float broad = sin(p.x * .58 + sin(p.y * .7) + TIME * .2) * .5 + .5;
	float bank = fade_uv_edges ? smoothstep(.30, .49, abs(UV.x - .5)) : 0.0;
	float foam = smoothstep(.58, .94, ripple) * .13 + bank * .2;
	ALBEDO = mix(vec3(.09,.25,.27),vec3(.17,.35,.34),broad);
	ALBEDO = mix(ALBEDO,vec3(.55,.66,.59),foam);
	NORMAL_MAP = vec3(.5 + ripple * .035,.5 + broad * .025,1.0);
	ROUGHNESS = .3;
	SPECULAR = .35;
	ALPHA = opacity;
	if (fade_uv_edges) {
		ALPHA *= 1.0-smoothstep(.47,.5,abs(UV.x-.5));
	}
}
