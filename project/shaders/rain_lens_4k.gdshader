shader_type canvas_item;

// ============================================================================
// SKY STRIKE 3D 2.0 — INFINITE-RESOLUTION 4K OPTICAL RAINDROP LENS SHADER
// - Analytical sub-pixel spherical water droplets & sliding gravity streaks
//   (razor-sharp at 1080p, 1440p, 4K, and 8K — ZERO pixelation!)
// - Real inverted optical background refraction via hint_screen_texture
// - Crisp sky specular rim highlight + lower internal-reflection caustic +
//   micro trailing droplets left behind every sliding drop!
// - Responds live to aircraft airspeed & storm lightning flashes!
// ============================================================================

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float rain_intensity : hint_range(0.0, 1.0) = 0.0;
uniform float speed_factor : hint_range(0.0, 2.5) = 0.2;
uniform float lightning_flash : hint_range(0.0, 1.5) = 0.0;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

// Returns vec3(normal.x, normal.y, droplet_mask) for sliding teardrops + micro trail beads
vec3 drop_layer(vec2 uv, float t, vec2 grid) {
	vec2 st = uv * grid;
	vec2 id = floor(st);
	float rnd = hash12(id);
	// Stagger column speeds & vertical phase organically
	st.y += t * (0.28 + rnd * 0.22);
	id = floor(st);
	vec2 f = fract(st) - 0.5;
	vec2 h = hash22(id + vec2(17.3, 41.7));

	// Skip ~35% of cells so drops feel organic, never tiled
	if (h.x < 0.34) {
		return vec3(0.0);
	}

	// Gentle wavy horizontal meander as drop slides down glass
	float wiggle = sin(uv.y * 28.0 + h.y * 12.0 + sin(uv.y * 65.0) * 0.6) * 0.22;
	float drop_x = (h.x - 0.5) * 0.58 + wiggle * (0.45 - abs(h.x - 0.5));
	// Pause-and-slide realistic surface tension stick-slip motion!
	float slide_t = fract(t * 0.35 + h.y);
	float drop_y = -sin(slide_t * 6.2831 + sin(slide_t * 6.2831) * 0.55) * 0.36;

	// Aspect-corrected main teardrop SDF
	vec2 aspect = vec2(grid.y / grid.x, 1.0);
	vec2 dp = (f - vec2(drop_x, drop_y)) * aspect;
	float pinch = 1.0 + clamp(-dp.y * 3.8, -0.25, 0.55); // teardrop tapered tail
	dp.x *= pinch;
	float r_main = mix(0.095, 0.165, h.y);
	float d_main = length(dp);
	float m_main = smoothstep(r_main, r_main * 0.58, d_main);
	vec2 n_main = (dp / max(r_main, 0.001)) * m_main;

	// Tiny spherical micro-droplets clinging along the wet trail above the main drop
	vec2 tp = f;
	tp.x = (tp.x - drop_x) * aspect.x;
	float trail_cell_y = (fract(uv.y * grid.y * 7.5) - 0.5) / 7.5;
	float above = smoothstep(drop_y, drop_y + 0.04, f.y) * smoothstep(0.49, drop_y + 0.05, f.y);
	vec2 mp = vec2(tp.x, trail_cell_y);
	float r_trail = 0.042 * (0.5 + 0.5 * hash12(id * 3.1 + floor(uv.y * grid.y * 7.5)));
	float d_trail = length(mp);
	float m_trail = smoothstep(r_trail, r_trail * 0.35, d_trail) * above;
	vec2 n_trail = (mp / max(r_trail, 0.001)) * m_trail * 0.72;

	return vec3(n_main + n_trail, max(m_main, m_trail));
}

// Fine static mist micro-beads sparkling on outer glass edges
vec3 static_drops(vec2 uv, float t, float scale) {
	vec2 st = uv * scale;
	vec2 id = floor(st);
	vec2 f = fract(st) - 0.5;
	vec2 h = hash22(id + 91.3);
	if (h.x < 0.58) return vec3(0.0);
	float life = fract(t * 0.08 + h.y);
	float fade = smoothstep(0.0, 0.15, life) * smoothstep(1.0, 0.65, life);
	vec2 p = f - (h - 0.5) * 0.62;
	float r = mix(0.055, 0.135, fract(h.x * 13.7)) * fade;
	float d = length(p);
	float m = smoothstep(r, r * 0.42, d);
	return vec3((p / max(r, 0.001)) * m * 0.65, m);
}

void fragment() {
	if (rain_intensity <= 0.005) {
		discard;
	}
	vec2 uv = SCREEN_UV;
	vec2 px = 1.0 / max(SCREEN_PIXEL_SIZE, vec2(0.0001));
	float asp = px.x / max(px.y, 1.0);
	vec2 auv = vec2((uv.x - 0.5) * asp, uv.y - 0.5);

	// Keep the very center crosshair cleaner during combat while drenching canopy edges realistically!
	float edge_weight = mix(0.42, 1.0, smoothstep(0.16, 0.68, length(auv)));
	float t = TIME * (1.0 + speed_factor * 1.45);

	// 3 optical droplet layers (large hero beads + medium runners + 4K fine static mist!)
	vec3 l1 = drop_layer(auv, t * 0.92, vec2(9.5, 4.2));
	vec3 l2 = drop_layer(auv + vec2(0.37, 0.19), t * 1.25, vec2(17.0, 7.6));
	vec3 l3 = static_drops(auv + vec2(-0.21, 0.44), TIME, 34.0);

	vec2 nrm = (l1.xy * 1.15 + l2.xy * 0.85 + l3.xy * 0.55) * rain_intensity * edge_weight;
	float mask = clamp(max(l1.z, max(l2.z * 0.85, l3.z * 0.65)) * rain_intensity * edge_weight, 0.0, 1.0);

	if (mask < 0.004) {
		discard;
	}

	// True spherical inverted refraction sampling the crisp scene behind the drop
	vec2 refr_uv = clamp(uv - nrm * 0.036, vec2(0.002), vec2(0.998));
	vec3 refr_col = textureLod(screen_tex, refr_uv, 0.0).rgb;

	// Subtle cool upper-sky specular glint + lower bright caustic crescent + dark Fresnel rim
	vec3 drop_n = normalize(vec3(nrm.x, nrm.y, sqrt(max(0.05, 1.0 - dot(nrm, nrm)))));
	float spec_top = pow(max(dot(drop_n, normalize(vec3(-0.32, -0.68, 0.66))), 0.0), 28.0);
	float caustic_bot = pow(max(dot(drop_n, normalize(vec3(0.18, 0.78, 0.58))), 0.0), 6.0) * 0.32;
	float rim_dark = smoothstep(0.45, 0.96, length(nrm)) * 0.24;

	vec3 glint_col = vec3(0.84, 0.91, 1.0) * (0.78 + lightning_flash * 1.1);
	vec3 final_col = refr_col * (1.0 - rim_dark) + refr_col * caustic_bot + glint_col * (spec_top * 0.95);

	COLOR = vec4(final_col, clamp(mask * 0.92, 0.0, 0.94));
}
