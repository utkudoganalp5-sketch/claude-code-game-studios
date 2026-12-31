shader_type sky;
#include "res://src/film.gdshaderinc"
uniform vec3 sun_dir = vec3(-0.3, 0.13, -0.94);
uniform float dark = 0.0; // night
uniform vec3 moon_dir = vec3(-0.30, 0.235, -0.925);
uniform float mouth = 0.0; // 1: no moon but the mouth of the well, far above
uniform sampler2D grain : filter_linear, repeat_enable;
vec3 night_sky(vec3 d) {
	float h = d.y; float near_moon = max(dot(d, normalize(moon_dir)), 0.0);
	vec3 c = mix(vec3(0.13, 0.22, 0.42), vec3(0.055, 0.10, 0.27), smoothstep(0.0, 0.22, h)); c = mix(c, vec3(0.012, 0.022, 0.085), smoothstep(0.16, 0.7, h));
	c += vec3(0.20, 0.34, 0.62) * pow(near_moon, 9.0) * 0.55 + vec3(0.5, 0.68, 1.0) * pow(near_moon, 220.0) * 0.55;
	vec2 a = vec2(atan(d.x, -d.z), h);
	float band = exp(-pow((h - 0.36 - a.x * 0.35) * 4.5, 2.0)); float dust = texture(grain, a * vec2(0.5, 0.9)).r; // the river of stars
	c += vec3(0.16, 0.18, 0.34) * band * smoothstep(0.35, 0.75, dust) * 0.75;
	for (int k = 0; k < 2; k++) {
		float size = k == 0 ? 38.0 : 85.0; vec2 q = a * size; vec2 cell = floor(q); float s = fract(sin(dot(cell, vec2(12.9, 78.2)) + float(k)) * 43758.5);
		vec2 o = fract(q) - 0.5 - 0.5 * (vec2(fract(s * 91.7), fract(s * 47.3)) - 0.5);
		c += mix(vec3(0.7, 0.82, 1.0), vec3(1.0, 0.86, 0.7), fract(s * 7.7)) * step(0.72 - 0.12 * band, s) * smoothstep(k == 0 ? 0.075 : 0.10, 0.0, length(o)) * smoothstep(0.03, 0.2, h) * (0.65 + 0.35 * sin(TIME * 1.7 + s * 90.0));
	}
	vec2 p = vec2(a.x * 2.6, h * 15.0); float n = 0.62 * texture(grain, p * vec2(0.055, 0.075)).r + 0.38 * texture(grain, p * vec2(0.16, 0.24) + 0.4).r;
	c = mix(c, mix(vec3(0.05, 0.08, 0.19), vec3(0.45, 0.58, 0.85), pow(near_moon, 6.0)), smoothstep(0.50, 0.74, n) * smoothstep(0.02, 0.09, h) * (1.0 - smoothstep(0.3, 0.5, h)) * 0.7);
	vec3 across = normalize(cross(normalize(moon_dir), vec3(0.0, 1.0, 0.0))); vec2 m = vec2(dot(d, across), dot(d, cross(across, normalize(moon_dir)))) / 0.058;
	float disc = smoothstep(1.0, 0.96, length(m)) * step(0.0, dot(d, moon_dir)); float seas = texture(grain, m * 0.10 + 0.55).r;
	if (mouth > 0.5) {
		c = mix(c, c * vec3(0.45, 1.25, 1.0) + vec3(0.0, 0.012, 0.012), 0.85); vec2 q = m * 0.62; float l = length(q); float turn = atan(q.y, q.x) / 6.28318 * 26.0; float front = step(0.0, dot(d, moon_dir)); float px = 0.012;
		float which = floor(turn); float in_stone = fract(turn); float own = fract(sin(which * 91.7) * 437.5); float broken = texture(grain, q * 0.55).r - 0.5;
		float inner = 1.0 + 0.05 * (own - 0.5) + 0.05 * broken, outer = 1.34 + 0.09 * (fract(own * 7.3) - 0.5) + 0.05 * broken; // a ring of worn stones
		float joint = smoothstep(0.0, 0.07, in_stone) * smoothstep(1.0, 0.93, in_stone); float rim = smoothstep(inner - px, inner + px, l) * smoothstep(outer + px, outer - px, l);
		vec3 stone = vec3(0.020, 0.055, 0.062) * (0.7 + 0.8 * own) * (0.6 + 0.9 * texture(grain, q * 1.3).r) + vec3(0.36, 0.62, 0.58) * smoothstep(inner + 0.09, inner, l) * (0.5 + 0.5 * own);
		vec3 day = mix(vec3(1.10, 1.30, 1.22), vec3(0.62, 1.02, 1.05), smoothstep(0.2, 1.0, l)) * (0.9 + 0.2 * texture(grain, q * 0.2).r);
		c += vec3(0.10, 0.24, 0.23) * front * smoothstep(3.4, 1.0, l);
		c = mix(c, vec3(0.008, 0.02, 0.026), front * smoothstep(outer + 0.05, outer, l)); c = mix(c, stone, front * rim * joint);
		return mix(c, day, front * smoothstep(inner + px, inner - px, l));
	}
	return mix(c, vec3(1.05, 1.12, 1.2) * (0.72 + 0.5 * smoothstep(0.35, 0.65, seas)) * (0.75 + 0.25 * sqrt(max(0.0, 1.0 - dot(m, m)))), disc);
}
void sky() {
	vec3 d = normalize(EYEDIR); vec3 by_night = dark > 0.0 ? night_sky(d) : vec3(0.0); if (dark >= 1.0) { COLOR = film(by_night); } else { float h = d.y; float near_sun = max(dot(d, normalize(sun_dir)), 0.0);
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
	COLOR = film(mix(c, by_night, dark)); }
}
