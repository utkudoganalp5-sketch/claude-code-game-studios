shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Moonlight made visible by dust, from where it comes in to where it lies.
uniform vec3 from = vec3(0.0, 8.0, -3.0);
uniform vec3 to = vec3(0.0);
uniform vec2 wide = vec2(0.5, 1.5); // half width at both ends
uniform float power = 1.0;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec3 at;
void vertex() {
	vec3 p = mix(from, to, UV.y); p.x += (UV.x * 2.0 - 1.0) * mix(wide.x, wide.y, UV.y); at = p;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}
void fragment() {
	float across = sin(UV.x * 3.14159); float dust = 0.6 + 0.8 * texture(grain, at.xy * vec2(0.16, 0.07) + vec2(TIME * 0.012, TIME * 0.02)).r;
	ALBEDO = vec3(0.30, 0.46, 0.86) * pow(across, 1.4) * mix(0.10, 0.36, UV.y) * smoothstep(1.0, 0.80, UV.y) * dust * power;
}
