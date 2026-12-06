shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// ============================================================================
// SKY STRIKE 3D 3.0 — MULTI-DISTRICT MIDDLE-EAST ARCHITECTURAL PBR SHADER
// Real photographic CC0 Poly Haven 2K PBR materials selected per-building via COLOR.a:
//   0.00..0.24 -> Sun-baked adobe/clay plaster residential & old-town Medina
//   0.24..0.42 -> Carved sandstone/limestone masonry (civic, mosques, historic towers)
//   0.42..0.64 -> Modern desert apartment tower (balconies, shutters, stone/plaster)
//   0.64..0.82 -> Industrial corrugated iron warehouse / port hangar / silo
//   0.82..1.00 -> Reflective glass curtain-wall skyscraper (cobalt / bronze / teal)
// ============================================================================

uniform sampler2D plaster_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D plaster_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sandstone_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sandstone_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D corrugated_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D corrugated_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D concrete_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D concrete_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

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
	v_seed = hash21(floor(orig.xz * 0.08));
}

void fragment() {
	vec3 wn = normalize(v_wnorm);
	float is_roof = smoothstep(0.62, 0.86, wn.y);
	float cam_d = length(CAMERA_POSITION_WORLD - v_wpos);
	float far_fade = smoothstep(6500.0, 28000.0, cam_d);

	// Cylindrical / box seamless world-space horizontal facade coordinate
	float hx = (abs(wn.x) > abs(wn.z)) ? v_wpos.z : v_wpos.x;
	if (abs(wn.x) > 0.30 && abs(wn.z) > 0.30) {
		hx = (v_wpos.x + v_wpos.z) * 0.7071;
	}
	float hy = v_wpos.y;

	// Select architectural style weights smoothly
	bool b_glass = (v_style >= 0.80);
	bool b_ind   = (v_style >= 0.62 && v_style < 0.80);
	bool b_apt   = (v_style >= 0.40 && v_style < 0.62);
	bool b_stone = (v_style >= 0.22 && v_style < 0.40);

	// Sample exact CC0 PBR texture set for this district building class (1 texture pair per fragment!)
	vec2 wall_uv = vec2(hx, hy) * (b_ind ? 0.14 : (b_stone ? 0.11 : 0.095));
	vec3 m_alb;
	vec3 m_nor;
	if (b_ind) {
		m_alb = texture(corrugated_tex, wall_uv).rgb;
		m_nor = (cam_d < 4500.0) ? texture(corrugated_nor, wall_uv).rgb : vec3(0.5, 0.5, 1.0);
	} else if (b_stone) {
		m_alb = texture(sandstone_tex, wall_uv).rgb;
		m_nor = (cam_d < 5000.0) ? texture(sandstone_nor, wall_uv).rgb : vec3(0.5, 0.5, 1.0);
	} else if (b_apt || b_glass) {
		m_alb = mix(texture(sandstone_tex, wall_uv * 0.72).rgb, texture(concrete_tex, wall_uv * 0.85).rgb, b_glass ? 0.78 : 0.45);
		m_nor = (cam_d < 4800.0) ? texture(concrete_nor, wall_uv * 0.85).rgb : vec3(0.5, 0.5, 1.0);
	} else {
		m_alb = texture(plaster_tex, wall_uv).rgb;
		m_nor = (cam_d < 4500.0) ? texture(plaster_nor, wall_uv).rgb : vec3(0.5, 0.5, 1.0);
	}
	float m_lum = dot(m_alb, vec3(0.299, 0.587, 0.114));
	vec3 tex_tint = mix(vec3(m_lum), m_alb, 0.65);

	// Real metric floor & window bay grid
	float fh = b_glass ? 4.6 : (b_ind ? 6.4 : (b_apt ? 3.85 : 3.5));
	float bw = b_glass ? 3.9 : (b_ind ? 5.8 : (b_apt ? 3.7 : 3.3));
	float fl_idx = floor(hy / fh);
	float by_idx = floor(hx / bw);
	float fy = fract(hy / fh);
	float fx = fract(hx / bw);

	float win_x0 = b_glass ? 0.065 : (b_ind ? 0.10 : (b_apt ? 0.15 : (b_stone ? 0.23 : 0.26)));
	float win_y0 = b_glass ? 0.14  : (b_ind ? 0.68 : (b_apt ? 0.25 : 0.30));
	float win_y1 = b_glass ? 0.90  : (b_ind ? 0.88 : (b_apt ? 0.81 : 0.76));

	// Analytical fwidth() AA eliminates distant skyscraper shimmer at Full HD!
	float fw_x = max(fwidth(hx / bw), 0.012);
	float fw_y = max(fwidth(hy / fh), 0.012);
	float aa_wx = smoothstep(win_x0 - fw_x, win_x0 + fw_x, fx) * smoothstep(1.0 - win_x0 + fw_x, 1.0 - win_x0 - fw_x, fx);
	float aa_wy = smoothstep(win_y0 - fw_y, win_y0 + fw_y, fy) * smoothstep(win_y1 + fw_y, win_y1 - fw_y, fy);
	float avg_cov = clamp((1.0 - 2.0 * win_x0) * (win_y1 - win_y0), 0.0, 1.0);
	float moire_blend = clamp(max(fw_x, fw_y) * 2.3, 0.0, 1.0);
	float win_raw = mix(aa_wx * aa_wy, avg_cov, moire_blend);

	float corner_mask = smoothstep(0.42, 0.48, min(abs(v_lpos.x), abs(v_lpos.z)));
	float top_parapet = smoothstep(0.45, 0.49, v_lpos.y);
	float gnd_floor = smoothstep(-0.37, -0.46, v_lpos.y);

	float win_mask = win_raw * (1.0 - corner_mask) * (1.0 - top_parapet) * (1.0 - is_roof);
	float w_rnd = hash21(vec2(by_idx + v_seed * 79.0, fl_idx * 1.43 + v_seed * 31.0));
	if (!b_glass && !b_apt && !b_ind && w_rnd < 0.24) {
		win_mask = 0.0;
	}
	if (b_ind && v_lpos.y < 0.12) {
		// Industrial warehouses: clerestory high strip windows + dark rolling loading-bay doors on ground!
		win_mask = 0.0;
	}
	// Recessed Middle-East arched stone window header hint on sandstone/historic facades
	if (b_stone && fy > 0.62) {
		float arch_dx = (fx - 0.5) / max(0.05, 0.5 - win_x0);
		float arch_dy = (fy - 0.62) / 0.14;
		if (arch_dx * arch_dx + arch_dy * arch_dy > 1.0) {
			win_mask *= 0.15;
		}
	}
	win_mask *= (1.0 - far_fade * 0.62);

	// Horizontal floor cornice, balcony slab shadows & industrial rust bands
	float ledge_sh = smoothstep(0.25, 0.14, fy) * step(0.06, fy) * (b_apt ? 0.44 : (b_stone ? 0.30 : (b_glass ? 0.16 : 0.18))) * (1.0 - far_fade * 0.72);
	float balcony_band = smoothstep(0.14, 0.07, fy) * (b_apt ? 0.18 : 0.0);

	vec3 wall_col = v_tint * clamp(tex_tint * 1.18, vec3(0.42), vec3(1.28)) * 0.66;
	// Ground-level wind-blown desert dust deposit & street weathering
	float sand_dust = smoothstep(0.06, -0.50, v_lpos.y) * 0.52;
	float upper_var = (hash21(floor(v_wpos.xz * 0.16)) - 0.5) * 0.08;
	vec3 arid_dust = vec3(0.57, 0.45, 0.30);
	wall_col = mix(wall_col, arid_dust, clamp(sand_dust + 0.12 + upper_var, 0.0, 0.66));
	wall_col = wall_col * (1.0 - ledge_sh * 1.45) + vec3(0.05, 0.042, 0.030) * balcony_band;

	// Industrial horizontal warehouse roll-up doors + trim stripe
	if (b_ind) {
		float trim_band = smoothstep(0.44, 0.41, v_lpos.y) * smoothstep(0.32, 0.35, v_lpos.y);
		vec3 stripe_c = (v_seed > 0.5) ? vec3(0.48, 0.18, 0.12) : vec3(0.14, 0.28, 0.42);
		wall_col = mix(wall_col, stripe_c, trim_band * 0.65 * (1.0 - is_roof));
		float bay_door = step(-0.48, v_lpos.y) * step(v_lpos.y, -0.20) * step(0.20, fract(hx / 11.0)) * step(fract(hx / 11.0), 0.72);
		wall_col = mix(wall_col, vec3(0.16, 0.15, 0.14), bay_door * 0.75 * (1.0 - corner_mask));
	} else {
		// Ground-floor shaded storefront / commercial arcade colonnade
		float arcade_gap = step(0.18, fx) * step(fx, 0.82);
		wall_col = mix(wall_col, wall_col * 0.30, gnd_floor * arcade_gap * 0.78 * (1.0 - corner_mask));
	}

	// Rich architectural window glass tints (cobalt-blue / emerald-teal / warm gold-bronze!)
	vec3 g_cobalt = vec3(0.018, 0.048, 0.095);
	vec3 g_teal   = vec3(0.016, 0.068, 0.074);
	vec3 g_bronze = vec3(0.072, 0.052, 0.026);
	vec3 glass_tint = (v_seed < 0.38) ? g_cobalt : ((v_seed < 0.74) ? g_teal : g_bronze);
	vec3 interior_hint = mix(vec3(0.02, 0.028, 0.035), vec3(0.22, 0.18, 0.12), smoothstep(0.70, 0.96, w_rnd));
	vec3 win_col = mix(glass_tint, interior_hint, b_glass ? 0.18 : 0.36);
	win_col *= (1.0 - smoothstep(win_y1 - 0.11, win_y1, fy) * 0.55);

	// Sun-baked concrete / corrugated roof with parapet wall rim
	vec2 roof_uv = v_wpos.xz * 0.065;
	vec3 r_tex = b_ind ? texture(corrugated_tex, roof_uv * 1.4).rgb : texture(concrete_tex, roof_uv).rgb;
	float r_lum = dot(r_tex, vec3(0.299, 0.587, 0.114));
	float roof_border = smoothstep(0.39, 0.46, max(abs(v_lpos.x), abs(v_lpos.z)));
	vec3 roof_col = mix(v_tint * 0.52 * (0.78 + r_lum * 0.42), v_tint * 0.92, roof_border * (b_ind ? 0.25 : 1.0));
	roof_col = mix(roof_col, vec3(0.58, 0.47, 0.32), b_ind ? 0.22 : 0.36);

	vec3 alb = mix(wall_col, win_col, win_mask);
	alb = mix(alb, roof_col, is_roof);

	// Distance specular AA so huge 180km skylines stay crisp with zero shimmer!
	float aa_r = clamp(length(fwidth(NORMAL)) * 0.22 + far_fade * 0.28, 0.0, 0.42);
	float wall_rgh = b_ind ? 0.54 : (b_stone ? 0.88 : 0.92);
	float win_rgh = b_glass ? 0.065 : 0.16;
	float rgh = mix(mix(wall_rgh, win_rgh, win_mask), b_ind ? 0.58 : 0.94, is_roof);
	float wall_met = b_ind ? 0.58 : 0.0;
	float met = mix(wall_met, b_glass ? 0.80 : 0.38, win_mask) * (1.0 - is_roof * (b_ind ? 0.25 : 1.0));

	ALBEDO = clamp(alb, vec3(0.008), vec3(0.92));
	METALLIC = met;
	ROUGHNESS = clamp(rgh + aa_r, 0.05, 0.97);
	SPECULAR = mix(b_ind ? 0.52 : 0.36, 0.98, win_mask * (1.0 - is_roof));
	CLEARCOAT = win_mask * (1.0 - is_roof) * (b_glass ? 0.92 : 0.45) * (1.0 - far_fade);
	CLEARCOAT_ROUGHNESS = 0.045 + far_fade * 0.22;
	NORMAL_MAP = m_nor;
	NORMAL_MAP_DEPTH = mix(b_stone ? 0.72 : (b_ind ? 0.64 : 0.48), 0.04, win_mask) * (1.0 - far_fade * 0.78) * (1.0 - is_roof * 0.45);
}
