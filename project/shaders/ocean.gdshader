shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Upgraded physically-oriented ocean shader (properly transforms world-space wave
// normals into Godot VIEW space — fixes the bank/roll reflection tilt bug!)

uniform vec3 deep_color : source_color = vec3(0.018, 0.095, 0.195);
uniform vec3 shallow_color : source_color = vec3(0.055, 0.255, 0.365);
uniform vec3 foam_color : source_color = vec3(0.82, 0.88, 0.92);
uniform vec3 sun_dir = vec3(0.45, 0.62, -0.64);
uniform vec3 sun_color : source_color = vec3(1.0, 0.93, 0.82);
uniform float wave_speed = 0.90;
uniform float wave_strength = 0.20;
uniform float metallic_val = 0.22;
uniform float roughness_val = 0.08;

varying vec3 v_wpos;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void vertex() {
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME * wave_speed;
	// Domain-warped wave coordinates eliminate periodic diagonal sine tiling from altitude!
	float w_macro = vnoise(v_wpos.xz * 0.0018 + vec2(t * 0.04, -t * 0.03));
	float w_mid = vnoise(v_wpos.xz * 0.0065 + vec2(-t * 0.08, t * 0.06));
	vec2 warp = vec2(w_macro - 0.5, w_mid - 0.5) * 3.4;
	vec2 p = v_wpos.xz * 0.011 + warp;
	float cam_d = length(CAMERA_POSITION_WORLD - v_wpos);
	float dist_atten = 1.0 - smoothstep(2200.0, 18000.0, cam_d) * 0.72;

	// Multi-directional organic wave slopes + rotated micro-noise ripples
	float s1 = sin(p.x * 1.45 + p.y * 0.65 + t * 1.15);
	float c1 = cos(p.x * 1.45 + p.y * 0.65 + t * 1.15);
	float c2 = cos(p.x * 3.20 - p.y * 2.55 - t * 1.75 + w_macro * 2.4);
	float c3 = cos(p.x * 6.90 + p.y * 5.80 + t * 2.40 - w_mid * 2.8);
	vec2 rp = mat2(vec2(0.82, -0.57), vec2(0.57, 0.82)) * v_wpos.xz;
	float n_hi = vnoise(v_wpos.xz * 0.072 + vec2(t * 0.65, -t * 0.45));
	float n_hi2 = vnoise(v_wpos.xz * 0.072 + vec2(0.22, 0.0) + vec2(t * 0.65, -t * 0.45));
	float n_hi3 = vnoise(v_wpos.xz * 0.072 + vec2(0.0, 0.22) + vec2(t * 0.65, -t * 0.45));
	float n_rot = vnoise(rp * 0.024 + vec2(-t * 0.32, t * 0.28));

	float dwdx = (c1 * 0.34 + c2 * 0.26 + c3 * 0.14 + (n_hi2 - n_hi) * 2.6 + (n_rot - 0.5) * 0.45) * wave_strength * dist_atten;
	float dwdz = (c1 * 0.18 - c2 * 0.22 + c3 * 0.16 + (n_hi3 - n_hi) * 2.6 - (w_mid - 0.5) * 0.45) * wave_strength * dist_atten;

	vec3 world_n = normalize(vec3(-dwdx, 1.0, -dwdz));
	// Proper world -> view space conversion for Godot spatial NORMAL!
	vec3 view_n = normalize(mat3(VIEW_MATRIX) * world_n);

	float ndv = clamp(dot(view_n, normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, 4.2);

	// Whitecap crests on windy swells
	float swell_crest = smoothstep(0.68, 0.94, (s1 * 0.45 + n_hi * 0.65)) * dist_atten;
	// Subtle broad coastal lightness north of southern deep ocean
	float coastal = smoothstep(6800.0, 1200.0, v_wpos.z) * 0.42;

	vec3 water_col = mix(deep_color, shallow_color, clamp(0.22 + coastal + fresnel * 0.68 + s1 * 0.08, 0.0, 1.0));
	water_col = mix(water_col, foam_color, swell_crest * 0.28);

	// Crisp sun-glint path over wave facets
	vec3 w_view = normalize(CAMERA_POSITION_WORLD - v_wpos);
	vec3 w_sun = normalize(sun_dir);
	vec3 half_v = normalize(w_view + w_sun);
	float glint = pow(max(dot(world_n, half_v), 0.0), 190.0) * 1.4;

	ALBEDO = water_col;
	NORMAL = view_n;
	METALLIC = metallic_val * (1.0 - swell_crest * 0.8);
	ROUGHNESS = clamp(roughness_val + swell_crest * 0.55 + (1.0 - dist_atten) * 0.12, 0.05, 0.75);
	SPECULAR = 0.88;
	EMISSION = sun_color * glint * (1.0 - swell_crest * 0.7);
}
