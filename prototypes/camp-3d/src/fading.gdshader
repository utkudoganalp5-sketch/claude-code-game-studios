shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
// A ring of light round the hero that closes as the bell dies away.
uniform float share = 1.0;
uniform float hurry = 0.0;
void fragment() {
	vec2 q = UV * 2.0 - 1.0; float l = length(q); float w = fwidth(l) + 0.004;
	float line = smoothstep(0.014 + w, 0.014, abs(l - 0.94)); float turn = atan(q.x, -q.y) / 6.28318 + 0.5; turn = fract(turn + 0.5);
	float lit = smoothstep(share, share - 0.004, turn); float beat = mix(1.0, 0.6 + 0.4 * sin(TIME * 11.0), hurry);
	ALBEDO = mix(vec3(1.0, 0.72, 0.34), vec3(1.0, 0.42, 0.22), hurry) * line * (0.10 + 0.75 * lit * beat);
}
