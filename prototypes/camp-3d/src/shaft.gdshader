shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A slanting shaft of late sun in the dust.
uniform float beat = 0.0;
void fragment() {
	float across = sin(UV.x * 3.14159); float along = smoothstep(0.0, 0.25, UV.y) * smoothstep(1.0, 0.45, UV.y);
	ALBEDO = vec3(1.0, 0.60, 0.26) * across * across * along * (0.085 + 0.035 * sin(TIME * 0.6 + beat));
}
