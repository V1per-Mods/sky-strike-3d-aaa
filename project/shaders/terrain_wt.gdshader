shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// War Thunder Medium-target multi-biome PBR terrain shader with anti-tiling,
// height/slope stratification, farmland patchwork, shoreline wetness, snow peaks,
// river/road masks, and drifting cloud shadows!

uniform sampler2D detail_diff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_rough : filter_linear_mipmap_anisotropic, repeat_enable;

uniform vec2 base_ru_xz = vec2(-10200.0, -2400.0);
uniform vec2 base_us_xz = vec2(10200.0, 2400.0);
uniform float cloud_shadow_strength = 0.28;
uniform float weather_wetness = 0.0; // 0 = clear/sunset, 0.55 = storm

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

// Distance-to-segment helper for subtle procedural road network
float seg_dist(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / max(0.001, dot(ba, ba)), 0.0, 1.0);
	return length(pa - ba * h);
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

	// Dual-scale rotated UV sampling eliminates visible tiling from high altitude!
	vec2 uv_near = wp * 0.0042;
	vec2 uv_far = mat2(vec2(0.80, -0.60), vec2(0.60, 0.80)) * (wp * 0.00078);
	float cam_d = length(CAMERA_POSITION_WORLD - v_wpos);
	float detail_blend = smoothstep(850.0, 6200.0, cam_d);

	vec3 tex_n = texture(detail_diff, uv_near).rgb;
	vec3 tex_f = texture(detail_diff, uv_far).rgb;
	vec3 tex_mix = mix(tex_n, tex_f, detail_blend * 0.68);
	float tex_lum = dot(tex_mix, vec3(0.299, 0.587, 0.114));
	float micro = clamp(0.76 + (tex_lum - 0.42) * 0.78, 0.58, 1.24);

	float macro_n = fbm(wp * 0.00028);
	float mid_n = fbm(wp * 0.0014 + vec2(3.4, -7.1));
	float fine_n = vnoise(wp * 0.0095);

	// Subtle War Thunder European/Caucasian farmland patchwork in flat low valleys
	vec2 farm_rot = mat2(vec2(0.92, 0.39), vec2(-0.39, 0.92)) * (wp * 0.00135);
	vec2 farm_cell = floor(farm_rot);
	vec2 farm_f = fract(farm_rot);
	float farm_id = hash21(farm_cell);
	float farm_border = max(smoothstep(0.04, 0.0, min(farm_f.x, 1.0 - farm_f.x)), smoothstep(0.04, 0.0, min(farm_f.y, 1.0 - farm_f.y)));
	float farm_mask = smoothstep(22.0, 52.0, h) * smoothstep(210.0, 125.0, h) * smoothstep(0.91, 0.975, upness);

	// Biome palettes (rich, grounded daylight contrast — War Thunder Medium target)
	vec3 col_seabed = vec3(0.06, 0.10, 0.12);
	vec3 col_wet_sand = vec3(0.18, 0.16, 0.12);
	vec3 col_sand = vec3(0.42, 0.38, 0.29);
	vec3 col_meadow_a = vec3(0.15, 0.23, 0.10);
	vec3 col_meadow_b = vec3(0.22, 0.28, 0.13);
	vec3 col_farm_gold = vec3(0.35, 0.30, 0.16);
	vec3 col_farm_soil = vec3(0.18, 0.15, 0.11);
	vec3 col_forest = vec3(0.08, 0.14, 0.065);
	vec3 col_alpine = vec3(0.21, 0.22, 0.15);
	vec3 col_rock_a = vec3(0.24, 0.23, 0.21);
	vec3 col_rock_b = vec3(0.15, 0.145, 0.14);
	vec3 col_snow = vec3(0.76, 0.80, 0.85);

	// Stratified rock bands by elevation
	float strata = sin(h * 0.11 + mid_n * 6.0) * 0.5 + 0.5;
	vec3 col_rock = mix(col_rock_b, col_rock_a, strata * 0.7 + fine_n * 0.3);

	// Compose flat-ground biome by altitude
	vec3 col = mix(col_meadow_a, col_meadow_b, clamp(macro_n * 0.75 + mid_n * 0.35, 0.0, 1.0));
	// Blend farmland plots
	vec3 farm_col = (farm_id > 0.66) ? col_farm_gold : ((farm_id < 0.22) ? col_farm_soil : mix(col_meadow_a, col_meadow_b, farm_id));
	farm_col = mix(farm_col, vec3(0.11, 0.17, 0.08), farm_border * 0.65); // hedgerows
	col = mix(col, farm_col, farm_mask * 0.58);

	// Conifer forest belt (105..380m)
	float forest_m = smoothstep(95.0, 175.0, h + (macro_n - 0.5) * 90.0) * smoothstep(430.0, 300.0, h);
	col = mix(col, col_forest, forest_m * (0.55 + mid_n * 0.35));

	// Alpine tundra / scree (340..560m)
	float alp_m = smoothstep(330.0, 460.0, h + (mid_n - 0.5) * 75.0);
	col = mix(col, col_alpine, alp_m * 0.85);

	// Coastal beach & wet shoreline
	float sand_m = smoothstep(20.0 + mid_n * 8.0, 5.0, h) * smoothstep(0.68, 0.88, upness);
	col = mix(col, col_sand, sand_m);
	float wet_m = smoothstep(5.5, 0.2, h);
	col = mix(col, col_wet_sand, wet_m * 0.85);
	float sub_m = smoothstep(0.0, -14.0, h);
	col = mix(col, col_seabed, sub_m);

	// Organic steep rock cliff blending (multi-octave FBM noise melts coarse triangle-diagonal seams!)
	float slope_warp = (macro_n - 0.5) * 0.16 + (mid_n - 0.5) * 0.18 + (fine_n - 0.5) * 0.08;
	float rock_slope = smoothstep(0.91, 0.56, upness + slope_warp);
	float rock_alt = smoothstep(420.0, 580.0, h + (macro_n - 0.5) * 90.0) * 0.58;
	float rock_m = clamp(max(rock_slope, rock_alt * smoothstep(0.95, 0.72, upness + slope_warp * 0.5)), 0.0, 1.0);
	col = mix(col, col_rock, rock_m);

	// High mountain snow caps (only atop true alpine peaks 660-860m, sheds off sheer cliffs!)
	float snow_h = smoothstep(660.0 + (macro_n - 0.5) * 105.0, 860.0, h);
	float snow_slope = smoothstep(0.64, 0.83, upness);
	float snow_m = clamp(snow_h * snow_slope, 0.0, 1.0);
	col = mix(col, col_snow, snow_m);

	// Airfield trimmed olive grass & concrete apron perimeter
	float d_ru = length(wp - base_ru_xz);
	float d_us = length(wp - base_us_xz);
	float d_base = min(d_ru, d_us);
	float base_grass = smoothstep(1450.0, 950.0, d_base);
	col = mix(col, vec3(0.16, 0.21, 0.11), base_grass * 0.72);

	// Subtle asphalt supply highway connecting airfields through northern & central passes
	vec2 wp_wob = wp + vec2(sin(wp.y * 0.0008), cos(wp.x * 0.0008)) * 220.0;
	float rd1 = seg_dist(wp_wob, base_ru_xz + vec2(300.0, 0.0), vec2(-3200.0, -1400.0));
	float rd2 = seg_dist(wp_wob, vec2(-3200.0, -1400.0), vec2(0.0, -2600.0));
	float rd3 = seg_dist(wp_wob, vec2(0.0, -2600.0), vec2(3400.0, 750.0));
	float rd4 = seg_dist(wp_wob, vec2(3400.0, 750.0), base_us_xz - vec2(300.0, 0.0));
	float rd_min = min(min(rd1, rd2), min(rd3, rd4));
	float road_m = smoothstep(28.0, 14.0, rd_min) * smoothstep(2.0, 10.0, h) * smoothstep(0.75, 0.90, upness);
	float road_shoulder = smoothstep(48.0, 24.0, rd_min) * (1.0 - road_m) * smoothstep(2.0, 10.0, h);
	col = mix(col, vec3(0.32, 0.29, 0.23), road_shoulder * 0.45);
	col = mix(col, vec3(0.16, 0.17, 0.18), road_m * 0.88);

	// Apply high-frequency PBR luminance modulation
	col *= micro;

	// Drifting soft cloud shadow blanket across the world!
	vec2 c_uv = wp * 0.00016 + vec2(TIME * 0.0032, TIME * 0.0014);
	float c_sh = smoothstep(0.46, 0.72, fbm(c_uv));
	col *= (1.0 - c_sh * cloud_shadow_strength);

	// Roughness modulation (wet beaches, snow sparkle, dry grass, damp storm terrain)
	float r_tex = texture(detail_rough, uv_near).r;
	float rgh = mix(0.86, 0.96, r_tex * 0.5);
	rgh = mix(rgh, 0.72, rock_m);
	rgh = mix(rgh, 0.55, snow_m);
	rgh = mix(rgh, 0.68, road_m);
	rgh = mix(rgh, 0.20, wet_m);
	rgh = mix(rgh, rgh * 0.62, weather_wetness);

	// Dual-scale normal map blended smoothly with distance
	vec3 n_near = texture(detail_nor, uv_near).rgb;
	vec3 n_far = texture(detail_nor, uv_far).rgb;
	vec3 nmap = mix(n_near, n_far, detail_blend * 0.65);

	ALBEDO = clamp(col, vec3(0.02), vec3(0.95));
	METALLIC = 0.02 + wet_m * 0.10;
	ROUGHNESS = clamp(rgh, 0.14, 0.98);
	SPECULAR = mix(0.28, 0.65, max(wet_m, snow_m * 0.5));
	NORMAL_MAP = nmap;
	NORMAL_MAP_DEPTH = mix(0.85, 0.35, detail_blend) * (1.0 - road_m * 0.7);
}
