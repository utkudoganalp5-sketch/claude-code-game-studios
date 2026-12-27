shader_type canvas_item;
// Sand carried by the wind in front of the play: two sheets of stretched noise.
uniform float strength = 0.2;
uniform float speed = 1.0;
uniform float shift = 0.0; // the camera's x in screens, so the dust stays in the world
uniform float clock = 0.0;
uniform vec4 tint : source_color = vec4(1.0, 0.78, 0.5, 1.0);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float smooth_noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float x = UV.x + shift;
	float near = smooth_noise(vec2(x * 2.6 + clock * 0.55 * speed, UV.y * 13.0 - clock * 0.05));
	float fine = smooth_noise(vec2(x * 7.0 + clock * 1.3 * speed, UV.y * 38.0));
	float sheet = smoothstep(0.35, 1.0, near * 0.7 + fine * 0.4);
	float low = smoothstep(0.15, 0.72, UV.y) * smoothstep(0.76, 0.6, UV.y); // thickest just over the ground
	COLOR = vec4(tint.rgb, sheet * mix(low, 1.0, max(0.0, strength - 0.3)) * strength);
}
