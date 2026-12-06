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
uniform float weather_wetness = 0.0; // 0 = dry, 0.55..0.72 = storm rain-slick reflections
uniform float is_wing = 0.0;
uniform float wing_side = 0.0;

// Per-aircraft calibrated local-space regions (from mesh_rig.json)
uniform float radome_z = -7.1;
uniform float canopy_z0 = -6.3;
uniform float canopy_z1 = -2.0;
uniform float canopy_x = 1.0;
uniform float canopy_y = 0.32;
uniform float canopy_floor_y = 0.16;
uniform float canopy_z_front_y_drop = 0.0;
uniform float has_bow_arch = 1.0;
uniform vec3 interior_col : source_color = vec3(0.09, 0.11, 0.13);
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
// Localized War Thunder battle damage: exact impact spots (xyz=local pos, w=radius), zone severity, & structural rip-off planes!
instance uniform vec4 dmg_hit0 = vec4(0.0);
instance uniform vec4 dmg_hit1 = vec4(0.0);
instance uniform vec4 dmg_hit2 = vec4(0.0);
instance uniform vec4 dmg_hit3 = vec4(0.0);
instance uniform vec4 dmg_zones = vec4(0.0); // x=wing_l, y=wing_r, z=tail, w=engine
instance uniform vec4 tear_cuts = vec4(99.0, 99.0, 99.0, 0.0); // x=left cut |x|, y=right cut |x|, z=tail cut z, w=nose dmg

