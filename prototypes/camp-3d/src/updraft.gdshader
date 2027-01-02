shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Wind that comes up a shaft and carries sand with it.
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float open = 0.0;
void fragment() {
	float high = 1.0 - UV.y; float side = abs(UV.x * 2.0 - 1.0); vec2 q = vec2(UV.x * 1.3, UV.y * 0.55);
	float a = texture(grain, q * vec2(1.6, 0.5) + vec2(0.0, TIME * 0.85)).r; float b = texture(grain, q * vec2(4.2, 0.9) + vec2(0.3, TIME * 1.5)).r;
	float streak = smoothstep(0.50, 0.85, a * 0.5 + b * 0.55);
	ALBEDO = vec3(1.0, 0.74, 0.46) * (0.07 + 0.62 * streak) * smoothstep(1.0, 0.35, side) * smoothstep(1.0, 0.25, high) * smoothstep(0.0, 0.05, high) * open;
}
