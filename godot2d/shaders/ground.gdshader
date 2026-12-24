// The ground of an area, painted in a soft cartoon style: grass (or mud, stone)
// in cel-shaded patches with tufts, the darker wilds past the arena, and a list of shapes laid
// on top in order: dirt paths, stone squares, water, wooden decks.
shader_type canvas_item;

uniform vec3 c0 : source_color = vec3(0.62, 0.7, 0.42);
uniform vec3 c1 : source_color = vec3(0.54, 0.63, 0.35);
uniform float ar = 34.0;
uniform float snow = 0.0;
uniform float ink = 0.0;   // the 山水 look: a pale wash, grass drawn in dry-brush ink strokes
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

// distance inside shape i, in units (positive inside)
float inside(int i, vec2 p) {
	vec4 a = sa[i];
	if (sc[i].x < 0.5) return (1.0 - length((p - a.xy) / a.zw)) * min(a.z, a.w);
	if (sc[i].x < 1.5) { vec2 dd = a.zw - abs(p - a.xy); return min(dd.x, dd.y); }
	return sc[i].y - seg_d(p, a);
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
	// broad washes that bleed into each other, with the drag of a dry brush over them
	vec2 wq = w + (vec2(vnoise(w * 0.45), vnoise(w * 0.45 + 31.0)) - 0.5) * 1.7;
	float nz = vnoise(wq * 0.22) * 0.6 + vnoise(wq * 0.75 + 9.0) * 0.4;
	col *= 1.0 - smoothstep(0.5, 0.2, nz) * 0.15;
	col = mix(col, col * 1.1 + vec3(0.02, 0.02, 0.0) * (1.0 - snow), smoothstep(0.5, 0.8, nz));
	col *= 0.98 + 0.04 * vnoise(vec2(w.x * 0.8 + w.y * 0.25, w.y * 3.0));
	vec3 inkc = c0 * vec3(0.34, 0.38, 0.36);   // the ink, tinged with the ground's own colour
	if (ink > 0.5) {
		float lv = dot(col, vec3(0.3, 0.59, 0.11));
		col = mix(col, vec3(lv), 0.1);
		col = mix(col, vec3(0.8, 0.84, 0.68), 0.26 * (1.0 - snow));
	}
	// a nap of tiny strokes, thick in some places and worn away in others
	vec2 ng = w * vec2(3.1, 1.9);
	ng.x += floor(ng.y) * 0.37;
	vec2 nc = floor(ng);
	float nr = h21(nc);
	vec2 nf = fract(ng) - vec2(0.3 + nr * 0.4, 0.5);
	float nap = smoothstep(0.13, 0.05, abs(nf.x + nf.y * (nr - 0.5) * 0.5)) * smoothstep(0.42, 0.25, abs(nf.y)) * step(ink > 0.5 ? 0.86 : 0.45, nr);
	if (ink > 0.5) col = mix(col, inkc, nap * 0.42 * smoothstep(0.25, 0.6, nz) * (1.0 - snow * 0.7));
	else col *= 1.0 + nap * (nr > 0.75 ? 0.075 : -0.085) * smoothstep(0.25, 0.6, nz) * (1.0 - snow * 0.8);
	// clumps of blades, no two alike, gathered where the ground is lush
	vec2 tg = w / 1.35;
	vec2 cell = floor(tg);
	float r = h21(cell);
	if (r > 0.86 - 0.26 * smoothstep(0.4, 0.75, nz)) {
		float r2 = h21(cell + 3.0), r3 = h21(cell + 5.0);
		vec2 q = w - (cell + vec2(0.28 + r2 * 0.44, 0.42 + r3 * 0.4)) * 1.35;
		if (snow > 0.5) {
			// on snow: the lip of a small drift, lit above and blue below
			float arc = q.y + q.x * q.x * (0.5 + r2);
			float len = smoothstep(0.55, 0.2, abs(q.x));
			col = mix(col, vec3(1.0), smoothstep(0.09, 0.0, abs(arc + 0.05)) * len * 0.5);
			col = mix(col, col * vec3(0.84, 0.9, 0.97), smoothstep(0.16, 0.0, abs(arc - 0.08)) * len * 0.6);
		} else {
			float s = 0.55 + r2 * 0.6;
			float lean = (r3 - 0.5) * 0.24;
			float tone = 0.0, cover = 0.0;
			for (int b = 0; b < 5; b++) {
				float fb = float(b) - 2.0;
				if (b == 4 && r2 < 0.5) break;
				vec2 root = vec2(fb * 0.045, 0.0);
				vec2 tip = vec2(fb * 0.13 + lean, -0.44 + abs(fb) * 0.085 + h21(cell + fb) * 0.1) * s;
				vec2 ab = tip - root;
				float t = clamp(dot(q - root, ab) / dot(ab, ab), 0.0, 1.0);
				float on = smoothstep(aa * 0.7, -aa * 0.4, length(q - root - ab * t) - 0.045 * (1.0 - t * 0.85));
				tone = mix(tone, mix(0.7, b % 2 == 0 ? 1.12 : 0.86, t), on);
				cover = max(cover, on);
			}
			float sh = smoothstep(0.26 * s, 0.05, length(q * vec2(1.0, 2.4)));
			col *= 1.0 - sh * 0.12;
			if (ink > 0.5) col = mix(col, mix(inkc, inkc * 1.6, tone - 0.7), cover * (0.82 - wild * 0.2));
			else col = mix(col, col * tone, cover * (0.95 - wild * 0.3));
		}
	}
	// a soft ring where the arena ends
	float rim = abs(d - (ar + 1.4));
	col = mix(col, c1 * 0.85, smoothstep(0.45, 0.2, rim) * 0.3);
	for (int i = 0; i < 48; i++) {
		if (i >= n) break;
		vec4 a = sa[i];
		float ty = sc[i].x;
		float edge = inside(i, w);
		// far outside the shape (beyond any ragged edge): nothing to do
		if (edge < -1.0) continue;
		float kind = sb[i].a;
		float soft = aa;
		if (kind > 3.5) {
			// trodden earth thins out into the grass; paths that meet run into each other
			edge += (vnoise(w * 1.1) - 0.5) * 0.9 + (vnoise(w * 4.3) - 0.5) * 0.3;
			soft = 0.16;
		} else if (ty > 1.5) edge += (vnoise(w * 1.3 + float(i)) - 0.5) * 0.45;
		vec2 g = w * vec2(1.0, 1.4);
		float row = floor(g.y);
		vec2 gq = vec2(g.x + row * 0.5, g.y);
		vec2 tc = floor(gq);
		if (kind > 0.5 && kind < 1.5) {
			// paving is laid stone by stone: a stone is there or it is not, and some at the rim have gone
			float gap = h21(tc + 17.0) * 0.6 * smoothstep(0.8, 6.0, min(a.z, a.w));
			edge = inside(i, vec2(tc.x + 0.5 - row * 0.5, (row + 0.5) / 1.4)) > gap ? 1.0 : -1.0;
		}
		if (edge < -soft) continue;
		vec3 c = sb[i].rgb;
		if (kind < 0.5) {
			c *= 0.95 + vnoise(w * 0.8 + float(i)) * 0.1;
		} else if (kind < 1.5) {
			vec2 f = fract(gq);
			float th = h21(tc);
			c *= 0.9 + th * 0.17;
			c = mix(c, c * mix(vec3(1.05, 1.0, 0.93), vec3(0.94, 1.0, 1.05), h21(tc + 7.0)), 0.7);
			// each stone is bevelled: lit along the top and left, shaded along the bottom and right
			c *= 1.0 + 0.13 * smoothstep(0.22, 0.07, f.y) + 0.07 * smoothstep(0.12, 0.04, f.x)
				- 0.2 * smoothstep(0.72, 0.9, f.y) - 0.12 * smoothstep(0.9, 0.97, f.x);
			c *= 0.97 + vnoise(w * 3.0 + tc) * 0.06;
			float m = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y) * 0.8);
			m -= vnoise(w * 5.0) * 0.035;
			// a few stones have cracked across
			if (th > 0.88) c *= 1.0 - 0.28 * smoothstep(0.03 + aa, 0.02, abs(f.x - 0.35 - f.y * 0.3 - (vnoise(w * 6.0) - 0.5) * 0.22));
			// earth and moss in the joints
			vec3 joint = mix(c * 0.55, c0 * 0.62, 0.35 + 0.4 * vnoise(w * 0.5));
			c = mix(joint, c, smoothstep(0.02, 0.02 + aa * 1.5, m));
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
			// worn pale along the middle, darker and damp in the hollows
			float nn = vnoise(w * 0.5) * 0.6 + vnoise(w * 1.7 + 4.0) * 0.4;
			c *= 0.9 + nn * 0.2;
			c *= 0.98 + 0.05 * vnoise(vec2(w.x * 1.2, w.y * 5.5));
			// pebbles, each with its shadow
			vec2 pg = w / 0.62; vec2 pc = floor(pg);
			float ph = h21(pc);
			if (ph > 0.84) {
				vec2 pf = (fract(pg) - vec2(0.35 + 0.3 * h21(pc + 2.0), 0.5)) * vec2(1.0, 1.5) / (0.5 + ph * 0.7);
				c *= 1.0 - 0.24 * smoothstep(0.24, 0.13, length(pf - vec2(0.03, 0.06)));
				c = mix(c, c * 1.16 + 0.02, smoothstep(0.17, 0.12, length(pf)));
			}
			c = mix(c * 0.86, c, smoothstep(0.0, 0.7, edge));
		}
		if (kind > 3.5) { col = mix(col, c, smoothstep(-soft, soft, edge) * 0.94); continue; }
		col = mix(col, c, smoothstep(-aa, aa, edge));
	}
	COLOR = vec4(col, 1.0);
}
