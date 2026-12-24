shader_type spatial;
#include "res://shaders/air.gdshaderinc"

uniform sampler2D soil : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D trails : filter_linear_mipmap, repeat_disable;

void fragment() {
	// One continuous forest floor. A mask painted from gameplay paths keeps
	// crossings and the combat clearing at the same height as the terrain.
	vec3 litter = texture(soil, UV).rgb;
	vec3 broad = texture(soil, UV * 0.14).rgb;
	float edge = texture(trails, UV / 24.0 + 0.5).r;
	float variation = clamp(broad.g * 3.4 + litter.g * 0.55, 0.0, 1.0);
	float worn = smoothstep(0.29, 0.73, edge + (variation - 0.5) * 0.58);
	vec3 moss = mix(vec3(0.078, 0.21, 0.14), vec3(0.25, 0.42, 0.135), variation);
	vec3 path = mix(vec3(0.46, 0.32, 0.20), vec3(0.85, 0.64, 0.40), variation);
	ALBEDO = litter * mix(moss, path, worn) * cloud_shade(UV * 3.0);
	NORMAL_MAP = texture(relief, UV).rgb;
	NORMAL_MAP_DEPTH = mix(1.05, 0.5, worn);
	ROUGHNESS = 0.94;
	SPECULAR = 0.18;
}
