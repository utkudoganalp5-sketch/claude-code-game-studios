shader_type sky;
uniform vec3 sun_dir = vec3(-0.3, 0.13, -0.94);
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float a = 0.5, s = 0.0; for (int i = 0; i < 5; i++) { s += a * noise(p); p = p * 2.03 + 7.1; a *= 0.5; } return s; }
void sky() {
	vec3 d = normalize(EYEDIR); float h = d.y; float near_sun = max(dot(d, normalize(sun_dir)), 0.0);
	vec3 low = vec3(1.0, 0.60, 0.24), mid = vec3(0.80, 0.32, 0.27), high = vec3(0.17, 0.09, 0.32), top = vec3(0.045, 0.035, 0.17);
	vec3 c = mix(low, mid, smoothstep(0.0, 0.16, h)); c = mix(c, high, smoothstep(0.10, 0.34, h)); c = mix(c, top, smoothstep(0.30, 0.75, h));
	c = mix(c, vec3(0.42, 0.22, 0.17), smoothstep(0.0, -0.08, h));
	c += vec3(1.0, 0.55, 0.2) * pow(near_sun, 14.0) * 0.30 + vec3(1.0, 0.72, 0.36) * pow(near_sun, 160.0) * 0.8;
	if (h > 0.005) {
		vec2 p = vec2(atan(d.x, -d.z) * 2.6, h * 15.0); float n = fbm(p * vec2(1.0, 1.7) + vec2(0.0, fbm(p * 0.7) * 1.6));
		float cloud = smoothstep(0.50, 0.78, n) * smoothstep(0.02, 0.09, h) * (1.0 - smoothstep(0.34, 0.6, h));
		c = mix(c, mix(vec3(0.33, 0.13, 0.28), vec3(1.25, 0.55, 0.30), pow(near_sun, 5.0) * 0.8 + 0.12), cloud * 0.62);
	}
	c += vec3(4.0, 2.7, 1.4) * smoothstep(0.99925, 0.99955, near_sun);
	COLOR = c;
}