varying vec3 v_lpos;
varying vec3 v_lnorm;
varying vec3 v_cam_lpos;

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
	v_cam_lpos = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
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
		// Have-Glass V Stealth with anti-aliased sawtooth RAM seam tape (F-35A / F-117A)
		vec2 p = xz * 0.48;
		float zigzag = abs(fract(p.x + p.y * 0.82) - 0.5);
		float s_aa_x = max(fwidth(lp.x * 0.34), 0.008);
		float s_aa_z = max(fwidth(lp.z * 0.24), 0.008);
		float seam_x = smoothstep(0.056 + s_aa_x, max(0.0, 0.012 - s_aa_x), abs(fract(lp.x * 0.34) - 0.5));
		float seam_z = smoothstep(0.056 + s_aa_z, max(0.0, 0.012 - s_aa_z), abs(fract(lp.z * 0.24) - 0.5));
		float ram_fade = 1.0 - clamp((s_aa_x + s_aa_z) * 4.5, 0.0, 0.85);
		float ram_tape = max(seam_x, seam_z) * smoothstep(0.16, 0.30, zigzag) * ram_fade;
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
	} else if (camo_type == 6) {
		// VKS RF "Баклажан" (Eggplant Dark Slate-Blue upper + pale sky-blue underside, Su-35S / Su-34)
		float subt = fbm(xz * 0.30 + vec2(2.3, -4.1));
		col = mix(base_col, camo_col, smoothstep(0.32, 0.72, subt) * 0.58);
		// Subtle lighter dielectric leading-edge & wingtip fairing accents (authentic Su-35S!)
		float tip_panel = smoothstep(roundel_x * 1.25, roundel_x * 1.48, abs(lp.x));
		col = mix(col, camo_col2, tip_panel * 0.25);
	} else {
		// Ukrainian Air Force (ПС ЗСУ) crisp multi-scale digital pixel camouflage (Su-27 / MiG-29 / Su-25 / Mirage 2000-5F!)
		vec2 c_big = floor(vec2(xz.x * 0.52, xz.y * 0.38));
		vec2 c_med = floor(vec2(xz.x * 1.15, xz.y * 0.85));
		vec2 c_sml = floor(vec2(xz.x * 2.30, xz.y * 1.75));
		float hb = hash21(c_big + vec2(11.3, 5.7));
		float hm = hash21(c_med + vec2(23.1, 17.9));
		float hs = hash21(c_sml + vec2(41.7, 9.3));
		float px_v = hb * 0.58 + hm * 0.30 + hs * 0.12;
		if (px_v > 0.62) {
			col = camo_col;
		} else if (px_v < 0.33) {
			col = camo_col2;
		}
		// Subtle dark spine accent along centerline pixel blocks
		if (abs(lp.x) < 1.35 && lp.z > -4.5 && lp.z < 5.5 && hm > 0.68) {
			col = camo_col;
		}
	}

	// Counter-shaded sky-blue / light-gray underside with crisp waterline wrap on flanks!
	float belly_cut = (camo_type == 6) ? smoothstep(0.10, -0.26, ln.y + lp.y * 0.12) : smoothstep(-0.12, -0.52, ln.y);
	col = mix(col, belly_col, belly_cut);

	// Apply real riveted sheet-metal albedo texture + panel variations + operational weathering
	col = (col + vec3(panel_tone)) * mix(vec3(1.0), pan_alb, 0.82);

	// Matte dark anti-glare strip right ahead of windshield (never overlaps canopy glass!)
	float sill_y_ref = canopy_y - canopy_z_front_y_drop * smoothstep(canopy_z0 + 0.72, canopy_z0, lp.z);
	float ag_mask = 0.0;
	if (is_wing < 0.5 && is_ctrl < 0.5 && ln.y > 0.35 && lp.z < canopy_z0 + 0.04) {
		float ag_z = smoothstep(radome_z + 0.15, radome_z + 0.55, lp.z) * smoothstep(canopy_z0 + 0.04, canopy_z0 - 0.22, lp.z);
		float ag_x = smoothstep(canopy_x * 0.92, canopy_x * 0.45, abs(lp.x));
		ag_mask = ag_z * ag_x * smoothstep(0.35, 0.70, ln.y);
		col = mix(col, vec3(0.08, 0.09, 0.10), ag_mask * 0.88);
	}

	// =========================================================================
	// 2. NATIONAL INSIGNIA (WINGS + VERTICAL TAILS), BORT NUMBERS & STENCILS
	// =========================================================================
	// Squadron tail fin accent stripe + tail red star / UA fin flash
	if (is_wing < 0.5 && is_ctrl < 0.5 && abs(ln.x) > 0.60 && lp.y > 0.45 && lp.z > 3.2 && lp.z < 9.6) {
		if (faction_id == 2) {
			// Ukrainian Air Force (ПС ЗСУ) crisp blue-over-yellow tail fin flash + golden tryzub crest!
			float fy_c = clamp(1.62, 1.0, 2.2);
			vec2 fp = vec2(lp.z - 6.85, lp.y - fy_c);
			float d_flag = max(abs(fp.x) - 0.78, abs(fp.y) - 0.38);
			float faa = max(length(vec2(fwidth(fp.x), fwidth(fp.y))) * 0.85, 0.006);
			if (d_flag < 0.08) {
				vec3 fcol = (fp.y >= 0.0) ? vec3(0.03, 0.34, 0.78) : vec3(0.98, 0.82, 0.08);
				col = mix(col, vec3(0.95, 0.96, 0.98), smoothstep(faa, -faa, d_flag - 0.028));
				col = mix(col, fcol, smoothstep(faa, -faa, d_flag));
				// Crisp mini tryzub trident silhouette centered on blue-yellow crest
				float tr_c = max(abs(fp.x) - 0.045, abs(fp.y) - 0.20);
				float tr_l = max(abs(abs(fp.x) - 0.145) - 0.038, abs(fp.y - 0.02) - 0.17);
				float tr_b = max(abs(fp.x) - 0.175, abs(fp.y + 0.14) - 0.038);
				float d_tr = min(tr_c, min(tr_l, tr_b));
				col = mix(col, vec3(0.98, 0.84, 0.12), smoothstep(faa, -faa, d_tr) * step(0.0, fp.y + 0.20));
			}
		} else {
			float fin_stripe = smoothstep(0.12, 0.03, abs(lp.y - 1.52));
			col = mix(col, accent_col, fin_stripe * 0.90);
			// Red star on vertical tail fin (VKS RF — analytical fwidth anti-aliasing for crisp 1080p!)
			if (faction_id == 0) {
				vec2 fp = vec2((lp.z - 6.3) * 0.95, (lp.y - 2.35) * 0.95);
				if (length(fp) < 0.85) {
					float faa = max(length(vec2(fwidth(fp.x), fwidth(fp.y))) * 0.85, 0.006);
					col = mix(col, vec3(0.84, 0.10, 0.10), smoothstep(faa, -faa, sd_star5(fp, 0.46, 0.40)));
					col = mix(col, vec3(0.96, 0.97, 0.99), smoothstep(faa, -faa, sd_star5(fp, 0.38, 0.40)));
					col = mix(col, vec3(0.88, 0.11, 0.11), smoothstep(faa, -faa, sd_star5(fp, 0.30, 0.40)));
				}
			}
		}
	}

	// Stenciled 2-digit tactical BORT NUMBER on nose flanks (excluded from canopy rim & glass!)
	bool near_canopy_mask = (lp.y > sill_y_ref - 0.08 && lp.z > canopy_z0 - 0.16 && lp.z < canopy_z1 + 0.12 && abs(lp.x) < canopy_x + 0.14);
	if (is_wing < 0.5 && is_ctrl < 0.5 && !near_canopy_mask && abs(ln.x) > 0.52 && lp.y > -0.65 && lp.y < 0.65) {
		float nz0 = mix(radome_z, canopy_z0, 0.25);
		float nz1 = nz0 + 1.55;
		if (lp.z > nz0 && lp.z < nz1) {
			float bu = (lp.x > 0.0) ? (lp.z - nz0) / 1.55 : (nz1 - lp.z) / 1.55;
			float bv = (lp.y + 0.38) / 0.68;
			float dig = draw_bort_number(vec2(bu, bv), bort_num);
			if (dig > 0.5) {
				vec3 num_col = (faction_id == 0) ? vec3(0.88, 0.14, 0.12) : ((faction_id == 2) ? vec3(0.06, 0.36, 0.84) : vec3(0.16, 0.18, 0.22));
				if (camo_type == 3 || camo_type == 5) num_col = vec3(0.68, 0.72, 0.78);
				col = mix(col, num_col, 0.92);
			}
		}
	}

	// Technical warning stencils: anti-aliased DANGER blocks & dashed NO STEP wing strips (zero 1080p shimmer!)
	if (is_wing < 0.5 && is_ctrl < 0.5 && abs(ln.x) > 0.58 && abs(lp.z - (canopy_z1 + 1.0)) < 0.44 && abs(lp.y + 0.15) < 0.34) {
		float sz_aa = max(fwidth(lp.z * 6.0), 0.04);
		float sy_aa = max(fwidth(lp.y * 8.0), 0.04);
		float st_fade = 1.0 - clamp(max(sz_aa, sy_aa) * 1.4, 0.0, 0.88);
		float fz = fract(lp.z * 6.0);
		float fy = fract(lp.y * 8.0);
		float st_box = smoothstep(0.12 - sz_aa, 0.12 + sz_aa, fz) * smoothstep(1.0, 1.0 - sz_aa, fz)
			* smoothstep(0.25 - sy_aa, 0.25 + sy_aa, fy) * smoothstep(1.0, 1.0 - sy_aa, fy) * st_fade;
		col = mix(col, vec3(0.92, 0.20, 0.14), st_box * 0.55);
	}
	if (is_ctrl < 0.5 && ln.y > 0.68 && abs(lp.x) > 2.2 && abs(lp.x) < roundel_x + 1.6 && abs(lp.z - (roundel_z - 1.25)) < 0.08) {
		float ns_z_aa = max(fwidth(lp.z), 0.008);
		float ns_x_aa = max(fwidth(abs(lp.x) * 2.5), 0.03);
		float ns_line = smoothstep(0.055 + ns_z_aa, max(0.0, 0.055 - ns_z_aa), abs(lp.z - (roundel_z - 1.25)));
		float fx_d = fract(abs(lp.x) * 2.5);
		float ns_dash = smoothstep(0.35 - ns_x_aa, 0.35 + ns_x_aa, fx_d) * smoothstep(1.0, 1.0 - ns_x_aa, fx_d);
		float ns_fade = 1.0 - clamp(ns_x_aa * 1.3, 0.0, 0.75);
		col = mix(col, vec3(0.82, 0.16, 0.14), ns_line * ns_dash * ns_fade * 0.72);
	}

	// Wing National Insignia (RU Red Star / USAF Star-and-Bar) — analytical fwidth AA (razor-smooth at 1080p!)
	if (is_ctrl < 0.5 && ln.y > 0.52 && abs(lp.x) > 1.6 && lp.z > -1.0 && lp.z < 6.8) {
		vec2 center = vec2(roundel_x, roundel_z);
		if (is_wing > 0.5) {
			center = vec2(7.6, 3.6);
		}
		vec2 rp = (sym_xz - center);
		rp.y = -rp.y;
		if (length(rp) < 1.18) {
			float raa = max(length(vec2(fwidth(rp.x), fwidth(rp.y))) * 0.85, 0.006);
			if (faction_id == 0) {
				col = mix(col, vec3(0.84, 0.10, 0.10), smoothstep(raa, -raa, sd_star5(rp, 0.62, 0.40)));
				col = mix(col, vec3(0.95, 0.96, 0.98), smoothstep(raa, -raa, sd_star5(rp, 0.52, 0.40)));
				col = mix(col, vec3(0.88, 0.11, 0.11), smoothstep(raa, -raa, sd_star5(rp, 0.42, 0.40)));
			} else if (faction_id == 2) {
				// Ukrainian Air Force (ПС ЗСУ) crisp blue-ring & golden-yellow-core wing roundel!
				float r_circ = length(rp);
				col = mix(col, vec3(0.95, 0.96, 0.98), smoothstep(raa, -raa, r_circ - 0.58));
				col = mix(col, vec3(0.03, 0.34, 0.78), smoothstep(raa, -raa, r_circ - 0.54));
				col = mix(col, vec3(0.98, 0.82, 0.08), smoothstep(raa, -raa, r_circ - 0.31));
			} else {
				float r_circ = length(rp);
				float d_bar   = max(abs(rp.x) - 0.88, abs(rp.y) - 0.20);
				float d_bar_w = max(abs(rp.x) - 0.79, abs(rp.y) - 0.13);
				float d_bar_r = max(abs(rp.x) - 0.79, abs(rp.y) - 0.05);
				col = mix(col, vec3(0.10, 0.18, 0.42), smoothstep(raa, -raa, min(d_bar, r_circ - 0.44)));
				col = mix(col, vec3(0.94, 0.95, 0.98), smoothstep(raa, -raa, d_bar_w));
				col = mix(col, vec3(0.82, 0.12, 0.14), smoothstep(raa, -raa, d_bar_r));
				col = mix(col, vec3(0.10, 0.18, 0.42), smoothstep(raa, -raa, r_circ - 0.38));
				col = mix(col, vec3(0.95, 0.96, 0.99), smoothstep(raa, -raa, sd_star5(rp, 0.33, 0.40)));
			}
		}
	}

	// =========================================================================
	// 3. BASE PBR PROPERTIES + EDGE CHIPPING + GUN-PORT BLAST SOOT
	// =========================================================================
	float met = clamp(paint_metallic + panel_tone * 0.35 + tex_wear * 0.48, 0.0, 0.94);
	float rgh = clamp(paint_roughness + (tex_rgh - 0.46) * 0.40 + tex_grime * 0.18, 0.10, 0.92);
	float spec = 0.62;
	// Per-livery realistic satin aviation lacquer / bare-metal / Have-Glass V reflection profile!
	float clearcoat_val = 0.24;
	float clearcoat_rgh = 0.18;
	if (camo_type == 4) {
		clearcoat_val = 0.48;
		clearcoat_rgh = 0.11;
		rgh = max(0.10, rgh - 0.05);
	} else if (camo_type == 3 || camo_type == 5) {
		// Stealth Have-Glass V / titanium metallic grazing sheen
		float ndv_g = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
		float hg_sheen = pow(1.0 - ndv_g, 3.0);
		clearcoat_val = 0.36 + hg_sheen * 0.22;
		clearcoat_rgh = 0.14;
		met = clamp(met + hg_sheen * 0.18, 0.0, 0.92);
	} else if (camo_type == 6) {
		// VKS RF "Eggplant" satin lacquer
		clearcoat_val = 0.34;
		clearcoat_rgh = 0.15;
	}
	// Grime dulls clearcoat naturally
	clearcoat_val *= clamp(1.0 - tex_grime * 0.72, 0.15, 1.0);
	float normal_depth = 0.52;
	vec3 nmap = pan_nor;
	vec3 emis = vec3(0.0);

	// Anti-glare panel is dead matte (zero reflection glare for the pilot!)
	rgh = mix(rgh, 0.90, ag_mask);
	met = mix(met, 0.03, ag_mask);
	clearcoat_val *= (1.0 - ag_mask);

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
			rgh = mix(rgh, mix(0.46, 0.20, strip_m), rad_m);
			clearcoat_val = mix(clearcoat_val, 0.08, rad_m * (1.0 - strip_m));
			nmap = mix(nmap, r_nor, rad_m);
			normal_depth = mix(normal_depth, 0.36, rad_m);
		}
		// Steel radome attachment seam ring
		float nose_ring = smoothstep(0.11, 0.03, abs(lp.z - radome_z));
		col = mix(col, mix(vec3(0.42, 0.44, 0.48), accent_col, camo_type == 4 ? 0.85 : 0.30), nose_ring);
		met = mix(met, 0.65, nose_ring * 0.6);

		// ZONE B: CRISP WATERTIGHT TRANSPARENT CANOPY CUTOUT (matched 1:1 with canopy_glass.gdshader!)
		// Note: Do NOT gate c_y on ln.y — steep vertical side panes, flat armored windscreens (A-10C/Su-25/F-14D),
		// and inner double-walled .obj glass sheets MUST ALL be discarded so zero livery texture ever paints onto glass!
		float c_zf = smoothstep(canopy_z0 - 0.08, canopy_z0 + 0.14, lp.z);
		float c_zr = smoothstep(canopy_z1 + 0.08, canopy_z1 - 0.16, lp.z);
		float c_x  = smoothstep(canopy_x + 0.04, canopy_x * 0.78, abs(lp.x));
		float c_y  = smoothstep(sill_y_ref - 0.03, sill_y_ref + 0.08, lp.y);
		float canopy_m = c_zf * c_zr * c_x * c_y;
		if (canopy_m > 0.24) {
			float glass_f = smoothstep(0.32, 0.56, canopy_m);
			float z_arch = mix(canopy_z0, canopy_z1, 0.36);
			float bow_mid = has_bow_arch * smoothstep(0.068, 0.022, abs(lp.z - z_arch));
			float bow_rim = smoothstep(0.54, 0.34, canopy_m);
			float frame_m = max(bow_mid, bow_rim) * smoothstep(0.24, 0.44, canopy_m);
			// Cut out ONLY the pure glass interior; canopy_glass overlaps under frame_m so ZERO razor slits open at edges!
			if (glass_f > 0.50 && frame_m < 0.42) {
				discard;
			}
			// Crisp dark metallic titanium canopy frame & bezel rim (zero hull rivets/camo bleeding onto bezel!)
			vec3 frame_c = vec3(0.10, 0.12, 0.15);
			float fm_blend = clamp(max(frame_m, glass_f * 0.96), 0.0, 1.0);
			col = mix(col, frame_c, fm_blend);
			met = mix(met, 0.74, fm_blend);
			rgh = mix(rgh, 0.26, fm_blend);
			clearcoat_val = mix(clearcoat_val, 0.35, fm_blend);
			normal_depth = mix(normal_depth, 0.03, fm_blend);
		}
		// Discard leftover baked low-poly .obj interior decks/bulkheads strictly inside the cockpit well
		// (e.g. Su-27SM/MiG-21/F-22A/F-14D/A-10C/Su-25SM internal slabs); sealed watertight by ExtCockpitTub below!
		float well_len = max(0.25, canopy_z1 - canopy_z0);
		float well_u = clamp((lp.z - canopy_z0) / well_len, 0.0, 1.0);
		float well_taper = mix(0.58, 1.0, sin(well_u * 3.14159265));
		if (lp.z > canopy_z0 + 0.18 && lp.z < canopy_z1 - 0.12
				&& abs(lp.x) < canopy_x * 0.78 * well_taper
				&& lp.y > canopy_floor_y - 0.08 && lp.y < sill_y_ref + 0.12
				&& abs(ln.x) < 0.80) {
			discard;
		}
		// Winding-independent geometric INSIDE-wall test (immune to inverted/mixed .obj triangle winding!):
		// Never paint sunlit exterior camo/rivets onto the inside wall of the fuselage seen through the canopy!
		if (lp.z > canopy_z0 - 0.22 && lp.z < canopy_z1 + 0.45
				&& abs(lp.x) < canopy_x * 1.18
				&& lp.y > canopy_floor_y - 0.32) {
			vec3 g_cross = cross(dFdx(v_lpos), dFdy(v_lpos));
			if (dot(g_cross, g_cross) > 1e-12) {
				vec3 fn = normalize(g_cross);
				vec3 to_cam = v_cam_lpos - v_lpos;
				if (dot(fn, to_cam) < 0.0) {
					fn = -fn;
				}
				vec2 rad_xy = vec2(lp.x, lp.y - (canopy_floor_y - 0.22));
				bool is_inner_side = (length(rad_xy) > 0.14 && dot(normalize(rad_xy), fn.xy) < -0.32);
				bool is_inner_aft_cowl = (lp.z > canopy_z1 - 0.22 && abs(lp.x) < canopy_x * 0.96 && lp.y > canopy_y - 0.02 && (fn.y < -0.18 || fn.z < -0.58));
				if (is_inner_side || is_inner_aft_cowl) {
					col = interior_col * 0.54;
					met = 0.14;
					rgh = 0.90;
					clearcoat_val = 0.0;
					normal_depth = 0.0;
				}
			}
		}

		// ZONE C: HEAT-TEMPERED TITANIUM / STEEL ENGINE BAY & EXHAUST FAIRINGS (clamped strictly to engine nacelle height & width!)
		if (lp.z > exhaust_z - 0.55 && abs(lp.x) < exhaust_x_max + 0.15 && lp.y < exhaust_y_max + 0.15) {
			float ex_y = smoothstep(exhaust_y_max + 0.12, exhaust_y_max - 0.18, lp.y);
			float ex_x = smoothstep(exhaust_x_max + 0.12, max(0.35, exhaust_x_max - 0.28), abs(lp.x));
			float ex_m = smoothstep(exhaust_z - 0.15, exhaust_z + 0.42, lp.z) * ex_x * ex_y;
			vec2 ti_uv = vec2(lp.x * 0.42, lp.z * 0.34);
			vec3 ti_c = texture(ti_albedo, ti_uv).rgb;
			vec3 ti_n = texture(ti_normal, ti_uv).rgb;
			// Exhaust soot darkening near trailing lip + heat-tempered blue/straw iridescence!
			float soot = smoothstep(exhaust_z + 1.0, exhaust_z + 2.4, lp.z) * 0.42;
			float ndv_ti = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
			vec3 ti_irid = mix(vec3(0.62, 0.74, 0.96), vec3(0.98, 0.86, 0.64), smoothstep(0.15, 0.72, ndv_ti));
			ti_c = mix(ti_c, ti_c * ti_irid * 1.12, 0.38 * (1.0 - soot)) * (1.0 - soot);
			col = mix(col, ti_c, ex_m);
			met = mix(met, 0.92 * (1.0 - soot * 0.55), ex_m);
			rgh = mix(rgh, 0.16 + soot * 0.48, ex_m);
			clearcoat_val = mix(clearcoat_val, 0.52 * (1.0 - soot), ex_m);
			clearcoat_rgh = mix(clearcoat_rgh, 0.10, ex_m);
			nmap = mix(nmap, ti_n, ex_m);
			normal_depth = mix(normal_depth, 0.65, ex_m);
		}
	}

	// =========================================================================
	// 5. LOCALIZED WAR THUNDER DAMAGE, STRUCTURAL RIP-OFF & RIM EMBERS
	//    (ZERO whole-plane lava! Intact areas keep crisp factory/desert camo!)
	// =========================================================================
	float tear_edge = 0.0;
	float tear_scorch = 0.0;
	float tear_metal = 0.0;
	float jag = (fbm(lp.yz * 2.8 + vec2(lp.x * 1.4, 3.1)) - 0.5) * 0.52;

	// Left main wing physical rip-off (lp.x < -tear_cuts.x, bounded ahead of horizontal tailplane!)
	if (tear_cuts.x < 50.0 && lp.x < 0.0 && lp.z < exhaust_z - 1.35) {
		float d_l = (-lp.x) - (tear_cuts.x + jag);
		if (d_l > 0.0) {
			discard;
		}
		float dist_in = -d_l;
		tear_edge = max(tear_edge, smoothstep(0.32, 0.0, dist_in));
		tear_metal = max(tear_metal, smoothstep(0.62, 0.14, dist_in));
		tear_scorch = max(tear_scorch, smoothstep(1.65, 0.05, dist_in));
	}
	// Right main wing physical rip-off (lp.x > tear_cuts.y, bounded ahead of horizontal tailplane!)
	if (tear_cuts.y < 50.0 && lp.x > 0.0 && lp.z < exhaust_z - 1.35) {
		float d_r = lp.x - (tear_cuts.y + jag);
		if (d_r > 0.0) {
			discard;
		}
		float dist_in = -d_r;
		tear_edge = max(tear_edge, smoothstep(0.32, 0.0, dist_in));
		tear_metal = max(tear_metal, smoothstep(0.62, 0.14, dist_in));
		tear_scorch = max(tear_scorch, smoothstep(1.65, 0.05, dist_in));
	}
	// Vertical fin / tailplane physical rip-off (preserves central rear engine bay!)
	if (tear_cuts.z < 50.0 && is_wing < 0.5) {
		float tail_region = step(0.42, lp.y) + step(1.75, abs(lp.x));
		if (tail_region > 0.5) {
			float d_t = lp.z - (tear_cuts.z + jag * 0.9);
			if (d_t > 0.0) {
				discard;
			}
			float dist_in = -d_t;
			tear_edge = max(tear_edge, smoothstep(0.35, 0.0, dist_in));
			tear_metal = max(tear_metal, smoothstep(0.68, 0.16, dist_in));
			tear_scorch = max(tear_scorch, smoothstep(1.75, 0.05, dist_in));
		}
	}

	// Exact impact-crater spheres (dmg_hit0..3) with airflow soot streaks blowing aft (+Z)!
	float hit_core = 0.0;
	float hit_rim = 0.0;
	float hit_soot = 0.0;
	float hit_n = fbm(lp.xz * 2.15 + vec2(lp.y * 1.9, -2.7));
	vec4 hits[4];
	hits[0] = dmg_hit0; hits[1] = dmg_hit1; hits[2] = dmg_hit2; hits[3] = dmg_hit3;
	for (int hi = 0; hi < 4; hi++) {
		float hr = hits[hi].w;
		if (hr > 0.05) {
			vec3 dp = lp - hits[hi].xyz;
			// Slightly elongate soot trail downstream (+Z) from airflow!
			float aft = max(0.0, dp.z);
			float d_crater = length(vec3(dp.x, dp.y * 1.15, dp.z * 0.85)) + (hit_n - 0.5) * hr * 0.58;
			float d_streak = length(vec3(dp.x * 1.25, dp.y * 1.55, max(0.0, -dp.z) * 1.8 + aft * 0.34)) + (hit_n - 0.5) * hr * 0.65;
			hit_core = max(hit_core, smoothstep(hr * 0.52, hr * 0.18, d_crater));
			hit_rim = max(hit_rim, smoothstep(hr * 0.72, hr * 0.36, d_crater) * (1.0 - smoothstep(hr * 0.34, hr * 0.12, d_crater)));
			hit_soot = max(hit_soot, smoothstep(hr * 1.38, hr * 0.25, d_streak) * clamp(hr * 0.65, 0.45, 1.0));
		}
	}

	// Subtle per-zone localized soot (ONLY on actually damaged wing/tail/engine/nose — untouched zones = 0!)
	float z_soot = 0.0;
	float z_ember = 0.0;
	if (dmg_zones.x > 0.08 && lp.x < -1.1) {
		float m_wl = smoothstep(-1.1, -2.6, lp.x) * dmg_zones.x;
		z_soot = max(z_soot, m_wl * smoothstep(0.42, 0.78, hit_n) * 0.68);
	}
	if (dmg_zones.y > 0.08 && lp.x > 1.1) {
		float m_wr = smoothstep(1.1, 2.6, lp.x) * dmg_zones.y;
		z_soot = max(z_soot, m_wr * smoothstep(0.42, 0.78, hit_n) * 0.68);
	}
	if (dmg_zones.z > 0.08 && lp.z > 2.4 && (lp.y > 0.25 || abs(lp.x) > 1.5)) {
		float m_tl = smoothstep(2.4, 4.4, lp.z) * dmg_zones.z;
		z_soot = max(z_soot, m_tl * smoothstep(0.42, 0.76, hit_n) * 0.72);
	}
	if (dmg_zones.w > 0.08 && lp.z > exhaust_z - 2.6 && abs(lp.x) < exhaust_x_max + 0.5) {
		float m_eg = smoothstep(exhaust_z - 2.6, exhaust_z + 0.6, lp.z) * dmg_zones.w;
		z_soot = max(z_soot, m_eg * smoothstep(0.32, 0.74, hit_n) * 0.85);
		if (dmg_zones.w > 0.48) {
			z_ember = max(z_ember, m_eg * (dmg_zones.w - 0.48) * 1.45 * smoothstep(0.58, 0.84, hit_n));
		}
	}
	if (tear_cuts.w > 0.08 && lp.z < canopy_z0) {
		float m_ns = smoothstep(canopy_z0, radome_z, lp.z) * tear_cuts.w;
		z_soot = max(z_soot, m_ns * smoothstep(0.42, 0.78, hit_n) * 0.65);
	}

	float total_soot = clamp(max(max(hit_soot, tear_scorch), z_soot), 0.0, 1.0);
	float bare_alu = clamp(max(tear_metal * (1.0 - tear_edge), hit_rim * 0.72) * smoothstep(0.32, 0.70, hit_n), 0.0, 1.0);
	if (total_soot > 0.01 || hit_core > 0.01 || tear_edge > 0.01) {
		// Charred matte black/brownish combat soot & blast scorch
		col = mix(col, vec3(0.065, 0.058, 0.055), total_soot * 0.86);
		// Ragged torn bright bare aluminum/titanium inner ribs near edge
		col = mix(col, vec3(0.54, 0.56, 0.58), bare_alu * 0.82);
		// Deep dark impact hole center
		col = mix(col, vec3(0.022, 0.018, 0.018), hit_core * 0.94);
		rgh = mix(rgh, 0.94, clamp(total_soot + hit_core, 0.0, 1.0) * 0.85);
		rgh = mix(rgh, 0.28, bare_alu * 0.85);
		met = mix(met, 0.08, total_soot * 0.75);
		met = mix(met, 0.90, bare_alu * 0.85);
		clearcoat_val *= (1.0 - clamp(total_soot + hit_core, 0.0, 1.0));

		// Glowing molten orange-red embers STRICTLY along the impacted rim, ripped tear face & burning engine vents!
		float flicker = 0.72 + 0.28 * sin(TIME * 14.0 + lp.x * 5.2 + lp.z * 4.1);
		float hot_mask = clamp(
			tear_edge * (0.95 + 0.55 * hit_n)
			+ hit_rim * smoothstep(0.36, 0.74, hit_n) * 1.15
			+ hit_core * smoothstep(0.62, 0.88, hit_n) * 0.85
			+ z_ember,
			0.0, 1.5
		);
		vec3 ember_col = mix(vec3(1.15, 0.18, 0.02), vec3(2.4, 0.72, 0.12), clamp(hot_mask - 0.35, 0.0, 1.0));
		emis += ember_col * hot_mask * flicker * (0.65 + 0.35 * clamp(damage_level, 0.0, 1.0));
	}

	// Arid desert dust & fine blown sand weathering on belly, wheel-well skirts, seams & intakes
	float dust_up = smoothstep(0.55, -0.35, ln.y);
	float dust_n = fbm(lp.xz * 1.15 + vec2(lp.y * 0.7, 2.4));
	float dust_belly = clamp(dust_up * (0.14 + 0.14 * dust_n) + smoothstep(0.18, 0.92, dust_n) * 0.055, 0.0, 0.24);
	// Slightly lighter warm sun-bleached top dust film across desert airframes
	vec3 desert_sand_film = vec3(0.76, 0.64, 0.46);
	col = mix(col, desert_sand_film, dust_belly * (1.0 - met * 0.55));
	rgh = mix(rgh, 0.86, dust_belly * 0.72);
	clearcoat_val *= (1.0 - dust_belly * 0.65);

	// Subtle combat-deployed fastener micro-oxidation & access-hatch grime (barely noticeable up close!)
	float ox_n = fbm(lp.xz * 4.8 + vec2(lp.y * 3.2, -7.1));
	float ox_m = smoothstep(0.79, 0.91, ox_n) * (0.16 + dust_up * 0.24) * smoothstep(radome_z + 0.6, radome_z + 2.0, lp.z);
	col = mix(col, vec3(0.36, 0.20, 0.11), ox_m * 0.26);
	rgh = mix(rgh, 0.88, ox_m * 0.35);

	// Rain-slick glossy aircraft reflections during storm weather
	if (weather_wetness > 0.01) {
		float wet_top = smoothstep(-0.20, 0.45, ln.y) * weather_wetness;
		col *= (1.0 - wet_top * 0.12);
		rgh = mix(rgh, max(0.08, rgh * 0.48), wet_top);
		clearcoat_val = mix(clearcoat_val, 0.90, wet_top);
		clearcoat_rgh = mix(clearcoat_rgh, 0.035, wet_top);
		spec = mix(spec, 0.92, wet_top);
	}

	// Screen-space specular anti-aliasing suppresses jagged shimmering on sharp creases & rivets
	float geom_aa = clamp(length(fwidth(NORMAL)) * 0.16, 0.0, 0.18);

	ALBEDO = clamp(col, vec3(0.025), vec3(0.98));
	METALLIC = clamp(met, 0.0, 1.0);
	ROUGHNESS = clamp(rgh + geom_aa, 0.04, 0.96);
	SPECULAR = spec;
	CLEARCOAT = clamp(clearcoat_val, 0.0, 1.0);
	CLEARCOAT_ROUGHNESS = clamp(clearcoat_rgh + geom_aa * 0.5, 0.025, 0.45);
	NORMAL_MAP = nmap;
	NORMAL_MAP_DEPTH = normal_depth;
	EMISSION = emis;
}
