// The ground of an area, painted in a soft cartoon style: grass (or mud, stone)
// in cel-shaded patches with tufts, the darker wilds past the arena, and a list of shapes laid
// on top in order: dirt paths, stone squares, water, wooden decks.
shader_type canvas_item;

uniform vec3 c0 : source_color = vec3(0.62, 0.7, 0.42);
uniform vec3 c1 : source_color = vec3(0.54, 0.63, 0.35);
uniform float ar = 34.0;
uniform vec2 origin = vec2(-1280.0, -1280.0);
uniform vec2 size = vec2(2560.0, 2560.0);
uniform int n = 0;
uniform vec4 sa[48];   // shape: ellipse (x,z,rx,rz) | rect (x,z,hw,hd) | segment (x1,z1,x2,z2)
uniform vec4 sb[48];   // colour rgb, kind: 0 plain, 1 stone tiles, 2 water, 3 planks, 4 dirt
uniform vec2 sc[48];   // type 0 ellipse 1 rect 2 segment, half width (segments)

float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
float seg_d(vec2 p, vec4 s) {
	vec2 a = s.xy, b = s.zw, ab = b - a;
	float t = clamp(dot(p - a, ab) / max(dot(ab, ab), 1e-4), 0.0, 1.0);
	return length(p - (a + ab * t));
}

