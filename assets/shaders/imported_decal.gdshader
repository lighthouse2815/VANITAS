shader_type spatial;
render_mode blend_mix, cull_front, depth_draw_never, depth_test_disabled;

uniform sampler2D decal_texture : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
uniform float daylight = 1.0;
uniform int phase = 0;
uniform bool shadow = false;
uniform bool shadow_map = false;
varying mat4 inverse_model;
varying vec3 projection_axis;

void vertex() {
	inverse_model = inverse(MODEL_MATRIX);
	projection_axis = normalize((MODEL_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
}

void fragment() {
	float depth = texture(depth_texture, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(SCREEN_UV, depth) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, depth);
#endif
	vec4 surface = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	surface /= surface.w;
	vec4 world = INV_VIEW_MATRIX * surface;
	vec3 local = (inverse_model * world).xyz;
	vec3 normal = normalize(cross(dFdx(surface.xyz), dFdy(surface.xyz)));
	if (dot(normal, -surface.xyz) < 0.0) { normal = -normal; }
	vec3 world_normal = normalize((INV_VIEW_MATRIX * vec4(normal, 0.0)).xyz);
	float facing = abs(dot(world_normal, projection_axis));
	if (any(greaterThan(abs(local), vec3(1.0))) || facing < 0.2) { discard; }
	vec2 uv = vec2(local.z * 0.5 + 0.5, 0.5 - local.y * 0.5);
	vec4 ink = shadow ? vec4(vec3(0.0), (1.0 - smoothstep(0.2, 0.5, length(uv - 0.5))) * 0.3) : texture(decal_texture, uv);
	if (shadow_map) { ink = vec4(vec3(0.0), (1.0 - ink.r) * 0.6); }
	float visibility = phase == 0 ? 1.0 : (phase > 0 ? daylight : 1.0 - daylight);
	ALBEDO = ink.rgb;
	ALPHA = ink.a * visibility * smoothstep(0.2, 0.45, facing);
	NORMAL = normal;
	LIGHT_VERTEX = surface.xyz;
	ROUGHNESS = 0.85;
	SPECULAR = 0.1;
}
