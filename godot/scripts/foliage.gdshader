shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 backlight : source_color = vec3(1.0, 0.75, 0.82);
uniform vec3 tint : source_color = vec3(1.0);
uniform float sway = 0.06;
uniform float snow = 0.0;        // snow lying on what faces the sky

// COLOR.r = baked ambient occlusion, COLOR.g = how much this vertex sways.
varying float ao;
varying float skyward;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * 1.1 + w.x * 0.35 + w.z * 0.27;
	float k = COLOR.g;
	VERTEX.x += sin(t) * sway * k * 0.9;
	VERTEX.z += cos(t * 0.8 + 1.3) * sway * k * 0.6;
	VERTEX.y += sin(t * 1.7) * sway * k * 0.15;
	ao = COLOR.r;
	skyward = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
}

void fragment() {
	vec4 c = texture(albedo_tex, UV);
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	// Leaves that hang in front of the lens thin out, so a tree never hides the fight.
	// They go a tuft at a time, in the world's own space, so it reads as gaps between boughs.
	if (!IN_SHADOW_PASS) {
		vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz * 5.5;
		float gap = 0.5 + 0.25 * (sin(w.x + 1.7 * sin(w.y * 1.3)) + sin(w.z * 1.2 + 1.9 * sin(w.x * 0.8 + w.y)));
		if (smoothstep(2.6, 5.2, -VERTEX.z) <= gap * 0.98 + 0.01) discard;
	}
	ALBEDO = c.rgb * tint * mix(0.55, 1.0, ao);
	if (snow > 0.0) {
		float lie = smoothstep(0.62, 0.95, skyward * 0.55 + (1.0 - UV.y) * 0.5 + (c.g - 0.4) * 1.1);
		ALBEDO = mix(ALBEDO, vec3(0.66, 0.74, 0.86), lie * snow);
	}
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	ROUGHNESS = 1.0;             // also tells the ink pass this is foliage (see ink_post)
	SPECULAR = 0.3;
	BACKLIGHT = backlight * 0.6 * ao;
	AO = ao;
	AO_LIGHT_AFFECT = 0.4;
}
