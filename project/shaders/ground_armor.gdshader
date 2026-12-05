shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// ============================================================================
// Multi-Zone Military Ground Air-Defense PBR Shader (BUK-M2 SAM & ZSU-23-4 AAA)
// part_kind:
//   0 = Hull (3-tone military camo + welded RHA armor + muddy tracks & wheels)
//   1 = Turret (3-tone camo + optics/periscopes + hatches & edge chipping)
//   2 = Quad 23mm Gun Barrels (blued gunmetal + heat temper + muzzle soot)
//   3 = Dish Radar (metallic mount + dielectric radar dish face + grid ribs)
//   4 = SAM Launcher (4 painted 9M317 missiles w/ radome tips & warhead bands
//                     separated from dark steel launch rails!)
// ============================================================================

uniform int faction_id = 0; // 0 = RU 4BO Forest Tri-Camo, 1 = US/NATO CARC Desert/Tan Camo
uniform int part_kind = 0;

uniform sampler2D armor_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D armor_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D armor_rwm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tracks_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tracks_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 v_lpos;
varying vec3 v_lnorm;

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
}

void fragment() {
	vec3 lp = v_lpos;
	vec3 ln = normalize(v_lnorm);
	if (!FRONT_FACING) ln = -ln;

	// Triplanar-style armor UVs
	vec2 auv = (abs(ln.y) > 0.65) ? (lp.xz * 0.34) : ((abs(ln.x) > 0.65) ? vec2(lp.z * 0.34, lp.y * 0.34) : vec2(lp.x * 0.34, lp.y * 0.34));
	vec3 a_alb = texture(armor_albedo, auv).rgb;
	vec3 a_nor = texture(armor_normal, auv).rgb;
	vec3 a_rwm = texture(armor_rwm, auv).rgb;
	float t_rgh = a_rwm.r;
	float t_wear = a_rwm.g;
	float t_dust = a_rwm.b;

	// 3-tone military vehicle camo (RU 4BO + dark forest + sand/black vs US CARC tan + earth + olive)
	vec3 c_base = (faction_id == 0) ? vec3(0.22, 0.29, 0.15) : vec3(0.52, 0.46, 0.34);
	vec3 c_pat1 = (faction_id == 0) ? vec3(0.11, 0.15, 0.09) : vec3(0.36, 0.31, 0.22);
	vec3 c_pat2 = (faction_id == 0) ? vec3(0.33, 0.30, 0.18) : vec3(0.26, 0.30, 0.20);
	vec2 cp = lp.xz * 0.38 + vec2(lp.y * 0.22, -lp.y * 0.18);
	float n1 = fbm(cp);
	float n2 = fbm(cp * 1.4 + vec2(7.3, -4.2));
	vec3 camo = c_base;
	camo = mix(camo, c_pat1, smoothstep(0.50, 0.56, n1));
	camo = mix(camo, c_pat2, smoothstep(0.58, 0.64, n2) * (1.0 - smoothstep(0.50, 0.56, n1)));

	vec3 col = camo * a_alb;
	float met = 0.16 + t_wear * 0.52;
	float rgh = clamp(0.68 + (t_rgh - 0.72) * 0.45, 0.24, 0.96);
	vec3 nmap = a_nor;
	float ndepth = 0.75;
	float cc = 0.0;

	if (part_kind == 0) {
		// HULL: Tracks & roadwheels on outer lower suspension + heavy mud/dust splatter near ground!
		float is_track = smoothstep(1.68, 1.92, abs(lp.x)) * smoothstep(1.48, 1.22, lp.y);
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
		ndepth = mix(0.55, 0.32, msl_mask);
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
