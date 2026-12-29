shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grass_tex : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D dirt_tex : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D cliff_tex : source_color, repeat_enable, filter_linear_mipmap;
varying vec3 world_position;
varying vec3 world_normal;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 n = normalize(world_normal);
	vec3 w = pow(abs(n), vec3(6.0));
	w /= max(w.x + w.y + w.z, .001);
	vec3 stone = texture(cliff_tex, world_position.zy * .16).rgb * w.x
		+ texture(cliff_tex, world_position.xz * .16).rgb * w.y
		+ texture(cliff_tex, world_position.xy * .16).rgb * w.z;
	vec3 meadow = texture(grass_tex, world_position.xz * .24).rgb * vec3(.9, .99, .88);
	vec3 earth = texture(dirt_tex, world_position.xz * .27).rgb;
	vec3 dirt = mix(vec3(dot(earth,vec3(.299,.587,.114))), earth, .28) * vec3(.94,.96,.92);
	float path_mask = COLOR.r;
	float rock_mask = smoothstep(.12, .48, 1.0 - abs(n.y));
	rock_mask = max(rock_mask, smoothstep(35.0, 60.0, world_position.y) * .65);
	ALBEDO = mix(mix(meadow, dirt, path_mask), stone * vec3(.82, .87, .9), rock_mask);
	ROUGHNESS = .94;
	SPECULAR = .06;
}
