shader_type canvas_item;
// Tints one painted layer of far land. Texture red: light, green: air gathering at its foot.
uniform vec4 body : source_color = vec4(0.4, 0.25, 0.3, 1.0);
uniform vec4 lamp : source_color = vec4(1.0, 0.75, 0.5, 1.0);
uniform vec4 mist : source_color = vec4(0.9, 0.6, 0.45, 1.0);
void fragment() {
	vec4 paint = texture(TEXTURE, UV);
	vec3 lit = body.rgb * (0.62 + 0.9 * paint.r) + lamp.rgb * max(0.0, paint.r - 0.45) * 0.5;
	COLOR = vec4(mix(lit, mist.rgb, paint.g * mist.a), paint.a);
}
