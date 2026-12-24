// The air of the place, shared by everything outdoors. main.gd sets these when the hour or
// the map changes (see Air in scripts/air.gd).
global uniform vec4 air_sky : source_color;      // the light low in the sky
global uniform vec4 air_top : source_color;      // the sky overhead
global uniform vec4 air_sun : source_color;      // the sun's (or the moon's) own colour
global uniform vec4 air_ink : source_color;      // the far mountains
global uniform vec3 air_dir;                     // toward the sun
global uniform int air_rain;                    // 0 dry, 1 wet, 2 wet with close ripples
global uniform float air_cloud;                  // how dark a passing cloud makes the ground

// Clouds going over: 1 in the open, darker where one stands before the sun.
float cloud_shade(vec2 p) {
	vec2 q = p * 0.055 + vec2(TIME * 0.045, TIME * 0.021);
	float a = sin(q.x + 1.7 * sin(q.y * 0.73 + 0.6)) + sin(q.y * 1.31 - 1.3 * sin(q.x * 0.61));
	float b = sin(q.x * 2.7 + q.y * 1.9 + 1.4 * a);
	return 1.0 - air_cloud * smoothstep(0.15, 1.25, a + 0.35 * b);
}

// A gust rolling over the grass, 0 to 1.
float gust(vec2 p) {
	float along = p.x * 0.32 + p.y * 0.21 - TIME * 1.25;
	float w = sin(along + 1.1 * sin(p.y * 0.17 - p.x * 0.09 + TIME * 0.21));
	return smoothstep(-0.2, 1.0, w) * (0.6 + 0.4 * sin(p.x * 0.13 - p.y * 0.23 + TIME * 0.33));
}
