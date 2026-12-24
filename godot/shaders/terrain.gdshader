shader_type spatial;
// The ground of a wild map in one sheet: earth or rock, worn paths and old paving, with
// every edge broken up by the ground's own relief, so nothing ends in a ruled line.
// trails.r = trodden path, trails.g = paving, trails.b = bare or drifted patches.

#include "res://shaders/air.gdshaderinc"
uniform sampler2D soil : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D pave : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pave_relief : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D trails : filter_linear_mipmap, repeat_disable;
uniform float soil_m = 3.0;      // metres one repeat covers
uniform float pave_m = 3.2;
uniform float span = 72.0;       // metres the mask covers
uniform vec3 low : source_color;
uniform vec3 high : source_color;
uniform vec3 path_low : source_color;
uniform vec3 path_high : source_color;
uniform vec3 pave_tint : source_color = vec3(0.9);
uniform float snow = 0.0;        // how much of the ground lies under snow

varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 uv = at / soil_m;
	vec3 litter = texture(soil, uv).rgb;
	vec3 broad = texture(soil, uv * 0.14).rgb;
	if (snow > 0.0) litter = vec3(dot(litter, vec3(0.3, 0.55, 0.15))) * vec3(0.94, 0.98, 1.06);
	vec3 wide = texture(soil, uv * 0.031 + 0.37).rgb;
	vec3 mask = texture(trails, at / span + 0.5).rgb;
	float grain = clamp(broad.g * 1.9 + litter.g * 0.55 - 0.35, 0.0, 1.0);
	float drift = clamp((wide.g - 0.3) * 2.2, 0.0, 1.0);
	float worn = smoothstep(0.3, 0.72, mask.r + (grain - 0.5) * 0.55);
	float bare = smoothstep(0.35, 0.8, mask.b + (grain - 0.5) * 0.6) * 0.75;
	vec3 ground = litter * mix(low, high, clamp(grain * 0.6 + drift * 0.5, 0.0, 1.0));
	vec3 path = litter * mix(path_low, path_high, grain);
	ground = mix(ground, path, max(worn, bare));

	// Paving: near its rim the joints fill with earth first and the stones last.
	vec3 slab = texture(pave, at / pave_m).rgb;
	float height = dot(slab, vec3(0.45));
	float laid = smoothstep(0.42, 0.6, mask.g + (height - 0.32) * 0.9 * (1.0 - smoothstep(0.75, 1.0, mask.g)));
	float moss = (1.0 - smoothstep(0.12, 0.3, height)) * drift * 0.7;
	vec3 stone = mix(slab * pave_tint, litter * low * 1.3, moss);
	ground = mix(ground, stone, laid);
	NORMAL_MAP = mix(texture(relief, uv).rgb, texture(pave_relief, at / pave_m).rgb, laid);
	float depth = mix(mix(1.0, 0.55, worn), 0.85, laid);
	float rough = mix(0.94, 0.8, laid);

	if (snow > 0.0) {
		// Snow lies deep off the road, is trodden thin on it and blown off the stones.
		float lie = snow * (1.0 - 0.42 * worn - 0.62 * laid) + (drift - 0.5) * 0.35 + (0.5 - grain) * 0.3;
		float white = smoothstep(0.28, 0.62, lie);
		vec3 fresh = mix(vec3(0.34, 0.43, 0.6), vec3(0.6, 0.68, 0.8), clamp(drift * 0.8 + grain * 0.35, 0.0, 1.0));
		ground = mix(ground, fresh, white);
		depth = mix(depth, 0.35, white);
		rough = mix(rough, 0.62, white);
	}
	ALBEDO = ground * cloud_shade(at);
	NORMAL_MAP_DEPTH = depth;
	ROUGHNESS = rough;
	SPECULAR = 0.2;
}
