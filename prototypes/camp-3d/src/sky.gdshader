shader_type sky;
#include "res://src/film.gdshaderinc"
uniform vec3 sun_dir = vec3(-0.3, 0.13, -0.94);
uniform sampler2D grain : filter_linear, repeat_enable;
void sky() {
	vec3 d = normalize(EYEDIR); float h = d.y; float near_sun = max(dot(d, normalize(sun_dir)), 0.0);
	vec3 low = vec3(1.15, 0.68, 0.26), mid = vec3(0.92, 0.33, 0.33), high = vec3(0.20, 0.14, 0.46), top = vec3(0.03, 0.07, 0.28);
	vec3 c = mix(low, mid, smoothstep(0.0, 0.16, h)); c = mix(c, high, smoothstep(0.10, 0.34, h)); c = mix(c, top, smoothstep(0.30, 0.75, h));
	c = mix(c, vec3(0.42, 0.22, 0.17), smoothstep(0.0, -0.08, h));
	c += vec3(1.0, 0.44, 0.10) * pow(near_sun, 14.0) * 0.30 + vec3(1.2, 0.72, 0.30) * pow(near_sun, 160.0) * 0.8;
	if (h > 0.005) {
		vec2 p = vec2(atan(d.x, -d.z) * 2.6, h * 15.0); float n = 0.62 * texture(grain, p * vec2(0.055, 0.075)).r + 0.38 * texture(grain, p * vec2(0.16, 0.24) + 0.4).r;
		float cloud = smoothstep(0.46, 0.70, n) * smoothstep(0.02, 0.09, h) * (1.0 - smoothstep(0.34, 0.6, h));
		c = mix(c, mix(vec3(0.46, 0.17, 0.40), vec3(1.25, 0.55, 0.30), pow(near_sun, 5.0) * 0.8 + 0.12), cloud * 0.62);
	}
	if (h > 0.2) { // the first stars
		vec2 q = vec2(atan(d.x, -d.z), h) * 46.0; vec2 cell = floor(q); vec4 r = texture(grain, cell * 0.137);
		float s = fract(sin(dot(cell, vec2(12.9, 78.2))) * 43758.5); vec2 o = fract(q) - 0.5;
		c += vec3(0.8, 0.85, 1.0) * step(0.82, s) * smoothstep(0.07, 0.0, length(o)) * smoothstep(0.2, 0.5, h) * (0.6 + 0.4 * sin(TIME * 2.0 + s * 90.0));
	}
	c += vec3(14.0, 10.0, 5.0) * smoothstep(0.99925, 0.99955, near_sun);
	COLOR = film(c);
}
