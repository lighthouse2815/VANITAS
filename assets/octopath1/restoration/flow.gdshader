shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D ripples : repeat_enable, hint_normal;
uniform vec3 shallow : source_color = vec3(0.23,0.55,0.53);
uniform vec2 speed = vec2(0.03,0.016);
uniform bool waterfall = false;
varying vec3 pos;
void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}
void fragment() {
	vec2 uv = waterfall ? UV * vec2(3.,1.) : pos.xz * 0.21;
	vec2 a = texture(ripples, uv + TIME*speed).rg - 0.5;
	vec2 b = texture(ripples, uv*1.7 + TIME*speed.yx*vec2(-0.6,0.8)).rg - 0.5;
	vec3 n = normalize(vec3(a+b,1.));
	float rim = pow(1.0-clamp(abs(dot(NORMAL,VIEW)),0.,1.),3.);
	float foam = waterfall ? smoothstep(0.1,0.55,length(a+b)) : 0.;
	ALBEDO = mix(shallow,vec3(0.78,0.92,0.98),clamp(rim+foam,0.,1.));
	NORMAL_MAP = n*0.5+0.5;
	ROUGHNESS = 0.22;
	vec3 refracted = texture(screen, SCREEN_UV + n.xy * 0.009).rgb;
	EMISSION = refracted * (1.0 - rim) * (1.0 - foam) * 0.19;
	ALPHA = min(1.,0.76+rim*0.2+foam);
}
