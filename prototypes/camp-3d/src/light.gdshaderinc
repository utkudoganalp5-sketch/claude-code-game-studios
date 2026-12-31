// The camp's light, for shaders that work it out themselves instead of asking the engine.
#include "res://src/film.gdshaderinc"
const vec3 SUN = vec3(-0.4212, 0.3610, -0.8323);
const vec3 SUN_LIGHT = vec3(2.0, 1.36, 0.70);
const vec3 AMBIENT = vec3(0.100, 0.125, 0.285);
const vec3 FILL = vec3(0.4367, 0.4367, 0.7861);
const vec3 FILL_LIGHT = vec3(0.17, 0.23, 0.56);
const vec3 FIRE = vec3(4.6, 0.45, -0.7);
const vec3 LAMP = vec3(-1.9, 1.2, -2.7);
uniform float fire = 0.0;
uniform float lamp = 1.0;
uniform vec2 cloud = vec2(0.0); // a drifting shadow: middle, half width
// By night the moon is faint, and what counts are the pools of light: middle, half width, strength.
global uniform float night;
global uniform float well_deep; // in the first well: its light is greener than the moon's
global uniform vec4 pool_0; global uniform vec4 pool_1; global uniform vec4 pool_2; global uniform vec4 pool_3; global uniform vec4 pool_4; global uniform vec4 pool_5;
const vec3 POOL_LIGHT = vec3(1.25, 1.50, 2.05);
vec3 key_light() { return mix(SUN_LIGHT, mix(vec3(0.52, 0.66, 0.98), vec3(0.36, 0.74, 0.76), well_deep), night); }
float one_pool(vec4 p, vec3 at) { return p.z * smoothstep(1.10, 0.86, length(vec2((at.x - at.z * 0.3 - p.x) / max(p.y, 0.01), (at.z + 0.1) / 1.9))); }
float pools(vec3 at) { return night < 0.01 ? 0.0 : night * min(1.0, one_pool(pool_0, at) + one_pool(pool_1, at) + one_pool(pool_2, at) + one_pool(pool_3, at) + one_pool(pool_4, at) + one_pool(pool_5, at)); }
vec3 by_night(vec3 c) { return mix(c, dot(c, vec3(0.35, 0.5, 0.15)) * vec3(0.92, 1.0, 1.16), night * 0.5); }
float open_sky(vec3 at) { return cloud.y > 0.0 ? 1.0 - 0.94 * smoothstep(cloud.y + 0.6, cloud.y - 0.1, abs(at.x - at.z * 0.506 - cloud.x)) : 1.0; }
// What the open sky and the glowing sand send into the shade.
vec3 sky_light(vec3 n, float high) {
	vec3 sand_glow = mix(vec3(0.36, 0.19, 0.11), vec3(0.07, 0.09, 0.13), night) * (0.5 - 0.5 * n.y) * mix(0.35, 1.0, exp(-max(high, 0.0) * 0.30));
	return (vec3(0.125, 0.150, 0.330) * (1.6 + 0.9 * n.y) + FILL_LIGHT * 1.3 * max(dot(n, FILL), 0.0)) * mix(vec3(1.0), mix(vec3(0.80, 0.80, 0.56), vec3(0.56, 1.00, 0.56), well_deep), night) + sand_glow;
}
float near_light(vec3 at, vec3 n, vec3 from, float range) {
	vec3 d = from - at; float l = length(d); float k = clamp(1.0 - pow(l / range, 4.0), 0.0, 1.0);
	return k * k / (l + 0.35) * max(dot(n, d / l) * 0.8 + 0.2, 0.0);
}
