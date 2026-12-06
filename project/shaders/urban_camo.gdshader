shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D base_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D norm_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform bool use_base_tex = false;
uniform bool use_norm_tex = false;
uniform vec3 col_primary : source_color = vec3(0.68, 0.59, 0.43);
uniform vec3 col_secondary : source_color = vec3(0.42, 0.36, 0.25);
uniform vec3 col_accent : source_color = vec3(0.80, 0.72, 0.56);
uniform int camo_mode = 0; // 0 = desert blotch (RU), 1 = UA MM-14 desert pixel, 2 = UA olive-desert pixel
uniform int faction_mark = 0; // 0 = RU, 1 = UA (white tactical cross + blue/yellow trim)
uniform float tex_blend = 0.45;
uniform float rough_val = 0.72;
uniform float metal_val = 0.22;
uniform float pixel_scale = 3.2;

varying vec3 lp;
varying vec3 ln;

float h21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void vertex() {
	lp = VERTEX;
	ln = NORMAL;
}

void fragment() {
	vec3 cam = col_primary;
	if (camo_mode == 1 || camo_mode == 2) {
		// Authentic Ukrainian Armed Forces (ЗСУ) MM-14 Middle-East Desert Digital Pixel Camo!
		vec2 pc = floor((lp.xz + vec2(lp.y * 0.7, -lp.y * 0.5)) * pixel_scale);
		float n1 = h21(pc);
		float n2 = h21(floor(pc * 0.5));
		float k = n1 * 0.65 + n2 * 0.35;
		cam = (k < 0.34) ? col_secondary : ((k > 0.72) ? col_accent : col_primary);
	} else {
		// Authentic Middle-East Desert / Arid Blotch Camo (ВС РФ T-72B3 / T-90M / Infantry)
		float w = sin(lp.x * 1.4 + sin(lp.z * 1.1)) * cos(lp.z * 1.2 - lp.y * 1.6);
		cam = (w > 0.24) ? col_secondary : ((w < -0.30) ? col_accent : col_primary);
	}

	if (use_base_tex) {
		vec3 tb = texture(base_tex, UV).rgb;
		cam = mix(cam, tb * (cam * 1.55 + vec3(0.18)), tex_blend);
	}

	// Subtle desert dust weathering near lower chassis / boots!
	float dust = clamp(1.0 - lp.y * 0.55, 0.0, 0.42);
	cam = mix(cam, vec3(0.76, 0.66, 0.49), dust * 0.55);

	// Authentic ZSU white tactical cross / blue-yellow flag trim on armor flanks & turret sides!
	if (faction_mark == 1) {
		float side_mask = step(0.65, abs(ln.x));
		vec2 cp = vec2(lp.z * 0.9, lp.y - 1.55);
		bool in_cross = (abs(cp.x) < 0.06 && abs(cp.y) < 0.26) || (abs(cp.y) < 0.06 && abs(cp.x) < 0.26);
		if (side_mask > 0.5 && in_cross) {
			cam = vec3(0.95, 0.95, 0.92);
		}
		// Small blue-yellow ZSU ID stripe on rear flank / arm
		if (side_mask > 0.5 && abs(lp.z - 0.85) < 0.20 && abs(lp.y - 1.62) < 0.09) {
			cam = (lp.y > 1.62) ? vec3(0.06, 0.36, 0.82) : vec3(0.98, 0.82, 0.08);
		}
	}

	ALBEDO = cam;
	ROUGHNESS = rough_val + dust * 0.18;
	METALLIC = metal_val * (1.0 - dust * 0.5);
	if (use_norm_tex) {
		NORMAL_MAP = texture(norm_tex, UV * 2.5).rgb;
		NORMAL_MAP_DEPTH = 0.65;
	}
}
