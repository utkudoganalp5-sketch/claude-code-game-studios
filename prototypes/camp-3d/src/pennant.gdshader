shader_type spatial;
render_mode unshaded, cull_disabled;
varying float fold;
void vertex() {
	float w = TIME * 4.2 + UV.x * 3.0; VERTEX += vec3(-0.16 - 0.10 * sin(w), 0.05 * sin(w * 1.3), 0.14 * sin(w + 1.0)) * UV.y; fold = 0.80 + 0.30 * sin(w + UV.y * 2.0);
}
void fragment() { ALBEDO = COLOR.rgb * fold; }
