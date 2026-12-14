// The ground of an area, drawn as pixel art: grass (or mud, stone) in a few
// dithered shades, the darker wilds past the arena, and a list of shapes laid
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
float bayer4(vec2 p) {
	int x = int(mod(p.x, 4.0)); int y = int(mod(p.y, 4.0));
	int i = x + y * 4;
	float m[16] = float[](0.,8.,2.,10.,12.,4.,14.,6.,3.,11.,1.,9.,15.,7.,13.,5.);
	return m[i] / 16.0;
}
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
	vec2 px = floor(origin + UV * size);         // world pixels
	vec2 w = (px + 0.5) / 16.0;                  // world units
	float d = length(w);
	// grass shades, like the web version's vertex colours
	float v = 0.5 + 0.5 * sin(w.x * 0.29 + w.y * 0.07 + sin(w.y * 0.13) * 2.0) * cos(w.y * 0.25 - w.x * 0.11);
	float dry = clamp(sin(w.x * 0.07 - w.y * 0.05 + 1.0) * 1.4 - 0.4, 0.0, 1.0);
	float wild = smoothstep(ar + 2.0, ar + 14.0, d);
	float q = floor(v * 3.0 + bayer4(px) * 0.9) / 3.0;
	vec3 col = mix(c0, c0 * 0.78, q * 0.7);
	col = mix(col, mix(c0, vec3(0.78, 0.7, 0.54), 0.35), floor(dry * 2.0 + bayer4(px + 2.0)) / 2.0 * 0.5);
	col = mix(col, c1 * 0.8, floor(wild * 3.0 + bayer4(px)) / 3.0);
	// clumps of lighter and darker grass, dithered into a few steps
	float nz = vnoise(w * 0.33) * 0.6 + vnoise(w * 1.05 + 9.0) * 0.4;
	float sh = floor(nz * 4.0 + bayer4(px + 1.0) - 0.5) / 4.0;
	col *= mix(0.86, 1.07, clamp(sh, 0.0, 1.0));
	// little blades of grass: a light tip over a dark stem
	vec2 cell = floor(px / vec2(3.0, 4.0));
	vec2 loc = px - cell * vec2(3.0, 4.0);
	float r = h21(cell);
	if (r > 0.62 && loc.x == floor(h21(cell + 3.0) * 3.0)) {
		if (loc.y == 0.0) col = mix(col, c0 * 1.22, 0.7 * (1.0 - wild * 0.5));
		else if (loc.y == 1.0) col *= 0.8;
	}
	float hh = h21(px);
	if (hh > 0.975) col *= 1.1;
	else if (hh < 0.02) col *= 0.88;
	// a soft ring where the arena ends
	float rim = abs(d - (ar + 1.4));
	if (rim < 0.35) col = mix(col, c1 * 0.85, 0.35);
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
			float wob = (h21(floor(px / 3.0)) - 0.5) * 0.25;
			edge = sc[i].y + wob - seg_d(w, a);
		}
		if (edge < 0.0) continue;
		vec3 c = sb[i].rgb;
		float kind = sb[i].a;
		if (kind < 0.5) {
			float nn = h21(px + float(i));
			c *= (nn > 0.9 ? 1.08 : (nn < 0.08 ? 0.9 : 1.0));
		} else if (kind < 1.5) {
			vec2 g = w * vec2(1.0, 1.4);
			vec2 cell = floor(g + vec2(floor(g.y) * 0.5, 0.0));
			vec2 f = fract(g + vec2(floor(g.y) * 0.5, 0.0));
			c *= 0.94 + h21(cell) * 0.12;
			if (f.x < 0.07 || f.y < 0.1) c *= 0.78;
		} else if (kind < 2.5) {
			float lines = h21(vec2(floor(px.y / 2.0), floor((px.x + TIME * 6.0 + px.y * 3.0) / 14.0)));
			if (lines > 0.94) c = mix(c, vec3(0.75, 0.88, 0.95), 0.45);
			if (edge < 0.18) c = mix(c, vec3(0.86, 0.92, 0.9), 0.5);
			else if (edge < 0.4) c *= 1.25;
		} else if (kind < 3.5) {
			float pl = fract(w.x / 0.45);
			c *= 0.92 + h21(vec2(floor(w.x / 0.45), floor(w.y / 3.0))) * 0.14;
			if (pl < 0.12) c *= 0.7;
		} else {
			float nn = h21(px + float(i) * 3.0);
			c *= 0.95 + floor(nn * 3.0) * 0.04;
			if (nn > 0.97) c *= 0.82;
			if (edge < 0.12) c = mix(c, col, 0.5);
		}
		col = c;
	}
	COLOR = vec4(col, 1.0);
}
