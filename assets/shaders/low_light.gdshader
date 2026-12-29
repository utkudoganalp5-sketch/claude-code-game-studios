shader_type canvas_item;
// Evening over a patch of sand: warm light from the upper left, dark towards the edges.
uniform vec4 dark : source_color = vec4(0.1, 0.03, 0.12, 1.0);
uniform vec2 light = vec2(0.36, 0.3);

void fragment() {
	float far = length((UV - light) * vec2(0.95, 1.15));
	COLOR = vec4(dark.rgb, 0.12 + 0.78 * smoothstep(0.18, 0.95, far));
}
