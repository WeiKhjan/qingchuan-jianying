shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;

// The three rings are already far into the exponential fog. Paint their
// own recession so a pale horizon doesn't flatten them into one silhouette.
uniform vec3 haze : source_color;
uniform vec3 ink : source_color;
varying vec3 ridge;

void vertex() {
	ridge = VERTEX;
}

void fragment() {
	float layer = clamp((length(ridge.xz) - 125.0) / 102.0, 0.0, 1.0);
	float height = smoothstep(0.0, 19.0 + layer * 30.0, ridge.y);
	float valley = sin(dot(ridge.xz, vec2(0.21, 0.37)) + ridge.y * 0.24);
	float mist = 0.18 + 0.45 * layer + (1.0 - height) * 0.25 + valley * height * 0.035;
	ALBEDO = mix(ink, haze, mist);
}
