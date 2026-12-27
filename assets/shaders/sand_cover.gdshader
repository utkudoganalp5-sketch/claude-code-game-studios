shader_type canvas_item;
// Loose sand over a trace. The mask says where it was swept; its slope makes the piled edge.
uniform sampler2D swept : filter_linear, repeat_disable;
uniform sampler2D trace : filter_linear, repeat_disable;
uniform vec2 patch = vec2(760.0, 400.0);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float smooth_noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 at = UV * patch;
	float wobble = smooth_noise(at / 7.0) * 0.22 - 0.11;
	vec2 px = 5.0 / patch;
	float open = texture(swept, UV).r;
	float right = texture(swept, UV + vec2(px.x, 0.0)).r + texture(swept, UV + vec2(px.x * 2.2, 0.0)).r;
	float left = texture(swept, UV - vec2(px.x, 0.0)).r + texture(swept, UV - vec2(px.x * 2.2, 0.0)).r;
	float below = texture(swept, UV + vec2(0.0, px.y)).r + texture(swept, UV + vec2(0.0, px.y * 2.2)).r;
	float above = texture(swept, UV - vec2(0.0, px.y)).r + texture(swept, UV - vec2(0.0, px.y * 2.2)).r;
	float slope = (right - left) * 0.5 + (below - above) * 0.35; // sun from the upper left
	float ripple = sin(at.y / 9.0 + smooth_noise(at / 70.0) * 9.0) * 0.5 + 0.5;
	vec3 loose = mix(vec3(0.86, 0.62, 0.36), vec3(0.98, 0.8, 0.52), ripple * 0.55 + smooth_noise(at / 3.0) * 0.45);
	vec3 print = texture(trace, UV).rgb;
	loose = mix(loose, print, 0.1); // hollows show faintly through
	loose += slope * vec3(-0.3, -0.27, -0.2);
	vec3 bare = print * (0.92 + 0.1 * smooth_noise(at / 2.5)) - max(0.0, -slope) * 0.0;
	float shade = clamp((1.0 - (left * 0.5)) * 0.55 + (1.0 - above * 0.5) * 0.35, 0.0, 1.0);
	bare *= 1.0 - shade * 0.45;
	COLOR = vec4(mix(loose, bare, smoothstep(0.42, 0.58, open + wobble)), COLOR.a);
}
