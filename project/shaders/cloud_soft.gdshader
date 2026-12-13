shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded;

// ============================================================================
// SKY STRIKE 3D — FAST VOLUMETRIC CUMULUS SHADER (War Thunder Sky)
// - 3-octave sculpted FBM (2.5x faster than 8-tap double FBM)
// - Warm sunlit tops, cool slate-blue bases, Henyey-Greenstein silver lining
// ============================================================================

uniform vec3 lit_color : source_color = vec3(0.99, 0.97, 0.93);
uniform vec3 shade_color : source_color = vec3(0.42, 0.51, 0.64);
uniform vec3 horizon_color : source_color = vec3(0.58, 0.72, 0.88);
uniform vec3 sun_dir = vec3(0.45, 0.62, -0.64);
uniform float base_alpha = 0.62;

varying vec3 v_wnorm;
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

float fbm3(vec2 p) {
	float v = vnoise(p) * 0.56;
	v += vnoise(p * 2.13 + vec2(7.3, -4.1)) * 0.30;
	v += vnoise(p * 4.41 + vec2(-3.8, 9.2)) * 0.14;
	return v;
}

float hg_phase(float cos_theta, float g) {
	float g2 = g * g;
	return (1.0 - g2) / (4.0 * 3.14159 * pow(max(0.05, 1.0 + g2 - 2.0 * g * cos_theta), 1.5));
}

void vertex() {
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wnorm = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	vec2 np = v_wpos.xz * 0.00155 + vec2(v_wpos.y * 0.0024 + TIME * 0.0045, -TIME * 0.0025);
	float density = fbm3(np);

	float core = smoothstep(0.42, 0.95, ndv);
	float billow_mask = smoothstep(0.32, 0.74, density + core * 0.38 - 0.10);
	float alpha_shape = core * core * billow_mask;

	float cam_d = length(CAMERA_POSITION_WORLD - v_wpos);
	float near_fade = smoothstep(140.0, 580.0, cam_d);
	float far_fade = 1.0 - smoothstep(13000.0, 26000.0, cam_d);
	float haze_t = smoothstep(4500.0, 22000.0, cam_d) * 0.58;

	vec3 wn = normalize(v_wnorm);
	vec3 sdir = normalize(sun_dir);
	float sun_dot = dot(wn, sdir) * 0.5 + 0.5;
	float vert_grad = smoothstep(-0.60, 0.72, wn.y + (density - 0.5) * 0.42);
	float lit_t = clamp(sun_dot * 0.46 + vert_grad * 0.54 + (density - 0.5) * 0.18, 0.0, 1.0);

	vec3 view_dir = normalize(v_wpos - CAMERA_POSITION_WORLD);
	float cos_t = dot(view_dir, sdir);
	float silver = clamp(hg_phase(cos_t, 0.70) * 0.28, 0.0, 0.62) * (1.0 - core * 0.48);

	vec3 col = mix(shade_color, lit_color, lit_t) + lit_color * silver;
	col = mix(col, horizon_color, haze_t);

	float a = clamp(alpha_shape * base_alpha * near_fade * far_fade, 0.0, 0.84);
	if (a < 0.008) {
		discard;
	}
	ALBEDO = col;
	ALPHA = a;
}
