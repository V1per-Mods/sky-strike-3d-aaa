shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// ============================================================================
// SKY STRIKE 3D 2.0 — HUGE 84x84 KM IRANIAN / MIDDLE-EAST DESERT TERRAIN SHADER
// - Authentic sunlit arid desert plains, wind-rippled golden dunes, pale dry
//   salt flats (Dasht-e Kavir), warm terracotta/sandstone low mesas & dry wadis
// - Narrow irrigated green oasis strips & palm orchards strictly hugging rivers
// - Paved urban concrete plazas & rectangular city street grids under 8 cities!
// - 4K PBR desert highway network connecting airbases, cities & river bridges
// - High-noon blazing sun ready (zero rain/snow, crisp drifting high-cirrus shade)
// ============================================================================

uniform sampler2D detail_diff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_rough : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road_diff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road_wear : filter_linear_mipmap_anisotropic, repeat_enable;

uniform vec2 base_ru_xz = vec2(-23000.0, -3200.0);
uniform vec2 base_us_xz = vec2(23000.0, 3200.0);
uniform float cloud_shadow_strength = 0.16;
uniform float weather_wetness = 0.0;

varying vec3 v_wpos;
varying vec3 v_wnorm;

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
	v += vnoise(p * 2.07 + vec2(11.3, 4.7)) * 0.30;
	v += vnoise(p * 4.21 - vec2(5.1, 9.2)) * 0.15;
	return v;
}

vec2 seg_dist_s(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float len_ba = length(ba);
	float h = clamp(dot(pa, ba) / max(0.001, dot(ba, ba)), 0.0, 1.0);
	return vec2(length(pa - ba * h), h * len_ba);
}

