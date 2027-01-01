shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
uniform vec3 tint : source_color;
uniform float strength;
void fragment() {
	vec2 p = UV - vec2(0.5);
	float r = length(p);
	float a = atan(p.y, p.x+0.00001);
	float cut = a * 2.228 + 0.13 * sin(57.0*r + a*3.0) + 0.04*sin(r*170.0);
	float d = abs(fract(cut)-0.5)*r;
	float cracks = 1.0-smoothstep(0.0004,0.0025,d);
	float pool = 1.0-smoothstep(0.16,0.49,r+0.026*sin(8.0*a+TIME));
	ALBEDO = mix(vec3(0.012,0.002,0.025),tint,cracks*(0.6+0.4*sin(34.0*r-TIME*2.5)));
	ALPHA = pool * strength * (0.48+0.52*cracks);
}
