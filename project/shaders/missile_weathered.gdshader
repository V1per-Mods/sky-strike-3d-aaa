shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// ============================================================================
// SKY STRIKE 3D 2.0 — REALISTIC WEATHERED MISSILE & ORDNANCE PBR SHADER
// - Unique per-missile patina via wear_seed: some rockets are nearly pristine,
//   others carry subtle hairline rust near bolted section rings, faint paint
//   scuffs, handling oil smudges, desert dust film & exhaust nozzle soot!
// - Authentic tactical ordnance bands (yellow HE warhead, brown rocket motor,
//   dark blue/red technical markings) + seeker dome (glossy IR eye / radome)
// ============================================================================

uniform int ord_kind = 0; // 0=IR AAM, 1=ARH AAM, 2=SAM, 3=KAB guided bomb, 4=FAB iron bomb
uniform vec3 body_color : source_color = vec3(0.86, 0.86, 0.84);
uniform vec3 nose_color : source_color = vec3(0.14, 0.16, 0.19);
uniform vec3 band1_color : source_color = vec3(0.88, 0.72, 0.14); // HE-frag yellow
uniform vec3 band2_color : source_color = vec3(0.46, 0.24, 0.12); // Rocket motor brown
uniform float body_roughness = 0.36;
uniform float body_metallic = 0.26;
uniform float nose_z_thresh = -0.58; // normalized along -Z forward
uniform float tail_z_thresh = 0.52;
uniform float rust_scale = 1.0;

instance uniform float wear_seed = 0.37;

varying vec3 v_lpos;
varying vec3 v_lnorm;
varying float v_seed;

float h21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x),
	           mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float v = vn(p) * 0.56;
	v += vn(p * 2.23 + vec2(4.1, -2.7)) * 0.29;
	v += vn(p * 4.51 - vec2(2.3, 6.1)) * 0.15;
	return v;
}

void vertex() {
	v_lpos = VERTEX;
	v_lnorm = normalize(NORMAL);
	// Combine explicit instance seed with subtle spawn position variation so twin-rack rockets differ!
	v_seed = fract(wear_seed + h21(floor(MODEL_MATRIX[3].xz * 0.7)) * 0.43);
}

