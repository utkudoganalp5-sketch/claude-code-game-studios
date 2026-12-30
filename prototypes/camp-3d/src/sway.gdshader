shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float amount = 0.05;
uniform float from_height = 0.0;
uniform float through = 0.4; // how much sun comes through
uniform float weave = 0.0;
varying vec3 at;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float k = max(w.y - from_height, 0.0) * amount;
	float gust = 0.6 + 0.4 * sin(TIME * 0.5 + w.x * 0.15);
	VERTEX += vec3(sin(TIME * 1.7 + w.x * 1.3 + w.z), 0.35 * sin(TIME * 2.9 + w.x * 3.0 + w.z * 2.0), 0.6 * sin(TIME * 1.3 + w.x * 0.9)) * k * gust; at = w;
}
void fragment() {
	float n = texture(grain, at.xy * 1.3 + at.z).r; float thread = 1.0 - weave * (0.5 + 0.5 * sin(at.y * 260.0)) * 0.5 - weave * (0.5 + 0.5 * sin(at.x * 260.0)) * 0.5;
	ALBEDO = COLOR.rgb * (0.7 + 0.6 * n) * thread; ROUGHNESS = 0.9; SPECULAR = 0.2; BACKLIGHT = COLOR.rgb * through;
}
