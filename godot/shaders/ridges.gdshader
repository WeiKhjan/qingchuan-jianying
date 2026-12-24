shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
#include "res://shaders/air.gdshaderinc"

// Three rings of far mountains, painted the way a scroll paints them: the foot of every
// range is lost in mist, the ink gathers toward the crest and runs down it in dry strokes,
// each range stands paler than the one before it, and the side toward the sun is warmer.
uniform vec3 haze : source_color;
uniform vec3 ink : source_color;
varying vec3 ridge;

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	ridge = VERTEX;
}

void fragment() {
	float far = clamp((length(ridge.xz) - 95.0) / 125.0, 0.0, 1.0);
	float tall = 13.0 + far * 34.0;
	float up = clamp(ridge.y / tall, 0.0, 1.4);
	float a = atan(ridge.z, ridge.x) * 60.0;
	// Folds of the rock: long strokes that fall away from the crest.
	float fold = noise(vec2(a * 0.55 + ridge.y * 0.09, ridge.y * 0.05 + far * 7.0));
	float dry = noise(vec2(a * 2.6 - ridge.y * 0.22, ridge.y * 0.16 + far * 3.0));
	float stroke = smoothstep(0.42, 0.75, fold * 0.65 + dry * 0.4);
	// Mist: thick at the foot, drifting.
	float drift = noise(vec2(a * 0.16 + TIME * 0.02, far * 5.0 + ridge.y * 0.03));
	float clear = smoothstep(0.12, 0.95, up + (drift - 0.5) * 0.35);
	float depth = clear * mix(0.86, 0.42, far) * (0.72 + 0.28 * stroke);
	float sunward = clamp(dot(normalize(ridge.xz), normalize(air_dir.xz + vec2(0.001))) * 0.5 + 0.5, 0.0, 1.0);
	vec3 veil = mix(haze, air_sky.rgb, 0.3 + 0.35 * sunward * sunward);
	vec3 rock = mix(ink, air_sun.rgb * ink * 2.2 + ink * 0.35, (1.0 - stroke) * 0.35 * sunward);
	ALBEDO = mix(veil, rock, depth);
}
