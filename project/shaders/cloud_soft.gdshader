shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded;

// ============================================================================
// SKY STRIKE 3D 2.0 — VOLUMETRIC-STYLE ATMOSPHERIC CUMULUS SHADER
// - Soft multi-octave FBM sculpting with steep Fresnel edge feathering
//   (eliminates concentric oval "stacked sphere / UFO halo" rings!)
// - Henyey-Greenstein silver-lining forward scattering near the sun
// - Aerial perspective horizon haze fade (melts seamlessly into the 4K HDRI sky!)
// ============================================================================

uniform vec3 lit_color : source_color = vec3(0.95, 0.96, 0.98);
uniform vec3 shade_color : source_color = vec3(0.46, 0.54, 0.64);
uniform vec3 horizon_color : source_color = vec3(0.58, 0.72, 0.88);
uniform vec3 sun_dir = vec3(0.45, 0.62, -0.64);
uniform float base_alpha = 0.56;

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
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0); // C2 quintic smoothstep
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

float fbm(vec2 p) {
	float v = vnoise(p) * 0.52;
	v += vnoise(p * 2.07 + vec2(7.3, -4.1)) * 0.28;
	v += vnoise(p * 4.21 + vec2(-3.8, 9.2)) * 0.14;
	v += vnoise(p * 8.13 + vec2(11.4, 2.7)) * 0.06;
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
	vec3 n_v = normalize(NORMAL);
	vec3 v_v = normalize(VIEW);
	float ndv = clamp(dot(n_v, v_v), 0.0, 1.0);

	// Smooth 3D-drifting multi-octave cloud billow density
	vec2 np = v_wpos.xz * 0.00145 + vec2(v_wpos.y * 0.0022 + TIME * 0.0055, -TIME * 0.0032);
	float n_macro = fbm(np);
	float n_detail = fbm(np * 2.6 + vec2(n_macro * 1.4, -n_macro * 1.1));
	float density = n_macro * 0.62 + n_detail * 0.38;

	// Center-weighted smooth Gaussian-like fade — ZERO thin curved rim lines against the 4K HDRI sky!
	float core = smoothstep(0.46, 0.96, ndv);
	float billow_mask = smoothstep(0.36, 0.78, density + core * 0.36 - 0.12);
	float alpha_shape = core * core * core * billow_mask;

	// Smooth fly-through fade and seamless atmospheric horizon dissolve
	float cam_d = length(CAMERA_POSITION_WORLD - v_wpos);
	float near_fade = smoothstep(180.0, 680.0, cam_d);
	float far_fade = 1.0 - smoothstep(11500.0, 24000.0, cam_d);
	float haze_t = smoothstep(4500.0, 21000.0, cam_d) * 0.62;

	// Realistic Beer-powder volumetric shading: warm sunlit tops, deep cool undersides
	vec3 wn = normalize(v_wnorm);
	vec3 sdir = normalize(sun_dir);
	float sun_dot = dot(wn, sdir) * 0.5 + 0.5;
	float vert_grad = smoothstep(-0.65, 0.72, wn.y + (n_detail - 0.5) * 0.35);
	float lit_t = clamp(sun_dot * 0.50 + vert_grad * 0.50 + (n_detail - 0.5) * 0.14, 0.0, 1.0);

	// Henyey-Greenstein silver lining when looking near the sun
	vec3 view_dir = normalize(v_wpos - CAMERA_POSITION_WORLD);
	float cos_t = dot(view_dir, sdir);
	float silver = clamp(hg_phase(cos_t, 0.68) * 0.24, 0.0, 0.52) * (1.0 - core * 0.55);

	vec3 col = mix(shade_color, lit_color, lit_t) + lit_color * silver;
	col = mix(col, horizon_color, haze_t);

	float a = clamp(alpha_shape * base_alpha * near_fade * far_fade, 0.0, 0.78);
	if (a < 0.008) {
		discard;
	}
	ALBEDO = col;
	ALPHA = a;
}
