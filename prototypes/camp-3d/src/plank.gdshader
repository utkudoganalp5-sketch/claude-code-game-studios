shader_type spatial;
render_mode unshaded, cull_disabled;
// Planks made of sand: whole in the light, running out as grains in the dark. Custom data: how whole, seed.
#include "res://src/light.gdshaderinc"
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec3 at; varying vec3 n; varying flat vec2 state;
void vertex() { state = INSTANCE_CUSTOM.xy; at = VERTEX + vec3(state.y * 3.0, 0.0, 0.0); n = normalize(mat3(MODEL_MATRIX) * NORMAL); VERTEX.y -= (1.0 - state.x) * 0.16; }
void fragment() {
	float g = texture(grain, at.xz * 2.3 + at.y).r; if (g > 0.22 + state.x * 0.62) discard;
	float edge = smoothstep(0.10, 0.0, 0.22 + state.x * 0.62 - g) * (1.0 - state.x * 0.7);
	vec3 light = key_light() * max(dot(n, SUN), 0.0) * mix(0.25, 1.2, state.x) + AMBIENT * 2.0 + FILL_LIGHT * max(dot(n, FILL), 0.0);
	ALBEDO = film(vec3(0.86, 0.52, 0.22) * (0.75 + 0.5 * g) * light + vec3(1.0, 0.6, 0.2) * (edge * 0.9 + 0.10 * state.x));
}
