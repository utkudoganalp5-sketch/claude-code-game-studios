shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Sand torn along by the howling wind.
uniform sampler2D grain : filter_linear, repeat_enable;
uniform float strength = 0.0;
void fragment() {
	float t = TIME * 1.5; float a = texture(grain, vec2(UV.x * 1.6 + t, UV.y * 2.6 + 0.1 * sin(TIME))).r; float b = texture(grain, vec2(UV.x * 3.4 + t * 1.9, UV.y * 6.0)).r;
	float veil = smoothstep(0.40, 0.95, a * 0.6 + b * 0.5) * smoothstep(0.0, 0.7, UV.y) * smoothstep(0.0, 0.2, UV.x) * smoothstep(1.0, 0.8, UV.x) * smoothstep(0.0, 0.12, 1.0 - UV.y);
	ALBEDO = vec3(1.0, 0.70, 0.42); ALPHA = veil * strength * 0.6;
}
