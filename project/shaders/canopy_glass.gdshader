shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, specular_schlick_ggx;

// Optical fighter bubble canopy glass:
// - Pure dielectric glass (METALLIC = 0.04) so HDRI sky & sun reflections stay razor-sharp & untinted!
// - Physical Schlick Fresnel (F0 = 0.06): crystal-clear pilot/HUD view head-on, vivid mirror reflection at grazing angles!
// - Subtle thin-film anti-radar ITO coating sheen (authentic gold-amber stealth iridescence on F-22/F-35/Su-57)!

uniform vec3 canopy_col : source_color = vec3(0.16, 0.28, 0.38);
uniform float canopy_z0 = -6.3;
uniform float canopy_z1 = -2.0;
uniform float canopy_x = 1.0;
uniform float canopy_y = 0.32;
uniform float canopy_z_front_y_drop = 0.0;
uniform float has_bow_arch = 1.0;

varying vec3 v_lpos;
varying vec3 v_lnorm;

void vertex() {
	v_lpos = VERTEX;
	v_lnorm = normalize(NORMAL);
}

void fragment() {
	vec3 lp = v_lpos;
	float sill_y = canopy_y - canopy_z_front_y_drop * smoothstep(canopy_z0 + 0.72, canopy_z0, lp.z);

	float c_zf = smoothstep(canopy_z0 - 0.08, canopy_z0 + 0.14, lp.z);
	float c_zr = smoothstep(canopy_z1 + 0.08, canopy_z1 - 0.16, lp.z);
	float c_x  = smoothstep(canopy_x + 0.04, canopy_x * 0.78, abs(lp.x));
	float c_y  = smoothstep(sill_y - 0.03, sill_y + 0.08, lp.y);
	float canopy_m = c_zf * c_zr * c_x * c_y;

	float glass_f = smoothstep(0.32, 0.56, canopy_m);
	float z_arch = mix(canopy_z0, canopy_z1, 0.36);
	float bow_mid = has_bow_arch * smoothstep(0.068, 0.022, abs(lp.z - z_arch));
	float bow_rim = smoothstep(0.54, 0.34, canopy_m);
	float frame_m = max(bow_mid, bow_rim) * smoothstep(0.24, 0.44, canopy_m);

	// Generous overlap past hull discard (0.50 / 0.42) so glass seats flush against metal bezel with ZERO edge gaps!
	if (glass_f < 0.30 || frame_m > 0.62) {
		discard;
	}

	vec3 n_view = normalize(NORMAL);
	vec3 v_view = normalize(VIEW);
	float ndv = clamp(dot(n_view, v_view), 0.0, 1.0);
	// Physical Schlick Fresnel (no milky washout head-on!)
	float fresnel = 0.06 + 0.94 * pow(1.0 - ndv, 4.2);

	// Detect gold/amber ITO stealth radar-reflective coating vs cool fighter polycarbonate tint
	float is_gold = smoothstep(0.0, 0.14, canopy_col.r - canopy_col.b);
	vec3 ito_cool = mix(vec3(0.10, 0.24, 0.34), vec3(0.28, 0.52, 0.68), fresnel);
	vec3 ito_gold = mix(vec3(0.34, 0.24, 0.08), vec3(0.88, 0.68, 0.24), fresnel);
	vec3 film_col = mix(ito_cool, ito_gold, is_gold);

	// Keep interior dark & clean so specular clearcoat reflection pops like real fighter glass
	vec3 tint = mix(canopy_col * 0.34, film_col, clamp(fresnel * 0.78, 0.0, 0.85));
	float alpha = clamp(mix(0.16, 0.74, fresnel) + is_gold * 0.08, 0.14, 0.80);

	// Subtle geometric normal AA on steep canopy edges
	float edge_aa = clamp(length(fwidth(n_view)) * 0.08, 0.0, 0.04);

	ALBEDO = tint;
	ALPHA = alpha;
	METALLIC = 0.04 + is_gold * fresnel * 0.32;
	ROUGHNESS = 0.008 + edge_aa;
	SPECULAR = 1.0;
	CLEARCOAT = 1.0;
	CLEARCOAT_ROUGHNESS = 0.006 + edge_aa * 0.5;
}
