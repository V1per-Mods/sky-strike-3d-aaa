shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// ============================================================================
// Multi-Zone Photorealistic Aircraft PBR Shader (1-to-1 Real-World Liveries)
// Separate PBR textures & physical materials per aircraft zone:
//  1) Airframe riveted sheet-metal panels, service hatches, vents, oil streaks
//  2) Dielectric composite radome with metallic lightning diverter strips
//  3) Tinted canopy glass (Fresnel + clearcoat) + metallic titanium bow frames
//  4) Heat-tempered titanium/steel rear engine bay with iridescence & soot
//  5) Matte anti-glare nose panel, gun-port blast plate & intake lips
//  6) National insignia (wings + vertical tails), stenciled bort numbers &
//     warning markings (DANGER / NO STEP)
//  7) Per-instance dynamic battle-damage scorch & seamless control-surface UVs
// ============================================================================

uniform vec3 base_col : source_color = vec3(0.32, 0.39, 0.48);
uniform vec3 camo_col : source_color = vec3(0.20, 0.28, 0.40);
uniform vec3 camo_col2 : source_color = vec3(0.68, 0.76, 0.84);
uniform vec3 belly_col : source_color = vec3(0.64, 0.78, 0.88);
uniform vec3 radome_col : source_color = vec3(0.92, 0.94, 0.96);
uniform vec3 accent_col : source_color = vec3(0.86, 0.16, 0.14);
uniform vec3 canopy_col : source_color = vec3(0.18, 0.28, 0.36);

// 0=Pixel (Su-57 T-50), 1=Multi-tone Splinter/Tactical (Su-27/30/MiG-29/Su-25/F-4E),
// 2=2-Tone USAF Mod Eagle/Raptor/Viper, 3=Stealth Have-Glass V + RAM tape (F-35/F-117),
// 4=Clean/Naval/White Swan/Bare Metal (F-14D/FA-18E/MiG-15/Tu-160),
// 5=Hypersonic Titanium (SR-71/72), 6=VKS RF "Eggplant" / Баклажан (Su-35S/Su-34)
uniform int camo_type = 6;
uniform int faction_id = 0; // 0=RU Red Star, 1=US Star-and-Bar
uniform int bort_num = 27;  // 2-digit stenciled tactical tail/nose number (01..99)
uniform float paint_metallic = 0.22;
uniform float paint_roughness = 0.42;
uniform float is_wing = 0.0;
uniform float wing_side = 0.0;

// Per-aircraft calibrated local-space regions (from mesh_rig.json)
uniform float radome_z = -7.1;
uniform float canopy_z0 = -6.3;
uniform float canopy_z1 = -2.0;
uniform float canopy_x = 1.0;
uniform float canopy_y = 0.32;
uniform float exhaust_z = 7.4;
uniform float exhaust_y_max = 0.25;
uniform float exhaust_x_max = 3.05;
uniform float roundel_x = 3.85;
uniform float roundel_z = 2.75;

// Dedicated multi-layer PBR texture suite
uniform sampler2D panel_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D panel_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D panel_rough_wear : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ti_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ti_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D radome_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

instance uniform float damage_level = 0.0;
instance uniform vec3 lpos_offset = vec3(0.0);

varying vec3 v_lpos;
varying vec3 v_lnorm;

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

float fbm(vec2 p) {
	float v = 0.0;
	v += vnoise(p) * 0.55;
	v += vnoise(p * 2.13 + vec2(3.7, 1.9)) * 0.30;
	v += vnoise(p * 4.41 - vec2(2.3, 5.1)) * 0.15;
	return v;
}

float sd_star5(vec2 p, float r, float rf) {
	const vec2 k1 = vec2(0.809016994375, -0.587785252292);
	const vec2 k2 = vec2(-k1.x, k1.y);
	p.x = abs(p.x);
	p -= 2.0 * max(dot(k1, p), 0.0) * k1;
	p -= 2.0 * max(dot(k2, p), 0.0) * k2;
	p.x = abs(p.x);
	p.y -= r;
	vec2 ba = rf * vec2(-k1.y, k1.x) - vec2(0.0, 1.0);
	float h = clamp(dot(p, ba) / dot(ba, ba), 0.0, r);
	return length(p - ba * h) * sign(p.y * ba.x - p.x * ba.y);
}

