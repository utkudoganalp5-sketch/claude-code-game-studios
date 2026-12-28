shader_type canvas_item;
// The face of the sand and of the rock under it, in the light over it. COLOR.r: 0 the top of
// the ground, 1 a wall that looks left, 0.5 one that looks right.
#include "res://assets/shaders/film.gdshaderinc"
uniform sampler2D relief : repeat_enable, filter_linear;
global uniform vec4 rim_light : source_color;
global uniform vec4 sky_light : source_color;
global uniform vec2 sun_way;
global uniform float look;
varying float wall;
varying float whole; // a wall fades out at its foot

void vertex() { wall = COLOR.r; whole = COLOR.a; }

void fragment() {
	vec4 paint = texture(TEXTURE, UV);
	vec4 shape = texture(relief, UV);
	float grey = dot(paint.rgb, vec3(0.4, 0.4, 0.2));
	vec3 lit = mix(paint.rgb, vec3(grey), 0.45) * rim_light.rgb * 1.25;
	vec2 face = vec2(shape.r * 2.0 - 1.0, 1.0 - shape.g * 2.0);
	float left = step(0.75, wall) - step(0.25, wall) * step(wall, 0.75);
	if (abs(left) > 0.5) face = vec2(face.y * left, -face.x * left); // the picture lies on its side here
	float sun = dot(face, sun_way);
	lit *= 1.0 + step(3.5, look) * (sun * 1.05);
	lit += step(4.5, look) * shape.b * pow(clamp(sun + 0.35, 0.0, 1.0), 4.0) * rim_light.rgb * 0.95 * exp(-UV.y * 2.5);
	lit *= mix(1.0, (shape.a - 0.3) / 0.7, step(6.5, look) * 0.8);
	// Loose sand on top, rippled by the wind, that creeps along with it.
	lit *= mix(1.0, exp(-UV.y * 1.3), step(3.5, look)); // quiet below, so the eye stays with the play
	float drift = sin(UV.x * 150.0 + sin(UV.x * 23.0) * 3.0 - TIME * 0.35) * 0.5 + 0.5;
	lit += step(0.5, look) * (1.0 - step(0.25, wall)) * rim_light.rgb * drift * exp(-UV.y * 30.0) * 0.2;
	lit += step(7.5, look) * sky_light.rgb * grey * (0.35 + 0.5 * max(0.0, -face.y));
	float turned = step(0.25, wall) * step(5.5, look) * (0.5 + 0.5 * dot(vec2(-left, 0.0), sun_way)); // a wall away from the sun is in shadow
	lit *= mix(1.0, 0.25 + turned, step(0.25, wall) * step(5.5, look));
	COLOR = vec4(film(lit, step(11.5, look)), paint.a * whole);
}
