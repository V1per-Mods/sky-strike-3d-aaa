shader_type canvas_item;

// ============================================================================
// SKY STRIKE 3D 2.0 — SCORCHING ARID DESERT DUST ATMOSPHERE SHADER (STEADY!)
// - ZERO full-screen UV warping so low-altitude ground, buildings, jet & sights
//   stay 100% razor-sharp steady (fixes low-altitude swimming/wobble bug!)
// - Layered translucent golden-ochre blowing sand sheets & silk-soft horizon veil
// - Broad soft diagonal sunlit dust glow (NO artificial radial pinwheel!)
// - Delicate organic wind-stretched airborne golden sand wisps
// - Shadow-preserving sun-baked Sinai/Iran color grade for crisp midday contrast
// ============================================================================

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float dust_intensity = 0.88;
uniform float shimmer_amount = 0.0;    // Kept at 0.0 (disabled screen warp to prevent low-alt swimming!)
uniform float speed_factor = 0.28;
uniform float sun_screen_x = 0.72;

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
	float v = vnoise(p) * 0.52;
	v += vnoise(p * 2.08 + vec2(7.3, -4.1)) * 0.27;
	v += vnoise(p * 4.25 - vec2(3.7, 9.2)) * 0.14;
	v += vnoise(p * 8.40 + vec2(1.9, 5.4)) * 0.07;
	return v;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float t = TIME;
	float di = clamp(dust_intensity, 0.0, 1.30);

	// 1. Razor-sharp unwarped scene read (100% steady on deck, cockpit & SAM optics!)
	vec3 col = texture(screen_tex, uv).rgb;
	float lum = dot(col, vec3(0.299, 0.587, 0.114));
	float shadow_guard = mix(0.24, 1.0, smoothstep(0.03, 0.44, lum));

	// 2. Domain-warped silky translucent wind-swept golden desert dust ribbons!
	float wind = t * (0.046 + speed_factor * 0.048);
	vec2 warp_p = vec2(fbm(vec2(uv.x * 2.1 - wind * 0.7, uv.y * 2.8)), fbm(vec2(uv.x * 2.4 - wind * 1.1 + 5.2, uv.y * 3.1)));
	float d_sheet1 = fbm(vec2(uv.x * 2.0 - wind, uv.y * 4.2) + warp_p * 0.55);
	float d_sheet2 = fbm(vec2(uv.x * 4.6 - wind * 1.9 + 2.7, uv.y * 9.5) + warp_p * 0.35);
	float dust_curl = smoothstep(0.36, 0.85, d_sheet1 * 0.58 + d_sheet2 * 0.42);
	// Soft horizon accumulation band + gentle drifting floor haze (clear center readability)
	float horizon_belt = exp(-pow((uv.y - 0.44) * 3.2, 2.0)) * 0.65;
	float low_sweep = smoothstep(0.22, 0.96, uv.y) * 0.72;
	float dust_mask = clamp(horizon_belt + low_sweep, 0.0, 1.0);
	vec3 dust_warm = mix(vec3(0.84, 0.65, 0.38), vec3(0.95, 0.80, 0.54), smoothstep(0.2, 0.8, d_sheet1));
	col = mix(col, dust_warm, dust_curl * dust_mask * 0.105 * di * shadow_guard);

	// 3. Broad organic sunlit golden dust scatter from sun side (ZERO pinwheel rays!)
	float side_w = exp(-pow((uv.x - sun_screen_x) * 1.08, 2.0) - pow(max(0.0, uv.y - 0.04) * 1.50, 2.0));
	float diag_c = (uv.x - sun_screen_x) * 0.80 + uv.y * 0.58;
	float soft_shaft = fbm(vec2(diag_c * 2.6 - t * 0.02, uv.y * 0.55));
	float sun_veil = side_w * (0.042 + 0.052 * smoothstep(0.26, 0.84, soft_shaft)) * (0.35 + 0.65 * di);
	col += vec3(1.0, 0.84, 0.52) * sun_veil * shadow_guard;

	// 4. Delicate fine wind-carried golden sand wisps glinting in hot sunlight
	float wisps = 0.0;
	for (int layer = 0; layer < 2; layer++) {
		float sc = (layer == 0) ? 44.0 : 76.0;
		float lspd = (layer == 0) ? (0.55 + speed_factor * 0.95) : (0.98 + speed_factor * 1.55);
		vec2 mv = uv * vec2(sc * 0.46, sc * 1.45) + vec2(-t * lspd, sin(t * 0.48 + uv.x * 5.0) * 0.18 + t * 0.06);
		vec2 id = floor(mv);
		vec2 f = fract(mv) - 0.5;
		float rnd = hash21(id + float(layer) * 53.7);
		if (rnd > 0.85) {
			vec2 off = vec2(hash21(id * 1.9) - 0.5, hash21(id * 2.7 + 4.1) - 0.5) * 0.52;
			vec2 dv = f - off;
			dv.x *= 0.18 / (1.0 + speed_factor * 1.25);
			dv.y *= 1.85;
			float r = mix(0.026, 0.054, hash21(id + 9.2));
			float glint = 0.35 + 0.65 * sin(t * 3.8 + rnd * 44.0);
			wisps += pow(smoothstep(r, 0.0, length(dv)), 1.75) * glint * (layer == 0 ? 0.12 : 0.075);
		}
	}
	col += vec3(0.96, 0.80, 0.52) * wisps * di * smoothstep(0.10, 0.45, uv.y) * shadow_guard;

	// 5. Crisp parched Kodak/Sinai dry-desert grade (warm sun highlights + deep crisp shadows!)
	vec3 warm_grade = col * vec3(1.055, 1.00, 0.905);
	vec3 crisp = clamp((warm_grade - 0.022) * 1.045 + 0.012, vec3(0.0), vec3(2.0));
	col = mix(col, crisp, 0.48 * clamp(0.42 + di * 0.58, 0.0, 1.0));

	// 6. Subtle dusty amber perimeter vignette + whisper of dry analog grain
	float edge_d = length((uv - 0.5) * vec2(1.18, 1.08));
	float vig = smoothstep(0.56, 0.99, edge_d);
	col = mix(col, col * vec3(0.85, 0.78, 0.68), vig * 0.22 * di);
	float grain = (hash21(uv * 1152.0 + fract(t * 17.3)) - 0.5) * 0.009 * di;
	col += vec3(grain);

	COLOR = vec4(clamp(col, vec3(0.0), vec3(1.8)), 1.0);
}
