shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// ============================================================================
// Multi-Zone Military Ground Air-Defense PBR Shader (BUK-M2 SAM & ZSU-23-4 AAA)
// part_kind:
//   0 = Hull (3-tone military camo + welded RHA armor + muddy tracks & wheels)
//   1 = Turret (3-tone camo + optics/periscopes + hatches & edge chipping)
//   2 = Quad 23mm Gun Barrels (blued gunmetal + heat temper + muzzle soot)
//   3 = Dish Radar (metallic mount + dielectric radar dish face + grid ribs)
//   4 = SAM Launcher (4 painted 9M317 missiles w/ radome tips & warhead bands)
//   5 = Industrial Refinery Steel (galvanized/painted towers & storage tanks w/ rust seams & grime!)
//   6 = SAM Canister / TPK Tube (olive/tan sealed tubes w/ stiffening rings, stencil stripes & micro-rust!)
// ============================================================================

uniform int faction_id = 0; // 0 = RU Desert Tri-Camo, 1 = US/NATO CARC Desert/Tan Camo
uniform int part_kind = 0;
uniform float rust_amount = 0.48;

uniform sampler2D armor_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D armor_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D armor_rwm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tracks_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tracks_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pbr_metal_diff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pbr_metal_nor  : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pbr_metal_rgh  : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float has_pbr_metal = 0.0;

varying vec3 v_lpos;
varying vec3 v_lnorm;
varying vec3 v_wpos;
varying vec3 v_spos;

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

float fbm(vec2 p) {
	float v = vnoise(p) * 0.55;
	v += vnoise(p * 2.1 + vec2(4.1, -2.7)) * 0.30;
	v += vnoise(p * 4.3 - vec2(1.9, 6.2)) * 0.15;
	return v;
}

void vertex() {
	v_lpos = VERTEX;
	v_lnorm = normalize(NORMAL);
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 msc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	v_spos = VERTEX * msc;
}

