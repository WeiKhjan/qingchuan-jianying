shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/air.gdshaderinc"

// What hangs in the sky: brushed clouds lit from the sun's side, the glow around the sun,
// and by night a moon in its ring, and stars. Laid over the plain gradient behind it.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 lit : source_color = vec3(1.0, 0.86, 0.72);
uniform vec3 shade : source_color = vec3(0.62, 0.56, 0.66);
uniform float night = 0.0;
uniform float cover = 1.0;
varying vec3 dir;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	dir = VERTEX;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(CAMERA_POSITION_WORLD + VERTEX, 1.0);
}

float cloud(vec2 p) {
	float a = texture(noise_tex, p).r;
	float b = texture(noise_tex, p * 2.7 + vec2(0.37, 0.11) - vec2(TIME * 0.0011, 0.0)).r;
	float c = texture(noise_tex, p * vec2(7.0, 9.5) + 0.53).r;
	return a * 0.62 + b * 0.3 + c * 0.12;
}

void fragment() {
	vec3 d = normalize(dir);
	float up = max(d.y, 0.0);
	// Drawn out sideways, as a loaded brush leaves them.
	vec2 p = d.xz / (up + 0.22) * vec2(0.17, 0.26) + vec2(TIME * 0.0007, TIME * 0.0003);
	float n = cloud(p);
	float body = smoothstep(0.5, 0.68, n) * cover;
	if (air_rain > 0) body = 0.58 + 0.42 * smoothstep(0.28, 0.58, n);
	vec2 to = normalize(air_dir.xz + vec2(0.001)) * 0.022;
	float side = clamp((n - cloud(p + to)) * 7.0 + 0.55, 0.0, 1.0);
	// The sun keeps its bearing but hangs lower than its light, where it can be seen.
	vec3 orb = normalize(vec3(air_dir.x, 0.0, air_dir.z)) * 0.9 + vec3(0.0, mix(0.4, 0.46, night), 0.0);
	float near = dot(d, normalize(orb));
	vec3 col = mix(shade, lit, side) + air_sun.rgb * pow(max(near, 0.0), 12.0) * 0.22 * (1.0 - night * 0.6);
	if (air_rain > 0) col = mix(shade * 0.65, lit * 0.88, clamp(side * 0.46 + n * 0.52, 0.0, 1.0));
	float a = body * mix(0.78, 0.5, night) * smoothstep(0.02, 0.2, d.y);

	float halo = pow(max(near, 0.0), mix(26.0, 70.0, night)) * mix(0.55, 0.4, night);
	float disc = smoothstep(mix(0.9984, 0.9976, night), mix(0.999, 0.9979, night), near);
	float mare = texture(noise_tex, d.xz * 3.1 + 0.2).r;
	vec3 light = mix(vec3(1.0, 0.93, 0.8), vec3(0.93, 0.95, 1.0) * (0.72 + 0.42 * mare), night);
	float glow = clamp(halo + disc, 0.0, 1.0) * (1.0 - body * 0.55);
	if (air_rain > 0) glow *= 0.16;
	col = mix(col, light, glow / max(glow + a * (1.0 - glow), 0.001));
	a = glow + a * (1.0 - glow);

	vec2 cell = vec2(atan(d.z, d.x) * 46.0, d.y * 62.0);
	vec2 id = floor(cell);
	vec2 at = fract(cell) - 0.5 - (vec2(hash(id), hash(id + 7.3)) - 0.5) * 0.7;
	float r = hash(id + 3.1);
	float star = smoothstep(0.11, 0.0, length(at)) * step(0.72, r) * (0.6 + 0.4 * sin(TIME * (0.8 + r * 2.0) + r * 60.0));
	star *= night * (1.0 - a) * smoothstep(0.1, 0.35, d.y);
	ALBEDO = mix(col, vec3(0.9, 0.94, 1.0), star);
	ALPHA = clamp(a + star, 0.0, 1.0);
}
