shader_type canvas_item;
render_mode unshaded;

uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
uniform float flash = 0.0;
uniform float grey = 0.0;
uniform float pressure = 0.0;
uniform float fracture = 0.0;
uniform vec2 focus = vec2(0.5);
uniform vec3 tint : source_color = vec3(0.55, 0.16, 0.85);

void fragment() {
	vec2 d = SCREEN_UV - focus;
	vec2 p = d * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	float r = length(p);
	float a = atan(p.y, p.x + 0.00001);
	float sector = floor(a * 2.54648);
	float band = r * 9.0 + fract(sin(sector * 75.2) * 314.3);
	float kink = abs(fract(band) - 0.5) - 0.25;
	float vein = fract(a * 2.54648 + kink * 0.32 + sin(sector * 15.3) * 0.19);
	float split = fracture * smoothstep(0.06, 0.35, r) * (vein - 0.5);
	vec2 uv = SCREEN_UV + d * (split * 0.17 + flash * 0.035 * sin(r * 26.0 - TIME * 7.0));
	vec2 shift = d * (flash * 0.021 + pressure * 0.003);
	vec3 c = texture(scene, uv).rgb;
	c.r = texture(scene, uv + shift).r;
	c.b = texture(scene, uv - shift).b;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(c, vec3(l), grey);
	c = mix(c, smoothstep(0.1, 0.75, c) + tint * 0.2, flash);
	float edge = smoothstep(0.27, 0.7, length(SCREEN_UV - 0.5));
	c = mix(c, tint * (0.25 + l), edge * pressure * 0.6);
	float crack = 1.0 - smoothstep(0.002, 0.009, abs(vein - 0.5) * r);
	float branch = abs(fract(band + abs(vein - 0.5) * 0.85) - 0.5);
	crack += (1.0 - smoothstep(0.002, 0.014, branch)) * (1.0 - smoothstep(0.08, 0.38, abs(vein - 0.5)));
	c += crack * fracture * smoothstep(0.025, 0.1, r) * (tint + 0.45);
	COLOR = vec4(c, 1.0);
}
