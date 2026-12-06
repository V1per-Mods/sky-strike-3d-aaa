shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded;

// ============================================================================
// Volumetric Multi-Octave Turbulent Smoke, Sand-Dust Plumes & HDR Fireballs
// - True domain-warped 3D noise wisps dissolve ALL round sphere silhouettes!
// - Sunlit warm golden rim scattering vs dusty cool-ochre underside shading
// ============================================================================

uniform vec4 puff_color : source_color = vec4(0.92, 0.95, 0.99, 0.36);
uniform float softness = 2.5;
uniform float sun_shade = 0.28;
uniform float emit_mul = 1.0;       // >1.0 for blazing HDR fireballs & rocket ignition flashes!
uniform float turb_strength = 0.52; // strong billow breakup for desert sand plumes!
uniform vec3 sun_dir = vec3(0.51, 0.56, 0.65);

varying vec3 v_wnorm;
varying vec3 v_wpos;
varying vec3 v_lpos;

float h31(vec3 p) {
	p = fract(p * vec3(127.1, 311.7, 74.7));
	p += dot(p, p.yzx + 19.19);
	return fract((p.x + p.y) * p.z);
}

float n3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(h31(i), h31(i + vec3(1,0,0)), f.x), mix(h31(i + vec3(0,1,0)), h31(i + vec3(1,1,0)), f.x), f.y);
	float b = mix(mix(h31(i + vec3(0,0,1)), h31(i + vec3(1,0,1)), f.x), mix(h31(i + vec3(0,1,1)), h31(i + vec3(1,1,1)), f.x), f.y);
	return mix(a, b, f.z);
}

float fbm3(vec3 p) {
	float v = n3(p) * 0.56;
	v += n3(p * 2.13 + vec3(3.1, -1.7, 2.4)) * 0.29;
	v += n3(p * 4.35 - vec3(1.9, 4.2, -3.1)) * 0.15;
	return v;
}

void vertex() {
	v_lpos = VERTEX;
	// Subtle organic puff vertex displacement so overlapping sand clouds billow like real volumetric puffs!
	vec3 wp0 = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float disp = (n3(wp0 * 0.14 + vec3(-TIME * 0.55, TIME * 0.22, 0.0)) - 0.5) * 0.34;
	vec3 v_off = VERTEX + NORMAL * disp;
	v_wpos = (MODEL_MATRIX * vec4(v_off, 1.0)).xyz;
	v_wnorm = normalize(mat3(MODEL_MATRIX) * NORMAL);
	VERTEX = v_off;
}

void fragment() {
	vec3 wn = normalize(v_wnorm);
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);

	// 3-octave drifting 3D billowing turbulence (dissolves smooth sphere edges into feathery sand/smoke curls!)
	vec3 np = v_wpos * 0.145 + vec3(-TIME * 0.62, -TIME * 0.18, -TIME * 0.22);
	float bn = fbm3(np);
	float detail_n = n3(v_wpos * 0.42 + vec3(bn * 1.9, -TIME * 0.4, bn * 1.3));
	float billow = mix(1.0, smoothstep(0.18, 0.84, bn * 0.68 + detail_n * 0.32) * 1.48, turb_strength);

	// Directional sunlight + warm translucent silver/gold lining on sunlit dust rims!
	vec3 sdir = normalize(sun_dir);
	float ndl = clamp(dot(wn, sdir) * 0.5 + 0.5, 0.0, 1.0);
	float self_sh = clamp(0.45 + bn * 0.62, 0.30, 1.18);
	float shade = mix(1.0 - sun_shade * 1.15, 1.0 + sun_shade * 0.52, ndl * self_sh);
	float rim_scat = pow(1.0 - ndv, 2.2) * ndl * (0.28 * turb_strength);

	float edge = pow(ndv, softness) * billow;
	// Soft alpha erosion along perimeter so clouds separate into organic curls!
	float alpha_curl = smoothstep(0.06, 0.68, edge) * pow(ndv, max(0.85, softness * 0.62));

	vec3 shadow_tint = puff_color.rgb * vec3(0.82, 0.78, 0.74);
	vec3 lit_tint = puff_color.rgb * vec3(1.12, 1.07, 0.96);
	vec3 col = mix(shadow_tint, lit_tint, clamp(ndl * 0.72 + bn * 0.34, 0.0, 1.0)) * shade;
	col += vec3(1.0, 0.90, 0.68) * rim_scat;

	if (emit_mul > 1.2) {
		float core = pow(ndv, 1.55) * clamp(0.65 + bn * 0.65, 0.25, 1.35);
		vec3 rim_c = vec3(0.16, 0.055, 0.02);
		vec3 hot_c = mix(puff_color.rgb, vec3(1.0, 0.95, 0.76), clamp(core * 0.78, 0.0, 1.0));
		col = mix(rim_c, hot_c * emit_mul, smoothstep(0.10, 0.76, ndv * billow));
		alpha_curl = clamp(pow(ndv, softness * 0.85) * billow, 0.0, 1.0);
	}

	ALBEDO = col;
	ALPHA = clamp(alpha_curl * puff_color.a, 0.0, 0.94);
}
