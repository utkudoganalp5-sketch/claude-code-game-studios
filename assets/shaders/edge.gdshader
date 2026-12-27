shader_type canvas_item;
// Colours only the edges of the screen: the calm vignette, or a wound.
uniform vec4 tint : source_color = vec4(0.05, 0.02, 0.08, 1.0);
uniform float from = 0.45;
void fragment() {
	vec2 at = (UV - 0.5) * 2.0;
	COLOR = vec4(tint.rgb, COLOR.a * tint.a * smoothstep(from, 1.5, length(at)));
}
