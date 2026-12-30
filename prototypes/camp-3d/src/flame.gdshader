shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D grain : repeat_enable;
void vertex() { // stands upright and turns to the eye
	vec3 s = INV_VIEW_MATRIX[0].xyz; s = normalize(vec3(s.x, 0.0, s.z));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(s, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(cross(s, vec3(0, 1, 0)), 0.0), MODEL_MATRIX[3]);
}
void fragment() {
	vec2 u = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y); u.x += (texture(grain, vec2(u.x * 0.2, u.y * 0.35 - TIME * 0.55)).r - 0.5) * 1.3 * u.y;
	float n = texture(grain, vec2(u.x * 0.4 + 0.3, u.y * 0.5 - TIME * 0.8)).r;
	float body = (1.0 - u.y) * 0.62 * (0.35 + 0.65 * smoothstep(0.0, 0.18, u.y)); float f = (1.0 - smoothstep(body * 0.15, body, abs(u.x))) * smoothstep(0.12 + u.y * 0.62, 0.55 + u.y * 0.45, n + 0.16);
	ALBEDO = mix(vec3(1.6, 0.35, 0.05), vec3(2.6, 1.5, 0.5), f * (1.0 - u.y)) * f; ALPHA = 1.0;
}
