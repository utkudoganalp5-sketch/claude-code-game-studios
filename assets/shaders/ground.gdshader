shader_type canvas_item;
// The face of the sand takes the colour of the light over it.
global uniform vec4 rim_light : source_color;
void fragment() {
	vec4 paint = texture(TEXTURE, UV);
	float grey = dot(paint.rgb, vec3(0.4, 0.4, 0.2));
	COLOR = vec4(mix(paint.rgb, vec3(grey), 0.55) * rim_light.rgb * 1.25, paint.a);
}
