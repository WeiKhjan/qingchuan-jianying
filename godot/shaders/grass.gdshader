shader_type spatial;
// Grass tufts and wild flowers drawn as MultiMesh instances.
// Vertex COLOR.r: 0 at the root, 1 at the tip. COLOR.g: a per-blade shade.
// COLOR.b: 1 on flower petals. Tints come from the instance's place in the
// world (not per-instance data, which the compatibility renderer drops):
// flowers in a 2.5 m cell share one of the three petal colours, so they grow
// in drifts.
// Normals point up, so the grass is lit like the ground it grows from and
// melts into it at the root. It writes no depth, so the ink outline pass does
// not trace every blade. Blades sway with the wind and shrink away with
// distance instead of popping out.
render_mode cull_disabled, shadows_disabled, depth_draw_never;

uniform vec3 root_col : source_color = vec3(0.3, 0.34, 0.18);
uniform vec3 tip_col : source_color = vec3(0.62, 0.7, 0.34);
uniform float sway = 0.1;
uniform float far = 36.0;
uniform vec3 petal_a : source_color = vec3(1.0);
uniform vec3 petal_b : source_color = vec3(1.0, 0.85, 0.3);
uniform vec3 petal_c : source_color = vec3(0.86, 0.6, 0.85);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

varying float h;
varying float shade;
varying float petal;
varying vec3 tint;

void vertex() {
	h = COLOR.r;
	shade = COLOR.g;
	petal = COLOR.b;
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	if (petal > 0.5) {
		float hv = hash(floor(w.xz / 2.5));
		tint = hv < 0.34 ? petal_a : (hv < 0.67 ? petal_b : petal_c);
		tint *= 0.92 + 0.16 * hash(w.xz);
	} else {
		float v = (hash(w.xz * 1.7) - 0.5) * 0.12;
		tint = vec3(1.0 + v, 1.0 + v * 0.5, 1.0 - v);
	}
	float d = length(w - CAMERA_POSITION_WORLD);
	float keep = 1.0 - smoothstep(far * 0.7, far, d);
	VERTEX *= keep;
	float t = TIME * 1.5 + w.x * 0.37 + w.z * 0.29;
	float k = h * h * sway;
	VERTEX.x += (sin(t) + 0.4 * sin(t * 2.3 + 1.1)) * k;
	VERTEX.z += cos(t * 0.8 + 0.7) * k * 0.7;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	vec3 grass = mix(root_col, tip_col, h) * (0.85 + 0.3 * shade) * tint;
	ALBEDO = petal > 0.5 ? tint : grass;
	ROUGHNESS = 0.92;
	SPECULAR = 0.15;
	BACKLIGHT = vec3(0.25, 0.3, 0.12) * h;
	AO = mix(0.8, 1.0, h);
	AO_LIGHT_AFFECT = 0.5;
}