// Exact match of WorldBuilder river centerlines for green desert oasis banks!
float dist_to_rivers(vec2 wp) {
	float main_rx = sin(wp.y * 0.00018) * 3800.0 + sin(wp.y * 0.00043 + 1.2) * 1100.0 - 400.0;
	float d_main = abs(wp.x - main_rx);
	float d_min = d_main;
	if (wp.x < main_rx + 260.0 && wp.x > -20500.0) {
		float tz1 = sin(wp.x * 0.00022 - 0.6) * 2000.0 - 4200.0;
		float end_w = smoothstep(-20500.0, -17500.0, wp.x);
		d_min = min(d_min, mix(9999.0, abs(wp.y - tz1) * 1.18, end_w));
	}
	if (wp.x > main_rx - 260.0 && wp.x < 20500.0) {
		float tz2 = cos(wp.x * 0.00020 + 0.4) * 1700.0 + 4200.0;
		float end_e = smoothstep(20500.0, 17500.0, wp.x);
		d_min = min(d_min, mix(9999.0, abs(wp.y - tz2) * 1.18, end_e));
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

	// Triple-scale rotated UV sampling eliminates ANY tiling even across an 84 km desert!
	vec2 uv_near = wp * 0.0044;
	vec2 uv_mid  = mat2(vec2(0.80, -0.60), vec2(0.60, 0.80)) * (wp * 0.00085);
	vec2 uv_far  = mat2(vec2(0.38, 0.92), vec2(-0.92, 0.38)) * (wp * 0.00018);
	float blend_m = smoothstep(900.0, 7500.0, cam_d);
	float blend_f = smoothstep(7000.0, 32000.0, cam_d);

	vec3 tex_n = texture(detail_diff, uv_near).rgb;
	vec3 tex_m = texture(detail_diff, uv_mid).rgb;
	vec3 tex_f = texture(detail_diff, uv_far).rgb;
	vec3 tex_mix = mix(mix(tex_n, tex_m, blend_m * 0.65), tex_f, blend_f * 0.55);
	float tex_lum = dot(tex_mix, vec3(0.299, 0.587, 0.114));
	float micro = clamp(0.80 + (tex_lum - 0.44) * 0.68, 0.62, 1.22);

	float mega_n = fbm(wp * 0.000075 + vec2(1.7, -2.3));
	float macro_n = fbm(wp * 0.00028);
	float mid_n = fbm(wp * 0.0013 + vec2(3.4, -7.1));
	float fine_n = vnoise(wp * 0.0088);

	// Wind-blown sand dune ripple lines (visible from low & medium altitude!)
	float dune_phase = (wp.x * 0.0085 + wp.y * 0.0048) + macro_n * 8.5 + mid_n * 2.2;
	float dune_wave = sin(dune_phase) * 0.5 + 0.5;
	float dune_fade = 1.0 - smoothstep(1800.0, 14000.0, cam_d);

	// Authentic scorching parched Iranian / Iraqi DROUGHT Desert Palette (sun-baked amber, golden ochre, dry cracked clay!)
	vec3 col_riverbed  = vec3(0.065, 0.082, 0.068);
	vec3 col_wet_bank  = vec3(0.20, 0.15, 0.10);
	vec3 col_sand_gold = vec3(0.57, 0.42, 0.24);
	vec3 col_sand_pale = vec3(0.67, 0.53, 0.34);
	vec3 col_clay_ochr = vec3(0.45, 0.31, 0.18);
	vec3 col_salt_flat = vec3(0.69, 0.59, 0.43);
	vec3 col_gravel_pl = vec3(0.39, 0.30, 0.20);
	vec3 col_mesa_a    = vec3(0.41, 0.25, 0.15);
	vec3 col_mesa_b    = vec3(0.27, 0.17, 0.11);
	vec3 col_oasis_a   = vec3(0.18, 0.21, 0.09);
	vec3 col_oasis_b   = vec3(0.28, 0.27, 0.12);

	// Vast multi-zone arid desert blending (golden sand + compacted ochre clay + desert gravel + pale playa salt flats)
	vec3 col = mix(col_clay_ochr, col_sand_gold, smoothstep(0.28, 0.72, mega_n * 0.65 + macro_n * 0.35));
	col = mix(col, col_sand_pale, smoothstep(0.54, 0.84, macro_n * 0.6 + mid_n * 0.4) * 0.68);
	col = mix(col, col_gravel_pl, smoothstep(0.58, 0.86, 1.0 - mega_n) * 0.48);

	// Dry pale salt-flat playas (Dasht-e Kavir style) in broad flat low basins
	float salt_m = smoothstep(0.68, 0.86, fbm(wp * 0.00014 + vec2(-6.1, 4.4))) * smoothstep(38.0, 20.0, h) * smoothstep(6.0, 14.0, h);
	col = mix(col, col_salt_flat, salt_m * 0.62);

	// Parched sun-baked DROUGHT clay desiccation cracks & wind-swept golden sand streaks!
	float crack_n = abs(fbm(wp * 0.018) - 0.50);
	float drought_cracks = (1.0 - smoothstep(0.0, 0.036, crack_n)) * (1.0 - smoothstep(1400.0, 8200.0, cam_d)) * smoothstep(7.0, 18.0, h);
	col *= (1.0 - drought_cracks * 0.26);
	float blow_streak = smoothstep(0.44, 0.82, fbm(vec2(wp.x * 0.00052 - TIME * 0.018, wp.y * 0.0018 + wp.x * 0.00025)));
	col = mix(col, vec3(0.70, 0.56, 0.36), blow_streak * 0.19 * smoothstep(6.0, 16.0, h));

	// Subtle sunlit dune crest highlights & warm shadowed troughs
	col *= (1.0 + (dune_wave - 0.5) * 0.13 * dune_fade * (1.0 - salt_m));

	// Dry desert wadi/arroyo streaks across plains for rich sense of speed & altitude scale
	float wadi = 1.0 - smoothstep(0.0, 0.065, abs(fbm(wp * 0.00055 + vec2(4.2, -1.9)) - 0.50));
	col = mix(col, col_clay_ochr * 0.78, wadi * 0.42 * smoothstep(8.0, 22.0, h));

	// Narrow drought-rimmed oasis strips strictly hugging the riverbanks!
	float d_riv = dist_to_rivers(wp);
	float oasis_env = (1.0 - smoothstep(280.0, 960.0 + macro_n * 380.0, d_riv)) * smoothstep(2.5, 9.5, h) * smoothstep(36.0, 22.0, h);
	if (oasis_env > 0.01) {
		vec2 plot_uv = mat2(vec2(0.94, 0.34), vec2(-0.34, 0.94)) * (wp * 0.0028);
		float plot_id = hash21(floor(plot_uv));
		vec2 pf = fract(plot_uv);
		float p_edge = max(smoothstep(0.06, 0.0, min(pf.x, 1.0 - pf.x)), smoothstep(0.06, 0.0, min(pf.y, 1.0 - pf.y)));
		vec3 o_col = mix(col_oasis_a, col_oasis_b, plot_id);
		if (plot_id > 0.72) o_col = vec3(0.36, 0.31, 0.18); // dry harvested desert wheat plot
		o_col = mix(o_col, vec3(0.28, 0.23, 0.16), p_edge * 0.55); // dusty irrigation canals/berms
		col = mix(col, o_col, oasis_env * (0.62 + 0.28 * mid_n));
	}

	// Sandy riverbanks, wet waterline & riverbed
	float bank_sand = smoothstep(14.0 + mid_n * 4.0, 3.0, h) * smoothstep(0.5, 2.5, h);
	col = mix(col, col_sand_pale * 0.88, bank_sand * 0.65);
	float wet_m = smoothstep(3.8, 0.15, h);
	col = mix(col, col_wet_bank, wet_m * 0.88);
	float sub_m = smoothstep(0.0, -10.0, h);
	col = mix(col, col_riverbed, sub_m);

	// Stratified reddish-tan sandstone on low desert mesas & distant horizon escarpments
	float strata = sin(h * 0.18 + mid_n * 5.0) * 0.5 + 0.5;
	vec3 col_mesa = mix(col_mesa_b, col_mesa_a, strata * 0.72 + fine_n * 0.28);
	float slope_warp = (macro_n - 0.5) * 0.12 + (mid_n - 0.5) * 0.14;
	float rock_slope = smoothstep(0.935, 0.66, upness + slope_warp);
	float rock_alt = smoothstep(78.0, 175.0, h + (macro_n - 0.5) * 35.0) * 0.65;
	float rock_m = clamp(max(rock_slope, rock_alt * smoothstep(0.97, 0.78, upness)), 0.0, 1.0);
	col = mix(col, col_mesa, rock_m);

	// Urban desert city concrete pads & realistic rectangular street grids under all 8 cities!
	const vec3 CITIES[8] = vec3[8](
		vec3(-2150.0,  -1500.0, 1950.0),  // 0: Al-Karun West Metropolis
		vec3( 2350.0,   1300.0, 1850.0),  // 1: Al-Karun East Downtown
		vec3(-17800.0, -1800.0, 1280.0),  // 2: West Airbase Suburb (right after RU takeoff!)
		vec3( 17600.0,  1900.0, 1280.0),  // 3: East Airbase Suburb (right after US takeoff!)
		vec3(-1650.0, -11800.0, 1120.0),  // 4: North River City
		vec3( 3100.0,  11200.0, 1240.0),  // 5: South Oil Refinery & City
		vec3(-10800.0, -5200.0, 1020.0),  // 6: West Oasis Town
		vec3( 10600.0,  4600.0, 1020.0)   // 7: East Oasis Town
	);
	float city_m = 0.0;
	for (int ci = 0; ci < 8; ci++) {
		float dc = length(wp - CITIES[ci].xy);
		float cm = 1.0 - smoothstep(CITIES[ci].z * 0.78, CITIES[ci].z * 1.18, dc);
		city_m = max(city_m, cm);
	}
	city_m *= smoothstep(4.5, 10.0, h);
	float city_road = 0.0;
	if (city_m > 0.01) {
		vec2 cg = abs(fract(wp / 135.0) - 0.5);
		float street = max(smoothstep(0.088, 0.058, 0.5 - cg.x), smoothstep(0.088, 0.058, 0.5 - cg.y));
		vec2 bg = abs(fract(wp / 405.0) - 0.5);
		float blvd = max(smoothstep(0.048, 0.032, 0.5 - bg.x), smoothstep(0.048, 0.032, 0.5 - bg.y));
		float st_m = max(street, blvd);
		vec3 urb_pad = mix(vec3(0.42, 0.36, 0.28), vec3(0.35, 0.31, 0.26), fine_n);
		vec3 urb_asph = vec3(0.11, 0.105, 0.10) * (0.85 + 0.30 * fine_n);
		// Pale city street center lines visible on low flyovers
		float c_dash = max(
			smoothstep(0.008, 0.002, abs(0.5 - cg.x)) * step(0.45, fract(wp.y * 0.045)),
			smoothstep(0.008, 0.002, abs(0.5 - cg.y)) * step(0.45, fract(wp.x * 0.045))
		) * (1.0 - smoothstep(1200.0, 5200.0, cam_d));
		urb_asph = mix(urb_asph, vec3(0.68, 0.64, 0.52), c_dash * 0.72);
		col = mix(col, mix(urb_pad, urb_asph, st_m * 0.90), city_m * 0.86);
		city_road = st_m * city_m;
	}

	// Compacted dusty sand/gravel airbase perimeter pads
	float d_base = min(length(wp - base_ru_xz), length(wp - base_us_xz));
	float base_pad = smoothstep(2100.0, 1300.0, d_base);
	col = mix(col, vec3(0.38, 0.32, 0.24), base_pad * 0.62);

	// 4K PBR Desert Supply Highway Network (connects RU Base <-> Cities <-> Twin Bridges <-> US Base + N-S highway!)
	vec2 rs_min = seg_dist_s(wp, base_ru_xz + vec2(320.0, 0.0), vec2(-17800.0, -1800.0));
	vec2 s2 = seg_dist_s(wp, vec2(-17800.0, -1800.0), vec2(-10800.0, -5200.0));
	vec2 s3 = seg_dist_s(wp, vec2(-10800.0, -5200.0), vec2(-2150.0, -1500.0));
	vec2 s4 = seg_dist_s(wp, vec2(-2150.0, -1500.0), vec2(2350.0, 1300.0));   // Main River Bridge crossing!
	vec2 s5 = seg_dist_s(wp, vec2(2350.0, 1300.0), vec2(10600.0, 4600.0));
	vec2 s6 = seg_dist_s(wp, vec2(10600.0, 4600.0), vec2(17600.0, 1900.0));
	vec2 s7 = seg_dist_s(wp, vec2(17600.0, 1900.0), base_us_xz - vec2(320.0, 0.0));
	vec2 s8 = seg_dist_s(wp, vec2(-1650.0, -11800.0), vec2(-2150.0, -1500.0)); // North River City highway
	vec2 s9 = seg_dist_s(wp, vec2(2350.0, 1300.0), vec2(3100.0, 11200.0));     // South Oil Refinery highway
	if (s2.x < rs_min.x) rs_min = s2;
	if (s3.x < rs_min.x) rs_min = s3;
	if (s4.x < rs_min.x) rs_min = s4;
	if (s5.x < rs_min.x) rs_min = s5;
	if (s6.x < rs_min.x) rs_min = s6;
	if (s7.x < rs_min.x) rs_min = s7;
	if (s8.x < rs_min.x) rs_min = s8;
	if (s9.x < rs_min.x) rs_min = s9;

	float rd_min = rs_min.x;
	float rd_s = rs_min.y;
	float road_elig = smoothstep(3.5, 9.5, h) * smoothstep(0.80, 0.94, upness);
	float road_m = smoothstep(22.0, 18.0, rd_min) * road_elig;
	float road_shoulder = smoothstep(38.0, 21.0, rd_min) * (1.0 - road_m) * road_elig;
	float road_crack = 0.0;
	float road_track = 0.0;
	vec3 road_n_sample = vec3(0.5, 0.5, 1.0);
	if (road_shoulder > 0.01 || road_m > 0.01) {
		vec3 gravel = vec3(0.46, 0.37, 0.25) * (0.82 + 0.36 * vnoise(wp * 0.14));
		col = mix(col, gravel, road_shoulder * 0.82);
		if (road_m > 0.01) {
			vec2 r_uv = wp * 0.042;
			vec3 r_alb = texture(road_diff, r_uv).rgb * vec3(0.38, 0.36, 0.34);
			road_n_sample = texture(road_nor, r_uv).rgb;
			vec3 r_wear = texture(road_wear, wp * 0.018).rgb;
			road_crack = smoothstep(0.42, 0.84, r_wear.r) * road_m;
			road_track = (exp(-pow((rd_min - 7.2) / 2.8, 2.0)) + exp(-pow((rd_min - 12.0) / 2.4, 2.0)) * 0.55) * road_m;
			r_alb *= (0.88 + r_wear.g * 0.24);
			r_alb *= mix(1.0, 0.28, max(road_crack * 0.72, road_track * 0.38));
			// Heavy wind-blown golden desert sand drifts creeping across asphalt highway!
			float sand_drift = smoothstep(8.2, 18.5, rd_min) * (0.45 + 0.55 * vnoise(wp * 0.014))
				+ smoothstep(0.60, 0.88, fbm(wp * 0.0028 + vec2(3.2, -1.7))) * 0.38;
			r_alb = mix(r_alb, vec3(0.58, 0.45, 0.28), clamp(sand_drift * 0.58, 0.0, 0.72));
			// Crisp white edge lines & dashed amber highway centerline
			float mark_fade = (1.0 - smoothstep(1800.0, 9500.0, cam_d)) * (0.76 + 0.24 * r_wear.b);
			float edge_line = smoothstep(0.85, 0.28, abs(rd_min - 15.6)) * mark_fade;
			float center_dash = smoothstep(0.75, 0.24, rd_min) * step(0.42, fract(rd_s * 0.028)) * mark_fade;
			r_alb = mix(r_alb, vec3(0.82, 0.80, 0.74), edge_line * 0.82);
			r_alb = mix(r_alb, vec3(0.92, 0.76, 0.28), center_dash * 0.88);
			col = mix(col, r_alb, road_m);
		}
	}

	col *= micro;

	// Subtle drifting fair-weather high-altitude cloud shadows across the vast desert!
	vec2 c_uv = wp * 0.000095 + vec2(TIME * 0.0020, TIME * 0.0009);
	float c_sh = smoothstep(0.56, 0.80, fbm(c_uv));
	col *= (1.0 - c_sh * cloud_shadow_strength);

	// Crisp desert PBR roughness (matte sand/clay/playa, smooth wet riverbanks, dark dry asphalt)
	float r_tex = texture(detail_rough, uv_near).r;
	float rgh = mix(0.89, 0.97, r_tex * 0.5);
	rgh = mix(rgh, 0.78, rock_m);
	rgh = mix(rgh, 0.72, salt_m);
	rgh = mix(rgh, 0.78, city_road);
	rgh = mix(rgh, mix(0.78, 0.62, max(road_crack, road_track * 0.55)), road_m);
	rgh = mix(rgh, 0.09, wet_m);

	vec3 n_near = texture(detail_nor, uv_near).rgb;
	vec3 n_mid  = texture(detail_nor, uv_mid).rgb;
	vec3 nmap = mix(n_near, n_mid, blend_m * 0.65);
	// Add delicate wind-blown dune ripple normal perturbation
	float d_slope = cos(dune_phase) * 0.09 * dune_fade * (1.0 - city_m) * (1.0 - road_m) * (1.0 - salt_m);
	nmap = normalize(vec3(nmap.x + d_slope * 0.85, nmap.y + d_slope * 0.50, nmap.z));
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
