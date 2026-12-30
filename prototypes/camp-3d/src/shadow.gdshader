shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
stencil_mode read, write, compare_not_equal, 1; // each spot of sand darkens once
// Lays a figure flat on the sand, away from the sun.
#include "res://src/light.gdshaderinc"
uniform float dark = 0.5;
uniform float ground = 0.0;
varying float out_;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; w -= SUN * ((w.y - ground) / SUN.y); w.y = ground + 0.03; out_ = w.z;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}
void fragment() { if (ground > 0.2 && out_ > 1.55) discard; ALBEDO = vec3(0.10, 0.035, 0.035); ALPHA = dark; }
