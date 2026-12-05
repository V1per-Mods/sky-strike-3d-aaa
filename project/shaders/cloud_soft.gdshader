shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded;

// Soft volumetric-look cumulus cloud shader: Fresnel edge feathering eliminates
// hard sphere intersections, with warm sun-lit tops and cool shaded undersides.

uniform vec3 lit_color : source_color = vec3(0.95, 0.96, 0.98);
uniform vec3 shade_color : source_color = vec3(0.56, 0.64, 0.74);
uniform vec3 sun_dir = vec3(0.45, 0.62, -0.64);
uniform float base_alpha = 0.62;

varying vec3 v_wnorm;
varying vec3 v_wpos;
varying vec3 v_lpos;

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
	v_lpos = VERTEX;
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wnorm = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	// Soft billowing noise perturbation
	vec2 np = v_wpos.xz * 0.0028 + vec2(v_wpos.y * 0.0032, TIME * 0.012);
	float billow = vnoise(np) * 0.65 + vnoise(np * 2.3 + 4.1) * 0.35;

	// Feather silhouettes completely so clouds never look like solid balls!
	float edge = pow(ndv, 1.75) * smoothstep(0.18, 0.78, billow + ndv * 0.42);

	// Fade gracefully when flying right through or far toward horizon
	float cam_d = length(CAMERA_POSITION_WORLD - v_wpos);
	float near_fade = smoothstep(140.0, 480.0, cam_d);
	float far_fade = 1.0 - smoothstep(14500.0, 26000.0, cam_d);

	// Directional sunlight + vertical top-to-bottom scattering
	vec3 wn = normalize(v_wnorm);
	float sun_l = dot(wn, normalize(sun_dir)) * 0.5 + 0.5;
	float top_l = clamp(wn.y * 0.55 + 0.48, 0.0, 1.0);
	float shade_t = clamp(sun_l * 0.58 + top_l * 0.42 + (billow - 0.5) * 0.16, 0.0, 1.0);

	// Silver-lining forward scatter when looking near the sun
	vec3 view_dir = normalize(v_wpos - CAMERA_POSITION_WORLD);
	float fwd_scat = pow(max(dot(view_dir, normalize(sun_dir)), 0.0), 6.0) * (1.0 - ndv * 0.65);

	vec3 col = mix(shade_color, lit_color, shade_t) + lit_color * (fwd_scat * 0.30);
	ALBEDO = col;
	ALPHA = clamp(edge * base_alpha * near_fade * far_fade, 0.0, 0.86);
}
