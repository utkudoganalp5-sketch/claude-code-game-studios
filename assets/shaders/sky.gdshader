shader_type canvas_item;
// Dawn over the desert. mood 0: gold and violet; 1: the red of a storm.
uniform float mood : hint_range(0.0, 1.0) = 0.0;
uniform float night : hint_range(0.0, 1.0) = 0.0;
uniform float deep : hint_range(0.0, 1.0) = 0.0;
uniform vec2 sun = vec2(0.24, 0.55);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float smooth_noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 at = UV;
	vec3 high = mix(vec3(0.19, 0.16, 0.38), vec3(0.2, 0.07, 0.16), mood);
	vec3 middle = mix(vec3(0.72, 0.42, 0.45), vec3(0.6, 0.18, 0.18), mood);
	vec3 low = mix(vec3(1.0, 0.77, 0.45), vec3(0.95, 0.44, 0.22), mood);
	high = mix(high, mix(vec3(0.03, 0.05, 0.15), vec3(0.08, 0.04, 0.15), mood), night);
	middle = mix(middle, mix(vec3(0.12, 0.21, 0.42), vec3(0.24, 0.16, 0.4), mood), night);
	low = mix(low, mix(vec3(0.5, 0.63, 0.76), vec3(0.58, 0.46, 0.7), mood), night);
	high = mix(high, vec3(0.01, 0.04, 0.06), night * deep);
	middle = mix(middle, vec3(0.03, 0.15, 0.18), night * deep);
	low = mix(low, vec3(0.2, 0.42, 0.42), night * deep);
	vec3 sky = mix(high, middle, smoothstep(0.0, 0.45, at.y));
	sky = mix(sky, low, smoothstep(0.3, 0.72, at.y));
	vec2 cell = floor(at * vec2(178.0, 100.0));
	float star = step(0.988, hash(cell)) * smoothstep(0.5, 0.1, length(fract(at * vec2(178.0, 100.0)) - 0.5));
	sky += star * night * (1.0 - deep) * smoothstep(0.55, 0.1, at.y) * (0.5 + 0.5 * sin(TIME * 1.5 + hash(cell.yx) * 40.0)) * 0.85;
	vec2 gap = (at - mix(sun, mix(vec2(0.72, 0.2), vec2(0.5, 0.13), deep), night)) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	float far = length(gap);
	sky += mix(vec3(1.0, 0.75, 0.42), vec3(0.45, 0.6, 0.85), night) * exp(-far * 4.2) * mix(0.62, 0.4, night);
	sky = mix(sky, mix(vec3(1.0, 0.95, 0.8), vec3(0.93, 0.96, 1.0) - 0.1 * smooth_noise(gap * 60.0), night), smoothstep(0.062, 0.054, far));
	float drift = TIME * 0.012;
	float cloud = smooth_noise(vec2(at.x * 3.0 - drift, at.y * 15.0)) * 0.6 + smooth_noise(vec2(at.x * 8.0 - drift * 2.0, at.y * 34.0)) * 0.4;
	cloud = smoothstep(0.55, 0.85, cloud) * smoothstep(0.62, 0.2, at.y);
	sky = mix(sky, mix(mix(vec3(0.42, 0.27, 0.45), vec3(0.32, 0.1, 0.16), mood), vec3(0.2, 0.24, 0.42), night), cloud * 0.6);
	sky += (hash(at * 911.0) - 0.5) * 0.012; // breaks up banding
	COLOR = vec4(sky, 1.0);
}
