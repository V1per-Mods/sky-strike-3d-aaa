shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// ============================================================================
// SKY STRIKE 3D 2.0 — WAR THUNDER 4K PBR RUNWAY / TAXIWAY / APRON SHADER
// - Combines 4K scanned asphalt PBR maps + road_wear_4k (tar cracks, puddles, grit)
// - Dual-scale anti-tiling + runway rubber touchdown skid zones + concrete joints
// - Realistic Storm rain puddles with ANIMATED CONCENTRIC RAINDROP RIPPLES!
// - Energy-conserving unified reflections + screen-space roughness anti-aliasing!
// ============================================================================

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wear_tex : filter_linear_mipmap_anisotropic, repeat_enable; // R=cracks, G=puddle/oil, B=grit

uniform vec3 base_tint : source_color = vec3(0.38, 0.40, 0.44);
uniform float is_runway = 1.0;     // 1.0 = tire skid touchdown zones & center wear
uniform float is_concrete = 0.0;   // 1.0 = poured concrete apron slab expansion joints
uniform float weather_wetness = 0.0; // 0=dry, 0.65..0.85=storm rain + puddles + ripples
uniform float quality_level = 1.0;   // 0=ULQ, 1=High/Movie
uniform float uv_scale_m = 0.045;    // world meters -> 4K tile frequency

varying vec3 v_wpos;
varying vec3 v_lpos;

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

// Crisp animated concentric raindrop splash rings on puddles (4K sharp!)
vec2 rain_ripples(vec2 wp, float t) {
	vec2 total = vec2(0.0);
	for (int layer = 0; layer < 2; layer++) {
		float sc = (layer == 0) ? 0.58 : 0.92;
		vec2 gv = wp * sc + vec2(float(layer) * 17.3, -float(layer) * 9.1);
		vec2 id = floor(gv);
		vec2 f = fract(gv) - 0.5;
		float rnd = hash21(id + float(layer) * 41.0);
		float phase = fract(t * (1.15 + rnd * 0.55) + rnd * 6.28);
		vec2 ctr = vec2(hash21(id * 1.7) - 0.5, hash21(id * 2.3 + 5.1) - 0.5) * 0.45;
		vec2 d = f - ctr;
		float dist = length(d);
		float ring_r = phase * 0.44;
		float ring = sin((dist - ring_r) * 46.0) * exp(-abs(dist - ring_r) * 18.0) * (1.0 - phase) * smoothstep(0.0, 0.08, phase);
		total += normalize(d + vec2(0.0001)) * ring * (layer == 0 ? 1.0 : 0.65);
	}
	return total;
}

