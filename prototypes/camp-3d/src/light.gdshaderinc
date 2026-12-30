// The camp's light, for shaders that work it out themselves instead of asking the engine.
#include "res://src/film.gdshaderinc"
const vec3 SUN = vec3(-0.4212, 0.3610, -0.8323);
const vec3 SUN_LIGHT = vec3(2.0, 1.36, 0.70);
const vec3 AMBIENT = vec3(0.100, 0.125, 0.285);
const vec3 FILL = vec3(0.4367, 0.4367, 0.7861);
const vec3 FILL_LIGHT = vec3(0.17, 0.23, 0.56);
const vec3 FIRE = vec3(4.6, 0.45, -0.7);
const vec3 LAMP = vec3(-1.9, 1.2, -2.7);
uniform float fire = 2.2;
uniform float lamp = 1.0;
uniform vec2 cloud = vec2(0.0); // a drifting shadow: middle, half width
float open_sky(vec3 at) { return cloud.y > 0.0 ? 1.0 - 0.94 * smoothstep(cloud.y + 0.6, cloud.y - 0.1, abs(at.x - at.z * 0.506 - cloud.x)) : 1.0; }
float near_light(vec3 at, vec3 n, vec3 from, float range) {
	vec3 d = from - at; float l = length(d); float k = clamp(1.0 - pow(l / range, 4.0), 0.0, 1.0);
	return k * k / (l + 0.35) * max(dot(n, d / l) * 0.8 + 0.2, 0.0);
}
