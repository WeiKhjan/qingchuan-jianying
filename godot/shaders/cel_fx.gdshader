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
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 col : source_color = vec4(0.5, 0.75, 1.0, 1.0);
uniform int mode = 0;
uniform float t = 0.0;        // 0..1 over the effect's life
uniform float steps = 8.0;    // drawings over the life
uniform float seed = 0.0;
uniform float flip = 0.0;
uniform float span = 1.0;     // beam: length in metres

varying vec3 lp;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	lp = VERTEX;
	if (mode == 4) {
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
	vec3 deep = col.rgb * col.rgb * 0.72;
	vec3 core = vec3(1.25);
	float tone = -1.0;   // -1 empty, 0 deep, 1 bright, 2 core
	if (mode == 0) {
		float u = UV.x; float v = UV.y;
		// One side thick, the other thin; the band thins as it travels out.
		float side = 0.5 + 0.5 * sin(u * 6.2832 + seed * 6.2832);
		float thick = mix(0.18, 0.95, side) * (1.0 - ts * 0.75) + 0.05;
		float inner = 1.0 - thick * (0.85 + 0.3 * noise(vec2(u * 18.0, hold)));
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
		float head = ts * 1.6;
		float behind = head - u;   // 0 at the head, growing toward the tail
		if (behind > 0.0 && behind < 0.95 && u > 0.0) {
			float taper = pow(sin(clamp(u, 0.0, 1.0) * 3.14159), 0.7);
			float body = smoothstep(0.95, 0.15, behind);
			float thick = taper * body * (1.0 - ts * 0.45);
			float inner = 1.0 - thick * 0.95;
			if (v > inner) {
				float k = (v - inner) / max(1.0 - inner, 0.001);
				tone = k > 0.82 ? 2.0 : (k > 0.4 ? 1.0 : 0.0);
				// The tail splits into separate strokes.
				float n = noise(vec2(u * 22.0 + seed * 5.0, v * 4.0 + hold * 0.31));
				if (n < behind * 0.9 + ts * 0.5 - 0.35) tone = -1.0;
			}
		}
	} else if (mode == 2) {
		float along = lp.z / max(span, 0.01);
		float across = abs(UV.x - 0.5) * 2.0;
		float reach = clamp(ts / 0.3, 0.0, 1.0);
		float w = (1.0 - ts * 0.8) * (0.75 + 0.25 * noise(vec2(along * 9.0, hold)));
		if (along < reach && across < w) {
			float k = 1.0 - across / max(w, 0.001);
			tone = k > 0.72 ? 2.0 : (k > 0.35 ? 1.0 : 0.0);
			float n = noise(vec2(along * 14.0 + seed * 7.0, across * 2.0 + hold * 0.41));
			if (n < ts * 1.1 - 0.3) tone = -1.0;
		}
	} else if (mode == 3) {
		float u = UV.x; float v = UV.y;
		float step_t = floor(TIME * 14.0) + seed * 13.0;
		float taper = pow(sin(clamp(u, 0.0, 1.0) * 3.14159), 0.6);
		float inner = 1.0 - taper * (0.8 + 0.2 * noise(vec2(u * 10.0, step_t)));
		if (v > inner) {
			float k = (v - inner) / max(1.0 - inner, 0.001);
			tone = k > 0.78 ? 2.0 : (k > 0.38 ? 1.0 : 0.0);
		}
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
	ALBEDO = tone > 1.5 ? core : (tone > 0.5 ? bright : deep);
	ALPHA = col.a * (tone > 0.5 ? 1.0 : 0.88);
}
