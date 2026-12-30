// The camp's light, for shaders that work it out themselves instead of asking the engine.
#include "res://src/film.gdshaderinc"
const vec3 SUN = vec3(-0.4212, 0.3610, -0.8323);
const vec3 SUN_LIGHT = vec3(1.9, 1.20, 0.56);
const vec3 AMBIENT = vec3(0.135, 0.112, 0.225);
const vec3 FILL = vec3(0.4367, 0.4367, 0.7861);
const vec3 FILL_LIGHT = vec3(0.24, 0.19, 0.50);
const vec3 FIRE = vec3(4.6, 0.45, -0.7);
const vec3 LAMP = vec3(-1.9, 1.2, -2.7);
uniform float fire = 2.2;
float near_light(vec3 at, vec3 n, vec3 from, float range) {
	vec3 d = from - at; float l = length(d); float k = clamp(1.0 - pow(l / range, 4.0), 0.0, 1.0);
	return k * k / (l + 0.35) * max(dot(n, d / l) * 0.8 + 0.2, 0.0);
}
