shader_type canvas_item;
// Dawn over the desert. mood 0: gold and violet; 1: the red of a storm.
uniform float mood : hint_range(0.0, 1.0) = 0.0;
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
	vec3 sky = mix(high, middle, smoothstep(0.0, 0.45, at.y));
	sky = mix(sky, low, smoothstep(0.3, 0.72, at.y));
	vec2 gap = (at - sun) * vec2(1.78, 1.0);
	float far = length(gap);
	sky += vec3(1.0, 0.75, 0.42) * exp(-far * 4.2) * 0.62;
	sky = mix(sky, vec3(1.0, 0.95, 0.8), smoothstep(0.062, 0.054, far));
	float drift = TIME * 0.012;
	float cloud = smooth_noise(vec2(at.x * 3.0 - drift, at.y * 15.0)) * 0.6 + smooth_noise(vec2(at.x * 8.0 - drift * 2.0, at.y * 34.0)) * 0.4;
	cloud = smoothstep(0.55, 0.85, cloud) * smoothstep(0.62, 0.2, at.y);
	sky = mix(sky, mix(vec3(0.42, 0.27, 0.45), vec3(0.32, 0.1, 0.16), mood), cloud * 0.6);
	sky += (hash(at * 911.0) - 0.5) * 0.012; // breaks up banding
	COLOR = vec4(sky, 1.0);
}
