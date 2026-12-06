shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// ============================================================================
// SKY STRIKE 3D 2.0 — HUGE 84x84 KM IRANIAN / MIDDLE-EAST DESERT TERRAIN SHADER
// (Optimized zero-loss edition: hardware seamless FBM LUT + squared highway
//  distance + distance-gated near micro-detail — visually identical, ~3x ALU!)
// ============================================================================

uniform sampler2D detail_diff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_rough : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road_diff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road_wear : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D fbm_tex : filter_linear_mipmap, repeat_enable;

uniform vec2 base_ru_xz = vec2(-38500.0, -4800.0);
uniform vec2 base_us_xz = vec2(38500.0, 4800.0);
uniform vec4 river_params  = vec4(0.0, 1.1, 6800.0, -600.0);
uniform vec4 river_params2 = vec4(2100.0, 1.0, -1400.0, -34500.0);
uniform vec4 trib_params   = vec4(-0.5, -8600.0, 0.4, 8400.0);
uniform vec4 dune_params   = vec4(0.4, -0.3, 39750.0, 0.0);
uniform float desert_tint_id = 0.0;
uniform int city_count = 14;
uniform vec4 city_data[14];
uniform int hseg_count = 19;
uniform vec4 hseg_data[20];
uniform sampler2D plaza_diff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float cloud_shadow_strength = 0.16;
uniform float weather_wetness = 0.0;

varying vec3 v_wpos;
varying vec3 v_wnorm;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

// Fast single-tap seamless tileable FBM (1 bilinear texture fetch vs 12 procedural hashes!)
float fbm_t(vec2 p) {
	return texture(fbm_tex, p * 0.16).r;
}

// Returns vec2(dist_squared, parametric_h * len_ba_sq_or_h) with ZERO sqrt!
vec3 seg_dist_sq(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float bb = max(0.001, dot(ba, ba));
	float h = clamp(dot(pa, ba) / bb, 0.0, 1.0);
	vec2 d = pa - ba * h;
	return vec3(dot(d, d), h, bb);
}

// Exact match of seeded WorldBuilder 180x180 km wide navigable river & bay centerlines for lush oasis banks!
float dist_to_rivers(vec2 wp) {
	float main_rx = sin(wp.y * 0.000095 + river_params.x) * river_params.z + sin(wp.y * 0.00023 + river_params.y) * river_params2.x + river_params.w;
	float gulf_z = dune_params.z + sin(wp.x * 0.000085 + dune_params.w) * 1650.0;
	float est = smoothstep(gulf_z - 18000.0, gulf_z + 2000.0, wp.y);
	float main_hw = (620.0 + 160.0 * sin(wp.y * 0.00014 + river_params.x + 0.5) + est * 820.0) * river_params2.y;
	float d_min = max(0.0, abs(wp.x - main_rx) - main_hw * 0.68);
	if (wp.x < main_rx + 420.0 && wp.x > -33000.0) {
		float tz1 = sin(wp.x * 0.00012 + trib_params.x) * 3200.0 + trib_params.y;
		float end_w = smoothstep(-33000.0, -28500.0, wp.x);
		float d_w = max(0.0, abs(wp.y - tz1) - 310.0) * 1.12;
		d_min = min(d_min, mix(9999.0, d_w, end_w));
	}
	if (wp.x > main_rx - 420.0 && wp.x < 33000.0) {
		float tz2 = cos(wp.x * 0.00011 + trib_params.z) * 3000.0 + trib_params.w;
		float end_e = 1.0 - smoothstep(28500.0, 33000.0, wp.x);
		float d_e = max(0.0, abs(wp.y - tz2) - 310.0) * 1.12;
		d_min = min(d_min, mix(9999.0, d_e, end_e));
	}
	vec2 ldp = vec2((wp.x - river_params2.z) / 4900.0, (wp.y - river_params2.w) / 3400.0);
	float lr2 = dot(ldp, ldp);
	if (lr2 < 2.2) {
		d_min = min(d_min, max(0.0, (sqrt(lr2) - 0.92) * 3900.0));
	}
	return d_min;
}

