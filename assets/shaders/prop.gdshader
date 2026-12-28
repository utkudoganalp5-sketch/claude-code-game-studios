shader_type canvas_item;
// Lights a painted sheet: colour above, masks below (see tools/art/paint.py).
// COLOR.r carries how much air lies over it. "look" is the step reached in src/core/look_steps.gd.
#include "res://assets/shaders/film.gdshaderinc"
uniform float sway = 0.0;
global uniform vec4 rim_light : source_color;
global uniform vec4 air : source_color;
global uniform vec4 sky_light : source_color;
global uniform vec2 sun_at;
global uniform vec2 sun_way;
global uniform float look;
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
	if (paint.a < 0.004) {
		COLOR = vec4(0.0); // much of a prop's picture is empty: no work there
	} else {
		vec4 mask = texture(TEXTURE, at + vec2(0.0, 0.5));
		float glow = max(0.0, mask.g - 0.4) / 0.6;
		float polish = min(mask.g, 0.35) / 0.35;
		vec2 face = vec2(mask.b * 2.0 - 1.0, 1.0 - (mask.a - 0.3) / 0.35); // screen way: y is down
		float sun = dot(face, sun_way);
		vec3 lit = paint.rgb;
		lit *= 1.0 + step(3.5, look) * (1.0 - glow) * (max(sun, 0.0) * 2.6 + min(sun, 0.0) * 0.8);
		lit += step(4.5, look) * polish * polish * pow(clamp(sun * 0.75 + 0.42, 0.0, 1.0), 5.0) * rim_light.rgb * 1.15;
		lit *= 1.0 - step(6.5, look) * (1.0 - glow) * smoothstep(0.36, 0.49, at.y) * 0.5;
		lit += step(7.5, look) * (1.0 - glow) * sky_light.rgb * (0.05 + 0.2 * max(0.0, -face.y)) * (0.5 + polish);
		float toward = step(8.5, look) * exp(-length((SCREEN_UV - sun_at) * vec2(1.4, 1.0)) * 2.4);
		float haze = thick * (1.0 + step(8.5, look) * (0.15 + 0.5 * toward));
		lit = mix(lit, mix(air.rgb, rim_light.rgb, toward * 0.7), haze * (1.0 - glow));
		lit += rim_light.rgb * mask.r * (1.0 - thick * 0.6) * (1.0 + toward);
		lit += vec3(1.0, 0.62, 0.3) * glow * (0.1 + 0.1 * sin(TIME * 9.0 + place) * sin(TIME * 5.3));
		COLOR = vec4(film(lit, step(11.5, look)), paint.a);
	}
}
