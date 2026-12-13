shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D base_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D norm_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D tracks_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tracks_nor : hint_normal, filter_linear_mipmap, repeat_enable;

uniform bool use_base_tex = true;
uniform bool use_norm_tex = true;
uniform bool use_rough_tex = true;
uniform bool use_tracks_tex = false;
uniform int is_hull = 1;
uniform int is_turret = 0;
uniform int faction_mark = 0; // 0 = RU, 1 = UA (crisp white tactical cross on turret)
uniform vec3 tint_col : source_color = vec3(1.0, 1.0, 1.0);
uniform float rough_val = 0.62;
uniform float metal_val = 0.34;
uniform float uv_scale = 1.0;

varying vec3 lp;
varying vec3 ln;

void vertex() {
	lp = VERTEX;
	ln = NORMAL;
}

void fragment() {
	vec2 uv = UV * uv_scale;
	vec3 cam = tint_col;
	if (use_base_tex) {
		cam = texture(base_tex, uv).rgb * tint_col;
	}

	float rgh = rough_val;
	if (use_rough_tex) {
		rgh = mix(rough_val, texture(rough_tex, uv).r, 0.72);
	}
	float met = metal_val;
	vec3 nmap = vec3(0.5, 0.5, 1.0);
	if (use_norm_tex) {
		nmap = texture(norm_tex, uv).rgb;
	}

	// Realistic dark rubber/gunmetal tracks & roadwheels on lower outer hull flanks
	float track_zone = 0.0;
	if (is_hull == 1 && abs(lp.x) > 1.12 && lp.y < 0.94) {
		track_zone = smoothstep(1.12, 1.24, abs(lp.x)) * (1.0 - smoothstep(0.76, 0.94, lp.y));
	}
	if (track_zone > 0.05) {
		vec3 tr_col = use_tracks_tex ? texture(tracks_tex, uv * 2.2).rgb * 0.45 : vec3(0.11, 0.11, 0.10);
		cam = mix(cam, tr_col, track_zone * 0.88);
		rgh = mix(rgh, 0.78, track_zone);
		met = mix(met, 0.48, track_zone);
		if (use_tracks_tex) {
			nmap = mix(nmap, texture(tracks_nor, uv * 2.2).rgb, track_zone * 0.8);
		}
	}

	// Subtle desert dust accumulation on lower hull & treads
	float dust = clamp((0.72 - lp.y) * 0.65, 0.0, 0.36);
	cam = mix(cam, vec3(0.73, 0.63, 0.47), dust * 0.48);
	rgh = clamp(rgh + dust * 0.22, 0.18, 0.95);
	met *= (1.0 - dust * 0.55);

	// Crisp ZSU white tactical cross on turret flanks
	if (faction_mark == 1 && is_turret == 1) {
		float side_mask = step(0.62, abs(ln.x));
		vec2 cp = vec2(lp.z, lp.y - 0.34);
		bool in_cross = (abs(cp.x) < 0.055 && abs(cp.y) < 0.24) || (abs(cp.y) < 0.055 && abs(cp.x) < 0.24);
		if (side_mask > 0.5 && in_cross) {
			cam = mix(cam, vec3(0.92, 0.92, 0.89), 0.88);
			rgh = 0.74;
			met = 0.08;
		}
	}

	ALBEDO = cam;
	ROUGHNESS = rgh;
	METALLIC = met;
	if (use_norm_tex) {
		NORMAL_MAP = nmap;
		NORMAL_MAP_DEPTH = 0.72;
	}
}
