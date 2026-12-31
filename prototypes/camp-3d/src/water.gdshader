shader_type spatial;
render_mode unshaded, cull_disabled;
// Water that is only remembered: it carries the evening sky.
#include "res://src/light.gdshaderinc"
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float full = 1.0;
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; VERTEX.y += 0.018 * sin(TIME * 1.9 + at.x * 2.3 + at.z * 1.2); }
void fragment() {
	vec2 p = at.xz; float t = TIME * 0.05;
	vec2 lean = vec2(texture(grain, p * 0.16 + vec2(t, t * 0.6)).r - 0.5, texture(grain, p * 0.21 - vec2(t * 0.8, t)).r - 0.5);
	vec3 n = normalize(vec3(lean.x * 0.55, 1.0, lean.y * 0.55)); vec3 eye = normalize(CAMERA_POSITION_WORLD - at);
	float skim = pow(1.0 - clamp(dot(n, eye), 0.0, 1.0), 3.0); vec3 back = reflect(-eye, n);
	vec3 sky = mix(vec3(1.10, 0.52, 0.30), vec3(0.28, 0.20, 0.50), smoothstep(0.02, 0.5, back.y)); sky = mix(sky, vec3(0.05, 0.14, 0.18), night);
	vec3 c = mix(vec3(0.020, 0.115, 0.125), sky, 0.18 + 0.72 * skim) + key_light() * pow(max(dot(back, SUN), 0.0), 60.0) * 1.6;
	ALBEDO = film(c); ALPHA = full * 0.94;
}
