shader_type canvas_item;
// Dawn over the desert. mood 0: gold and violet; 1: the red of a storm.
uniform float mood : hint_range(0.0, 1.0) = 0.0;
uniform float night : hint_range(0.0, 1.0) = 0.0;
uniform float deep : hint_range(0.0, 1.0) = 0.0;
uniform float buried : hint_range(0.0, 1.0) = 0.0;
uniform float palace : hint_range(0.0, 1.0) = 0.0;
uniform vec2 sun = vec2(0.24, 0.55);
global uniform float look;
#include "res://assets/shaders/film.gdshaderinc"

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
uniform sampler2D noise : repeat_enable, filter_linear;
float smooth_noise(vec2 p) { return texture(noise, p / 16.0).r; }

// Mixed once for the whole sky, not for every pixel of it.
varying flat vec3 high;
varying flat vec3 middle;
varying flat vec3 low;

void vertex() {
	// Dunes always cover the bottom of the picture, so no sky is painted there.
	VERTEX.y *= 0.86;
	UV.y *= 0.86;
	high = mix(vec3(0.19, 0.16, 0.38), vec3(0.2, 0.07, 0.16), mood);
	middle = mix(vec3(0.72, 0.42, 0.45), vec3(0.6, 0.18, 0.18), mood);
	low = mix(vec3(1.0, 0.77, 0.45), vec3(0.95, 0.44, 0.22), mood);
	high = mix(high, mix(vec3(0.03, 0.05, 0.15), vec3(0.08, 0.04, 0.15), mood), night);
	middle = mix(middle, mix(vec3(0.12, 0.21, 0.42), vec3(0.24, 0.16, 0.4), mood), night);
	low = mix(low, mix(vec3(0.5, 0.63, 0.76), vec3(0.58, 0.46, 0.7), mood), night);
	high = mix(high, vec3(0.01, 0.04, 0.06), night * deep);
	middle = mix(middle, vec3(0.03, 0.15, 0.18), night * deep);
	low = mix(low, vec3(0.2, 0.42, 0.42), night * deep);
	high = mix(high, mix(vec3(0.15, 0.13, 0.13), vec3(0.17, 0.09, 0.08), mood), buried);
	middle = mix(middle, mix(vec3(0.42, 0.37, 0.33), vec3(0.46, 0.25, 0.18), mood), buried);
	low = mix(low, mix(vec3(0.82, 0.74, 0.62), vec3(0.8, 0.45, 0.28), mood), buried);
	high = mix(high, mix(vec3(0.05, 0.07, 0.14), vec3(0.09, 0.04, 0.13), mood), palace);
	middle = mix(middle, mix(vec3(0.24, 0.31, 0.45), vec3(0.34, 0.19, 0.38), mood), palace);
	low = mix(low, mix(vec3(0.68, 0.79, 0.88), vec3(0.8, 0.52, 0.66), mood), palace);
}

void fragment() {
	vec2 at = UV;
	vec3 sky = mix(high, middle, smoothstep(0.0, 0.45, at.y));
	sky = mix(sky, low, smoothstep(0.3, 0.72, at.y));
	if (night > 0.01) {
		vec2 cell = floor(at * vec2(178.0, 100.0));
		float star = step(0.988, hash(cell)) * smoothstep(0.5, 0.1, length(fract(at * vec2(178.0, 100.0)) - 0.5));
		sky += (1.0 - buried) * star * night * (1.0 - deep) * smoothstep(0.55, 0.1, at.y) * (0.5 + 0.5 * sin(TIME * 1.5 + hash(cell.yx) * 40.0)) * 0.85;
	}
	vec2 gap = (at - mix(sun, mix(vec2(0.72, 0.2), vec2(0.5, 0.13), deep), night)) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	float far = length(gap);
	sky += mix(vec3(1.0, 0.75, 0.42), vec3(0.45, 0.6, 0.85), night) * exp(-far * 4.2) * mix(0.62, 0.4, night);
	sky = mix(sky, mix(vec3(1.0, 0.95, 0.8), vec3(0.93, 0.96, 1.0) - 0.1 * smooth_noise(gap * 60.0), night), smoothstep(0.062, 0.054, far) * (1.0 - buried * 0.8));
	sky += step(10.5, look) * mix(vec3(1.0, 0.72, 0.4), vec3(0.6, 0.75, 1.0), night) * (exp(-far * 8.0) * 0.6 + exp(-far * 22.0) * 0.6) * (1.0 - buried * 0.7); // it spills over
	float drift = TIME * 0.012;
	float cloud = smooth_noise(vec2(at.x * 3.0 - drift, at.y * 15.0)) * 0.6 + smooth_noise(vec2(at.x * 8.0 - drift * 2.0, at.y * 34.0)) * 0.4;
	cloud = smoothstep(0.55, 0.85, cloud) * smoothstep(0.62, 0.2, at.y);
	sky = mix(sky, mix(mix(vec3(0.42, 0.27, 0.45), vec3(0.32, 0.1, 0.16), mood), vec3(0.2, 0.24, 0.42), night), cloud * 0.6);
	sky += (hash(at * 911.0) - 0.5) * 0.012; // breaks up banding
	COLOR = vec4(film(sky, step(11.5, look)), 1.0);
}
