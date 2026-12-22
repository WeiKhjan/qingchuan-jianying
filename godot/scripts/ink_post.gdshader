shader_type spatial;
// Ink-wash outlines for PC (Forward+): a brush line where the depth jumps (silhouettes)
// or the surface turns sharply (creases), fading into the haze with distance.
// Drawn last on a quad that covers the screen and multiplied over the picture, so
// clouds, water and effects underneath stay as they are.
// (The colour grade is a lookup table on the Environment, see main.gd.)
render_mode unshaded, blend_mul, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D normal_tex : hint_normal_roughness_texture, filter_nearest;
uniform vec3 ink : source_color = vec3(0.16, 0.13, 0.12);
uniform float strength = 0.85;      // how dark the lines are
uniform float width = 1.35;         // line width at 1080 lines of screen
uniform float far_fade = 60.0;      // lines thin out into the haze by this distance

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

float lin_depth(vec2 uv, mat4 inv_proj) {
	float d = texture(depth_tex, uv).r;
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, d, 1.0);
	return -v.z / v.w;
}

vec3 nrm(vec2 uv) {
	return normalize(texture(normal_tex, uv).xyz * 2.0 - 1.0);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 px = width * max(VIEWPORT_SIZE.y / 1080.0, 0.75) / VIEWPORT_SIZE;
	float d0 = lin_depth(uv, INV_PROJECTION_MATRIX);
	vec3 n0 = nrm(uv);
	// Leaves say so with full roughness: a brush draws the crown, not every leaf in it.
	bool leaf = texture(normal_tex, uv).w > 0.985;
	float edge = 0.0;
	vec2 offs[4] = vec2[](vec2(1.0, 1.0), vec2(-1.0, 1.0), vec2(1.0, -1.0), vec2(-1.0, -1.0));
	for (int i = 0; i < 4; i++) {
		vec2 o = uv + offs[i] * px;
		float d = lin_depth(o, INV_PROJECTION_MATRIX);
		// Only the nearer side of a silhouette gets the line; the test is relative to
		// distance so flat ground seen at a glancing angle stays clean.
		float dd = (d - d0) / max(d0, 0.1);
		edge = max(edge, smoothstep(0.04, 0.12, dd));
		// Creases: only strong turns, so bumpy textures do not fill with lines.
		if (leaf) continue;
		float nd = 1.0 - dot(n0, nrm(o));
		edge = max(edge, smoothstep(0.55, 0.95, nd) * 0.55);
	}
	if (leaf) edge *= 0.4;
	// Sky has no lines; far things fade into the mist.
	edge *= 1.0 - smoothstep(far_fade * 0.3, far_fade, d0);
	// A brush line is a little uneven.
	edge *= strength * (0.8 + 0.4 * hash(floor(uv * VIEWPORT_SIZE / 3.0)));
	ALBEDO = mix(vec3(1.0), ink * 1.4, edge);
}