void fragment() {
	vec2 px = origin + UV * size;                // world pixels
	vec2 w = px / 16.0;                          // world units
	float aa = max(fwidth(w.x), 0.002) * 1.2;    // one screen pixel, in units, for soft edges
	float d = length(w);
	// broad painted shades of grass
	float v = 0.5 + 0.5 * sin(w.x * 0.29 + w.y * 0.07 + sin(w.y * 0.13) * 2.0) * cos(w.y * 0.25 - w.x * 0.11);
	float dry = clamp(sin(w.x * 0.07 - w.y * 0.05 + 1.0) * 1.4 - 0.4, 0.0, 1.0);
	float wild = smoothstep(ar + 2.0, ar + 14.0, d);
	vec3 col = mix(c0, c0 * 0.86, v * 0.6);
	col = mix(col, mix(c0, vec3(0.78, 0.7, 0.54), 0.3), dry * 0.35);
	col = mix(col, c1 * 0.82, wild);
	// cel-shaded patches of lighter and darker grass with clean edges
	float nz = vnoise(w * 0.3) * 0.62 + vnoise(w * 0.9 + 9.0) * 0.38;
	float dk = smoothstep(0.36 + aa * 2.0, 0.36 - aa * 2.0, nz);
	float lt = smoothstep(0.64 - aa * 2.0, 0.64 + aa * 2.0, nz);
	col *= 1.0 - dk * 0.11;
	col = mix(col, col * 1.09 + vec3(0.015, 0.02, 0.0), lt);
	// little grass tufts: three short strokes in a darker green
	vec2 tg = w / 1.7;
	vec2 cell = floor(tg);
	float r = h21(cell);
	if (r > 0.8) {
		vec2 base = (cell + vec2(0.25 + h21(cell + 3.0) * 0.5, 0.35 + h21(cell + 5.0) * 0.4)) * 1.7;
		vec2 q = w - base;
		float s = 0.75 + r * 0.5;
		float td = min(min(seg_d(q, vec4(0.0, 0.0, -0.17 * s, -0.3 * s)), seg_d(q, vec4(0.0, 0.0, 0.03 * s, -0.4 * s))), seg_d(q, vec4(0.0, 0.0, 0.18 * s, -0.27 * s)));
		float tuft = smoothstep(0.05 + aa, 0.05 - aa * 0.5, td);
		col = mix(col, col * 0.74, tuft * (0.8 - wild * 0.3));
	}
	// a soft ring where the arena ends
	float rim = abs(d - (ar + 1.4));
	col = mix(col, c1 * 0.85, smoothstep(0.45, 0.2, rim) * 0.3);
	for (int i = 0; i < 48; i++) {
		if (i >= n) break;
		vec4 a = sa[i];
		float ty = sc[i].x;
		float edge;   // distance inside the shape, in units (positive inside)
		if (ty < 0.5) {
			vec2 r = (w - a.xy) / a.zw;
			edge = (1.0 - length(r)) * min(a.z, a.w);
		} else if (ty < 1.5) {
			vec2 dd = a.zw - abs(w - a.xy);
			edge = min(dd.x, dd.y);
		} else {
			edge = sc[i].y - seg_d(w, a);
		}
		// far outside the shape (beyond any ragged edge): no noise needed
		if (edge < -0.6) continue;
		if (ty > 1.5) edge += (vnoise(w * 1.3 + float(i)) - 0.5) * 0.45;
		float kind = sb[i].a;
		if (kind > 3.5 && ty < 1.5) edge += (vnoise(w * 1.3 + float(i) * 7.0) - 0.5) * 0.5;   // dirt has a ragged rim
		if (edge < -aa) continue;
		vec3 c = sb[i].rgb;
		if (kind < 0.5) {
			c *= 0.95 + vnoise(w * 0.8 + float(i)) * 0.1;
		} else if (kind < 1.5) {
			vec2 g = w * vec2(1.0, 1.4);
			vec2 tc = floor(g + vec2(floor(g.y) * 0.5, 0.0));
			vec2 f = fract(g + vec2(floor(g.y) * 0.5, 0.0));
			c *= 0.92 + h21(tc) * 0.14;
			// each stone is bevelled: lit along the top and left, shaded along the bottom and right
			c *= 1.0 + 0.13 * smoothstep(0.22, 0.07, f.y) + 0.07 * smoothstep(0.12, 0.04, f.x)
				- 0.2 * smoothstep(0.72, 0.9, f.y) - 0.12 * smoothstep(0.9, 0.97, f.x);
			c *= 0.97 + vnoise(w * 3.0 + tc) * 0.06;
			float m = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y) * 0.8);
			c = mix(c * 0.6, c, smoothstep(0.025, 0.025 + aa * 1.5, m));
		} else if (kind < 2.5) {
			float drift = sin(w.x * 1.4 + TIME * 0.9) * 0.12;
			float ripple = vnoise(vec2(w.x * 0.6 + TIME * 0.25, w.y * 2.4 + drift));
			float wave = vnoise(vec2(w.x * 0.9 - TIME * 0.4, w.y * 6.2 + ripple * 2.6));
			float gleam = smoothstep(0.74, 0.89, wave) * smoothstep(0.42, 0.62, ripple);
			c *= mix(vec3(0.72, 0.86, 0.99), vec3(1.04, 1.16, 1.12), wave);
			c += vec3(0.48, 0.51, 0.45) * gleam;
			c = mix(c, vec3(0.78, 0.9, 0.96), smoothstep(0.72, 0.76, ripple) * 0.4);
			c = mix(c, c * 1.22, smoothstep(0.5, 0.3, edge));
			c = mix(c, vec3(0.88, 0.94, 0.92), smoothstep(0.2, 0.14, edge) * 0.6);
		} else if (kind < 3.5) {
			float pl = fract(w.x / 0.5);
			c *= 0.92 + h21(vec2(floor(w.x / 0.5), floor(w.y / 3.0))) * 0.14;
			c *= mix(0.66, 1.0, smoothstep(0.04, 0.04 + aa * 2.5, min(pl, 1.0 - pl)));
		} else {
			float nn = vnoise(w * 0.7 + float(i) * 3.0);
			c *= 0.93 + smoothstep(0.45, 0.55, nn) * 0.09;
			// lighter worn patches and darker damp ones, like trodden earth
			float wn = vnoise(w * 1.6 + float(i) * 5.0);
			c = mix(c, c * 1.1, smoothstep(0.66, 0.7, wn));
			c = mix(c, c * 0.88, smoothstep(0.3, 0.26, wn));
			// pebbles
			vec2 pg = w / 0.9; vec2 pc = floor(pg);
			if (h21(pc + float(i)) > 0.8) {
				float pd = length((fract(pg) - 0.5) * vec2(1.0, 1.4));
				c = mix(c, c * 0.8, smoothstep(0.14, 0.1, pd));
				c = mix(c, c * 1.12, smoothstep(0.08, 0.04, length(fract(pg) - vec2(0.48, 0.46))));
			}
			c = mix(c, c * 0.78, smoothstep(0.22, 0.12, edge));
		}
		col = mix(col, c, smoothstep(-aa, aa, edge));
	}
	COLOR = vec4(col, 1.0);
}
