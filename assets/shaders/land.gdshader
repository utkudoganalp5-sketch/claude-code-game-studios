shader_type canvas_item;
// Tints one painted layer of far land. Texture red: light, green: air gathering at its foot.
#include "res://assets/shaders/film.gdshaderinc"
uniform vec4 body : source_color = vec4(0.4, 0.25, 0.3, 1.0);
uniform vec4 lamp : source_color = vec4(1.0, 0.75, 0.5, 1.0);
uniform vec4 mist : source_color = vec4(0.9, 0.6, 0.45, 1.0);
global uniform vec4 rim_light : source_color;
global uniform vec2 sun_at;
global uniform float look;
void fragment() {
	vec4 paint = texture(TEXTURE, UV);
	if (paint.a < 0.004) {
		COLOR = vec4(0.0); // most of the picture is empty: no work there
	} else {
		vec3 lit = body.rgb * (0.62 + 0.9 * paint.r) + lamp.rgb * max(0.0, paint.r - 0.45) * 0.5;
		float toward = step(8.5, look) * exp(-length((SCREEN_UV - sun_at) * vec2(1.4, 1.0)) * 2.6);
		vec3 far = mix(mist.rgb, rim_light.rgb, toward * 0.75);
		float thick = min(1.0, paint.g * mist.a + mist.a * (step(8.5, look) * 0.12 + 0.42 * toward));
		COLOR = vec4(film(mix(lit, far, thick), step(11.5, look)), paint.a);
	}
}
