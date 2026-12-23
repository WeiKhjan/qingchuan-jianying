// The finished frame, made to look painted in ink and colour wash on rice paper:
// colours softened towards the paper's warmth (reds kept bright, as in a seal or
// a red sun), the darks gone to ink, an ink line where tones meet, the grain and
// fibres of the paper, and an unpainted margin fading in at the edges.
// The paper is pinned to the world, so it does not slide when the view moves.
shader_type canvas_item;

uniform float amount = 1.0;                                // 0 shows the plain frame
uniform float edges = 1.0;                                 // 0 skips the ink lines (cheaper)
uniform float lite = 0.0;                                  // 1 skips the paper's fibres (phones)
uniform vec3 paper : source_color = vec3(0.925, 0.886, 0.792);
uniform vec3 ink : source_color = vec3(0.12, 0.115, 0.11);
uniform vec2 org = vec2(0.0);                              // the world point (px) at the frame's corner
uniform vec2 span = vec2(1280.0, 720.0);                   // how much world (px) the frame shows

float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
float lum(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }

void fragment() {
	vec3 src = texture(TEXTURE, UV).rgb;
	vec3 col = src;
	float l = lum(col);
	// softer colours, the way pigment sits in paper; strong reds keep their fire
	float red = smoothstep(0.15, 0.45, col.r - max(col.g, col.b));
	col = mix(col, vec3(l), (0.24 - red * 0.2) * amount);
	// the paper shows through every wash
	col = mix(col, col * paper * 1.1, 0.55 * amount);
	// light passages go back to bare paper; deep shadows go to ink
	col = mix(col, paper, smoothstep(0.62, 0.98, l) * 0.42 * amount);
	col = mix(col, ink, smoothstep(0.2, 0.04, l) * 0.55 * amount);
	if (edges > 0.5) {
		// an ink line where one tone meets another, broken like a brush running dry
		vec2 px = TEXTURE_PIXEL_SIZE * 1.4;
		float a = lum(texture(TEXTURE, UV + vec2(px.x, 0.0)).rgb);
		float b = lum(texture(TEXTURE, UV - vec2(px.x, 0.0)).rgb);
		float c = lum(texture(TEXTURE, UV + vec2(0.0, px.y)).rgb);
		float d = lum(texture(TEXTURE, UV - vec2(0.0, px.y)).rgb);
		float e = abs(a - b) + abs(c - d);
		vec2 wq = org + UV * span;
		float dry = 0.55 + 0.45 * vnoise(wq * 0.09);
		col = mix(col, ink, smoothstep(0.16, 0.42, e) * 0.5 * dry * amount);
	}
	// rice paper: a soft mottle, then long fibres, pinned to the world
	vec2 w = org + UV * span;
	float mot = vnoise(w * 0.012) * 0.6 + vnoise(w * 0.05) * 0.4;
	col *= 1.0 + (mot - 0.5) * 0.09 * amount;
	if (lite < 0.5) {
		vec2 fq = vec2(w.x * 0.9 + w.y * 0.25, w.y * 0.06 - w.x * 0.02);
		float fib = smoothstep(0.82, 0.97, vnoise(fq)) * vnoise(w * 0.03 + 7.0);
		col = mix(col, col * 0.9, fib * 0.6 * amount);
	}
	col *= 1.0 + (h21(floor(w * 1.5)) - 0.5) * 0.035 * amount;
	// the margin: the wash thins out to bare paper, unevenly, as a painting does
	vec2 q = (UV - 0.5) * vec2(1.0, 0.92);
	float rim = length(q) + (vnoise(UV * 5.0 + org * 0.0004) - 0.5) * 0.14;
	col = mix(col, paper * 0.97, smoothstep(0.46, 0.78, rim) * 0.6 * amount);
	COLOR = vec4(col, 1.0);
}
