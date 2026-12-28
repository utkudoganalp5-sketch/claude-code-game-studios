shader_type canvas_item;
// Lights a painted sheet: colour above, masks below. COLOR.r carries how much air lies over it.
uniform float sway = 0.0;
global uniform vec4 rim_light : source_color;
global uniform vec4 air : source_color;
varying float place;
varying float thick;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).x;
	thick = COLOR.r;
}

void fragment() {
	vec2 at = UV;
	float up = 1.0 - at.y * 2.0;
	at.x += sway * up * up * (sin(TIME * 1.5 + place * 0.004) * 0.022 + sin(TIME * 3.7 + at.y * 9.0) * 0.007);
	vec4 paint = texture(TEXTURE, at);
	vec4 mask = texture(TEXTURE, at + vec2(0.0, 0.5));
	vec3 lit = mix(paint.rgb, air.rgb, thick * (1.0 - mask.g));
	lit += rim_light.rgb * mask.r * (1.0 - thick * 0.6);
	lit += vec3(1.0, 0.62, 0.3) * mask.g * (0.1 + 0.1 * sin(TIME * 9.0 + place) * sin(TIME * 5.3));
	COLOR = vec4(lit, paint.a);
}