void fragment() {
	vec3 lp = v_lpos;
	vec3 ln = normalize(v_lnorm);
	if (!FRONT_FACING) ln = -ln;

	// World-metric triplanar armor UVs (crisp non-stretched bolts, plates & welds at any box scale!)
	vec3 sp = v_spos;
	vec2 auv = (abs(ln.y) > 0.65) ? (sp.xz * 0.24) : ((abs(ln.x) > 0.65) ? vec2(sp.z * 0.24, sp.y * 0.24) : vec2(sp.x * 0.24, sp.y * 0.24));
	vec3 a_alb = texture(armor_albedo, auv).rgb;
	vec3 a_nor = texture(armor_normal, auv).rgb;
	vec3 a_rwm = texture(armor_rwm, auv).rgb;
	float t_rgh = a_rwm.r;
	float t_wear = a_rwm.g;
	float t_dust = a_rwm.b;

	// Rich high-contrast 3-tone Iranian/Syrian DESERT military camo (RU ochre/olive/dark-brown vs US CARC tan/sand/umber!)
	vec3 c_base = (faction_id == 0) ? vec3(0.32, 0.28, 0.17) : vec3(0.45, 0.38, 0.26);
	vec3 c_pat1 = (faction_id == 0) ? vec3(0.17, 0.13, 0.085) : vec3(0.28, 0.22, 0.14);
	vec3 c_pat2 = (faction_id == 0) ? vec3(0.18, 0.22, 0.125) : vec3(0.55, 0.47, 0.33);
	vec3 cam_p = v_wpos * 0.24;
	vec2 cp = cam_p.xz + vec2(cam_p.y * 0.45, -cam_p.y * 0.38);
	float n1 = fbm(cp);
	float n2 = fbm(cp * 1.45 + vec2(7.3, -4.2));
	vec3 camo = c_base;
	camo = mix(camo, c_pat1, smoothstep(0.44, 0.52, n1));
	camo = mix(camo, c_pat2, smoothstep(0.51, 0.59, n2) * (1.0 - smoothstep(0.44, 0.52, n1)));

	vec3 col = camo * (0.64 + a_alb * 0.62);
	float met = 0.20 + t_wear * 0.48;
	float rgh = clamp(0.70 + (t_rgh - 0.65) * 0.45, 0.26, 0.96);
	vec3 nmap = a_nor;
	float ndepth = 0.88;
	float cc = 0.0;

	// Blend real photographic Poly Haven CC0 weathered painted armor steel PBR maps across ALL SAMs, AAA & tanks!
	if (has_pbr_metal > 0.5 && (part_kind == 0 || part_kind == 1 || part_kind == 5 || part_kind == 6)) {
		vec2 puv = auv * 1.45;
		vec3 pm_d = texture(pbr_metal_diff, puv).rgb;
		vec3 pm_n = texture(pbr_metal_nor, puv).rgb;
		float pm_r = texture(pbr_metal_rgh, puv).r;
		float pm_lum = dot(pm_d, vec3(0.299, 0.587, 0.114));
		col *= clamp(0.84 + (pm_lum - 0.36) * 0.52, 0.66, 1.24);
		// Subtle authentic micro-rust/paint-chip flecks in pitted crevices
		float chip = smoothstep(0.62, 0.88, pm_r) * rust_amount * 0.28;
		col = mix(col, pm_d * vec3(0.82, 0.56, 0.38), chip);
		nmap = normalize(mix(nmap, pm_n, 0.48));
		rgh = clamp(mix(rgh, 0.34 + pm_r * 0.56, 0.46), 0.24, 0.96);
		ndepth = 1.02;
	}

	if (part_kind == 0) {
		// HULL: Tracks & roadwheels on outer lower suspension + heavy mud/dust splatter near ground!
		float is_track = smoothstep(1.06, 1.38, abs(lp.x)) * smoothstep(1.18, 0.88, lp.y);
		vec2 tuv = vec2(lp.x * 0.9, lp.z * 0.65 + lp.y * 0.45);
		vec3 tr_c = texture(tracks_albedo, tuv).rgb;
		vec3 tr_n = texture(tracks_normal, tuv).rgb;
		col = mix(col, tr_c, is_track);
		met = mix(met, 0.42, is_track);
		rgh = mix(rgh, 0.84, is_track);
		nmap = mix(nmap, tr_n, is_track);

		// Realistic dried mud & field dust gradient rising up lower glacis and fenders
		float mud_n = fbm(lp.xz * 0.95 + vec2(0.0, lp.y * 1.4));
		float mud_m = smoothstep(1.38, 0.18, lp.y + (mud_n - 0.5) * 0.55) * (0.45 + 0.55 * mud_n);
		vec3 mud_col = (faction_id == 0) ? vec3(0.26, 0.22, 0.14) : vec3(0.46, 0.40, 0.29);
		col = mix(col, mud_col, clamp(mud_m * 0.68 + t_dust * 0.22, 0.0, 0.78));
		rgh = mix(rgh, 0.95, clamp(mud_m * 0.8, 0.0, 0.9));
		met = mix(met, 0.04, clamp(mud_m * 0.8, 0.0, 0.9));

		// Rear engine deck exhaust soot & grille darkening
		if (lp.z > 2.2 && ln.y > 0.55 && abs(lp.x) < 1.8) {
			float eng_gr = smoothstep(2.2, 3.0, lp.z);
			col *= (1.0 - eng_gr * 0.34);
			rgh = mix(rgh, 0.88, eng_gr * 0.5);
		}
		// Exposed steel wear on sharp hull edges
		col = mix(col, vec3(0.32, 0.34, 0.36), t_wear * 0.45 * (1.0 - is_track));

	} else if (part_kind == 1) {
		// TURRET: Armored cupola + tinted optical sights / periscopes + BUK forward radar nose dome!
		col = mix(col, vec3(0.30, 0.32, 0.35), t_wear * 0.48);
		// Optical sight & vision block glass lenses (glossy dark emerald/amber!)
		float opt_front = smoothstep(-1.1, -1.55, lp.z) * smoothstep(0.65, 1.05, lp.y) * smoothstep(1.1, 0.55, abs(lp.x)) * smoothstep(0.45, 0.78, -ln.z);
		if (opt_front > 0.35) {
			float f_opt = pow(1.0 - max(dot(normalize(NORMAL), normalize(VIEW)), 0.0), 2.5);
			vec3 lens = mix(vec3(0.06, 0.22, 0.16), vec3(0.28, 0.78, 0.52), f_opt);
			col = mix(col, lens, opt_front * 0.90);
			met = mix(met, 0.55, opt_front);
			rgh = mix(rgh, 0.04, opt_front);
			cc = mix(cc, 1.0, opt_front);
		}
		// Subtle field dust in turret crevices
		float tdust = smoothstep(0.65, 0.0, lp.y) * 0.35;
		col = mix(col, vec3(0.34, 0.30, 0.21), tdust);
		rgh = mix(rgh, 0.90, tdust);

	} else if (part_kind == 2) {
		// QUAD 23MM AZP-23 GUN BARRELS: Blued ordnance steel + heat discoloration + muzzle carbon soot!
		float barrel_len = clamp((-lp.z) / 3.4, 0.0, 1.0);
		vec3 gun_steel = mix(vec3(0.16, 0.17, 0.19), vec3(0.22, 0.20, 0.24), smoothstep(0.45, 0.85, barrel_len));
		float muzzle_soot = smoothstep(0.80, 0.98, barrel_len);
		col = mix(gun_steel, vec3(0.05, 0.05, 0.055), muzzle_soot * 0.85) * (0.90 + 0.14 * a_alb.r);
		met = mix(0.88, 0.22, muzzle_soot);
		rgh = mix(0.26, 0.84, muzzle_soot);
		ndepth = 0.30;

	} else if (part_kind == 3) {
		// RPK-2 DISH RADAR: Dark metallic gimbal + light gray-olive dielectric dish reflector + ribs!
		float is_dish = smoothstep(0.85, 1.25, lp.y);
		float rad_d = length(vec2(lp.x, lp.y - 1.65));
		float rings = smoothstep(0.10, 0.02, abs(fract(rad_d * 3.8) - 0.5)) * 0.22;
		vec3 dish_c = (faction_id == 0) ? vec3(0.46, 0.49, 0.42) : vec3(0.66, 0.62, 0.52);
		dish_c *= (1.0 - rings);
		vec3 mount_c = vec3(0.18, 0.20, 0.18) * a_alb;
		col = mix(mount_c, dish_c * (0.90 + 0.12 * a_alb.r), is_dish);
		met = mix(0.72, 0.24, is_dish);
		rgh = mix(0.38, 0.56, is_dish);
		ndepth = 0.45;

	} else if (part_kind == 5) {
		// INDUSTRIAL OIL REFINERY STEEL (galvanized silver-white / weathered cream tanks, weld rings, rust drips & soot!)
		vec2 ruv = (abs(ln.y) > 0.65) ? (v_wpos.xz * 0.11) : vec2((v_wpos.x + v_wpos.z) * 0.10, v_wpos.y * 0.12);
		float weld_h = smoothstep(0.055, 0.015, abs(fract(v_wpos.y * 0.26) - 0.5));
		float rn1 = fbm(ruv * 2.4 + vec2(1.7, -3.2));
		float drip = fbm(vec2((v_wpos.x + v_wpos.z) * 0.55, v_wpos.y * 0.06));
		float r_patch = clamp((smoothstep(0.62, 0.84, rn1) * 0.65 + weld_h * smoothstep(0.42, 0.74, drip) * 0.95) * (0.45 + rust_amount * 0.85), 0.0, 0.72);
		vec3 steel_base = (faction_id == 0) ? vec3(0.72, 0.70, 0.65) : vec3(0.78, 0.76, 0.71);
		vec3 rust_c = mix(vec3(0.36, 0.15, 0.06), vec3(0.52, 0.24, 0.09), drip);
		col = steel_base * (0.86 + 0.24 * a_alb.r) * (1.0 - weld_h * 0.20);
		col = mix(col, rust_c, r_patch);
		// Fine desert sand clinging to lower walls & roofs
		float sand_b = smoothstep(26.0, 18.0, v_wpos.y) * 0.42 + smoothstep(0.65, 0.92, ln.y) * 0.22;
		col = mix(col, vec3(0.58, 0.47, 0.31), clamp(sand_b, 0.0, 0.55));
		met = mix(0.56, 0.08, clamp(r_patch + sand_b, 0.0, 0.95));
		rgh = mix(0.42, 0.93, clamp(r_patch * 0.9 + sand_b * 0.85, 0.0, 0.95));
		ndepth = 0.58;

	} else if (part_kind == 6) {
		// SAM CANISTER / TPK LAUNCH TUBE (olive-khaki / desert tan ribbed tubes + subtle bolt rust & stencil stripe!)
		vec3 t_base = (faction_id == 0) ? vec3(0.26, 0.28, 0.18) : vec3(0.44, 0.38, 0.26);
		float rib_t = smoothstep(0.08, 0.02, abs(fract(sp.y * 0.68 + 0.2) - 0.5));
		float st_band = smoothstep(0.055, 0.015, abs(lp.y - 0.28));
		float r_n = fbm(v_wpos.xz * 1.15 + vec2(v_wpos.y * 0.95, 2.7));
		float r_m = smoothstep(0.58, 0.80, r_n) * (0.30 + rib_t * 0.85) * rust_amount;
		col = t_base * (0.72 + 0.42 * a_alb.r) * (1.0 - rib_t * 0.24);
		col = mix(col, vec3(0.84, 0.68, 0.16), st_band * 0.72);
		col = mix(col, vec3(0.32, 0.14, 0.06), r_m * 0.78);
		met = mix(0.38, 0.08, r_m);
		rgh = mix(0.54, 0.92, r_m);
		ndepth = 0.64;

	} else {
		// SAM LAUNCHER (BUK-M2 9M317 / PATRIOT): Separate 4 painted missiles vs dark steel rails!
		// Missiles sit elevated along upper launcher rack (lp.y > 0.85 or upper sloped profile)
		float msl_mask = smoothstep(0.65, 1.15, lp.y + (-lp.z) * 0.12);
		vec3 rail_col = vec3(0.15, 0.17, 0.16) * a_alb;
		// Real 9M317 / PAC-3 missile body: tactical olive-white / light gray-white!
		vec3 msl_body = (faction_id == 0) ? vec3(0.68, 0.72, 0.64) : vec3(0.84, 0.85, 0.82);
		// Dielectric nose seeker radome tip (forward end z < -3.6)
		float nose_tip = smoothstep(-3.35, -3.95, lp.z);
		vec3 tip_col = (faction_id == 0) ? vec3(0.92, 0.93, 0.90) : vec3(0.24, 0.26, 0.30);
		msl_body = mix(msl_body, tip_col, nose_tip);
		// Yellow HE-frag warhead band + red armed technical ring!
		float band_y = smoothstep(0.14, 0.04, abs(lp.z + 2.65));
		float band_r = smoothstep(0.10, 0.03, abs(lp.z + 1.15));
		msl_body = mix(msl_body, vec3(0.92, 0.76, 0.14), band_y * 0.92);
		msl_body = mix(msl_body, vec3(0.82, 0.16, 0.14), band_r * 0.88);
		// Rear metallic tailfins / motor casing
		float tail_m = smoothstep(0.45, 1.05, lp.z);
		msl_body = mix(msl_body, vec3(0.24, 0.25, 0.27), tail_m * 0.85);
		msl_body *= (0.90 + 0.12 * a_alb.r);

		col = mix(rail_col, msl_body, msl_mask);
		met = mix(0.76, mix(0.24, 0.78, tail_m), msl_mask);
		rgh = mix(0.42, mix(0.36, 0.28, nose_tip), msl_mask);
		ndepth = 0.55;
	}

	// Subtle authentic micro-rust & edge oxidation across hulls, turrets, welds & exhausts!
	if (part_kind <= 3) {
		float micro_r = fbm(v_wpos.xz * 1.45 + vec2(v_wpos.y * 2.1, -3.7));
		float edge_r = smoothstep(0.68, 0.88, micro_r) * (0.28 + t_wear * 0.95) * rust_amount;
		col = mix(col, vec3(0.34, 0.15, 0.06), clamp(edge_r * 0.62, 0.0, 0.42));
		rgh = mix(rgh, 0.94, clamp(edge_r * 0.85, 0.0, 0.65));
		met *= (1.0 - clamp(edge_r * 0.7, 0.0, 0.65));
	}

	ALBEDO = clamp(col, vec3(0.025), vec3(0.96));
	METALLIC = clamp(met, 0.0, 1.0);
	ROUGHNESS = clamp(rgh, 0.04, 0.98);
	SPECULAR = 0.52;
	CLEARCOAT = cc;
	CLEARCOAT_ROUGHNESS = 0.04;
	NORMAL_MAP = nmap;
	NORMAL_MAP_DEPTH = ndepth;
}
