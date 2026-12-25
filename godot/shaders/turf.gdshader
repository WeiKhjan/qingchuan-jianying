shader_type spatial;
// A carpet of short grass that travels with the camera. Every clump keeps its own place in
// the world: when it falls out of reach on one side it comes in on the other, so a few
// thousand clumps cover the whole map. It takes the ground's own colour at its root, thins
// out toward paths, paving and buildings, bends under gusts and away from the hero's feet.
// It writes no depth and is drawn before every warning, so grass never hides a blow.
render_mode world_vertex_coords, cull_disabled, depth_draw_never;
#include "res://shaders/air.gdshaderinc"
#include "res://shaders/ground.gdshaderinc"

uniform sampler2D soil : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D trails : filter_linear_mipmap, repeat_disable;
uniform sampler2D room : filter_linear, repeat_disable;     // where grass has room to grow
uniform float soil_m = 3.0;
uniform float span = 72.0;
uniform float tile = 30.0;            // metres the carpet covers
uniform vec3 low : source_color;
uniform vec3 high : source_color;
uniform vec3 tip : source_color;
uniform bool night_grass = false;
uniform vec3 feet = vec3(0.0, -100.0, 0.0);

varying float h;
varying vec3 dye;
varying float sheen;
varying float tip_light;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	h = COLOR.r;
	vec2 home = MODEL_MATRIX[3].xz;
	vec3 look = -INV_VIEW_MATRIX[2].xyz;
	vec2 ahead = look.xz / max(length(look.xz), 0.05);
	vec2 mid = CAMERA_POSITION_WORLD.xz + ahead * tile * 0.42;
	vec2 at = home + tile * round((mid - home) / tile);
	vec2 off = VERTEX.xz - home;
	vec2 uv = at / span + 0.5;
	vec3 worn = textureLod(trails, uv, 0.0).rgb;
	vec2 space = textureLod(room, uv, 0.0).rg;
	float free = space.r;
	vec3 litter = textureLod(soil, at / soil_m, 6.0).rgb;
	vec2 masks = soil_masks(textureLod(soil, at / soil_m * 0.14, 2.0).g, litter.g,
		textureLod(soil, at / soil_m * 0.031 + 0.37, 3.0).g);
	float drift = masks.y;
	float r = hash(at * 1.31);
	float bare = max(max(worn.r, worn.g), worn.b * 0.55);
	float grow = free * (1.0 - smoothstep(0.12, 0.5, bare + (r - 0.5) * 0.25));
	grow *= 0.55 + 0.45 * drift + 0.35 * (r - 0.5);
	float d = length(at - mid) / tile;
	grow *= 1.0 - smoothstep(0.36, 0.5, d);
	grow *= smoothstep(1.2, 2.6, length(at - CAMERA_POSITION_WORLD.xz));
	grow = clamp(grow, 0.0, 1.15);

	float g = gust(at);
	float bend = h * h;
	vec2 lean = vec2(0.17, 0.1) * g + 0.022 * vec2(sin(TIME * 2.3 + at.x * 1.9), cos(TIME * 1.9 + at.y * 2.1));
	vec2 from = at - feet.xz;
	float near = (1.0 - smoothstep(0.15, 0.95, length(from))) * step(abs(feet.y), 1.2);
	lean += from / max(length(from), 0.05) * near * 0.3;
	VERTEX.xz = at + off * min(grow * 1.6, 1.0) + lean * bend * grow;
	VERTEX.y = VERTEX.y * grow * (1.0 - 0.55 * near) - (grow < 0.08 ? 1.0 : 0.0);

	float tone = clamp(masks.x * 0.6 + drift * 0.5, 0.0, 1.0);
	dye = litter * mix(low, high, tone) * (0.88 + 0.24 * r);
	// Drift is anchored to the soil, so highlights do not pop when the camera moves.
	tip_light = night_grass ? mix(0.31 + 0.30 * drift, 0.94, space.g) : 1.0;
	sheen = g * h * tip_light;
	NORMAL = normalize(vec3(lean.x * 0.7, 1.0, lean.y * 0.7));
}

void fragment() {
	vec3 blade = mix(dye * 0.78, mix(dye * (1.0 + 0.75 * tip_light), tip, 0.38 * tip_light), h * h * 0.8 + h * 0.2);
	blade *= 1.0 + 0.32 * sheen;
	vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ALBEDO = blade * cloud_shade(w.xz) * (air_rain > 0 ? 0.8 : 1.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	BACKLIGHT = tip * 0.22 * h * tip_light;
}
