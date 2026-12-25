shader_type spatial;
// Anime-style "pigment" for combat effects: three flat tones (white core,
// bright colour, deep colour) with hard edges, no lighting, drawn on the
// mix blend so the deep tone is not washed out by bright ground or sky.
// Time moves in steps like hand-drawn frames, and the shape breaks up with
// noise as it dies instead of fading evenly.
//   mode 0  ring    ground pressure front, thick on one side and thin on the other
//   mode 1  slash   crescent drawn from one end to the other
//   mode 2  beam    straight band (thrusts, beams), reaches its length fast
//   mode 3  bolt    flying blade, its edge shimmers in steps
//   mode 4  burst   camera-facing pressure ring with speed lines (second impulse of a hit)
//   mode 5  star    camera-facing burst of tapered rays (the flash of a hit)
//   mode 6  gather  camera-facing streaks drawn in to a point (force gathering before a blow)
//   mode 7  wake    long streaks that run back from the front end (charges, tails, things falling)
// `elem` (see ElemFx) shapes the edges: tongues for fire, teeth for ice, waves for water ...
// `foe` turns the outline blood-dark, so a blow aimed at the hero never looks like his own.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 col : source_color = vec4(0.5, 0.75, 1.0, 1.0);
uniform int mode = 0;
uniform float t = 0.0;        // 0..1 over the effect's life
uniform float steps = 8.0;    // drawings over the life
uniform float seed = 0.0;
uniform float flip = 0.0;
uniform float span = 1.0;     // beam: length in metres
uniform int elem = 0;
uniform float foe = 0.0;

varying vec3 lp;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float tri(float x) { return 1.0 - abs(fract(x) * 2.0 - 1.0); }
// How far the edge licks out at x (in about 0..1), by element; `hold` is the current drawing.
float lick(float x, float hold) {
	if (elem == 1) { return pow(noise(vec2(x * 13.0, hold * 0.9)), 1.4) * 0.8 + noise(vec2(x * 31.0, hold)) * 0.35; }
	if (elem == 2) { return tri(x * 9.0 + seed) * (0.4 + 0.6 * hash(vec2(floor(x * 9.0 + seed), seed))); }
	if (elem == 3) { return 0.5 + 0.32 * sin(x * 24.0 + hold * 1.3) + 0.18 * sin(x * 53.0 - hold); }
	if (elem == 4) { return smoothstep(0.2, 0.8, noise(vec2(x * 8.0, hold * 0.3))); }
	if (elem == 5) { return pow(tri(x * 14.0 + seed), 4.0); }
	if (elem == 6) { return noise(vec2(x * 7.0 - hold * 0.4, hold * 0.35)); }
	if (elem == 10) { return pow(tri(x * 6.0 + noise(vec2(x * 4.0, seed)) * 1.4), 2.0); }
	return 0.35 + 0.3 * noise(vec2(x * 20.0, hold));
}

void vertex() {
	lp = VERTEX;
	if (mode == 4 || mode == 5 || mode == 6) {
		// Face the camera, keeping the node's scale.
		float s = length(MODEL_MATRIX[0].xyz);
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
	}
}

