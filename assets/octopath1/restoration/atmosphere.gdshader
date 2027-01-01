shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled;
uniform sampler2D noise_map : repeat_enable;
uniform sampler2D mask_map : repeat_disable;
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 tint;
uniform float opacity;
uniform float fade;
uniform float softness;
uniform float drift;
uniform float phase;
uniform float tiling;
uniform bool beam;
uniform vec2 beam_size;
varying vec2 world_uv;

void vertex() {
	if (beam) {
		VERTEX.xy *= beam_size;
	}
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_uv = (world.xy + vec2(world.z, 0.0)) / max(tiling, 0.01);
}

void fragment() {
	float depth = texture(depth_map, SCREEN_UV).x;
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, mix(CLIP_SPACE_FAR, 1.0, depth));
	vec4 scene = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	float separation = VERTEX.z - scene.z / scene.w;
	float edge = smoothstep(0.0, max(softness, 0.01), separation);
	float distance_fade = smoothstep(0.0, max(0.01, fade), length(VERTEX));
	vec2 offset = vec2(TIME * drift + phase, 0.0);
	float noise = texture(noise_map, world_uv + offset).r;
	float mask = beam ? texture(mask_map, UV).r : smoothstep(0.0, 0.22, min(min(UV.x, UV.y), min(1.0-UV.x, 1.0-UV.y)));
	ALBEDO = tint;
	ALPHA = clamp(noise * mask * opacity * edge * distance_fade, 0.0, 1.0);
}
