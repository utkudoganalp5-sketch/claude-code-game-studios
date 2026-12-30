shader_type spatial;
render_mode unshaded, cull_disabled;
// Everything that stands still: light per vertex, with the sun's reach baked into the colour's alpha.
#include "res://src/light.gdshaderinc"
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float grain_scale = 0.6;
uniform float rough = 0.6; // how strongly the grain breaks the surface
uniform float through = 0.0; // how much sun comes through, for cloth and leaves
uniform float amount = 0.0; // sway
uniform float from_height = 0.0;
uniform float reach = 1.0; // for things that move: the sun where they stand
uniform vec3 tint = vec3(1.0);
varying vec3 lit;
varying vec2 uv;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	float s = dot(n, SUN); float sun = max(s, 0.0) + max(-s, 0.0) * through;
	vec3 c = COLOR.rgb * tint;
	lit = c * (SUN_LIGHT * sun * COLOR.a * reach * open_sky(w) + AMBIENT * 2.1 + FILL_LIGHT * 1.25 * max(dot(n, FILL), 0.0) + vec3(0.42, 0.11, 0.02) * fire * near_light(w, n, FIRE, 4.2) + vec3(1.0, 0.27, 0.04) * 1.7 * lamp * near_light(w, n, LAMP, 3.6));
	vec3 a = abs(n); uv = (a.y > a.x && a.y > a.z ? w.xz : (a.x > a.z ? w.zy : w.xy)) * grain_scale;
	if (amount > 0.0) {
		float k = max(w.y - from_height, 0.0) * amount * (0.6 + 0.4 * sin(TIME * 0.5 + w.x * 0.15));
		VERTEX += vec3(sin(TIME * 1.7 + w.x * 1.3 + w.z), 0.35 * sin(TIME * 2.9 + w.x * 3.0 + w.z * 2.0), 0.6 * sin(TIME * 1.3 + w.x * 0.9)) * k;
	}
}
void fragment() {
	float n = texture(grain, uv).r + 0.5 * (texture(grain, uv * 3.7 + 0.3).r - 0.5);
	ALBEDO = film(lit * (1.0 + (n - 0.5) * 2.0 * rough));
}