void fragment() {
	vec3 lp = v_lpos;
	vec3 ln = normalize(v_lnorm);
	if (!FRONT_FACING) ln = -ln;

	float ang = atan(ln.y, ln.x);
	float z = lp.z;
	vec2 suv = vec2(ang * 1.45 + v_seed * 19.3, z * 2.2 + v_seed * 11.7);

	// Section panel joint rings & bolt heads along cylindrical casing
	float ring_line = smoothstep(0.032, 0.008, abs(fract(z * 1.15 + 0.25) - 0.5));
	float rivet_ang = smoothstep(0.08, 0.02, abs(fract(ang * 2.546) - 0.5));
	float rivet_z = smoothstep(0.045, 0.012, abs(fract(z * 1.15 + 0.29) - 0.5));
	float rivet = rivet_ang * rivet_z;

	vec3 col = body_color;
	float rgh = body_roughness;
	float met = body_metallic;
	float cc = 0.08;

	// Subtle factory batch paint variation & micro-brush grain
	float micro_g = fbm(suv * 3.8);
	col *= (0.91 + micro_g * 0.14) * mix(vec3(0.97, 0.96, 0.94), vec3(1.02, 1.01, 0.99), v_seed);

	// Authentic ordnance color bands (warhead HE yellow + solid motor brown + control ring)
	float b1 = smoothstep(0.085, 0.025, abs(z - (nose_z_thresh + 0.36)));
	float b2 = smoothstep(0.075, 0.022, abs(z - (nose_z_thresh + 0.88)));
	col = mix(col, band1_color, b1 * 0.92);
	col = mix(col, band2_color, b2 * 0.90);

	// Subtle real-world storage wear! (~40% nearly pristine, ~60% carry faint tiny rust specks & chips!)
	float wear_amt = smoothstep(0.28, 0.92, v_seed) * rust_scale;
	float rust_n = fbm(suv * 4.6 + vec2(3.7, -8.2));
	float rust_speck = smoothstep(0.73 - wear_amt * 0.14, 0.86 - wear_amt * 0.10, rust_n);
	// Micro-rust concentrates naturally right along bolted casing seams & rear clamps (barely noticeable!)
	float seam_rust = (ring_line * 0.85 + rivet * 1.15) * smoothstep(0.46, 0.78, vn(suv * 6.5));
	float rust_m = clamp((rust_speck * 0.58 + seam_rust * 0.65) * (0.28 + wear_amt * 0.78), 0.0, 0.56);
	vec3 rust_col = mix(vec3(0.32, 0.14, 0.06), vec3(0.46, 0.21, 0.08), vn(suv * 12.0));
	col = mix(col, rust_col, rust_m);
	rgh = mix(rgh, 0.92, rust_m * 0.9);
	met = mix(met, 0.08, rust_m * 0.8);

	// Tiny bare-metal paint chips & dark oil handling smudges around clamping lugs
	float chip_n = vn(suv * 14.5 + vec2(9.1, 2.3));
	float chip_m = smoothstep(0.88 - wear_amt * 0.06, 0.95, chip_n) * (ring_line * 0.7 + 0.35);
	col = mix(col, vec3(0.58, 0.60, 0.63), chip_m * 0.55);
	met = mix(met, 0.86, chip_m * 0.7);
	rgh = mix(rgh, 0.26, chip_m * 0.7);

	float grime = smoothstep(0.55, 0.86, fbm(suv * 1.9 - vec2(2.1, 5.4))) * (0.09 + wear_amt * 0.11);
	col *= (1.0 - grime - ring_line * 0.22 - rivet * 0.18);

	// Light blown desert sand dust film settling on lower/crevice surfaces
	float sand_f = smoothstep(0.35, -0.55, ln.y) * (0.08 + 0.12 * micro_g);
	col = mix(col, vec3(0.74, 0.62, 0.44), sand_f);
	rgh = mix(rgh, 0.86, sand_f * 0.7);

	// Seeker nose dome: glossy sapphire/dark IR eye (ord_kind==0) or dielectric composite radome
	float is_nose = smoothstep(nose_z_thresh + 0.14, nose_z_thresh - 0.12, z);
	if (is_nose > 0.01) {
		if (ord_kind == 0) {
			float fres = pow(1.0 - max(dot(normalize(NORMAL), normalize(VIEW)), 0.0), 2.8);
			vec3 ir_eye = mix(vec3(0.05, 0.06, 0.08), vec3(0.28, 0.46, 0.56), fres);
			col = mix(col, ir_eye, is_nose);
			rgh = mix(rgh, 0.04, is_nose);
			met = mix(met, 0.65, is_nose);
			cc = mix(cc, 1.0, is_nose);
		} else {
			col = mix(col, nose_color * (0.94 + 0.08 * micro_g), is_nose);
			rgh = mix(rgh, 0.42, is_nose);
			met = mix(met, 0.08, is_nose);
		}
	}

	// Rear dark gunmetal exhaust nozzle ring + control fin wear & subtle scorch
	float is_tail = smoothstep(tail_z_thresh, tail_z_thresh + 0.36, z);
	col = mix(col, vec3(0.16, 0.16, 0.17) * (0.85 + 0.22 * micro_g), is_tail * 0.86);
	met = mix(met, 0.78, is_tail * 0.75);
	rgh = mix(rgh, 0.48, is_tail * 0.6);

	ALBEDO = clamp(col, vec3(0.02), vec3(0.95));
	METALLIC = clamp(met, 0.0, 1.0);
	ROUGHNESS = clamp(rgh + clamp(length(fwidth(NORMAL)) * 0.16, 0.0, 0.18), 0.04, 0.96);
	SPECULAR = 0.52;
	CLEARCOAT = clamp(cc * (1.0 - rust_m), 0.0, 1.0);
	CLEARCOAT_ROUGHNESS = 0.06;
}
