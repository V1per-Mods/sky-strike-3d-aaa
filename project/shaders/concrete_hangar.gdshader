shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

// Dedicated weathered military structure shader (HAS arched concrete shelters,
// ATC control tower, fuel storage depots) with grime streaks & rain wetness!

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 base_tint : source_color = vec3(0.46, 0.48, 0.44);
uniform float base_metallic = 0.18;
uniform float base_roughness = 0.72;
uniform float weather_wetness = 0.0;
uniform float uv_freq = 0.08;

varying vec3 v_wpos;
varying vec3 v_wnorm;
varying vec3 v_lpos;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
	           mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	v_lpos = VERTEX;
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wnorm = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 wn = normalize(v_wnorm);
	// Triplanar-style seam-free UV mapping across arches, cylinders & walls
	vec2 uv = (abs(wn.y) > 0.65) ? v_wpos.xz * uv_freq : vec2((v_wpos.x + v_wpos.z) * uv_freq, v_wpos.y * uv_freq);
	vec3 tex_c = texture(albedo_tex, uv).rgb;
	vec3 tex_n = texture(normal_tex, uv).rgb;

	// Heavy arid desert dust accumulation rising from concrete base + sun-bleached sand-blasted patina!
	float streak = vnoise(vec2((v_wpos.x + v_wpos.z) * 0.22, v_wpos.y * 0.035));
	float drift_n = vnoise(vec2(v_wpos.x * 0.14, v_wpos.z * 0.14));
	float base_dirt = smoothstep(7.5, 0.0, max(0.0, v_lpos.y));
	float top_sand = smoothstep(0.25, 0.85, wn.y) * (0.28 + 0.24 * drift_n);
	vec3 sand_col = vec3(0.56, 0.45, 0.30);
	vec3 col = tex_c * base_tint * (0.86 + streak * 0.26);
	col = mix(col, sand_col * (0.84 + streak * 0.28), clamp(base_dirt * 0.62 + top_sand + 0.16, 0.0, 0.76));

	// Subtle horizontal corrugated/panel seam lines + authentic tiny rust drips & tie-hole grime!
	float rib = smoothstep(0.92, 1.0, abs(sin(uv.y * 18.0)));
	float rust_drip = smoothstep(0.64, 0.88, vnoise(vec2((v_wpos.x + v_wpos.z) * 0.68, v_wpos.y * 0.08))) * (0.28 + rib * 0.72);
	float rust_patch = smoothstep(0.74, 0.92, vnoise(v_wpos.xz * 0.28 + vec2(v_wpos.y * 0.22, -4.1)));
	float r_tot = clamp((rust_drip * 0.32 + rust_patch * 0.26) * (0.45 + base_metallic * 1.4), 0.0, 0.42);
	col *= (1.0 - rib * 0.14);
	col = mix(col, vec3(0.38, 0.18, 0.08), r_tot);

	// Dry matte sand roughness (keeps shelters looking genuinely dusty & drought-baked!)
	float wet_up = smoothstep(-0.1, 0.55, wn.y) * clamp(weather_wetness, 0.0, 1.0);
	col *= (1.0 - wet_up * 0.22 - weather_wetness * 0.08);
	float rgh = mix(max(base_roughness, 0.86), max(0.14, base_roughness * 0.36), wet_up);
	float aa_r = clamp(length(fwidth(NORMAL)) * 0.15, 0.0, 0.16);

	ALBEDO = clamp(col, vec3(0.03), vec3(0.92));
	METALLIC = base_metallic * (1.0 - clamp(base_dirt * 0.7 + top_sand, 0.0, 0.88));
	ROUGHNESS = clamp(rgh + aa_r, 0.12, 0.96);
	SPECULAR = mix(0.45, 0.85, wet_up);
	CLEARCOAT = wet_up * 0.72;
	CLEARCOAT_ROUGHNESS = 0.08;
	NORMAL_MAP = tex_n;
	NORMAL_MAP_DEPTH = 0.55 * (1.0 - wet_up * 0.4);
}
