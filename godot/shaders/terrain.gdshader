shader_type spatial;
// The ground of a wild map in one sheet: earth or rock, worn paths and old paving, with
// every edge broken up by the ground's own relief, so nothing ends in a ruled line.
// trails.r = trodden path, trails.g = paving, trails.b = bare or drifted patches
// outside town and shelter under buildings and trees within the square.

#include "res://shaders/air.gdshaderinc"
#include "res://shaders/ground.gdshaderinc"
#include "res://shaders/rain.gdshaderinc"
uniform sampler2D soil : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D pave : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pave_relief : hint_normal, filter_linear_mipmap, repeat_enable;
// ARM is data, not sRGB. Red is cavity occlusion, green is roughness.
uniform sampler2D soil_arm : filter_linear_mipmap, repeat_enable;
uniform sampler2D pave_arm : filter_linear_mipmap, repeat_enable;
uniform bool tracks = false;
uniform bool square = false;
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
	vec4 mask = texture(trails, at / span + 0.5);
	vec2 masks = soil_masks(broad.g, litter.g, wide.g);
	float grain = masks.x;
	float drift = masks.y;
	float worn = smoothstep(0.3, 0.72, mask.r + (grain - 0.5) * 0.55);
	float bare = square ? 0.0 : smoothstep(0.35, 0.8, mask.b + (grain - 0.5) * 0.6) * 0.75;
	vec3 ground = litter * mix(low, high, clamp(grain * 0.6 + drift * 0.5, 0.0, 1.0));
	vec3 path = litter * mix(path_low, path_high, grain);
	ground = mix(ground, path, max(worn, bare));

	// Paving: near its rim the joints fill with earth first and the stones last.
	vec3 slab = texture(pave, at / pave_m).rgb;
	vec2 rock = texture(pave_arm, at / pave_m).rg;
	vec2 soil_data = texture(soil_arm, uv).rg;
	float joint = 1.0 - smoothstep(0.09, 0.45, rock.r);
	float laid = smoothstep(0.36, 0.68, mask.g + (rock.r - 0.42) * 0.54);
	float shelter = square ? mask.b : 0.0;
	float moss = joint * clamp(drift * 0.45 + shelter * 0.78, 0.0, 1.0);
	vec3 stone = slab * pave_tint;
	if (square) {
		// The street is polished along the line from the gate to the inn.
		// Dirt and moss accumulate where traffic cannot reach.
		float lane = 1.0 - smoothstep(1.1, 4.8, abs(at.x + 0.55 + 0.8 * (grain - 0.5)));
		float wear = lane * (1.0 - shelter);
		stone *= mix(vec3(0.74, 0.8, 0.84), vec3(1.02, 1.0, 0.98), drift);
		stone = mix(stone, vec3(dot(stone, vec3(0.25, 0.6, 0.15))), 0.23 + 0.12 * wear);
		rock.g -= 0.15 * wear * (1.0 - joint);
		moss *= 1.0 - wear;
	}
	ground = mix(ground, mix(stone, litter * low * 1.25, moss), laid);
	vec2 surface = mix(soil_data, rock, laid);
	float cavity = mix(0.68, 1.0, surface.r);
	ground *= (1.0 - 0.18 * shelter - 0.21 * shelter * shelter) * mix(0.9, 1.06, grain);
	NORMAL_MAP = mix(texture(relief, uv).rgb, texture(pave_relief, at / pave_m).rgb, laid);
	float depth = mix(mix(0.88, 0.55, worn), 0.7, laid);
	float rough = clamp(surface.g - 0.09 * worn * (1.0 - laid), 0.48, 1.0);

	if (snow > 0.0) {
		// Snow lies deep off the road, is trodden thin on it and blown off the stones.
		float lie = snow * (1.0 - 0.42 * worn - 0.62 * laid) + (drift - 0.5) * 0.35 + (0.5 - grain) * 0.3;
		float white = smoothstep(0.28, 0.62, lie);
		vec3 fresh = mix(vec3(0.34, 0.43, 0.6), vec3(0.6, 0.68, 0.8), clamp(drift * 0.8 + grain * 0.35, 0.0, 1.0));
		ground = mix(ground, fresh, white);
		depth = mix(depth, 0.35, white);
		rough = mix(rough, 0.62, white);
		cavity = mix(cavity, 1.0, white);
	}
	if (air_rain > 0) {
		// Thin water films darken earth. Only the low areas of a compacted
		// path collect standing water, with broken edges around raised stones.
		float wet = max(worn, bare * 0.58);
		float level = 0.55 * (1.0 - grain) + 0.25 * drift + 0.2 * (1.0 - surface.r);
		float rut = tracks ? smoothstep(0.16, 0.75, mask.a + 0.4 * (drift - grain)) * worn : 0.0;
		// Break up long silver strips along the wheel tracks. Keep pooled
		// water in hollows and leave the rough banks dark and damp.
		float flood = level + rut * 0.15;
		float bank = tracks ? smoothstep(0.38, 0.81, surface.g + 0.22 * (grain - drift)) : 0.0;
		float pool = smoothstep(0.49, 0.62, flood - bank * 0.093) * wet * (1.0 - laid);
		ground *= 0.8 - 0.16 * wet - 0.12 * rut - 0.085 * bank * rut;
		depth *= 1.0 - (0.96 - 0.24 * bank) * pool;
		rough = mix(rough * 0.82, 0.16 + bank * 0.19, pool);
		vec3 eye = CAMERA_POSITION_WORLD - vec3(at.x, 0.0, at.y);
		vec2 ripple = pool > 0.01 ? rain_wave(at, length(eye)) : vec2(0.0);
		vec3 up = normalize(vec3(ripple.x * 0.35, 1.0, ripple.y * 0.35));
		vec3 ray = reflect(-normalize(eye), up);
		float fresnel = 0.045 + 0.72 * pow(1.0 - clamp(ray.y, 0.0, 1.0), 4.0);
		fresnel *= 1.0 - bank * 0.47;
		vec3 sky = mix(air_sky.rgb, air_top.rgb, smoothstep(0.1, 0.68, ray.y));
		EMISSION = pool * (fresnel * sky + 0.2 * length(ripple) * air_sky.rgb);
		ground *= 1.0 - pool * fresnel;
	}
	ALBEDO = ground * cloud_shade(at);
	NORMAL_MAP_DEPTH = depth;
	ROUGHNESS = rough;
	AO = cavity;
	AO_LIGHT_AFFECT = 0.22;
	SPECULAR = mix(0.22, 0.34, laid);
}
