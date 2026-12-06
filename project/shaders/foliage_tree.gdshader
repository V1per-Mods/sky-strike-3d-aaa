shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_burley, specular_schlick_ggx;

// ============================================================================
// SKY STRIKE 3D 2.0 — DETAILED WIND-SWAYING 4K FOLIAGE SHADER
// - Real alpha-scissor botanical pine needles & veined oak/birch leaves
// - Dual-frequency vertex wind sway (intensifies naturally in Storm!)
// - Subsurface sunlit translucency (BACKLIGHT) + wet rain-beaded leaf sheen!
// ============================================================================

uniform sampler2D leaf_tex : source_color, filter_linear_mipmap_anisotropic;
uniform float wind_strength = 0.28;
uniform float weather_wetness = 0.0;
uniform float alpha_cutoff = 0.36;

varying vec3 v_col;
varying float v_height_f;

void vertex() {
	v_col = COLOR.rgb;
	vec3 inst_pos = MODEL_MATRIX[3].xyz;
	float h_f = clamp((VERTEX.y - 2.0) / 14.0, 0.0, 1.0);
	v_height_f = h_f;

	// Organic tree-level sway + fine leaf-tip flutter
	float phase = inst_pos.x * 0.09 + inst_pos.z * 0.07;
	float sway = sin(TIME * 1.45 + phase) * 0.65 + sin(TIME * 2.75 + phase * 1.9 + VERTEX.y * 0.4) * 0.35;
	float flutter = sin(TIME * 5.2 + VERTEX.x * 2.1 + VERTEX.z * 2.4 + phase) * 0.14;
	float amp = wind_strength * (h_f * h_f);
	VERTEX.x += (sway + flutter) * amp;
	VERTEX.z += (sway * 0.55 - flutter * 0.7) * amp;

	// Lift crown normals softly outward/upward for plush natural volumetric tree lighting!
	vec3 crown_n = normalize(vec3(VERTEX.x * 0.65, max(0.35, (VERTEX.y - 5.0) * 0.55), VERTEX.z * 0.65));
	NORMAL = normalize(mix(NORMAL, crown_n, 0.68));
}

void fragment() {
	vec4 tex = texture(leaf_tex, UV);
	if (tex.a < alpha_cutoff) {
		discard;
	}
	// Soft inner-crown AO darkening vs bright sunlit outer tips
	float ao = mix(0.58, 1.12, clamp(v_height_f * 0.75 + (1.0 - UV.y) * 0.35, 0.0, 1.0));
	vec3 col = tex.rgb * v_col * ao;
	float wet = clamp(weather_wetness, 0.0, 1.0);
	col *= (1.0 - wet * 0.18);

	ALBEDO = clamp(col, vec3(0.02), vec3(0.88));
	METALLIC = 0.0;
	ROUGHNESS = mix(0.68, 0.24, wet);
	SPECULAR = mix(0.36, 0.78, wet);
	CLEARCOAT = wet * 0.55;
	CLEARCOAT_ROUGHNESS = 0.12;
	// Subsurface warm sunlit leaf scattering (makes backlit forests glow organically!)
	BACKLIGHT = col * mix(0.46, 0.18, wet);
}
