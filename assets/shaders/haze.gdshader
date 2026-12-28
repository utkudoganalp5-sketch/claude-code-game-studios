shader_type canvas_item;
// Sand carried by the wind in front of the play: two sheets of stretched noise.
uniform float strength = 0.2;
uniform float speed = 1.0;
uniform float shift = 0.0; // the camera's x in screens, so the dust stays in the world
uniform float clock = 0.0;
uniform vec4 edge : source_color = vec4(0.05, 0.02, 0.08, 1.0); // the dark round the picture, here so it costs no second pass
uniform vec4 tint : source_color = vec4(1.0, 0.78, 0.5, 1.0);

global uniform float look;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
uniform sampler2D noise : repeat_enable, filter_linear;
float smooth_noise(vec2 p) { return texture(noise, p / 16.0).r; }

void fragment() {
	float x = UV.x + shift;
	float near = smooth_noise(vec2(x * 2.6 + clock * 0.55 * speed, UV.y * 13.0 - clock * 0.05));
	float fine = smooth_noise(vec2(x * 7.0 + clock * 1.3 * speed, UV.y * 38.0));
	float sheet = smoothstep(0.35, 1.0, near * 0.7 + fine * 0.4);
	float low = smoothstep(0.15, 0.72, UV.y) * smoothstep(0.76, 0.6, UV.y); // thickest just over the ground
	float dust = sheet * mix(low, 1.0, max(0.0, strength - 0.3)) * strength;
	float dark = smoothstep(0.45, 1.5, length((UV - 0.5) * 2.0));
	// Grain: here and there a point a shade darker, another one every few frames.
	dark += step(11.5, look) * (1.0 - dark) * 0.05 * hash(floor(UV * 640.0) + floor(fract(clock * 0.37) * 97.0));
	float all = 1.0 - (1.0 - dust) * (1.0 - dark);
	COLOR = vec4((tint.rgb * dust * (1.0 - dark) + edge.rgb * dark) / max(all, 0.001), all);
}
