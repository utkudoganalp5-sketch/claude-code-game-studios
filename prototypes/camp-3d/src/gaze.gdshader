shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// What a Collector watches, lying on the sand; or, drawn tight, the shadow on its hook.
uniform float strong = 0.2;
uniform float rope = 0.0;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
void vertex() { if (rope > 0.5) VERTEX.z += 0.10 * sin(TIME * 9.0 + UV.x * 11.0) * UV.x * (1.0 - UV.x) * 3.0; }
void fragment() {
	float y = abs(UV.y - 0.5) * 2.0;
	if (rope > 0.5) {
		float w = mix(1.0, 0.25, UV.x) * (0.86 + 0.14 * sin(TIME * 14.0 + UV.x * 30.0)); float in_ = smoothstep(w, w - 0.15, y); float edge = smoothstep(0.30, 0.0, abs(y - w + 0.12));
		ALBEDO = mix(vec3(0.03, 0.01, 0.08), vec3(0.66, 0.42, 1.0), edge); ALPHA = max(in_ * 0.92, edge * 0.9);
	} else {
		float open = mix(0.12, 1.0, UV.x); float in_ = smoothstep(open, open - 0.35, y); float lines = 0.75 + 0.25 * sin(UV.x * 60.0 - TIME * 5.0);
		ALBEDO = vec3(0.60, 0.36, 1.0); ALPHA = in_ * (1.0 - UV.x) * strong * lines * (0.7 + 0.6 * texture(grain, UV * vec2(3.0, 1.0) + TIME * 0.02).r);
	}
}