void vertex() {
	v_lpos = VERTEX;
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 wp = v_wpos.xz;
	float cam_d = length(CAMERA_POSITION_WORLD - v_wpos);
	float far_fade = smoothstep(120.0, 1400.0, cam_d);

	// Dual-scale rotated UV sampling eliminates all visible texture repetition from altitude!
	vec2 uv_a = wp * uv_scale_m;
	vec2 uv_b = mat2(vec2(0.80, -0.60), vec2(0.60, 0.80)) * (wp * uv_scale_m * 0.27);

	vec3 alb_a = texture(albedo_tex, uv_a).rgb;
	vec3 alb_b = texture(albedo_tex, uv_b).rgb;
	vec3 alb = mix(alb_a, alb_b, 0.35 + far_fade * 0.35) * base_tint;

	vec3 nor_a = texture(normal_tex, uv_a).rgb;
	vec3 nor_b = texture(normal_tex, uv_b).rgb;
	vec3 nmap = mix(nor_a, nor_b, 0.35 + far_fade * 0.35);

	float rgh_a = texture(rough_tex, uv_a).r;
	float rgh_b = texture(rough_tex, uv_b).r;
	float rgh_t = mix(rgh_a, rgh_b, 0.42);

	// Sample our custom 4K road-wear map (R=tar cracks, G=puddle basin/oil, B=micro grit)
	vec3 wear_near = texture(wear_tex, wp * 0.019).rgb;
	vec3 wear_macro = texture(wear_tex, wp * 0.0042 + vec2(0.37, 0.19)).rgb;
	float cracks = smoothstep(0.36, 0.78, wear_near.r) * (1.0 - far_fade * 0.65);
	float basin = wear_macro.g * 0.62 + wear_near.g * 0.38;
	float grit = wear_near.b;

	// Macro tonal variation across weathered pavement
	alb *= (0.84 + basin * 0.30 + (grit - 0.5) * 0.10);

	// Tar-sealed hairline repair cracks (physically dark linear-space bitumen seams!)
	alb *= mix(1.0, 0.24, cracks);

	float base_rgh = mix(0.66, 0.91, rgh_t);
	base_rgh = mix(base_rgh, 0.64, cracks * 0.75);

	// Concrete poured-slab expansion joints for taxiways & aircraft parking aprons
	float joint_m = 0.0;
	if (is_concrete > 0.5) {
		vec2 slab = abs(fract(wp / 9.5) - 0.5);
		joint_m = max(smoothstep(0.018, 0.003, 0.5 - slab.x), smoothstep(0.018, 0.003, 0.5 - slab.y));
		float slab_var = (hash21(floor(wp / 9.5)) - 0.5) * 0.11;
		alb = (alb + vec3(slab_var)) * (1.0 - joint_m * 0.52);
		base_rgh = mix(base_rgh, 0.68, joint_m * 0.6);
	}

	// Realistic aircraft rubber tire-skid touchdown zones & twin wheel tracks on runways!
	float rubber_m = 0.0;
	if (is_runway > 0.5) {
		float abs_z = abs(v_lpos.z);
		float abs_x = abs(v_lpos.x);
		float td_z = smoothstep(420.0, 680.0, abs_z) * smoothstep(1090.0, 860.0, abs_z);
		float streak_n = sin(v_lpos.x * 1.45) * 0.5 + 0.5;
		float track_x = exp(-pow((abs_x - 5.2) / 5.5, 2.0)) + exp(-pow((abs_x - 14.5) / 6.5, 2.0)) * 0.55;
		float center_oil = exp(-pow(abs_x / 3.8, 2.0)) * 0.32 * (0.6 + 0.4 * wear_macro.g);
		rubber_m = clamp(td_z * track_x * (0.45 + 0.55 * streak_n) * 0.85 + center_oil * (1.0 - td_z * 0.3), 0.0, 0.88);
		alb *= mix(1.0, 0.28, rubber_m);
		base_rgh = mix(base_rgh, 0.42, rubber_m * 0.65);
		// Wind-blown golden desert sand drifting across sun-baked runway edges & cracks!
		float edge_dirt = smoothstep(30.0, 56.5, abs_x) * (0.62 + 0.38 * wear_macro.g);
		alb = mix(alb, vec3(0.46, 0.35, 0.21), edge_dirt * 0.68);
	}
	// Fine arid desert dust & broad wind-blown sand drifts across tarmac, apron & shoulders (keeps bitumen cracks dark!)
	float drift_a = vnoise(wp * 0.042 + vec2(3.1, -1.7));
	float drift_b = vnoise(wp * 0.115 + vec2(drift_a * 2.2, 0.9));
	float sand_film = smoothstep(0.32, 0.84, drift_a * 0.62 + drift_b * 0.24 + wear_macro.g * 0.14);
	float dust_amt = (is_concrete > 0.5 ? 0.40 : 0.30) * sand_film + 0.08;
	alb = mix(alb, vec3(0.49, 0.38, 0.24), clamp(dust_amt, 0.0, 0.54));
	base_rgh = mix(base_rgh, 0.94, clamp(dust_amt * 1.25, 0.0, 0.72));

	// =========================================================================
	// REALISTIC STORM RAIN PUDDLES + ANIMATED 4K RAINDROP RIPPLES
	// =========================================================================
	float wet = clamp(weather_wetness, 0.0, 1.0) * step(0.1, quality_level);
	float puddle = smoothstep(0.46 - wet * 0.16, 0.64 - wet * 0.14, basin + rubber_m * 0.08) * smoothstep(0.08, 0.45, wet);
	// Wet asphalt physically darkens due to total internal reflection in porous stone!
	alb *= (1.0 - wet * 0.36 - puddle * 0.14);

	float dry_sheen = (quality_level > 0.5) ? 0.05 : 0.0;
	float rgh = mix(base_rgh, base_rgh * 0.46, wet);
	rgh = mix(rgh, 0.032, puddle);

	float n_depth = mix(0.68, 0.28, far_fade) * (1.0 - wet * 0.38) * (1.0 - puddle * 0.96);

	// Animated concentric raindrop splash rings strictly inside wet puddles near camera!
	if (puddle > 0.08 && cam_d < 95.0 && quality_level > 0.5) {
		float rip_fade = (1.0 - smoothstep(28.0, 95.0, cam_d)) * puddle;
		vec2 rip = rain_ripples(wp, TIME) * rip_fade * 0.22;
		nmap = normalize(vec3(nmap.xy * (1.0 - puddle) + vec2(0.5) * puddle + rip, 1.0));
		n_depth = max(n_depth, rip_fade * 0.75);
	}

	// Specular anti-aliasing eliminates distant glittering pixel noise
	float aa_r = clamp(length(fwidth(NORMAL)) * 0.18 + far_fade * 0.06 * (1.0 - puddle * 0.7), 0.0, 0.18);

	ALBEDO = clamp(alb, vec3(0.004), vec3(0.92));
	METALLIC = 0.0;
	ROUGHNESS = clamp(rgh + aa_r, 0.028, 0.96);
	SPECULAR = mix(0.46, 0.96, max(wet * 0.65, puddle));
	CLEARCOAT = clamp(dry_sheen + wet * 0.42 + puddle * 0.58, 0.0, 0.96);
	CLEARCOAT_ROUGHNESS = clamp(mix(0.28, 0.032, max(wet * 0.5, puddle)) + aa_r * 0.4, 0.025, 0.38);
	NORMAL_MAP = nmap;
	NORMAL_MAP_DEPTH = n_depth;
}
