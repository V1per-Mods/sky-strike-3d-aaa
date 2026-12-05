shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, specular_schlick_ggx;

// Pure textureless transparent tinted aircraft canopy glass!
// Renders ONLY the glass window inside the metallic canopy frame (which stays opaque on the fuselage mesh).
uniform vec3 canopy_col : source_color = vec3(0.16, 0.28, 0.38);
uniform float canopy_z0 = -6.3;
uniform float canopy_z1 = -2.0;
uniform float canopy_x = 1.0;
uniform float canopy_y = 0.32;

varying vec3 v_lpos;
varying vec3 v_lnorm;

void vertex() {
	v_lpos = VERTEX;
	v_lnorm = normalize(NORMAL);
}

void fragment() {
	vec3 lp = v_lpos;
	vec3 ln = normalize(v_lnorm);

	float c_zf = smoothstep(canopy_z0 - 0.12, canopy_z0 + 0.18, lp.z);
	float c_zr = smoothstep(canopy_z1 + 0.14, canopy_z1 - 0.20, lp.z);
	float c_x  = smoothstep(canopy_x + 0.06, canopy_x * 0.76, abs(lp.x));
	float c_y  = smoothstep(canopy_y - 0.04, canopy_y + 0.12, lp.y) * smoothstep(0.05, 0.26, ln.y);
	float canopy_m = c_zf * c_zr * c_x * c_y;

	float glass_f = smoothstep(0.32, 0.56, canopy_m);
	float z_arch = mix(canopy_z0, canopy_z1, 0.38);
	float bow_mid = smoothstep(0.095, 0.032, abs(lp.z - z_arch));
	float bow_rim = smoothstep(0.50, 0.34, canopy_m);
	float frame_m = max(bow_mid, bow_rim) * glass_f;

	// Discard everything outside the crisp glass window (opaque hull & metallic canopy bows stay on main mesh!)
	if (glass_f < 0.46 || frame_m > 0.48) {
		discard;
	}

	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, 3.2);

	// Crisp pure tinted glass (zero textures, sharp sky reflections & clear Fresnel glint!)
	vec3 tint = mix(canopy_col * 0.52, canopy_col * 1.65 + vec3(0.28, 0.30, 0.32), fresnel);
	float alpha = clamp(mix(0.24, 0.78, fresnel), 0.20, 0.82);

	ALBEDO = tint;
	ALPHA = alpha;
	METALLIC = 0.20 + fresnel * 0.38;
	ROUGHNESS = 0.015;
	SPECULAR = 1.0;
	CLEARCOAT = 1.0;
	CLEARCOAT_ROUGHNESS = 0.012;
}
