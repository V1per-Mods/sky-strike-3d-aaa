shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// ============================================================================
// SKY STRIKE 3D 2.0 — IRANIAN / MIDDLE-EAST DESERT CITY & HIGH-RISE PBR SHADER
// - World-space facade mapping: ZERO UV stretching at any tower height/width!
// - Concrete/sandstone/terracotta stucco walls, horizontal balcony ledges,
//   ground-floor commercial arcades, recessed sky-reflecting glass windows,
//   rooftop tar/gravel slab & sandy ground dust gradient!
// - Per-instance style via COLOR (rgb = facade tint, a = style: 0..1 glass ratio)
// ============================================================================

uniform sampler2D concrete_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D concrete_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float floor_height = 4.2;
uniform float bay_width = 3.8;

varying vec3 v_wpos;
varying vec3 v_wnorm;
varying vec3 v_lpos;
varying vec3 v_tint;
varying float v_style;
varying float v_seed;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

void vertex() {
	v_lpos = VERTEX;
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wnorm = normalize(mat3(MODEL_MATRIX) * NORMAL);
	v_tint = COLOR.rgb;
	v_style = COLOR.a;
	vec3 orig = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	v_seed = hash21(floor(orig.xz * 0.1));
}

void fragment() {
	vec3 wn = normalize(v_wnorm);
	float is_roof = smoothstep(0.65, 0.88, wn.y);
	float cam_d = length(CAMERA_POSITION_WORLD - v_wpos);
	float far_fade = smoothstep(5200.0, 22000.0, cam_d);

	// Select horizontal coordinate along facade face (avoids stretching on all 4 sides)
	float hx = (abs(wn.x) > abs(wn.z)) ? v_wpos.z : v_wpos.x;
	float hy = v_wpos.y;

	vec2 wall_uv = vec2(hx, hy) * 0.085;
	vec3 c_tex = texture(concrete_tex, wall_uv).rgb;
	float c_lum = dot(c_tex, vec3(0.299, 0.587, 0.114));
	float micro = clamp(0.84 + (c_lum - 0.45) * 0.42, 0.68, 1.16);
	vec3 c_nor = texture(concrete_nor, wall_uv).rgb;

	// Architectural floor & window bay grid (real metric meters!)
	float fh = mix(3.8, 4.8, step(0.55, v_style));
	float bw = mix(3.6, 4.4, step(0.65, v_style));
	float fl_idx = floor(hy / fh);
	float by_idx = floor(hx / bw);
	float fy = fract(hy / fh);
	float fx = fract(hx / bw);

	// Style >= 0.65 -> modern reflective glass curtain-wall skyscraper (Tehran / Gulf)
	// Style 0.30..0.65 -> mid/high-rise desert concrete apartment tower with balconies
	// Style < 0.30 -> low-rise beige stucco/terracotta residential house with small windows
	float is_glass_tower = smoothstep(0.62, 0.72, v_style);
	float is_apt = smoothstep(0.28, 0.36, v_style) * (1.0 - is_glass_tower);

	float win_x0 = mix(0.24, mix(0.16, 0.07, is_glass_tower), clamp(is_apt + is_glass_tower, 0.0, 1.0));
	float win_y0 = mix(0.32, mix(0.26, 0.16, is_glass_tower), clamp(is_apt + is_glass_tower, 0.0, 1.0));
	float win_y1 = mix(0.76, mix(0.80, 0.88, is_glass_tower), clamp(is_apt + is_glass_tower, 0.0, 1.0));

	// Analytical fwidth anti-aliasing on procedural window grid (eliminates 1080p skyscraper shimmer/jaggies!)
	float fw_x = max(fwidth(hx / bw), 0.012);
	float fw_y = max(fwidth(hy / fh), 0.012);
	float aa_wx = smoothstep(win_x0 - fw_x, win_x0 + fw_x, fx) * smoothstep(1.0 - win_x0 + fw_x, 1.0 - win_x0 - fw_x, fx);
	float aa_wy = smoothstep(win_y0 - fw_y, win_y0 + fw_y, fy) * smoothstep(win_y1 + fw_y, win_y1 - fw_y, fy);
	float avg_cov = clamp((1.0 - 2.0 * win_x0) * (win_y1 - win_y0), 0.0, 1.0);
	float moire_blend = clamp(max(fw_x, fw_y) * 2.4, 0.0, 1.0);
	float win_raw = mix(aa_wx * aa_wy, avg_cov, moire_blend);
	// Leave solid corner pillars ONLY at actual 4 corners where BOTH |x| and |z| approach 0.5!
	float corner_mask = smoothstep(0.42, 0.48, min(abs(v_lpos.x), abs(v_lpos.z)));
	// Leave solid parapet strip at very top of every building
	float top_parapet = smoothstep(0.45, 0.49, v_lpos.y);
	// Ground-floor dark shaded arcade / storefront
	float gnd_floor = smoothstep(-0.36, -0.46, v_lpos.y);

	float win_mask = win_raw * (1.0 - corner_mask) * (1.0 - top_parapet) * (1.0 - is_roof);
	// Slight per-window shade / curtain / sun-blind randomness
	float w_rnd = hash21(vec2(by_idx + v_seed * 73.0, fl_idx * 1.37 + v_seed * 29.0));
	// Some houses omit random windows for authentic Middle-East rhythm
	if (is_glass_tower < 0.2 && is_apt < 0.2 && w_rnd < 0.22) {
		win_mask = 0.0;
	}
	win_mask *= (1.0 - far_fade * 0.65);

	// Horizontal slab ledge / recessed apartment balcony shadow
	float ledge_sh = smoothstep(0.26, 0.16, fy) * step(0.08, fy) * (0.22 + is_apt * 0.26) * (1.0 - far_fade * 0.7);
	float balcony_band = smoothstep(0.14, 0.08, fy) * (is_apt * 0.14);

	// Warm sunlit Iranian desert masonry palette (parched, heavily dusted sandstone / limestone / ochre!)
	vec3 wall_col = v_tint * micro * 0.60;
	float sand_dust = smoothstep(0.12, -0.50, v_lpos.y) * 0.58;
	float upper_dust = 0.14 + 0.08 * hash21(floor(v_wpos.xz * 0.18));
	vec3 arid_dust_col = vec3(0.54, 0.43, 0.28);
	wall_col = mix(wall_col, arid_dust_col, clamp(sand_dust + upper_dust, 0.0, 0.72));
	wall_col = wall_col * (1.0 - ledge_sh * 1.55) + vec3(0.04, 0.033, 0.022) * balcony_band;
	wall_col = mix(wall_col, wall_col * 0.34, gnd_floor * 0.72 * (1.0 - corner_mask));

	// Deep reflective architectural window glass (crisp dark cobalt-teal contrast against warm sandstone!)
	vec3 glass_tint = mix(vec3(0.012, 0.028, 0.056), vec3(0.022, 0.048, 0.062), step(0.5, v_seed));
	vec3 interior_hint = mix(vec3(0.02, 0.025, 0.03), vec3(0.18, 0.15, 0.11), smoothstep(0.72, 0.96, w_rnd));
	vec3 win_col = mix(glass_tint, interior_hint, 0.32 * (1.0 - is_glass_tower * 0.55));
	// Crisp window frame recess shadow along upper rim
	float win_top_ao = smoothstep(win_y1 - 0.12, win_y1, fy) * 0.55;
	win_col *= (1.0 - win_top_ao);

	// Sun-baked concrete / tar gravel roof covered in wind-blown golden desert sand
	vec2 roof_uv = v_wpos.xz * 0.055;
	float r_lum = dot(texture(concrete_tex, roof_uv).rgb, vec3(0.299, 0.587, 0.114));
	float roof_border = smoothstep(0.39, 0.46, max(abs(v_lpos.x), abs(v_lpos.z)));
	vec3 roof_col = mix(v_tint * 0.54 * (0.82 + r_lum * 0.35), v_tint * 0.96, roof_border);
	roof_col = mix(roof_col, vec3(0.56, 0.45, 0.30), 0.38);

	vec3 alb = mix(wall_col, win_col, win_mask);
	alb = mix(alb, roof_col, is_roof);

	// Specular anti-aliasing at long range so distant skylines never shimmer!
	float aa_r = clamp(length(fwidth(NORMAL)) * 0.22 + far_fade * 0.28, 0.0, 0.42);
	float rgh = mix(0.92, mix(0.18, 0.075, is_glass_tower), win_mask);
	rgh = mix(rgh, 0.95, is_roof);
	float met = mix(0.0, mix(0.38, 0.78, is_glass_tower), win_mask) * (1.0 - is_roof);

	ALBEDO = clamp(alb, vec3(0.008), vec3(0.92));
	METALLIC = met;
	ROUGHNESS = clamp(rgh + aa_r, 0.05, 0.97);
	SPECULAR = mix(0.36, 0.98, win_mask * (1.0 - is_roof));
	CLEARCOAT = win_mask * (1.0 - is_roof) * (0.45 + is_glass_tower * 0.48) * (1.0 - far_fade);
	CLEARCOAT_ROUGHNESS = 0.05 + far_fade * 0.22;
	NORMAL_MAP = c_nor;
	NORMAL_MAP_DEPTH = mix(0.42, 0.04, win_mask) * (1.0 - far_fade * 0.75);
}
