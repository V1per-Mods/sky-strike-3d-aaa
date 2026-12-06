shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

// ============================================================================
// SKY STRIKE 3D 3.0 — REAL WARSHIP PBR HULL & DECK SHADER
// Combines official FlightGear native UV diffuse textures with triplanar
// Poly Haven CC0 photographic marine steel, painted hull plates & salt-rust
// normal/roughness maps, oxide-red boot-top, wet sea-spray zone, authentic
// RU (slate-blue hull + red-oxide deck) vs US/UA (haze-grey + charcoal deck)
// fleet schemes, and progressive combat scorch/ember damage!
// ============================================================================

uniform sampler2D native_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D steel_diff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D steel_nor  : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D steel_rgh  : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D hull_diff  : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D hull_nor   : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rust_diff  : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rust_nor   : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform float has_native_tex = 1.0;
uniform float faction_id = 0.0;      // 0.0 = RU Black Sea/Baltic, 1.0 = US/UA Coalition
uniform float damage_frac = 0.0;     // 0.0 = pristine, 1.0 = burning/sinking
uniform float ship_len = 140.0;
uniform float mast_h = 26.0;

varying vec3 v_lpos;
varying vec3 v_lnorm;
varying vec3 v_wpos;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void vertex() {
	v_lpos = VERTEX;
	v_lnorm = normalize(NORMAL);
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 an = abs(normalize(v_lnorm));
	vec3 tw = pow(an + vec3(0.001), vec3(4.0));
	tw /= max(0.0001, tw.x + tw.y + tw.z);

	// World-invariant local triplanar UVs (in meters -> crisp welded plate scale!)
	vec2 uv_x = v_lpos.zy * 0.14;
	vec2 uv_y = v_lpos.xz * 0.12;
	vec2 uv_z = v_lpos.xy * 0.14;

	vec3 s_alb = texture(steel_diff, uv_x).rgb * tw.x + texture(steel_diff, uv_y).rgb * tw.y + texture(steel_diff, uv_z).rgb * tw.z;
	vec3 h_alb = texture(hull_diff,  uv_x * 0.72).rgb * tw.x + texture(hull_diff,  uv_y * 0.72).rgb * tw.y + texture(hull_diff,  uv_z * 0.72).rgb * tw.z;
	vec3 r_alb = texture(rust_diff,  uv_x * 0.85).rgb * tw.x + texture(rust_diff,  uv_y * 0.85).rgb * tw.y + texture(rust_diff,  uv_z * 0.85).rgb * tw.z;
	float s_rgh = texture(steel_rgh, uv_x).r * tw.x + texture(steel_rgh, uv_y).r * tw.y + texture(steel_rgh, uv_z).r * tw.z;

	vec3 s_nor = texture(steel_nor, uv_x).rgb * tw.x + texture(steel_nor, uv_y).rgb * tw.y + texture(steel_nor, uv_z).rgb * tw.z;
	vec3 h_nor = texture(hull_nor,  uv_x * 0.72).rgb * tw.x + texture(hull_nor,  uv_y * 0.72).rgb * tw.y + texture(hull_nor,  uv_z * 0.72).rgb * tw.z;
	vec3 r_nor = texture(rust_nor,  uv_x * 0.85).rgb * tw.x + texture(rust_nor,  uv_y * 0.85).rgb * tw.y + texture(rust_nor,  uv_z * 0.85).rgb * tw.z;

	float y = v_lpos.y;
	float upness = clamp(v_lnorm.y, 0.0, 1.0);
	float deck_m = smoothstep(0.62, 0.86, upness) * smoothstep(2.0, 4.2, y);
	float super_m = smoothstep(7.2, 12.5, y);

	// Faction-authentic naval fleet paint palettes
	vec3 hull_paint;
	vec3 super_paint;
	vec3 deck_paint;
	if (faction_id < 0.5) {
		// RU Fleet: dark slate-blue maritime steel + iconic Russian red-oxide anti-slip deck!
		hull_paint  = vec3(0.24, 0.28, 0.33);
		super_paint = vec3(0.31, 0.35, 0.40);
		deck_paint  = vec3(0.36, 0.16, 0.12);
	} else {
		// US / UA Coalition Fleet: crisp FS 26270 Haze-Grey steel + dark charcoal anti-slip deck!
		hull_paint  = vec3(0.38, 0.41, 0.44);
		super_paint = vec3(0.46, 0.49, 0.52);
		deck_paint  = vec3(0.16, 0.17, 0.19);
	}

	// Modulate base paint with real photographic Poly Haven steel plate grain
	float steel_lum = dot(s_alb, vec3(0.299, 0.587, 0.114));
	float hull_lum  = dot(h_alb, vec3(0.299, 0.587, 0.114));
	float plate_var = clamp(0.84 + (hull_lum - 0.38) * 0.42 + (steel_lum - 0.40) * 0.30, 0.68, 1.18);

	vec3 base_col = mix(hull_paint, super_paint, super_m) * plate_var;
	base_col = mix(base_col, deck_paint * (0.86 + (steel_lum - 0.38) * 0.45), deck_m);

	// Blend real native FlightGear UV ship markings/windows/helipad lines!
	if (has_native_tex > 0.5) {
		vec3 ntex = texture(native_tex, UV).rgb;
		float nl = dot(ntex, vec3(0.299, 0.587, 0.114));
		// Keep crisp native details (bridge windows, helipad rings, hatches, hull numbers) harmonized with faction scheme!
		vec3 tinted_nt = mix(ntex * 0.92, base_col * clamp(0.65 + nl * 0.90, 0.38, 1.38), (faction_id < 0.5) ? 0.56 : 0.32);
		base_col = mix(base_col, tinted_nt, 0.64);
		// Re-accent Russian red-oxide weather decks over grey native textures
		if (faction_id < 0.5 && deck_m > 0.3 && nl > 0.14 && nl < 0.72) {
			base_col = mix(base_col, deck_paint * clamp(0.75 + nl * 0.65, 0.55, 1.25), deck_m * 0.62);
		}
	}

	// Crisp helipad white/yellow landing ring markings on flat stern flight deck!
	float stern_t = smoothstep(ship_len * 0.18, ship_len * 0.28, v_lpos.z) * (1.0 - smoothstep(ship_len * 0.44, ship_len * 0.49, v_lpos.z));
	if (deck_m > 0.6 && stern_t > 0.1 && y > 3.2 && y < 11.5) {
		vec2 hp = vec2(v_lpos.x, v_lpos.z - ship_len * 0.35);
		float hr = length(hp);
		float ring = smoothstep(0.45, 0.12, abs(hr - 4.8));
		float h_bar = step(abs(hp.x), 1.9) * step(abs(hp.y), 0.25) + step(abs(abs(hp.x) - 1.65), 0.25) * step(abs(hp.y), 2.2);
		float mark = clamp(max(ring, clamp(h_bar, 0.0, 1.0)), 0.0, 1.0) * deck_m * stern_t;
		vec3 m_col = (faction_id < 0.5) ? vec3(0.92, 0.88, 0.76) : vec3(0.94, 0.80, 0.24);
		base_col = mix(base_col, m_col, mark * 0.72);
	}

	// Subtle faction identification stripe along upper bridge superstructure (high readability!)
	float id_band = smoothstep(10.8, 11.2, y) * (1.0 - smoothstep(12.2, 12.6, y)) * (1.0 - deck_m) * step(abs(v_lpos.z + ship_len * 0.08), ship_len * 0.06);
	if (id_band > 0.05) {
		if (faction_id > 0.5) {
			vec3 ua_col = (y > 11.7) ? vec3(0.08, 0.38, 0.82) : vec3(0.95, 0.80, 0.14);
			base_col = mix(base_col, ua_col, id_band * 0.58);
		} else {
			base_col = mix(base_col, vec3(0.68, 0.14, 0.12), id_band * 0.42);
		}
	}

	// Welded steel waterline boot-top: anti-fouling oxide-red keel + black boot stripe!
	float below_wl = 1.0 - smoothstep(-0.2, 0.75, y);
	float boot_blk = smoothstep(0.35, 0.65, y) * (1.0 - smoothstep(1.15, 1.50, y)) * (1.0 - deck_m);
	base_col = mix(base_col, vec3(0.34, 0.08, 0.06) * (0.85 + 0.30 * steel_lum), below_wl);
	base_col = mix(base_col, vec3(0.06, 0.065, 0.075), boot_blk * 0.90);

	// Vertical ocean salt-rust streaks near scuppers & waterline using real Poly Haven rusty_metal_02!
	float streak_n = sin(v_lpos.z * 0.37) * cos(v_lpos.z * 0.91 + 1.3) * 0.5 + 0.5;
	float rust_band = (1.0 - smoothstep(0.6, 5.2, y)) * smoothstep(0.38, 0.82, streak_n) * (1.0 - deck_m) * 0.42;
	base_col = mix(base_col, r_alb * vec3(0.75, 0.52, 0.36), rust_band);

	// Crisp subtle riveted horizontal hull plate seams
	float seam_y = smoothstep(0.06, 0.0, abs(fract(y * 0.42) - 0.5));
	float seam_z = smoothstep(0.03, 0.0, abs(fract(v_lpos.z * 0.14) - 0.5));
	float seam = max(seam_y, seam_z * 0.6) * (1.0 - smoothstep(180.0, 950.0, length(CAMERA_POSITION_WORLD - v_wpos)));
	base_col *= (1.0 - seam * 0.12);

	// Wet wave-spray sheen along lower hull
	float wet_hull = (1.0 - smoothstep(0.4, 2.8, y)) * (1.0 - deck_m);
	base_col *= mix(1.0, 0.76, wet_hull * 0.55);

	// Progressive combat scorch / blast marks + glowing orange fire cracks when damaged!
	vec3 emis = vec3(0.0);
	if (damage_frac > 0.02) {
		float dn = sin(v_lpos.z * 0.22 + 0.8) * cos(v_lpos.y * 0.35 - v_lpos.x * 0.28) * 0.5 + 0.5;
		float burn = smoothstep(1.0 - damage_frac * 1.15, 1.0 - damage_frac * 0.35, dn + (1.0 - smoothstep(0.0, ship_len * 0.35, abs(v_lpos.z))) * 0.35);
		base_col = mix(base_col, vec3(0.045, 0.04, 0.038), burn * clamp(damage_frac * 1.1, 0.0, 0.88));
		float ember = smoothstep(0.72, 0.96, burn * damage_frac) * (0.72 + 0.28 * sin(TIME * 6.5 + v_lpos.z * 0.5));
		emis = vec3(1.0, 0.38, 0.08) * ember * 4.5;
	}

	// Bridge navigation amber/cyan subtle glow high on superstructure
	float rgh = mix(clamp(0.36 + s_rgh * 0.36, 0.24, 0.82), 0.78, deck_m * 0.75);
	rgh = mix(rgh, 0.14, wet_hull * 0.82);
	rgh = mix(rgh, 0.88, rust_band + damage_frac * 0.35);

	vec3 n_mix = normalize(mix(mix(h_nor, s_nor, deck_m), r_nor, rust_band));
	ALBEDO = base_col;
	METALLIC = mix(0.36, 0.12, clamp(deck_m * 0.7 + rust_band + damage_frac * 0.6, 0.0, 1.0));
	ROUGHNESS = clamp(rgh, 0.10, 0.94);
	SPECULAR = mix(0.68, 0.92, wet_hull);
	NORMAL_MAP = n_mix;
	NORMAL_MAP_DEPTH = mix(0.55, 0.85, rust_band);
	EMISSION = emis;
}