void fragment() {
	// Stepped time: the shape holds for a drawing, then jumps to the next.
	float ts = min(floor(t * steps + 0.001) / steps, 1.0);
	float hold = floor(t * steps + 0.001) + seed * 17.0;
	vec3 bright = col.rgb;
	vec3 deep = mix(col.rgb * col.rgb * 0.72, vec3(0.42, 0.012, 0.03), foe * 0.62);
	vec3 ink = mix(col.rgb * col.rgb * 0.16, vec3(0.13, 0.0, 0.012), foe);
	vec3 core = mix(vec3(1.7), col.rgb * 1.2 + 0.75, 0.45);
	float tone = -1.0;   // -1 empty, 0 deep, 1 bright, 2 core, 3 dark outline
	if (mode == 0) {
		float u = UV.x; float v = UV.y;
		// One side thick, the other thin; the band thins as it travels out.
		float side = 0.5 + 0.5 * sin(u * 6.2832 + seed * 6.2832);
		float thick = mix(0.18, 0.95, side) * (1.0 - ts * 0.75) + 0.05;
		float inner = 1.0 - thick * (0.7 + 0.5 * lick(u * 2.0, hold));
		if (v > inner) {
			float k = (v - inner) / max(1.0 - inner, 0.001);
			tone = k > 0.8 ? 2.0 : (k > 0.42 ? 1.0 : 0.0);
		}
		// Gaps open up as it dies.
		float n = noise(vec2(u * 26.0 + seed * 9.0, v * 3.0 + hold * 0.37));
		if (n < ts * 1.05 - 0.25) tone = -1.0;
	} else if (mode == 1) {
		float u = mix(UV.x, 1.0 - UV.x, flip);
		float v = UV.y;
		float head = ts * 1.9 + 0.12;
		float behind = head - u;   // 0 at the head, growing toward the tail
		if (behind > 0.0 && behind < 1.25) {
			float taper = pow(max(sin(clamp(u, 0.0, 1.0) * 3.14159), 0.0), 0.55);
			float body = 1.0 - smoothstep(0.25, 1.25, behind);
			float tip = smoothstep(0.0, 0.1, behind);
			float force = taper * body * tip * mix(0.61 + 0.13 * taper, 1.0, foe);
			if (v > 1.0) {
				// the sheet stands up along the edge, so the cut is seen from low and from behind
				float q = (v - 1.0) / 0.35;
				float top = force * (0.45 + 0.75 * lick(u, hold)) * (1.0 - ts * 0.5);
				if (q < top) { tone = q > top * 0.82 ? 0.0 : (q > top * 0.42 ? 1.0 : 2.0); }
			} else {
				float thick = force * (0.5 + 0.4 * lick(u, hold)) * (1.0 - ts * 0.4);
				float inner = 1.0 - thick * 0.85;
				if (v > inner) {
					float k = (v - inner) / max(1.0 - inner, 0.001);
					tone = k > 0.74 ? 2.0 : (k > 0.36 ? 1.0 : (k > 0.1 ? 0.0 : 3.0));
				} else {
					// fine strokes drawn inside the sweep, each its own length
					float lane = floor(v * 15.0);
					float pick = hash(vec2(lane, seed * 7.0));
					float mid = abs(fract(v * 15.0) - 0.5);
					if (pick > 0.42 && v > 0.1 && behind < 0.25 + pick * 0.7 && mid < 0.24 * force) { tone = pick > 0.8 ? 2.0 : 1.0; }
				}
			}
			// The tail splits into separate strokes.
			float n = noise(vec2(u * 20.0 + seed * 5.0, v * 5.0 + hold * 0.31));
			if (n < behind * 0.8 + ts * 0.5 - 0.5) tone = -1.0;
		}
	} else if (mode == 2) {
		float along = lp.z / max(span, 0.01);
		float across = abs(UV.x - 0.5) * 2.0;
		float reach = clamp(ts / 0.3, 0.0, 1.0);
		float w = (1.0 - ts * 0.8) * (0.62 + 0.4 * lick(along * 0.6, hold)) * smoothstep(1.02, 0.86, along / max(reach, 0.01) * 0.98);
		if (along < reach && across < w) {
			float k = 1.0 - across / max(w, 0.001);
			tone = k > 0.66 ? 2.0 : (k > 0.32 ? 1.0 : (k > 0.12 ? 0.0 : 3.0));
			float n = noise(vec2(along * 14.0 + seed * 7.0, across * 2.0 + hold * 0.41));
			if (n < ts * 1.1 - 0.3) tone = -1.0;
		}
	} else if (mode == 3) {
		float u = UV.x; float v = UV.y;
		float step_t = floor(TIME * 14.0) + seed * 13.0;
		float taper = pow(max(sin(clamp(u, 0.0, 1.0) * 3.14159), 0.0), 0.6);
		float inner = 1.0 - taper * (0.6 + 0.4 * lick(u, step_t));
		if (v > 1.0) {
			if ((v - 1.0) / 0.35 < taper * 0.9 * lick(u, step_t)) { tone = 1.0; }
		} else if (v > inner) {
			float k = (v - inner) / max(1.0 - inner, 0.001);
			tone = k > 0.72 ? 2.0 : (k > 0.36 ? 1.0 : (k > 0.12 ? 0.0 : 3.0));
		}
	} else if (mode == 5) {
		vec2 p = UV * 2.0 - 1.0;
		float r = length(p);
		float a = atan(p.y, p.x) + seed * 6.2832;
		float grow = 0.55 + 0.45 * smoothstep(0.0, 0.4, ts);
		// two long rays across the blow, then a crowd of short ones
		float lane = floor(a / 6.2832 * 11.0);
		float off = abs(fract(a / 6.2832 * 11.0) - 0.5) * 2.0;
		float len = (0.3 + 0.34 * hash(vec2(lane, seed * 5.0))) * grow;
		float long_ray = pow(abs(cos(a - seed * 3.0)), 60.0) * grow + pow(abs(sin(a - seed * 3.0)), 90.0) * 0.62 * grow;
		float edge = max(len * (1.0 - off * 0.94), long_ray);
		edge = max(edge, (0.2 + 0.1 * lick(a / 6.2832, hold)) * grow);
		edge *= 1.0 - smoothstep(0.45, 1.0, ts) * 0.75;
		float hollow = smoothstep(0.4, 1.0, ts) * 0.34;       // it opens from the middle as it goes
		if (r < edge && r > hollow) {
			float k = r / max(edge, 0.001);
			tone = k < 0.6 ? 2.0 : (k < 0.86 ? 1.0 : 0.0);
		}
	} else if (mode == 6) {
		vec2 p = UV * 2.0 - 1.0;
		float r = length(p);
		float a = atan(p.y, p.x) + seed * 6.2832;
		float lane = floor(a / 6.2832 * 28.0);
		float off = abs(fract(a / 6.2832 * 28.0) - 0.5) * 2.0;
		float pick = hash(vec2(lane, seed * 3.0));
		float run = fract(pick * 3.0 - t * 2.6);              // 1 at the rim, 0 at the point
		float d = r - run * 0.95;
		if (pick > 0.3 && r > 0.12 && d > 0.0 && d < 0.3 * (0.3 + r) && off < 0.2 * (1.0 - d * 2.6) && t < 0.96) { tone = 1.0; }
		float glint = 0.1 + 0.26 * t * t;
		float star = max(glint * 0.55, glint * 1.9 * (pow(abs(cos(a * 2.0)), 40.0)));
		if (r < star) { tone = r < star * 0.7 ? 2.0 : 1.0; }
	} else if (mode == 7) {
		float along = UV.y;                                   // 1 at the front
		float across = abs(UV.x - 0.5) * 2.0;
		float lane = floor(UV.x * 9.0);
		float pick = hash(vec2(lane, seed * 9.0));
		float lm = abs(fract(UV.x * 9.0) - 0.5) * 2.0;
		float tail = (0.5 + 0.5 * pick) * (1.0 - across * 0.45);
		float front = 1.0 - across * across * 0.3;
		float age = (front - along) / max(tail, 0.01);
		if (pick > 0.22 && age > ts * 0.9 && age < 1.0 && lm < (1.0 - age * age) * 1.05 * (1.0 - ts * 0.5)) {
			tone = age < 0.3 && across < 0.5 ? 2.0 : (age < 0.86 ? 1.0 : 0.0);
		}
		if (tone > -0.5 && noise(vec2(UV.x * 18.0, along * 9.0 + hold)) < ts * 0.9 - 0.25) { tone = -1.0; }
	} else {
		vec2 p = UV * 2.0 - 1.0;
		float r = length(p);
		float a = atan(p.y, p.x);
		float rr = mix(0.3, 0.92, ts);
		float side = 0.5 + 0.5 * sin(a + seed * 6.2832);
		float th = mix(0.05, 0.22, side) * (1.0 - ts * 0.7);
		float jag = 0.04 * noise(vec2(a * 5.0, hold));
		if (r < rr + jag && r > rr - th) {
			float k = (r - (rr - th)) / max(th + jag, 0.001);
			tone = k > 0.7 ? 2.0 : (k > 0.3 ? 1.0 : 0.0);
		}
		// Speed lines thrown out past the ring for the first drawings.
		float lane = floor((a + 3.14159) / 6.2832 * 14.0);
		float pick = hash(vec2(lane, seed * 3.0));
		float centre = (lane + 0.5) / 14.0 * 6.2832 - 3.14159;
		float off = abs(a - centre) * r;
		if (ts < 0.6 && pick > 0.55 && r > rr && r < rr + 0.45 * (1.0 - ts) * pick && off < 0.025 * (1.0 - r * 0.5))
			tone = 1.0;
		float n = noise(vec2(a * 4.0 + seed, r * 6.0 + hold * 0.5));
		if (n < ts * 1.1 - 0.35) tone = -1.0;
	}
	if (tone < 0.0) discard;
	ALBEDO = tone > 2.5 ? ink : (tone > 1.5 ? core : (tone > 0.5 ? bright : deep));
	ALPHA = col.a * (tone > 0.5 && tone < 2.5 ? 1.0 : 0.88);
	if (mode == 1 && tone < 1.5) { ALPHA *= mix(0.62, 0.82, foe); }       // the foe behind a cut still shows through
}