// Clean 7-segment aviation stencil digit (u,v in [0..1])
float stencil_digit(vec2 uv, int d) {
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) return 0.0;
	int mask = 0;
	// bits: 0=top, 1=mid, 2=bot, 3=TL, 4=TR, 5=BL, 6=BR
	if (d == 0) mask = 1 | 4 | 8 | 16 | 32 | 64;
	else if (d == 1) mask = 16 | 64;
	else if (d == 2) mask = 1 | 2 | 4 | 16 | 32;
	else if (d == 3) mask = 1 | 2 | 4 | 16 | 64;
	else if (d == 4) mask = 2 | 8 | 16 | 64;
	else if (d == 5) mask = 1 | 2 | 4 | 8 | 64;
	else if (d == 6) mask = 1 | 2 | 4 | 8 | 32 | 64;
	else if (d == 7) mask = 1 | 16 | 64;
	else if (d == 8) mask = 127;
	else mask = 1 | 2 | 4 | 8 | 16 | 64;
	float t = 0.16;
	float on = 0.0;
	if ((mask & 1) != 0 && uv.y > 1.0 - t && uv.x > 0.10 && uv.x < 0.90) on = 1.0;
	if ((mask & 2) != 0 && abs(uv.y - 0.5) < t * 0.52 && uv.x > 0.12 && uv.x < 0.88) on = 1.0;
	if ((mask & 4) != 0 && uv.y < t && uv.x > 0.10 && uv.x < 0.90) on = 1.0;
	if ((mask & 8) != 0 && uv.x < t * 1.15 && uv.y > 0.52 && uv.y < 0.94) on = 1.0;
	if ((mask & 16) != 0 && uv.x > 1.0 - t * 1.15 && uv.y > 0.52 && uv.y < 0.94) on = 1.0;
	if ((mask & 32) != 0 && uv.x < t * 1.15 && uv.y > 0.06 && uv.y < 0.48) on = 1.0;
	if ((mask & 64) != 0 && uv.x > 1.0 - t * 1.15 && uv.y > 0.06 && uv.y < 0.48) on = 1.0;
	return on;
}

float draw_bort_number(vec2 uv, int num) {
	int d1 = clamp((num / 10) % 10, 0, 9);
	int d2 = clamp(num % 10, 0, 9);
	float a = stencil_digit(vec2(uv.x * 2.25, uv.y), d1);
	float b = stencil_digit(vec2((uv.x - 0.54) * 2.25, uv.y), d2);
	return max(a, b);
}

void vertex() {
	v_lpos = VERTEX;
	v_lnorm = normalize(NORMAL);
}

