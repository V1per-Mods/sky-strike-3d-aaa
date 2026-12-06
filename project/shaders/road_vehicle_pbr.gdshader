shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

// High-Detail Triplanar PBR Shader for Live Desert Highway Traffic (4 MultiMesh draw calls total!)
// vehicle_type: 0 = KamAZ-55111 (+Z fwd), 1 = Stryker 8x8 (-Z fwd), 2 = HMMWV (-Z fwd), 3 = Pickup (-Z fwd)
// Uses MultiMesh per-instance COLOR.rgb for rich authentic desert paint variety with ZERO extra draw calls!

uniform int vehicle_type = 0;
uniform sampler2D armor_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D armor_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D armor_wear : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tarp_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tarp_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tire_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 v_lp;
varying vec3 v_ln;
varying vec3 v_inst_col;
varying float v_inst_seed;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

vec3 tri_sample(sampler2D tex, vec3 p, vec3 n, float sc) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= max(0.0001, w.x + w.y + w.z);
	vec3 sx = texture(tex, p.zy * sc).rgb;
	vec3 sy = texture(tex, p.xz * sc).rgb;
	vec3 sz = texture(tex, p.xy * sc).rgb;
	return sx * w.x + sy * w.y + sz * w.z;
}

float box_mask(vec3 p, vec3 mn, vec3 mx, float feather) {
	vec3 a = smoothstep(mn - feather, mn + feather, p);
	vec3 b = smoothstep(mx + feather, mx - feather, p);
	return a.x * a.y * a.z * b.x * b.y * b.z;
}

// Compute tire mask & rim mask for a single axle at z = az, center height cy, outer radius r_out
vec2 wheel_eval(vec3 p, float az, float cy, float r_out, float x_in, float x_rim) {
	float ax = abs(p.x);
	float r = length(vec2(p.z - az, p.y - cy));
	float tire_m = smoothstep(r_out + 0.03, r_out - 0.03, r) * smoothstep(x_in - 0.04, x_in + 0.04, ax);
	float rim_m = smoothstep(r_out * 0.52 + 0.02, r_out * 0.52 - 0.02, r) * smoothstep(x_rim - 0.05, x_rim + 0.03, ax);
	return vec2(tire_m, rim_m);
}

void vertex() {
	v_lp = VERTEX;
	v_ln = normalize(NORMAL);
	v_inst_col = COLOR.rgb;
	v_inst_seed = fract(dot(COLOR.rgb, vec3(17.3, 31.7, 53.1)));
}

