shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://shaders/air.gdshaderinc"
#include "res://shaders/rain.gdshaderinc"

// Rivers and pools: the sky and the dark of the far shore lie in the water, broken by
// ripples, and the sun strews a path of sparks over it. Needs no screen texture.
uniform vec3 deep : source_color;
uniform vec3 jade : source_color;
uniform float strength;
varying vec3 at;
uniform bool harbor = false;
uniform vec4 moorings[4]; // centre in xz, unit direction along keel

// Local occlusion under the pier and hulls. Project the flagship's sail
// onto the moving water without a second camera or a screen read.
vec2 harbor_light(vec2 p, vec3 ray, vec2 wave) {
	vec2 pos = p + wave * 0.54;
	vec2 deck = abs(pos - vec2(0.0, -21.5)) - vec2(1.46, 7.5);
	float shadow = 1.0 - smoothstep(0.0, 0.85, max(deck.x, deck.y));
	for (int i = 0; i < 4; i++) {
		vec4 boat = moorings[i];
		vec2 d = pos - boat.xy;
		vec2 hull = vec2(dot(d, boat.zw), dot(d, vec2(-boat.w, boat.z)));
		float extent = length(hull * vec2(0.33, 1.3));
		shadow = max(shadow, 1.0 - smoothstep(0.73, 1.39, extent));
	}
	vec2 axis = moorings[0].zw;
	vec2 cross_axis = vec2(-axis.y, axis.x);
	vec2 to_mast = moorings[0].xy + axis * 0.44 - p;
	float facing = dot(ray.xz, cross_axis);
	float t = dot(to_mast, cross_axis) / min(-0.04, facing);
	vec2 hit = vec2(dot(ray.xz * t - to_mast, axis), ray.y * t);
	vec2 edges = vec2(abs(hit.x - 0.65 + hit.y * 0.13) - (2.13 - hit.y * 0.095), abs(hit.y - 4.32) - 2.7);
	float sail = (1.0 - smoothstep(-0.16, 0.25, max(edges.x, edges.y))) * step(0.0, t) * step(facing, -0.04);
	return vec2(shadow, sail);
}

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// World-space coordinates keep ripples continuous across the tiled river
	// and the radial meshes of the smaller pools.
	vec2 p = at.xz;
	vec3 eye = CAMERA_POSITION_WORLD - at;
	float dist = length(eye);
	eye /= dist;
	float fine = 1.0 - smoothstep(10.0, 46.0, dist);
	vec2 q = p * vec2(0.55, 1.5);
	float a = noise(q + vec2(TIME * 0.22, TIME * 0.31));
	float b = noise(q * 2.3 - vec2(TIME * 0.35, TIME * 0.18) + a * 1.4);
	float c = noise(q * 5.7 + vec2(TIME * 0.7, -TIME * 0.5) + b * 2.0);
	vec2 slope = vec2(a - 0.5, b - 0.5) * 0.16 + vec2(c - 0.5, b - c) * 0.13 * fine;
	slope += rain_wave(p, dist) * 0.27;
	vec3 n = normalize(vec3(slope.x * strength, 1.0, slope.y * strength));
	float fres = mix(0.06, 1.0, pow(1.0 - clamp(dot(n, eye), 0.0, 1.0), 4.0));
	vec3 r = reflect(-eye, n);
	r.y = abs(r.y);
	// What lies in it: overhead the high sky, lower the pale sky, lowest the far bank.
	vec3 sky = mix(air_sky.rgb, air_top.rgb, smoothstep(0.12, 0.6, r.y));
	sky = mix(mix(air_ink.rgb, air_sky.rgb, 0.45), sky, smoothstep(0.05, 0.2, r.y + (b - 0.5) * 0.06));
	vec3 body = mix(deep, jade, clamp(0.25 + 0.6 * a + 0.3 * (b - 0.5), 0.0, 1.0));
	// Brush lines of light along the crests.
	float line = smoothstep(0.64, 0.72, b * 0.6 + c * 0.4) * fine;
	float sun = pow(max(dot(r, air_dir), 0.0), 60.0);
	float spark = smoothstep(0.62, 0.8, c) * sun * 3.0 + sun * 0.35;
	if (air_rain > 0) spark *= 0.22;
	float shade = cloud_shade(p);
	ALBEDO = body * 0.55 * shade;
	EMISSION = (sky * (0.2 + fres * 0.72) * 0.72 + air_sky.rgb * line * 0.13 + air_sun.rgb * spark) * shade * mix(0.35, 1.0, strength);
	if (harbor && p.y > -32.0 && abs(p.x) < 30.0) {
		vec2 light = harbor_light(p, r, slope);
		float red = light.y * (0.19 + 0.46 * fres);
		ALBEDO *= (1.0 - 0.51 * light.x) * (1.0 - red);
		EMISSION = mix(EMISSION, vec3(0.48, 0.083, 0.036) * air_sky.rgb, red) * (1.0 - light.x * 0.75);
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 0.3;
}
