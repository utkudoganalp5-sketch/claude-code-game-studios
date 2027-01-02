shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The wall of the storm, seen from the side. It rolls from left to right; its edge is torn.
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float layer = 0.0;
uniform float here = 1.0;
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float t = TIME * 0.5; vec2 p = vec2(UV.x * 2.0, UV.y * 1.3);
	float big = texture(grain, p * 0.55 + vec2(-t * 0.35, t * 0.22 + layer * 0.31)).r; float small = texture(grain, p * 1.9 + vec2(-t * 0.9, t * 0.6 + layer * 0.17)).r;
	float edge = 0.925 - 0.12 * pow(abs(UV.y - 0.62) * 1.5, 2.0) + (big - 0.5) * 0.22 + (small - 0.5) * 0.07;
	float body = smoothstep(edge, edge - 0.075, UV.x);
	float depth = clamp((edge - UV.x) * 2.6, 0.0, 1.0); float roll = smoothstep(0.35, 0.75, big * 0.6 + small * 0.45);
	vec3 c = mix(vec3(0.50, 0.29, 0.20), vec3(0.085, 0.05, 0.075), depth) * (0.55 + 0.8 * roll);
	c += vec3(0.80, 0.46, 0.26) * smoothstep(0.07, 0.0, abs(UV.x - edge + 0.05)) * 0.30 * small;
	ALBEDO = c; ALPHA = body * mix(0.55, 0.96, depth) * here * smoothstep(1.0, 0.93, UV.y + 0.03 * small);
}