void fragment() {
	vec3 p = v_lp;
	vec3 n = normalize(v_ln);
	vec3 base_tint = clamp(v_inst_col, vec3(0.18), vec3(0.95));
	float ax = abs(p.x);

	// Triplanar PBR detail textures (zero UV stretching even on non-UV .obj meshes!)
	vec3 arm_a = tri_sample(armor_alb, p, n, 0.42);
	vec3 arm_n = tri_sample(armor_nor, p, n, 0.42);
	vec3 arm_w = tri_sample(armor_wear, p, n, 0.36);

	float detail_luma = clamp(dot(arm_a, vec3(0.333)) * 1.18, 0.62, 1.24);
	float wear_m = smoothstep(0.55, 0.88, arm_w.r) * 0.42;
	float grime_n = vnoise(p.xz * 1.8 + v_inst_seed * 19.0) * 0.55 + vnoise(p.xy * 4.5 + p.z * 1.4) * 0.45;

	// Subtle desert blotch camouflage modulation on military hulls (types 0, 1, 2)
	vec3 camo_dark = base_tint * vec3(0.68, 0.64, 0.56);
	vec3 camo_light = min(vec3(0.92), base_tint * vec3(1.14, 1.10, 1.02));
	float camo_p = vnoise(p.xz * 0.55 + p.y * 0.45 + v_inst_seed * 11.0);
	float camo_m = smoothstep(0.54, 0.64, camo_p);

	vec3 col = base_tint * detail_luma * mix(0.88, 1.06, grime_n);
	float rgh = clamp(0.62 + (arm_w.g - 0.5) * 0.28 + grime_n * 0.12, 0.36, 0.92);
	float met = mix(0.24, 0.62, wear_m);
	float cc = 0.0;
	float cc_rgh = 0.15;
	vec3 em = vec3(0.0);
	vec3 nmap = arm_n;
	float ndepth = 0.48;
	float is_glass = 0.0;
	float is_tire = 0.0;

	vec3 glass_col = vec3(0.04, 0.075, 0.10);
	vec3 rubber_col = vec3(0.065, 0.064, 0.062);
	vec3 steel_dark = vec3(0.14, 0.145, 0.155);
	vec3 dust_col = vec3(0.68, 0.58, 0.43);
	vec3 head_em = vec3(1.0, 0.90, 0.68) * 3.4;
	vec3 tail_em = vec3(0.98, 0.11, 0.07) * 2.8;
	vec3 amber_em = vec3(1.0, 0.58, 0.08) * 2.4;

	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fres = 0.08 + 0.92 * pow(1.0 - ndv, 3.8);

	if (vehicle_type == 0) {
		// ================= KamAZ-55111 HEAVY CARGO TRUCK (+Z FRONT) =================
		// Slightly richer military khaki / desert tan cab tint with subtle weathering
		vec3 cab_base = mix(base_tint * vec3(0.82, 0.84, 0.72), camo_dark, camo_m * 0.28);
		col = cab_base * detail_luma;
		rgh = 0.56 + grime_n * 0.16;
		met = 0.28;
		cc = 0.14; cc_rgh = 0.32;

		// Lower steel frame, axles, spare & underbody
		float frame_m = smoothstep(1.18, 1.02, p.y);
		col = mix(col, steel_dark * (0.85 + 0.3 * grime_n), frame_m * 0.88);
		met = mix(met, 0.58, frame_m);
		rgh = mix(rgh, 0.62, frame_m);

		// Tall ribbed military canvas/van cargo body (z < 0.62, y > 1.16)
		float cargo_m = smoothstep(0.72, 0.42, p.z) * smoothstep(1.10, 1.24, p.y);
		if (cargo_m > 0.01) {
			vec3 t_a = tri_sample(tarp_alb, p, n, 0.38);
			vec3 t_n = tri_sample(tarp_nor, p, n, 0.38);
			// Distinct olive-khaki or weathered sand canvas tone contrasting cleanly with cab!
			vec3 tarp_tint = mix(vec3(0.36, 0.38, 0.27), vec3(0.60, 0.54, 0.40), smoothstep(0.25, 0.80, v_inst_seed));
			vec3 tarp_c = tarp_tint * t_a * 1.24;
			// Vertical structural ribs + horizontal lower painted wood/steel drop-side board
			float rib_f = smoothstep(0.07, 0.02, abs(fract((p.z + 4.3) / 0.96) - 0.5) * 0.96);
			tarp_c *= (1.0 - rib_f * 0.18);
			float board_m = smoothstep(1.88, 1.76, p.y);
			vec3 board_c = cab_base * 0.82 * detail_luma;
			// Horizontal tie-down strap & brass grommets along tarp skirt
			float strap_m = smoothstep(0.055, 0.02, abs(p.y - 1.84));
			tarp_c = mix(tarp_c, board_c, board_m);
			tarp_c = mix(tarp_c, vec3(0.16, 0.15, 0.13), strap_m * 0.82);
			// Dark corner frame trim rails
			float edge_m = smoothstep(1.10, 1.20, ax) * (smoothstep(3.70, 3.82, p.y) + smoothstep(-4.12, -4.24, p.z));
			tarp_c = mix(tarp_c, steel_dark, clamp(edge_m, 0.0, 0.85));
			// Rear cargo door center seam & dual vertical locking rods
			if (p.z < -4.16 && n.z < -0.5) {
				float seam_c = smoothstep(0.04, 0.01, ax);
				float rod_c = smoothstep(0.035, 0.012, abs(ax - 0.22));
				tarp_c = mix(tarp_c, vec3(0.07), seam_c * 0.85);
				tarp_c = mix(tarp_c, vec3(0.45, 0.46, 0.48), rod_c * 0.75);
				// Red/white diagonal safety reflector bar near bottom of rear door
				float ref_m = box_mask(p, vec3(-0.98, 1.28, -4.35), vec3(0.98, 1.44, -4.14), 0.01);
				float chev = step(0.5, fract((p.x + p.y) * 3.8));
				tarp_c = mix(tarp_c, mix(vec3(0.86, 0.14, 0.10), vec3(0.92, 0.90, 0.84), chev), ref_m * 0.9);
			}
			// Side white tactical stripe along board
			if (ax > 1.12 && abs(n.x) > 0.5) {
				float st_m = box_mask(vec3(ax, p.y, p.z), vec3(1.10, 1.50, -3.5), vec3(1.30, 1.60, -0.3), 0.01);
				tarp_c = mix(tarp_c, vec3(0.86, 0.84, 0.78), st_m * 0.72);
			}
			col = mix(col, tarp_c, cargo_m);
			rgh = mix(rgh, mix(0.89, 0.62, board_m), cargo_m);
			met = mix(met, mix(0.03, 0.26, board_m), cargo_m);
			cc = mix(cc, 0.0, cargo_m);
			nmap = mix(nmap, t_n, cargo_m * (1.0 - board_m * 0.65));
			ndepth = mix(ndepth, 0.78, cargo_m);
		}

		// Cab front split windshield (z > 3.2, y in [1.90..2.66], facing +Z)
		float ws_m = box_mask(p, vec3(-1.02, 1.92, 3.15), vec3(1.02, 2.66, 4.35), 0.025) * smoothstep(0.32, 0.65, n.z);
		float ws_post = smoothstep(0.052, 0.024, ax);
		float ws_frame = box_mask(p, vec3(-1.08, 1.86, 3.10), vec3(1.08, 2.72, 4.35), 0.02) * smoothstep(0.30, 0.65, n.z);
		// Side cab door windows
		float sw_m = box_mask(vec3(ax, p.y, p.z), vec3(0.98, 1.96, 1.92), vec3(1.30, 2.60, 3.45), 0.025) * smoothstep(0.45, 0.78, abs(n.x));
		float sw_frame = box_mask(vec3(ax, p.y, p.z), vec3(0.98, 1.90, 1.86), vec3(1.30, 2.66, 3.51), 0.02) * smoothstep(0.45, 0.78, abs(n.x));
		float rubber_seal = clamp(max(ws_frame - ws_m, sw_frame - sw_m) + ws_m * ws_post, 0.0, 1.0);
		col = mix(col, vec3(0.06, 0.06, 0.065), rubber_seal);
		rgh = mix(rgh, 0.78, rubber_seal);
		is_glass = clamp(max(ws_m * (1.0 - ws_post), sw_m), 0.0, 1.0);

		// Cab side door panel grooves & dark handle
		if (p.z > 1.4 && p.z < 3.6 && ax > 1.05 && abs(n.x) > 0.5) {
			float dg = smoothstep(0.032, 0.01, abs(p.z - 1.78)) + smoothstep(0.032, 0.01, abs(p.z - 3.52));
			col = mix(col, col * 0.35, clamp(dg, 0.0, 1.0) * step(1.15, p.y));
			float hdl = box_mask(vec3(ax, p.y, p.z), vec3(1.05, 1.62, 1.92), vec3(1.30, 1.72, 2.16), 0.01);
			col = mix(col, steel_dark, hdl);
		}

		// Front radiator grille slats + heavy steel bumper + headlights + amber roof markers
		float gr_m = box_mask(p, vec3(-0.88, 1.18, 3.92), vec3(0.88, 1.78, 4.35), 0.02) * smoothstep(0.45, 0.80, n.z);
		float slats = smoothstep(0.28, 0.72, fract(p.y * 12.0));
		col = mix(col, mix(vec3(0.05), vec3(0.22, 0.23, 0.24), slats), gr_m);
		met = mix(met, 0.65, gr_m); rgh = mix(rgh, 0.42, gr_m);
		float bmp_m = box_mask(p, vec3(-1.26, 0.62, 3.92), vec3(1.26, 1.12, 4.36), 0.02);
		col = mix(col, vec3(0.11, 0.115, 0.12), bmp_m);
		met = mix(met, 0.60, bmp_m); rgh = mix(rgh, 0.48, bmp_m);

		float hl = box_mask(vec3(ax, p.y, p.z), vec3(0.68, 0.80, 4.02), vec3(1.00, 1.02, 4.36), 0.015) * smoothstep(0.5, 0.85, n.z);
		float ts_f = box_mask(vec3(ax, p.y, p.z), vec3(1.01, 0.82, 4.02), vec3(1.16, 1.00, 4.36), 0.015) * smoothstep(0.5, 0.85, n.z);
		float rmk = box_mask(vec3(ax, p.y, p.z), vec3(0.0, 2.74, 3.45), vec3(0.32, 2.90, 4.10), 0.01) * step(0.65, cos(p.x * 24.0)) * smoothstep(0.3, 0.7, n.z);
		float tl = box_mask(vec3(ax, p.y, p.z), vec3(0.68, 0.88, -4.36), vec3(1.06, 1.12, -4.08), 0.015) * smoothstep(0.5, 0.85, -n.z);
		em += head_em * hl + amber_em * (ts_f + rmk) + tail_em * tl;
		col = mix(col, vec3(0.98, 0.94, 0.82), hl);
		col = mix(col, vec3(0.92, 0.12, 0.08), tl);

		// 6 Heavy Off-Road Wheels (axles at z = -2.2, -0.8, +2.7)
		vec2 w0 = wheel_eval(p, -2.20, 0.54, 0.59, 0.60, 0.98);
		vec2 w1 = wheel_eval(p, -0.80, 0.54, 0.59, 0.60, 0.98);
		vec2 w2 = wheel_eval(p,  2.70, 0.54, 0.59, 0.60, 0.98);
		float tm = max(w0.x, max(w1.x, w2.x));
		float rm = max(w0.y, max(w1.y, w2.y));
		is_tire = tm * (1.0 - rm);
		if (rm > 0.05) {
			vec3 hub_c = mix(vec3(0.24, 0.25, 0.21), steel_dark, 0.55);
			col = mix(col, hub_c, rm);
			met = mix(met, 0.72, rm); rgh = mix(rgh, 0.36, rm);
		}
	} else if (vehicle_type == 1) {
		// ================= STRYKER 8x8 ARMORED PERSONNEL CARRIER (-Z FRONT) =================
		vec3 hull_c = mix(base_tint * vec3(0.90, 0.86, 0.76), camo_dark, camo_m * 0.42);
		hull_c = mix(hull_c, camo_light, smoothstep(0.72, 0.84, vnoise(p.xz * 0.8 + v_inst_seed * 7.0)) * 0.25);
		col = hull_c * detail_luma;
		// Welded ceramic add-on armor plate grid seams along side hull
		if (ax > 1.25 && p.y > 1.15 && p.y < 2.45) {
			float seam_z = smoothstep(0.036, 0.012, abs(fract((p.z + 3.9) / 1.18) - 0.5) * 1.18);
			float seam_y = smoothstep(0.036, 0.012, abs(p.y - 1.78));
			col = mix(col, col * 0.46, clamp(max(seam_z, seam_y), 0.0, 1.0) * 0.85);
			// Crisp white coalition inverted-V tactical chevron emblem on mid-side armor!
			float ch_y = (p.y - 1.56) * 1.35;
			float ch_d = abs(abs(p.z - 0.05) - (0.52 - ch_y));
			float chev_m = smoothstep(0.075, 0.035, ch_d) * step(1.52, p.y) * step(p.y, 2.04) * smoothstep(0.55, 0.85, abs(n.x));
			col = mix(col, vec3(0.88, 0.86, 0.80), chev_m * 0.84);
		}
		// Front-right armored engine intake louvers
		float louv = box_mask(p, vec3(0.18, 1.86, -3.15), vec3(1.18, 2.62, -1.45), 0.03) * smoothstep(0.45, 0.82, n.y);
		float l_bars = smoothstep(0.32, 0.68, fract(p.z * 9.0));
		col = mix(col, mix(vec3(0.06, 0.06, 0.06), hull_c * 0.55, l_bars), louv);
		// Driver armored vision periscope blocks (emerald-tinted ballistic glass)
		float peri = box_mask(p, vec3(-0.98, 2.18, -2.35), vec3(-0.22, 2.52, -1.55), 0.02) * smoothstep(0.35, 0.72, -n.z);
		is_glass = peri;
		glass_col = vec3(0.03, 0.14, 0.11);
		// Roof hatches, anti-slip walkways & RWS weapon station gunmetal
		float rws_m = smoothstep(2.68, 2.84, p.y);
		col = mix(col, mix(vec3(0.16, 0.165, 0.16), hull_c * 0.52, 0.35), rws_m);
		met = mix(met, 0.68, rws_m); rgh = mix(rgh, 0.38, rws_m);
		float walk_m = box_mask(p, vec3(-1.12, 2.50, -0.85), vec3(1.12, 2.74, 3.15), 0.03) * smoothstep(0.75, 0.95, n.y) * (1.0 - rws_m);
		col = mix(col, hull_c * 0.62, walk_m * 0.7);
		rgh = mix(rgh, 0.95, walk_m);
		// Rear ramp perimeter seam & heavy hinges
		if (p.z > 3.55 && n.z > 0.5) {
			float r_seam = smoothstep(0.045, 0.015, abs(ax - 0.92)) * step(0.95, p.y) * step(p.y, 2.38);
			col = mix(col, vec3(0.07), r_seam * 0.9);
		}
		// Dark wheel arches & armored belly skirt
		float arch_m = smoothstep(1.32, 1.12, p.y);
		col = mix(col, steel_dark * 0.85, arch_m * 0.65);

		// Armored headlight pods & rear brake lights
		float hl = box_mask(vec3(ax, p.y, p.z), vec3(0.88, 1.44, -3.95), vec3(1.36, 1.72, -3.28), 0.02) * smoothstep(0.42, 0.78, -n.z);
		float tl = box_mask(vec3(ax, p.y, p.z), vec3(1.06, 1.38, 3.50), vec3(1.42, 1.66, 3.95), 0.02) * smoothstep(0.45, 0.80, n.z);
		em += head_em * hl + tail_em * tl;
		col = mix(col, vec3(0.98, 0.92, 0.78), hl);
		col = mix(col, vec3(0.92, 0.12, 0.08), tl);

		// 8 Massive Run-Flat Tires (axles at z = -2.20, -0.85, +0.70, +2.15)
		vec2 w0 = wheel_eval(p, -2.20, 0.58, 0.64, 0.92, 1.32);
		vec2 w1 = wheel_eval(p, -0.85, 0.58, 0.64, 0.92, 1.32);
		vec2 w2 = wheel_eval(p,  0.70, 0.58, 0.64, 0.92, 1.32);
		vec2 w3 = wheel_eval(p,  2.15, 0.58, 0.64, 0.92, 1.32);
		float tm = max(max(w0.x, w1.x), max(w2.x, w3.x));
		float rm = max(max(w0.y, w1.y), max(w2.y, w3.y));
		is_tire = tm * (1.0 - rm);
		if (rm > 0.05) {
			col = mix(col, hull_c * 0.58, rm);
			met = mix(met, 0.66, rm); rgh = mix(rgh, 0.44, rm);
		}
		ndepth = 0.64;
	} else if (vehicle_type == 2) {
		// ================= HMMWV ARMORED PATROL VEHICLE (-Z FRONT) =================
		vec3 body_c = mix(base_tint * vec3(0.92, 0.88, 0.76), camo_dark, camo_m * 0.34);
		col = body_c * detail_luma;
		rgh = 0.68 + grime_n * 0.14;
		met = 0.22;

		// Iconic matte-black front steel brush guard & bumpers
		float bg_m = box_mask(p, vec3(-1.18, 0.45, -2.85), vec3(1.18, 1.24, -2.42), 0.02);
		float rb_m = box_mask(p, vec3(-1.18, 0.42, 2.48), vec3(1.18, 0.84, 2.85), 0.02);
		col = mix(col, vec3(0.09, 0.092, 0.095), max(bg_m, rb_m));
		met = mix(met, 0.62, max(bg_m, rb_m)); rgh = mix(rgh, 0.48, max(bg_m, rb_m));

		// 7-slot radiator grille & black hood louver intake
		float gr_m = box_mask(p, vec3(-0.56, 0.84, -2.84), vec3(0.56, 1.26, -2.28), 0.015) * smoothstep(0.45, 0.80, -n.z);
		float slots = smoothstep(0.28, 0.65, fract((p.x + 0.56) * 6.25));
		col = mix(col, mix(vec3(0.04), body_c * 0.65, slots), gr_m);
		float h_vent = box_mask(p, vec3(-0.50, 1.28, -2.24), vec3(0.50, 1.56, -1.48), 0.02) * smoothstep(0.55, 0.85, n.y);
		float hv_s = smoothstep(0.30, 0.70, fract(p.z * 11.0));
		col = mix(col, mix(vec3(0.05), vec3(0.18, 0.18, 0.17), hv_s), h_vent);

		// Thick armored split ballistic windshield (greenish-slate specular glass!)
		float ws_m = box_mask(p, vec3(-0.92, 1.42, -1.32), vec3(0.92, 1.98, -0.56), 0.02) * smoothstep(0.32, 0.68, -n.z);
		float ws_post = smoothstep(0.058, 0.026, ax);
		float ws_fr = box_mask(p, vec3(-0.99, 1.36, -1.36), vec3(0.99, 2.04, -0.52), 0.02) * smoothstep(0.30, 0.68, -n.z);
		// Side armored door windows (front & rear separated by B-pillar)
		float sw_f = box_mask(vec3(ax, p.y, p.z), vec3(0.86, 1.44, -0.78), vec3(1.38, 1.94, 0.08), 0.02) * smoothstep(0.45, 0.80, abs(n.x));
		float sw_r = box_mask(vec3(ax, p.y, p.z), vec3(0.86, 1.44,  0.26), vec3(1.38, 1.94, 1.08), 0.02) * smoothstep(0.45, 0.80, abs(n.x));
		float sw_all = max(sw_f, sw_r);
		float sw_fr = box_mask(vec3(ax, p.y, p.z), vec3(0.86, 1.38, -0.84), vec3(1.38, 2.00, 1.14), 0.02) * smoothstep(0.45, 0.80, abs(n.x));
		// Rear slantback window
		float rw_m = box_mask(p, vec3(-0.78, 1.42, 1.75), vec3(0.78, 1.88, 2.68), 0.02) * smoothstep(0.35, 0.72, n.z);
		float seal = clamp(max(ws_fr - ws_m, sw_fr - sw_all) + ws_m * ws_post, 0.0, 1.0);
		col = mix(col, vec3(0.07, 0.075, 0.07), seal * 0.85);
		glass_col = vec3(0.04, 0.095, 0.085);
		is_glass = clamp(max(max(ws_m * (1.0 - ws_post), sw_all), rw_m), 0.0, 1.0);

		// Door seams, dark hinges & black roof turret hatch
		if (ax > 0.90 && abs(n.x) > 0.5 && p.y > 0.72 && p.y < 1.96) {
			float ds = smoothstep(0.03, 0.01, abs(p.z - 0.17)) + smoothstep(0.03, 0.01, abs(p.z + 0.84)) + smoothstep(0.03, 0.01, abs(p.z - 1.15));
			col = mix(col, col * 0.35, clamp(ds, 0.0, 1.0));
		}
		float hatch_m = smoothstep(0.56, 0.48, length(p.xz - vec2(0.0, 0.15))) * smoothstep(2.04, 2.12, p.y);
		col = mix(col, steel_dark, hatch_m * 0.72);

		// Round dual headlamps & rear red tail lamps
		float hl = smoothstep(0.15, 0.10, length(vec2(ax - 0.76, p.y - 1.08))) * step(p.z, -2.26) * smoothstep(0.45, 0.80, -n.z);
		float tl = box_mask(vec3(ax, p.y, p.z), vec3(0.74, 0.92, 2.48), vec3(1.06, 1.16, 2.85), 0.015) * smoothstep(0.45, 0.80, n.z);
		em += head_em * hl + tail_em * tl;
		col = mix(col, vec3(0.98, 0.94, 0.82), hl);
		col = mix(col, vec3(0.92, 0.12, 0.08), tl);

		// 4 Heavy Tires (axles at z = -1.90, +1.75)
		vec2 w0 = wheel_eval(p, -1.90, 0.48, 0.54, 0.65, 0.98);
		vec2 w1 = wheel_eval(p,  1.75, 0.48, 0.54, 0.65, 0.98);
		float tm = max(w0.x, w1.x);
		float rm = max(w0.y, w1.y);
		is_tire = tm * (1.0 - rm);
		if (rm > 0.05) {
			col = mix(col, body_c * 0.55, rm);
			met = mix(met, 0.68, rm); rgh = mix(rgh, 0.40, rm);
		}
		ndepth = 0.52;
	} else {
		// ================= DESERT 4x4 UTILITY PICKUP (-Z FRONT) =================
		// Deep sun-baked automotive clearcoat enamel (avoids blown-out chalk look under +44C desert sun!)
		vec3 paint_c = base_tint * vec3(0.76, 0.72, 0.65) * mix(0.88, 1.05, grime_n) * mix(0.86, 1.08, detail_luma);
		col = paint_c;
		rgh = 0.26 + grime_n * 0.14;
		met = 0.36;
		cc = 0.80; cc_rgh = 0.08;
		ndepth = 0.22;

		// Subtle crisp dual side body trim / pinstripe, fender lip & door seams
		if (ax > 1.24 && abs(n.x) > 0.5) {
			float trim_m = smoothstep(0.055, 0.015, abs(p.y - 0.90));
			col = mix(col, vec3(0.12, 0.12, 0.13), trim_m * 0.88);
			float stripe_m = smoothstep(0.032, 0.012, abs(p.y - 1.02));
			col = mix(col, vec3(0.68, 0.26, 0.14), stripe_m * 0.72);
			float ds = smoothstep(0.036, 0.01, abs(p.z + 1.15)) + smoothstep(0.036, 0.01, abs(p.z + 0.08));
			col = mix(col, col * 0.30, clamp(ds, 0.0, 1.0) * step(0.55, p.y));
			float hdl = box_mask(vec3(ax, p.y, p.z), vec3(1.22, 1.12, -0.45), vec3(1.42, 1.22, -0.18), 0.01);
			col = mix(col, vec3(0.09), hdl);
		}
		// Subtle hood power-dome louver & dark cowl vent at base of windshield
		float cowl_m = box_mask(p, vec3(-1.08, 1.22, -1.52), vec3(1.08, 1.44, -1.24), 0.02) * smoothstep(0.50, 0.85, abs(n.y));
		col = mix(col, vec3(0.11, 0.11, 0.12), cowl_m * 0.82);

		// Glossy tinted front windshield (note: road_pickup.obj windshield faces have inverted +Z winding -> use abs(n.z)!)
		float ws_m = box_mask(p, vec3(-1.16, 1.44, -1.42), vec3(1.16, 2.08, -1.04), 0.02) * smoothstep(0.32, 0.70, abs(n.z));
		float ws_fr = box_mask(p, vec3(-1.34, 1.36, -1.46), vec3(1.34, 2.24, -1.00), 0.02) * smoothstep(0.28, 0.65, abs(n.z));
		float ws_pillars = box_mask(vec3(ax, p.y, p.z), vec3(1.16, 1.38, -1.36), vec3(1.40, 2.24, -1.04), 0.015);
		float sw_m = box_mask(vec3(ax, p.y, p.z), vec3(1.12, 1.44, -1.04), vec3(1.42, 2.08, 0.02), 0.025) * smoothstep(0.45, 0.80, abs(n.x));
		float seal_pk = clamp(max(ws_fr - ws_m, ws_pillars), 0.0, 1.0);
		col = mix(col, vec3(0.09, 0.095, 0.105), seal_pk * 0.90);
		rgh = mix(rgh, 0.45, seal_pk);
		glass_col = vec3(0.03, 0.07, 0.105);
		is_glass = clamp(max(ws_m, sw_m), 0.0, 1.0);

		// Dark weathered interior bucket seats & dashboard inside open cab (z in [-1.05..+0.05], |x| < 1.18)
		float cab_in = box_mask(p, vec3(-1.18, 0.62, -1.04), vec3(1.18, 1.72, 0.02), 0.02) * (1.0 - is_glass);
		col = mix(col, vec3(0.16, 0.15, 0.14) * detail_luma, cab_in * 0.88);
		rgh = mix(rgh, 0.86, cab_in); cc = mix(cc, 0.0, cab_in);

		// Matte-black tubular rollbar behind cab (z around -0.10..+0.55, y > 1.40) + dark ribbed spray-in pickup bed liner!
		float rb_bar = box_mask(p, vec3(-1.38, 1.42, -0.22), vec3(1.38, 2.30, 0.55), 0.02);
		col = mix(col, vec3(0.10, 0.105, 0.115), rb_bar);
		met = mix(met, 0.68, rb_bar); rgh = mix(rgh, 0.36, rb_bar); cc = mix(cc, 0.0, rb_bar);

		float bed_m = box_mask(p, vec3(-1.22, 0.45, 0.08), vec3(1.22, 1.38, 2.78), 0.03);
		float bed_ribs = 0.82 + 0.18 * sin(p.x * 42.0);
		col = mix(col, vec3(0.11, 0.11, 0.115) * bed_ribs, bed_m);
		rgh = mix(rgh, 0.90, bed_m); met = mix(met, 0.12, bed_m); cc = mix(cc, 0.0, bed_m);

		// Chrome-trimmed slatted grille + dark steel front/rear bumpers (abs(n.z) handles mixed .obj winding!)
		float gr_m = box_mask(p, vec3(-0.76, 0.72, -2.95), vec3(0.76, 1.20, -2.62), 0.015) * smoothstep(0.45, 0.80, abs(n.z));
		float gr_s = smoothstep(0.25, 0.70, fract(p.y * 13.0));
		col = mix(col, mix(vec3(0.05), vec3(0.72, 0.74, 0.77), gr_s), gr_m);
		met = mix(met, 0.86, gr_m); rgh = mix(rgh, 0.22, gr_m);
		float bmp_f = box_mask(p, vec3(-1.40, 0.28, -2.95), vec3(1.40, 0.68, -2.62), 0.02);
		float bmp_r = box_mask(p, vec3(-1.40, 0.30,  2.65), vec3(1.40, 0.68,  2.95), 0.02);
		float bmps = max(bmp_f, bmp_r);
		col = mix(col, vec3(0.15, 0.155, 0.165), bmps);
		met = mix(met, 0.76, bmps); rgh = mix(rgh, 0.34, bmps);

		// Bright halogen headlights + amber corners + vivid ruby rear taillights + tailgate plate
		float hl = box_mask(vec3(ax, p.y, p.z), vec3(0.78, 0.82, -2.95), vec3(1.16, 1.14, -2.62), 0.015) * smoothstep(0.45, 0.80, abs(n.z));
		float ts_f = box_mask(vec3(ax, p.y, p.z), vec3(1.16, 0.82, -2.95), vec3(1.32, 1.12, -2.62), 0.015) * smoothstep(0.45, 0.80, abs(n.z));
		float tl = box_mask(vec3(ax, p.y, p.z), vec3(0.98, 0.76, 2.66), vec3(1.34, 1.24, 2.95), 0.015) * smoothstep(0.45, 0.80, abs(n.z));
		float plate = box_mask(p, vec3(-0.30, 0.72, 2.68), vec3(0.30, 0.92, 2.95), 0.01) * smoothstep(0.55, 0.85, abs(n.z));
		col = mix(col, vec3(0.90, 0.88, 0.82), plate);
		em += head_em * hl + amber_em * ts_f + tail_em * tl;
		col = mix(col, vec3(0.98, 0.96, 0.88), hl);
		col = mix(col, vec3(0.94, 0.10, 0.07), tl);

		// 4 All-Terrain Tires + Bright Machined Alloy Rims (axles at z = -2.30, +1.80)
		vec2 w0 = wheel_eval(p, -2.30, 0.46, 0.56, 0.86, 1.20);
		vec2 w1 = wheel_eval(p,  1.80, 0.46, 0.56, 0.86, 1.20);
		float tm = max(w0.x, w1.x);
		float rm = max(w0.y, w1.y);
		is_tire = tm * (1.0 - rm);
		if (rm > 0.05) {
			col = mix(col, vec3(0.76, 0.78, 0.80), rm);
			met = mix(met, 0.90, rm); rgh = mix(rgh, 0.20, rm);
		}
	}

	// Apply shared treaded rubber tire PBR (with dusty sand packed in tire lugs!)
	if (is_tire > 0.01) {
		vec3 tn = tri_sample(tire_nor, p, n, 2.4);
		float tread_dust = smoothstep(0.25, 0.0, p.y) * 0.35 + grime_n * 0.14;
		vec3 t_col = mix(rubber_col, dust_col * 0.52, tread_dust);
		col = mix(col, t_col, is_tire);
		rgh = mix(rgh, 0.91, is_tire);
		met = mix(met, 0.02, is_tire);
		cc = mix(cc, 0.0, is_tire);
		nmap = mix(nmap, tn, is_tire);
		ndepth = mix(ndepth, 0.88, is_tire);
	}

	// Apply glossy reflective tinted glass windows (sharp summer sky Fresnel reflection!)
	if (is_glass > 0.01) {
		vec3 sky_refl = mix(vec3(0.18, 0.34, 0.48), vec3(0.74, 0.84, 0.95), fres);
		vec3 g_col = mix(glass_col, sky_refl, fres * 0.56);
		col = mix(col, g_col, is_glass);
		rgh = mix(rgh, 0.035, is_glass);
		met = mix(met, 0.14, is_glass);
		cc = mix(cc, 1.0, is_glass);
		cc_rgh = mix(cc_rgh, 0.02, is_glass);
		ndepth = mix(ndepth, 0.0, is_glass);
	}

	// Universal desert sand-dust weathering on lower rocker panels & gentle contact AO under chassis!
	float dust_h = smoothstep(1.08, 0.16, p.y) * (0.20 + 0.24 * grime_n) * (1.0 - is_glass) * (1.0 - is_tire * 0.45);
	col = mix(col, dust_col, dust_h);
	rgh = mix(rgh, 0.94, dust_h * 0.85);
	cc *= (1.0 - dust_h * 0.90);

	// Ground contact ambient occlusion darkening (grounds wheels & underbody firmly onto sunlit highway!)
	float ao = mix(0.48, 1.0, smoothstep(0.0, 0.62, p.y));
	ao *= mix(0.68, 1.0, smoothstep(-0.8, 0.2, n.y));

	ALBEDO = col * ao;
	ROUGHNESS = clamp(rgh, 0.02, 0.98);
	METALLIC = clamp(met, 0.0, 0.95);
	SPECULAR = is_glass > 0.5 ? 1.0 : 0.48;
	CLEARCOAT = cc;
	CLEARCOAT_ROUGHNESS = cc_rgh;
	EMISSION = em;
	NORMAL_MAP = nmap;
	NORMAL_MAP_DEPTH = ndepth;
	AO = ao;
}
