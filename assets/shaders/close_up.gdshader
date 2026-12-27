shader_type canvas_item;
// Lets a head stand out of the dark at the edge of the picture and sink into the bar below.
uniform float shown : hint_range(0.0, 1.0) = 0.0;
uniform vec4 dusk : source_color = vec4(0.05, 0.03, 0.08, 1.0);
uniform float side = -1.0;

void fragment() {
	vec4 head = texture(TEXTURE, UV);
	if (head.a > 0.0) head.rgb /= head.a;
	vec2 at = (UV - vec2(0.5 + side * 0.16, 0.62)) * vec2(1.0, 0.95);
	float dark = smoothstep(0.62, 0.12, length(at)) * 0.82;
	float sink = smoothstep(1.0, 0.8, UV.y);
	float edge = smoothstep(0.0, 0.05, UV.x) * smoothstep(1.0, 0.95, UV.x);
	vec3 color = mix(dusk.rgb, head.rgb * mix(0.35, 1.0, sink), head.a);
	COLOR = vec4(color, max(dark * edge, head.a * edge) * shown);
}
