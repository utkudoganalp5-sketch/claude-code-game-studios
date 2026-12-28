// Film colours: the dark parts lean to blue-green, the bright ones to orange, with more contrast.
vec3 film(vec3 c, float on) {
	c = clamp(c, 0.0, 1.0);
	float grey = dot(c, vec3(0.3, 0.55, 0.15));
	vec3 bright = mix(vec3(1.09, 1.0, 0.88), vec3(1.0, 1.0, 1.03), smoothstep(-0.02, 0.1, c.b - c.r)); // moonlight stays cold
	vec3 split = mix(vec3(0.86, 1.02, 1.12), bright, smoothstep(0.08, 0.6, grey));
	vec3 dense = c * split;
	dense = mix(dense, dense * dense * (3.0 - 2.0 * dense), 0.38);
	return mix(c, dense, on);
}
