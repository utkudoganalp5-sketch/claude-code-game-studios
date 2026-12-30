// The film curve, applied where the colour is made: nothing brighter than white leaves a shader, so
// the picture looks the same at every resolution.
vec3 film_curve(vec3 x) { return (x * (0.88 * x + 0.06) + 0.002) / (x * (0.88 * x + 0.60) + 0.06) - 0.0333; }
vec3 film(vec3 c) {
	c = film_curve(c * 1.3) / film_curve(vec3(5.0)); c = mix(vec3(dot(c, vec3(0.30, 0.59, 0.11))), c, 1.38);
	return clamp(c * c * 0.35 + c * 0.76, 0.0, 1.0);
}