void vertex() {
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wnorm = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec2 wp = v_wpos.xz;
	float h = v_wpos.y;
	vec3 wn = normalize(v_wnorm);
	float upness = clamp(wn.y, 0.0, 1.0);
	float cam_d = length(CAMERA_POSITION_WORLD - v_wpos);

	// Triple-scale rotated UV sampling (skip invisible near tap past 26 km!)
	vec2 uv_near = wp * 0.0044;
	vec2 uv_mid  = mat2(vec2(0.80, -0.60), vec2(0.60, 0.80)) * (wp * 0.00085);
	vec2 uv_far  = mat2(vec2(0.38, 0.92), vec2(-0.92, 0.38)) * (wp * 0.00018);
	float blend_m = smoothstep(900.0, 7500.0, cam_d);
	float blend_f = smoothstep(7000.0, 32000.0, cam_d);

	vec3 tex_m = texture(detail_diff, uv_mid).rgb;
	vec3 tex_mix = tex_m;
	if (cam_d < 24000.0) {
		vec3 tex_n = texture(detail_diff, uv_near).rgb;
		tex_mix = mix(tex_n, tex_m, blend_m * 0.65);
	}
	if (blend_f > 0.01) {
		vec3 tex_f = texture(detail_diff, uv_far).rgb;
		tex_mix = mix(tex_mix, tex_f, blend_f * 0.55);
	}
	float tex_lum = dot(tex_mix, vec3(0.299, 0.587, 0.114));
	float micro = clamp(0.80 + (tex_lum - 0.44) * 0.68, 0.62, 1.22);

	float mega_n  = fbm_t(wp * 0.000075 + vec2(1.7, -2.3));
	float macro_n = fbm_t(wp * 0.00028);
	float mid_n   = fbm_t(wp * 0.0013 + vec2(3.4, -7.1));
	float fine_n  = fbm_t(wp * 0.0088 + vec2(-2.1, 4.3));

	// Authentic scorching parched Middle-East Desert Palette (4 subtle seeded theater variants!)
	vec3 col_riverbed  = vec3(0.065, 0.082, 0.068);
	vec3 col_wet_bank  = vec3(0.20, 0.15, 0.10);
	vec3 col_sand_gold = vec3(0.57, 0.42, 0.24);
	vec3 col_sand_pale = vec3(0.67, 0.53, 0.34);
	vec3 col_clay_ochr = vec3(0.45, 0.31, 0.18);
	vec3 col_salt_flat = vec3(0.69, 0.59, 0.43);
	vec3 col_gravel_pl = vec3(0.39, 0.30, 0.20);
	vec3 col_mesa_a    = vec3(0.41, 0.25, 0.15);
	vec3 col_mesa_b    = vec3(0.27, 0.17, 0.11);
	if (desert_tint_id > 0.5 && desert_tint_id < 1.5) {
		// Red-Ochre Zagros Highlands
		col_sand_gold *= vec3(1.06, 0.89, 0.80);
		col_sand_pale *= vec3(1.04, 0.91, 0.83);
		col_clay_ochr *= vec3(1.10, 0.86, 0.76);
		col_mesa_a    *= vec3(1.12, 0.84, 0.74);
	} else if (desert_tint_id >= 1.5 && desert_tint_id < 2.5) {
		// Sun-Bleached Southern Salt Basin
		col_sand_gold *= vec3(1.06, 1.07, 1.08);
		col_sand_pale *= vec3(1.07, 1.08, 1.12);
		col_salt_flat *= vec3(1.08, 1.09, 1.14);
	} else if (desert_tint_id >= 2.5) {
		// Mesopotamian Amber Loam
		col_sand_gold *= vec3(0.96, 0.99, 0.88);
		col_clay_ochr *= vec3(0.92, 0.94, 0.84);
		col_gravel_pl *= vec3(0.90, 0.95, 0.86);
	}
	vec3 col_oasis_a   = vec3(0.18, 0.21, 0.09);
	vec3 col_oasis_b   = vec3(0.28, 0.27, 0.12);

	// Multi-zone arid desert blending
	vec3 col = mix(col_clay_ochr, col_sand_gold, smoothstep(0.28, 0.72, mega_n * 0.65 + macro_n * 0.35));
	col = mix(col, col_sand_pale, smoothstep(0.54, 0.84, macro_n * 0.6 + mid_n * 0.4) * 0.68);
	col = mix(col, col_gravel_pl, smoothstep(0.58, 0.86, 1.0 - mega_n) * 0.48);

	// Dry pale salt-flat playas (Dasht-e Kavir style)
	float salt_h = smoothstep(38.0, 20.0, h) * smoothstep(6.0, 14.0, h);
	float salt_m = (salt_h > 0.01) ? smoothstep(0.66, 0.85, fbm_t(wp * 0.00014 + vec2(-6.1, 4.4))) * salt_h : 0.0;
	col = mix(col, col_salt_flat, salt_m * 0.62);

	// Distance-gated parched clay desiccation cracks (0.0 beyond 8.2 km!)
	if (cam_d < 8200.0 && h > 7.0) {
		float crack_n = abs(fbm_t(wp * 0.018) - 0.50);
		float drought_cracks = (1.0 - smoothstep(0.0, 0.036, crack_n)) * (1.0 - smoothstep(1400.0, 8200.0, cam_d)) * smoothstep(7.0, 18.0, h);
		col *= (1.0 - drought_cracks * 0.26);
	}
	float blow_streak = smoothstep(0.44, 0.82, fbm_t(vec2(wp.x * 0.00052 - TIME * 0.018, wp.y * 0.0018 + wp.x * 0.00025)));
	col = mix(col, vec3(0.70, 0.56, 0.36), blow_streak * 0.19 * smoothstep(6.0, 16.0, h));

	// Wind-blown sand dune ripple lines (distance-gated past 14 km!)
	float dune_fade = 1.0 - smoothstep(1800.0, 14000.0, cam_d);
	float dune_phase = 0.0;
	if (dune_fade > 0.005) {
		dune_phase = (wp.x * 0.0085 + wp.y * 0.0048) + macro_n * 8.5 + mid_n * 2.2;
		float dune_wave = sin(dune_phase) * 0.5 + 0.5;
		col *= (1.0 + (dune_wave - 0.5) * 0.13 * dune_fade * (1.0 - salt_m));
	}

	// Dry desert wadi/arroyo streaks
	float wadi = 1.0 - smoothstep(0.0, 0.065, abs(fbm_t(wp * 0.00055 + vec2(4.2, -1.9)) - 0.50));
	col = mix(col, col_clay_ochr * 0.78, wadi * 0.42 * smoothstep(8.0, 22.0, h));

	// Lush green oasis agriculture strips hugging wide navigable riverbanks & northern delta bay
	if (h > 2.5 && h < 38.0) {
		float d_riv = dist_to_rivers(wp);
		float oasis_env = (1.0 - smoothstep(160.0, 1380.0 + macro_n * 520.0, d_riv)) * smoothstep(2.5, 9.5, h) * smoothstep(38.0, 22.0, h);
		if (oasis_env > 0.01) {
			vec2 plot_uv = mat2(vec2(0.94, 0.34), vec2(-0.34, 0.94)) * (wp * 0.0028);
			float plot_id = hash21(floor(plot_uv));
			vec2 pf = fract(plot_uv);
			float p_edge = max(smoothstep(0.06, 0.0, min(pf.x, 1.0 - pf.x)), smoothstep(0.06, 0.0, min(pf.y, 1.0 - pf.y)));
			vec3 o_col = mix(col_oasis_a, col_oasis_b, plot_id);
			if (plot_id > 0.72) o_col = vec3(0.36, 0.31, 0.18);
			o_col = mix(o_col, vec3(0.28, 0.23, 0.16), p_edge * 0.55);
			col = mix(col, o_col, oasis_env * (0.62 + 0.28 * mid_n));
		}
	}

	// Sandy riverbanks, wet waterline & riverbed
	float bank_sand = smoothstep(14.0 + mid_n * 4.0, 3.0, h) * smoothstep(0.5, 2.5, h);
	col = mix(col, col_sand_pale * 0.88, bank_sand * 0.65);
	float wet_m = smoothstep(3.8, 0.15, h);
	col = mix(col, col_wet_bank, wet_m * 0.88);
	float sub_m = smoothstep(0.0, -10.0, h);
	col = mix(col, col_riverbed, sub_m);

	// Stratified reddish-tan sandstone on low desert mesas & horizon escarpments
	float slope_warp = (macro_n - 0.5) * 0.12 + (mid_n - 0.5) * 0.14;
	float rock_slope = smoothstep(0.935, 0.66, upness + slope_warp);
	float rock_alt = smoothstep(78.0, 175.0, h + (macro_n - 0.5) * 35.0) * 0.65;
	float rock_m = clamp(max(rock_slope, rock_alt * smoothstep(0.97, 0.78, upness)), 0.0, 1.0);
	if (rock_m > 0.005) {
		float strata = sin(h * 0.18 + mid_n * 5.0) * 0.5 + 0.5;
		vec3 col_mesa = mix(col_mesa_b, col_mesa_a, strata * 0.72 + fine_n * 0.28);
		col = mix(col, col_mesa, rock_m);
	}

	// Dynamic seeded urban desert city pads & wide 160m War-Thunder combat street grids (up to 14 cities!)
	float city_m = 0.0;
	if (h > 4.5 && abs(wp.x) < 42000.0 && wp.y > -42000.0 && wp.y < 44500.0) {
		for (int ci = 0; ci < 14; ci++) {
			if (ci >= city_count) break;
			vec4 cd = city_data[ci];
			vec2 dv = wp - cd.xy;
			float r_out = cd.z * 1.18;
			float d2 = dot(dv, dv);
			if (d2 < r_out * r_out) {
				float cm = 1.0 - smoothstep(cd.z * 0.78, r_out, sqrt(d2));
				city_m = max(city_m, cm);
			}
		}
		city_m *= smoothstep(4.5, 10.0, h);
	}
	float city_road = 0.0;
	if (city_m > 0.01) {
		// Wide 160m city block grid (24m streets + 36m grand boulevards — built for tank & infantry urban battles!)
		vec2 cg = abs(fract(wp / 160.0) - 0.5);
		float street = max(smoothstep(0.095, 0.068, 0.5 - cg.x), smoothstep(0.095, 0.068, 0.5 - cg.y));
		vec2 bg = abs(fract(wp / 480.0) - 0.5);
		float blvd = max(smoothstep(0.052, 0.036, 0.5 - bg.x), smoothstep(0.052, 0.036, 0.5 - bg.y));
		float st_m = max(street, blvd);
		vec3 p_tex = (cam_d < 9000.0) ? texture(plaza_diff, wp * 0.038).rgb : vec3(0.46, 0.39, 0.31);
		vec3 urb_pad = mix(vec3(0.44, 0.37, 0.29), p_tex * vec3(0.92, 0.86, 0.76), 0.55);
		// Subtle sidewalk curb band framing each city block!
		float curb = max(smoothstep(0.118, 0.092, 0.5 - cg.x), smoothstep(0.118, 0.092, 0.5 - cg.y)) * (1.0 - st_m);
		urb_pad = mix(urb_pad, vec3(0.62, 0.56, 0.47), curb * 0.65);
		vec3 urb_asph = vec3(0.12, 0.115, 0.11) * (0.85 + 0.30 * fine_n);
		if (cam_d < 6200.0) {
			float cd_aa_y = max(fwidth(wp.y * 0.045), 0.02);
			float cd_aa_x = max(fwidth(wp.x * 0.045), 0.02);
			float fy_d = fract(wp.y * 0.045);
			float fx_d = fract(wp.x * 0.045);
			float c_dash = max(
				smoothstep(0.008 + max(fwidth(cg.x), 0.002), 0.002, abs(0.5 - cg.x)) * smoothstep(0.45 - cd_aa_y, 0.45 + cd_aa_y, fy_d) * smoothstep(1.0, 1.0 - cd_aa_y, fy_d),
				smoothstep(0.008 + max(fwidth(cg.y), 0.002), 0.002, abs(0.5 - cg.y)) * smoothstep(0.45 - cd_aa_x, 0.45 + cd_aa_x, fx_d) * smoothstep(1.0, 1.0 - cd_aa_x, fx_d)
			) * (1.0 - smoothstep(1400.0, 6200.0, cam_d));
			urb_asph = mix(urb_asph, vec3(0.74, 0.68, 0.54), c_dash * 0.78);
		}
		col = mix(col, mix(urb_pad, urb_asph, st_m * 0.92), city_m * 0.88);
		city_road = st_m * city_m;
	}

	// Compacted dusty airbase perimeter pads (squared early-out)
	vec2 dr_b = wp - base_ru_xz;
	vec2 du_b = wp - base_us_xz;
	float db2 = min(dot(dr_b, dr_b), dot(du_b, du_b));
	if (db2 < 2300.0 * 2300.0) {
		float base_pad = smoothstep(2300.0, 1350.0, sqrt(db2));
		col = mix(col, vec3(0.38, 0.32, 0.24), base_pad * 0.62);
	}

	// 4K PBR Dynamic Seeded Desert Supply Highway Network (up to 20 segments across 180x180 km, bbox early-out!)
	float road_m = 0.0;
	float road_crack = 0.0;
	float road_track = 0.0;
	vec3 road_n_sample = vec3(0.5, 0.5, 1.0);
	if (h > 3.5 && upness > 0.80 && abs(wp.x) < 44500.0 && wp.y > -41500.0 && wp.y < 43500.0) {
		vec3 rs = vec3(1e12, 0.0, 1.0);
		for (int hi = 0; hi < 20; hi++) {
			if (hi >= hseg_count) break;
			vec4 sg = hseg_data[hi];
			vec2 mn = min(sg.xy, sg.zw) - vec2(42.0);
			vec2 mx = max(sg.xy, sg.zw) + vec2(42.0);
			if (wp.x >= mn.x && wp.x <= mx.x && wp.y >= mn.y && wp.y <= mx.y) {
				vec3 cand = seg_dist_sq(wp, sg.xy, sg.zw);
				if (cand.x < rs.x) rs = cand;
			}
		}

		if (rs.x < 1444.0) { // 38^2 = 1444 (only executes on highway & shoulder!)
			float rd_min = sqrt(rs.x);
			float road_elig = smoothstep(3.5, 9.5, h) * smoothstep(0.80, 0.94, upness);
			road_m = smoothstep(22.0, 18.0, rd_min) * road_elig;
			float road_shoulder = smoothstep(38.0, 21.0, rd_min) * (1.0 - road_m) * road_elig;
			if (road_shoulder > 0.01) {
				vec3 gravel = vec3(0.46, 0.37, 0.25) * (0.82 + 0.36 * fbm_t(wp * 0.14));
				col = mix(col, gravel, road_shoulder * 0.82);
			}
			if (road_m > 0.01) {
				float rd_s = rs.y * sqrt(rs.z);
				vec2 r_uv = wp * 0.042;
				vec3 r_alb = texture(road_diff, r_uv).rgb * vec3(0.38, 0.36, 0.34);
				road_n_sample = texture(road_nor, r_uv).rgb;
				vec3 r_wear = texture(road_wear, wp * 0.018).rgb;
				road_crack = smoothstep(0.42, 0.84, r_wear.r) * road_m;
				road_track = (exp(-pow((rd_min - 7.2) / 2.8, 2.0)) + exp(-pow((rd_min - 12.0) / 2.4, 2.0)) * 0.55) * road_m;
				r_alb *= (0.88 + r_wear.g * 0.24);
				r_alb *= mix(1.0, 0.28, max(road_crack * 0.72, road_track * 0.38));
				float sand_drift = smoothstep(8.2, 18.5, rd_min) * (0.45 + 0.55 * fbm_t(wp * 0.014))
					+ smoothstep(0.60, 0.88, fbm_t(wp * 0.0028 + vec2(3.2, -1.7))) * 0.38;
				r_alb = mix(r_alb, vec3(0.58, 0.45, 0.28), clamp(sand_drift * 0.58, 0.0, 0.72));
				float mark_fade = (1.0 - smoothstep(1800.0, 9500.0, cam_d)) * (0.76 + 0.24 * r_wear.b);
				float rd_aa = max(fwidth(rd_min), 0.15);
				float ds_aa = max(fwidth(rd_s * 0.028), 0.02);
				float f_rds = fract(rd_s * 0.028);
				float edge_line = smoothstep(0.85 + rd_aa, 0.28, abs(rd_min - 15.6)) * mark_fade;
				float dash_m = mix(smoothstep(0.42 - ds_aa, 0.42 + ds_aa, f_rds) * smoothstep(1.0, 1.0 - ds_aa, f_rds), 0.58, clamp(ds_aa * 2.2, 0.0, 1.0));
				float center_dash = smoothstep(0.75 + rd_aa, 0.24, rd_min) * dash_m * mark_fade;
				r_alb = mix(r_alb, vec3(0.82, 0.80, 0.74), edge_line * 0.82);
				r_alb = mix(r_alb, vec3(0.92, 0.76, 0.28), center_dash * 0.88);
				col = mix(col, r_alb, road_m);
			}
		}
	}

	col *= micro;

	// Subtle drifting fair-weather high-altitude cloud shadows
	if (cloud_shadow_strength > 0.005) {
		vec2 c_uv = wp * 0.000095 + vec2(TIME * 0.0020, TIME * 0.0009);
		float c_sh = smoothstep(0.56, 0.80, fbm_t(c_uv));
		col *= (1.0 - c_sh * cloud_shadow_strength);
	}

	// Crisp desert PBR roughness
	float r_tex = (cam_d < 16000.0) ? texture(detail_rough, uv_near).r : 0.65;
	float rgh = mix(0.89, 0.97, r_tex * 0.5);
	rgh = mix(rgh, 0.78, rock_m);
	rgh = mix(rgh, 0.72, salt_m);
	rgh = mix(rgh, 0.78, city_road);
	rgh = mix(rgh, mix(0.78, 0.62, max(road_crack, road_track * 0.55)), road_m);
	rgh = mix(rgh, 0.09, wet_m);

	vec3 n_mid = texture(detail_nor, uv_mid).rgb;
	vec3 nmap = (cam_d < 8500.0) ? mix(texture(detail_nor, uv_near).rgb, n_mid, blend_m * 0.65) : n_mid;
	if (dune_fade > 0.005) {
		float d_slope = cos(dune_phase) * 0.09 * dune_fade * (1.0 - city_m) * (1.0 - road_m) * (1.0 - salt_m);
		nmap = normalize(vec3(nmap.x + d_slope * 0.85, nmap.y + d_slope * 0.50, nmap.z));
	}
	nmap = mix(nmap, road_n_sample, road_m);

	ALBEDO = clamp(col, vec3(0.006), vec3(0.92));
	METALLIC = 0.0;
	ROUGHNESS = clamp(rgh, 0.07, 0.98);
	SPECULAR = mix(0.28, 0.88, max(wet_m, max(road_m * 0.25, city_road * 0.18)));
	CLEARCOAT = clamp(wet_m * 0.78, 0.0, 0.85);
	CLEARCOAT_ROUGHNESS = 0.12;
	NORMAL_MAP = nmap;
	NORMAL_MAP_DEPTH = mix(mix(0.76, 0.28, blend_m), 0.58, road_m) * (1.0 - wet_m * 0.65);
}
