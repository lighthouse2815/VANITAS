shader_type spatial;
render_mode cull_disabled, blend_mix, depth_prepass_alpha;

uniform sampler2D ripple_tex : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D caustic_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D foam_tex : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D sky_reflection : source_color, repeat_enable, filter_linear_mipmap;
uniform bool fade_uv_edges = true;
uniform bool world_uv = false;
uniform float daylight : hint_range(0.0, 1.0) = 1.0;
uniform float opacity : hint_range(0.0, 1.0) = 0.97;
uniform float spatial_variation : hint_range(0.0, 1.0) = 0.0;
uniform float caustic_strength : hint_range(0.0, 1.0) = 0.4;
uniform float flow_speed : hint_range(0.0, 2.0) = 1.0;
varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = world_uv ? world_position.xz * 0.12 : UV;
	// Imported Blender UV.y decreases downstream; positive scroll follows the river.
	vec2 flow = uv * vec2(2.4, 4.0) + vec2(TIME * 0.013, TIME * 0.23) * flow_speed;
	vec3 a = texture(ripple_tex, flow).rgb * 2.0 - 1.0;
	vec3 b = texture(ripple_tex, uv * vec2(3.7, 5.3) + vec2(-TIME * 0.019, TIME * 0.17)).rgb * 2.0 - 1.0;
	vec2 wave = (a.xy + b.xy) * 0.13;
	NORMAL_MAP = vec3(wave * 0.5 + 0.5, sqrt(max(0.01, 1.0 - dot(wave, wave))) * 0.5 + 0.5);
	float cells = texture(caustic_tex, world_position.xz * 0.38 + wave * 0.18 + vec2(TIME * 0.025, TIME * 0.017)).r;
	float bank = fade_uv_edges ? smoothstep(0.32, 0.49, abs(UV.x - 0.5)) : 0.0;
	float bubbles = texture(foam_tex, flow * vec2(0.4, 0.12)).r;
	float foam = bank * smoothstep(0.65, 0.92, bubbles) * 0.35;
	vec3 deep = vec3(0.035, 0.17, 0.19);
	vec3 shallow = vec3(0.09, 0.35, 0.32);
	ALBEDO = mix(deep, shallow, 0.18 + bank * 0.48 + cells * 0.20);
	// Broad patches stay in world space across adjoining imported water planes.
	float patch = texture(foam_tex, world_position.xz * 0.018 + wave * 0.03).r;
	float drift = texture(caustic_tex, world_position.xz * 0.047 + vec2(TIME * 0.003, 0.0)).g;
	vec3 varied = mix(deep * 0.65, shallow * 0.85, smoothstep(0.12, 0.88, patch * 0.7 + drift * 0.3));
	ALBEDO = mix(ALBEDO, varied, spatial_variation);
	ALBEDO = mix(ALBEDO, vec3(0.48, 0.64, 0.58), foam);
	// Authored reflection atlas supplies sky color; this is not scene geometry SSR.
	vec3 view_world = normalize(CAMERA_POSITION_WORLD - world_position);
	vec3 water_normal = normalize(vec3(wave.x, 1.0, wave.y));
	vec3 reflected = reflect(-view_world, water_normal);
	vec2 reflect_uv = vec2(reflected.x * 0.35 + 0.5 + wave.x * 0.04, clamp(0.52 - reflected.y * 0.35, 0.08, 0.95));
	vec3 sky = texture(sky_reflection, reflect_uv).rgb;
	float fresnel = pow(1.0 - max(0.0, dot(view_world, water_normal)), 3.0);
	EMISSION = sky * (0.025 + fresnel * 0.18) * mix(0.10, 1.0, daylight);
	EMISSION += vec3(0.45, 0.54, 0.40) * smoothstep(0.40, 0.85, cells) * daylight * caustic_strength;
	ROUGHNESS = mix(mix(0.38, 0.28, daylight), 0.48, foam);
	SPECULAR = mix(0.22, 0.48, daylight);
	ALPHA = opacity;
	if (fade_uv_edges) {
		ALPHA *= 1.0 - smoothstep(0.475, 0.5, abs(UV.x - 0.5));
	}
}
