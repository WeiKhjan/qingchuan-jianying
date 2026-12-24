// A radial wave in a 60 cm patch. Seed each impact in world space and let
// it die inside its cell. The wave moves the reflection, not the geometry.
vec2 rain_wave(vec2 pos, float distance_m) {
	if (air_rain < 2 || distance_m >= 15.0) return vec2(0.0);
	vec2 grid = pos * 1.65;
	vec2 key = floor(grid);
	vec3 seed = fract(key.xyx * vec3(0.1031, 0.11369, 0.13787));
	seed += dot(seed, seed.yzx + 19.19);
	seed = fract((seed.xxy + seed.yzz) * seed.zyx);
	float time = TIME * (0.81 + 0.46 * seed.z) + seed.x;
	float age = fract(time);
	vec2 center = fract(seed.yz + floor(time) * vec2(0.37, 0.71));
	vec2 offset = fract(grid) - 0.5 - (center - 0.5) * 0.38;
	float radius = length(offset);
	float x = (radius - 0.27 * age) * 23.0;
	float wave = x * exp(-x * x) * (1.0 - smoothstep(0.2, 0.94, age));
	return offset / max(radius, 0.02) * wave * (1.0 - smoothstep(6.0, 15.0, distance_m));
}
