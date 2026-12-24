// Broad vegetation and soil masks share a perceptual range. Texture samples
// arrive in sRGB on Compatibility and in linear space on Forward+ and Mobile.
vec2 soil_masks(float broad, float litter, float wide) {
	vec3 g = vec3(broad, litter, wide);
	if (!OUTPUT_IS_SRGB) g = pow(max(g, vec3(0.0)), vec3(1.0 / 2.2));
	return clamp(vec2(g.x * 1.9 + g.y * 0.55 - 0.72, (g.z - 0.3) * 2.2), 0.0, 1.0);
}
