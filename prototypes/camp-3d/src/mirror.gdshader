shader_type spatial;
render_mode unshaded, cull_back, fog_disabled, shadows_disabled;
// The Mirror Palace: panes of glass that show the evening sky, each tilted a little its own way.
#include "res://src/film.gdshaderinc"
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec3 sun_dir = vec3(-0.3, 0.13, -0.94);
varying vec3 at;
varying vec3 flat_n;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; flat_n = MODEL_NORMAL_MATRIX * NORMAL; }
void fragment() {
	vec3 look = normalize(at - CAMERA_POSITION_WORLD); vec3 n = normalize(flat_n); float round_ = atan(n.x, n.z) * 2.0;
	vec2 q = vec2(round_, at.y * 0.42); vec2 pane = floor(q); float own = fract(sin(dot(pane, vec2(12.9, 78.2))) * 43758.5); vec2 e = abs(fract(q) - 0.5);
	n = normalize(n + 0.16 * (vec3(own, fract(own * 7.7), fract(own * 31.1)) - 0.5)); vec3 r = reflect(look, n); float h = abs(r.y) + 0.12 * own;
	vec3 c = mix(vec3(1.25, 0.66, 0.34), vec3(0.95, 0.36, 0.42), smoothstep(0.0, 0.16, h)); c = mix(c, vec3(0.30, 0.20, 0.58), smoothstep(0.10, 0.40, h)); c = mix(c, vec3(0.08, 0.13, 0.42), smoothstep(0.35, 0.85, h));
	float facing = abs(dot(n, look)); c = c * mix(1.25, 0.55, facing) + vec3(1.3, 0.80, 0.42) * smoothstep(0.25, -0.5, n.x) * 0.55; // the side of the low sun burns
	float seam = smoothstep(0.44, 0.49, max(e.x * 0.985, e.y)); c = mix(c, c * 0.45, seam * 0.8);
	float glint = pow(max(0.0, sin(TIME * 0.9 + own * 60.0)), 40.0) * step(0.72, own); c += vec3(1.6, 1.3, 0.9) * glint;
	c = mix(c, vec3(0.95, 0.44, 0.34), 0.30 * smoothstep(16.0, 0.0, at.y)); // haze at its feet
	ALBEDO = film(c);
}