void fragment() {
	float is_ctrl = step(0.01, dot(lpos_offset, lpos_offset));
	vec3 lp = (is_ctrl > 0.5) ? (lpos_offset + v_lpos * 0.667) : v_lpos;
	if (is_wing > 0.5) {
		lp.x += wing_side * 4.8;
		lp.z += 2.4;
	}
	vec3 ln = normalize(v_lnorm);
	if (!FRONT_FACING) {
		ln = -ln;
	}
	vec2 xz = lp.xz;
	vec2 sym_xz = vec2(abs(lp.x), lp.z);

	// Triplanar-friendly aircraft skin UVs (crisp panel lines & oil streaks aligned to airflow Z!)
	vec2 skin_uv = (abs(ln.x) > 0.68) ? vec2(lp.y * 0.26, lp.z * 0.18) : vec2(lp.x * 0.22, lp.z * 0.18);
	vec3 pan_alb = texture(panel_albedo, skin_uv).rgb;
	vec3 pan_nor = texture(panel_normal, skin_uv).rgb;
	vec3 pan_rwg = texture(panel_rough_wear, skin_uv).rgb;
	float tex_rgh = pan_rwg.r;
	float tex_wear = pan_rwg.g;
	float tex_grime = pan_rwg.b;

	// =========================================================================
	// 1. REAL-WORLD 1-TO-1 CAMOUFLAGE & LIVERY PATTERNS (7 distinct schemes!)
	// =========================================================================
	vec3 col = base_col;
	float panel_tone = (hash21(floor(vec2(lp.x * 0.55, lp.z * 0.36))) - 0.5) * 0.04;

	if (camo_type == 0) {
		// Su-57 T-50-9 "Shark" digital pixel stealth camo (dark dorsal spine + light perimeter!)
		vec2 cell = floor(xz * 0.72);
		float h = hash21(cell + vec2(3.0, 7.0));
		float spine_mask = smoothstep(3.8, 1.4, abs(lp.x)) * smoothstep(-6.8, -2.6, lp.z);
		if (spine_mask > 0.42 && h > 0.26) {
			col = camo_col;
		} else if (abs(lp.x) > 1.8 && h < 0.36) {
			col = camo_col2;
		}
		if (abs(lp.x) > 3.6 && abs(lp.z - 2.0) < 2.8 && h > 0.56) {
			col = camo_col;
		}
	} else if (camo_type == 1) {
		// Multi-tone tactical splinter / Flanker / Fulcrum / Frogfoot / SEA Phantom camo
		vec2 p1 = vec2(xz.x * 0.24 + xz.y * 0.13, xz.y * 0.22 - xz.x * 0.15);
		float n1 = fbm(p1);
		float n2 = fbm(p1 * 1.42 + vec2(9.1, -3.7));
		col = mix(col, camo_col, smoothstep(0.49, 0.54, n1));
		col = mix(col, camo_col2, smoothstep(0.56, 0.61, n2) * (1.0 - smoothstep(0.49, 0.54, n1)));
	} else if (camo_type == 2) {
		// 2-Tone USAF Mod Eagle / F-22 Raptor metallic RAM / F-16C Viper
		float n = fbm(xz * 0.20 + vec2(1.7, 2.9));
		float spine = smoothstep(2.5, 0.80, abs(lp.x)) * smoothstep(-6.5, -2.2, lp.z);
		col = mix(base_col, camo_col, smoothstep(0.44, 0.54, n + spine * 0.26));
		// Subtle lighter leading/trailing RAM edge tape (signature F-22 look!)
		float edge_hi = smoothstep(roundel_x * 0.80, roundel_x * 1.30, abs(lp.x)) * smoothstep(-1.4, 0.4, lp.z) * smoothstep(6.4, 4.4, lp.z);
		col = mix(col, camo_col2, edge_hi * 0.34);
	} else if (camo_type == 3) {
		// Have-Glass V Stealth with sawtooth RAM seam tape (F-35A / F-117A)
		vec2 p = xz * 0.48;
		float zigzag = abs(fract(p.x + p.y * 0.82) - 0.5);
		float seam_x = smoothstep(0.056, 0.0, abs(fract(lp.x * 0.34) - 0.5));
		float seam_z = smoothstep(0.056, 0.0, abs(fract(lp.z * 0.24) - 0.5));
		float ram_tape = max(seam_x, seam_z) * smoothstep(0.16, 0.30, zigzag);
		col = mix(base_col, camo_col, smoothstep(0.38, 0.62, fbm(xz * 0.28)));
		col = mix(col, camo_col2, ram_tape * 0.72);
	} else if (camo_type == 4) {
		// Clean high-vis / Naval Jolly Rogers (F-14D / F/A-18E) / Bare Silver MiG-15 / White Swan Tu-160
		col = base_col;
		if (ln.y < 0.55 && lp.y > 0.58 && lp.z > 2.8 && is_wing < 0.5) {
			col = camo_col;
			if (lp.y > 1.28) {
				col = accent_col;
			}
		}
		if (abs(lp.x) > roundel_x * 1.12 && abs(lp.z - roundel_z) < 1.9) {
			col = mix(col, accent_col, 0.46);
		}
	} else if (camo_type == 5) {
		// Hypersonic black titanium heat-treated skin with crisp aero stripes (SR-71 / SR-72)
		float sheen = fbm(xz * 0.38) * 0.14;
		col = base_col + vec3(sheen * 0.35, sheen * 0.48, sheen * 0.72);
		float stripe_body = smoothstep(0.16, 0.06, abs(abs(lp.x) - 1.32)) * smoothstep(-6.0, -4.4, lp.z) * smoothstep(7.2, 5.4, lp.z);
		float stripe_wing = smoothstep(0.14, 0.05, abs(abs(lp.x) - 3.20)) * smoothstep(0.4, 1.4, lp.z) * smoothstep(6.2, 4.8, lp.z);
		float stripe_edge = smoothstep(0.19, 0.06, abs(lp.z - 4.7)) * smoothstep(1.2, 2.0, abs(lp.x));
		col = mix(col, accent_col, clamp(stripe_body + stripe_wing * 0.85, 0.0, 1.0));
		col = mix(col, camo_col2, stripe_edge * 0.52);
	} else {
		// VKS RF "Баклажан" (Eggplant Dark Slate-Blue upper + pale sky-blue underside, Su-35S / Su-34)
		float subt = fbm(xz * 0.30 + vec2(2.3, -4.1));
		col = mix(base_col, camo_col, smoothstep(0.32, 0.72, subt) * 0.58);
		// Subtle lighter dielectric leading-edge & wingtip fairing accents (authentic Su-35S!)
		float tip_panel = smoothstep(roundel_x * 1.25, roundel_x * 1.48, abs(lp.x));
		col = mix(col, camo_col2, tip_panel * 0.25);
	}

	// Counter-shaded sky-blue / light-gray underside with crisp waterline wrap on flanks!
	float belly_cut = (camo_type == 6) ? smoothstep(0.10, -0.26, ln.y + lp.y * 0.12) : smoothstep(-0.12, -0.52, ln.y);
	col = mix(col, belly_col, belly_cut);

	// Apply real riveted sheet-metal albedo texture + panel variations + operational weathering
	col = (col + vec3(panel_tone)) * mix(vec3(1.0), pan_alb, 0.82);

	// Matte dark anti-glare strip right ahead of windshield (real fighter cockpit detail!)
	float ag_mask = 0.0;
	if (is_wing < 0.5 && is_ctrl < 0.5 && ln.y > 0.35) {
		float ag_z = smoothstep(radome_z + 0.15, radome_z + 0.55, lp.z) * smoothstep(canopy_z0 + 0.35, canopy_z0 - 0.15, lp.z);
		float ag_x = smoothstep(canopy_x * 0.92, canopy_x * 0.45, abs(lp.x));
		ag_mask = ag_z * ag_x * smoothstep(0.35, 0.70, ln.y);
		col = mix(col, vec3(0.08, 0.09, 0.10), ag_mask * 0.88);
	}

	// =========================================================================
	// 2. NATIONAL INSIGNIA (WINGS + VERTICAL TAILS), BORT NUMBERS & STENCILS
	// =========================================================================
	// Squadron tail fin accent stripe + tail red star / USAF marking
	if (is_wing < 0.5 && is_ctrl < 0.5 && abs(ln.x) > 0.60 && lp.y > 0.65 && lp.z > 3.2 && lp.z < 9.5) {
		float fin_stripe = smoothstep(0.12, 0.03, abs(lp.y - 1.52));
		col = mix(col, accent_col, fin_stripe * 0.90);
		// Red star on vertical tail fin (VKS RF!)
		if (faction_id == 0) {
			vec2 fp = vec2((lp.z - 6.3) * 0.95, (lp.y - 2.35) * 0.95);
			if (length(fp) < 0.85) {
				if (sd_star5(fp, 0.46, 0.40) < 0.0) col = vec3(0.84, 0.10, 0.10);
				if (sd_star5(fp, 0.38, 0.40) < 0.0) col = vec3(0.96, 0.97, 0.99);
				if (sd_star5(fp, 0.30, 0.40) < 0.0) col = vec3(0.88, 0.11, 0.11);
			}
		}
	}

	// Stenciled 2-digit tactical BORT NUMBER on nose flanks!
	if (is_wing < 0.5 && is_ctrl < 0.5 && abs(ln.x) > 0.52 && lp.y > -0.65 && lp.y < 0.65) {
		float nz0 = mix(radome_z, canopy_z0, 0.25);
		float nz1 = nz0 + 1.55;
		if (lp.z > nz0 && lp.z < nz1) {
			float bu = (lp.x > 0.0) ? (lp.z - nz0) / 1.55 : (nz1 - lp.z) / 1.55;
			float bv = (lp.y + 0.38) / 0.68;
			float dig = draw_bort_number(vec2(bu, bv), bort_num);
			if (dig > 0.5) {
				vec3 num_col = (faction_id == 0) ? vec3(0.88, 0.14, 0.12) : vec3(0.16, 0.18, 0.22);
				if (camo_type == 3 || camo_type == 5) num_col = vec3(0.68, 0.72, 0.78);
				col = mix(col, num_col, 0.92);
			}
		}
	}

	// Technical warning stencils: red/yellow DANGER triangles near air intakes + NO STEP wing strips
	if (is_wing < 0.5 && is_ctrl < 0.5 && abs(ln.x) > 0.58 && abs(lp.z - (canopy_z1 + 1.0)) < 0.42 && abs(lp.y + 0.15) < 0.32) {
		float st_box = step(0.12, fract(lp.z * 6.0)) * step(0.25, fract(lp.y * 8.0));
		col = mix(col, vec3(0.92, 0.20, 0.14), st_box * 0.55);
	}
	if (is_ctrl < 0.5 && ln.y > 0.68 && abs(lp.x) > 2.2 && abs(lp.x) < roundel_x + 1.6 && abs(lp.z - (roundel_z - 1.25)) < 0.055) {
		// Dashed red "NO STEP" wing warning line
		if (fract(abs(lp.x) * 2.5) > 0.35) {
			col = mix(col, vec3(0.82, 0.16, 0.14), 0.72);
		}
	}

	// Wing National Insignia (RU Red Star / USAF Star-and-Bar) — calibrated per jet!
	if (is_ctrl < 0.5 && ln.y > 0.52 && abs(lp.x) > 1.6 && lp.z > -1.0 && lp.z < 6.8) {
		vec2 center = vec2(roundel_x, roundel_z);
		if (is_wing > 0.5) {
			center = vec2(7.6, 3.6);
		}
		vec2 rp = (sym_xz - center);
		rp.y = -rp.y;
		if (length(rp) < 1.15) {
			if (faction_id == 0) {
				float d_outer = sd_star5(rp, 0.62, 0.40);
				float d_white = sd_star5(rp, 0.52, 0.40);
				float d_red   = sd_star5(rp, 0.42, 0.40);
				if (d_outer < 0.0) col = vec3(0.84, 0.10, 0.10);
				if (d_white < 0.0) col = vec3(0.95, 0.96, 0.98);
				if (d_red   < 0.0) col = vec3(0.88, 0.11, 0.11);
			} else {
				float r_circ = length(rp);
				bool in_bar   = abs(rp.x) < 0.88 && abs(rp.y) < 0.20;
				bool in_bar_w = abs(rp.x) < 0.79 && abs(rp.y) < 0.13;
				bool in_bar_r = abs(rp.x) < 0.79 && abs(rp.y) < 0.05;
				if (in_bar || r_circ < 0.44) col = vec3(0.10, 0.18, 0.42);
				if (in_bar_w) col = vec3(0.94, 0.95, 0.98);
				if (in_bar_r) col = vec3(0.82, 0.12, 0.14);
				if (r_circ < 0.38) col = vec3(0.10, 0.18, 0.42);
				if (sd_star5(rp, 0.33, 0.40) < 0.0) col = vec3(0.95, 0.96, 0.99);
			}
		}
	}

	// =========================================================================
	// 3. BASE PBR PROPERTIES + EDGE CHIPPING + GUN-PORT BLAST SOOT
	// =========================================================================
	float met = clamp(paint_metallic + panel_tone * 0.35 + tex_wear * 0.48, 0.0, 0.94);
	float rgh = clamp(paint_roughness + (tex_rgh - 0.46) * 0.42 + tex_grime * 0.18, 0.12, 0.92);
	float spec = 0.54;
	float clearcoat_val = 0.10;
	float normal_depth = 0.52;
	vec3 nmap = pan_nor;
	vec3 emis = vec3(0.0);

	// Anti-glare panel is dead matte
	rgh = mix(rgh, 0.88, ag_mask);
	met = mix(met, 0.04, ag_mask);

	// Bare aluminum paint erosion along forward leading edges & chipped panel edges
	float lead_wear = smoothstep(-0.70, -0.94, ln.z) * smoothstep(1.2, 2.8, abs(lp.x));
	float bare_metal = clamp(lead_wear * 0.42 + tex_wear * 0.35, 0.0, 0.65);
	col = mix(col, vec3(0.76, 0.79, 0.83), bare_metal * 0.45);
	met = mix(met, 0.76, bare_metal);
	rgh = mix(rgh, 0.24, bare_metal);

	// Gun-port stainless blast plate & powder soot streak (right LERX/fuselage shoulder)
	if (is_wing < 0.5 && is_ctrl < 0.5 && lp.x > 0.75 && lp.x < 1.95 && lp.y > -0.15 && lp.y < 0.85) {
		float gun_m = smoothstep(canopy_z1 + 0.2, canopy_z1 + 0.8, lp.z) * smoothstep(canopy_z1 + 2.8, canopy_z1 + 1.1, lp.z);
		if (gun_m > 0.05) {
			vec3 gun_steel = mix(vec3(0.28, 0.29, 0.31), vec3(0.08, 0.07, 0.07), smoothstep(canopy_z1 + 0.7, canopy_z1 + 2.1, lp.z));
			col = mix(col, gun_steel, gun_m * 0.78);
			met = mix(met, 0.72, gun_m * 0.6);
			rgh = mix(rgh, 0.58, gun_m * 0.6);
		}
	}

	// =========================================================================
	// 4. DEDICATED SUB-MATERIAL ZONES (Radome / Canopy / Titanium Engine Bay)
	// =========================================================================
	if (is_wing < 0.5 && is_ctrl < 0.5) {
		// ZONE A: DIELECTRIC COMPOSITE RADOME + LIGHTNING DIVERTER STRIPS
		if (lp.z < radome_z + 0.22) {
			float rad_m = smoothstep(radome_z + 0.08, radome_z - 0.16, lp.z);
			vec2 rad_uv = vec2(atan(lp.y, lp.x) * 0.64, lp.z * 0.45);
			vec3 r_nor = texture(radome_normal, rad_uv).rgb;
			// Metallic lightning diverter strips along radome
			float ang_strip = abs(fract((atan(lp.y, lp.x) / 6.28318 + 0.5) * 6.0) - 0.5);
			float strip_m = smoothstep(0.032, 0.012, ang_strip) * smoothstep(radome_z - 1.6, radome_z - 0.3, lp.z) * rad_m;
			vec3 rad_c = mix(radome_col * (0.94 + 0.06 * vnoise(lp.xz * 2.0)), vec3(0.70, 0.73, 0.77), strip_m);
			col = mix(col, rad_c, rad_m);
			met = mix(met, mix(0.03, 0.78, strip_m), rad_m);
			rgh = mix(rgh, mix(0.48, 0.24, strip_m), rad_m);
			nmap = mix(nmap, r_nor, rad_m);
			normal_depth = mix(normal_depth, 0.36, rad_m);
		}
		// Steel radome attachment seam ring
		float nose_ring = smoothstep(0.11, 0.03, abs(lp.z - radome_z));
		col = mix(col, mix(vec3(0.42, 0.44, 0.48), accent_col, camo_type == 4 ? 0.85 : 0.30), nose_ring);
		met = mix(met, 0.65, nose_ring * 0.6);

		// ZONE B: CRISP TRANSPARENT CANOPY CUTOUT (pure glass on canopy_glass pass; razor-sharp metal bow frames stay solid!)
		float c_zf = smoothstep(canopy_z0 - 0.12, canopy_z0 + 0.18, lp.z);
		float c_zr = smoothstep(canopy_z1 + 0.14, canopy_z1 - 0.20, lp.z);
		float c_x  = smoothstep(canopy_x + 0.06, canopy_x * 0.76, abs(lp.x));
		float c_y  = smoothstep(canopy_y - 0.04, canopy_y + 0.12, lp.y) * smoothstep(0.05, 0.26, ln.y);
		float canopy_m = c_zf * c_zr * c_x * c_y;
		if (canopy_m > 0.26) {
			float glass_f = smoothstep(0.32, 0.56, canopy_m);
			float z_arch = mix(canopy_z0, canopy_z1, 0.38);
			float bow_mid = smoothstep(0.095, 0.032, abs(lp.z - z_arch));
			float bow_rim = smoothstep(0.50, 0.34, canopy_m);
			float frame_m = max(bow_mid, bow_rim) * smoothstep(0.26, 0.44, canopy_m);
			// Cut out pure glass window cleanly so NO hull texture ever covers the windshield!
			if (glass_f > 0.48 && frame_m < 0.44) {
				discard;
			}
			// Crisp dark metallic titanium canopy frame & bezel rim
			vec3 frame_c = vec3(0.13, 0.15, 0.19);
			float fm_blend = clamp(max(frame_m, glass_f * 0.90), 0.0, 1.0);
			col = mix(col, frame_c, fm_blend);
			met = mix(met, 0.78, fm_blend);
			rgh = mix(rgh, 0.26, fm_blend);
			normal_depth = mix(normal_depth, 0.10, fm_blend);
		}

		// ZONE C: HEAT-TEMPERED TITANIUM / STEEL ENGINE BAY & EXHAUST FAIRINGS (clamped strictly to engine nacelle height & width!)
		if (lp.z > exhaust_z - 0.55 && abs(lp.x) < exhaust_x_max + 0.15 && lp.y < exhaust_y_max + 0.15) {
			float ex_y = smoothstep(exhaust_y_max + 0.12, exhaust_y_max - 0.18, lp.y);
			float ex_x = smoothstep(exhaust_x_max + 0.12, max(0.35, exhaust_x_max - 0.28), abs(lp.x));
			float ex_m = smoothstep(exhaust_z - 0.15, exhaust_z + 0.42, lp.z) * ex_x * ex_y;
			vec2 ti_uv = vec2(lp.x * 0.42, lp.z * 0.34);
			vec3 ti_c = texture(ti_albedo, ti_uv).rgb;
			vec3 ti_n = texture(ti_normal, ti_uv).rgb;
			// Exhaust soot darkening near trailing lip
			float soot = smoothstep(exhaust_z + 1.0, exhaust_z + 2.4, lp.z) * 0.42;
			ti_c *= (1.0 - soot);
			col = mix(col, ti_c, ex_m);
			met = mix(met, 0.88 * (1.0 - soot * 0.6), ex_m);
			rgh = mix(rgh, 0.22 + soot * 0.45, ex_m);
			nmap = mix(nmap, ti_n, ex_m);
			normal_depth = mix(normal_depth, 0.65, ex_m);
		}
	}

	// =========================================================================
	// 5. PER-INSTANCE DYNAMIC BATTLE DAMAGE SCORCH & EMBERS
	// =========================================================================
	if (damage_level > 0.02) {
		float dnoise = fbm(lp.xz * 0.85 + vec2(4.2, -1.7));
		float hole = smoothstep(0.82 - damage_level * 0.52, 0.90 - damage_level * 0.42, dnoise);
		float burn_ring = smoothstep(0.68 - damage_level * 0.48, 0.82 - damage_level * 0.50, dnoise);
		col = mix(col, vec3(0.08, 0.07, 0.07), burn_ring * 0.72 * damage_level);
		col = mix(col, vec3(0.03, 0.03, 0.035), hole * 0.88);
		rgh = mix(rgh, 0.90, burn_ring * 0.65 * damage_level);
		met = mix(met, 0.10, burn_ring * 0.65 * damage_level);
		if (damage_level > 0.65) {
			float ember = hole * (damage_level - 0.65) * 2.5 * (0.7 + 0.3 * sin(TIME * 11.0 + lp.z * 3.0));
			emis += vec3(1.0, 0.28, 0.04) * ember;
		}
	}

	ALBEDO = clamp(col, vec3(0.025), vec3(0.98));
	METALLIC = clamp(met, 0.0, 1.0);
	ROUGHNESS = clamp(rgh, 0.03, 0.96);
	SPECULAR = spec;
	CLEARCOAT = clearcoat_val;
	CLEARCOAT_ROUGHNESS = 0.06;
	NORMAL_MAP = nmap;
	NORMAL_MAP_DEPTH = normal_depth;
	EMISSION = emis;
}
