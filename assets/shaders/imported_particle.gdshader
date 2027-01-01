shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never;

uniform sampler2D color_texture : source_color, filter_linear_mipmap;
uniform bool bird = false;
uniform bool alpha_from_red = false;
uniform bool billboard = false;
uniform bool alpha_from_rgb = false;
uniform float glow = 0.0;
uniform vec2 atlas = vec2(1.0);
varying float sprite_frame;

void vertex() {
	sprite_frame = INSTANCE_CUSTOM.z;
	if (bird) {
		// Retain the supplied bird silhouette while animating its wing span.
		VERTEX.y += sin(TIME * 7.0 + float(INSTANCE_ID) * 1.7) * max(abs(VERTEX.x) - 0.025, 0.0);
	}
	if (billboard) {
		mat4 scale = mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
			vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
			vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]) * scale;
	}
}

void fragment() {
	float frame = clamp(floor(sprite_frame * atlas.x * atlas.y), 0.0, atlas.x * atlas.y - 1.0);
	vec2 uv = (UV + vec2(mod(frame, atlas.x), floor(frame / atlas.x))) / atlas;
	vec4 ink = bird ? vec4(vec3(0.515), 1.0) : texture(color_texture, uv);
	ALBEDO = (alpha_from_red ? vec3(1.0) : ink.rgb) * COLOR.rgb;
	ALPHA = (alpha_from_red ? ink.r : ink.a) * COLOR.a;
	if (alpha_from_rgb) { ALPHA *= max(ink.r, max(ink.g, ink.b)); }
	EMISSION = ink.rgb * COLOR.rgb * glow;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
}
