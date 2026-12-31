shader_type spatial;
render_mode unshaded, cull_disabled;
// Bodies: the camp's light worked out here, a warm edge that keeps them apart from what is behind,
// embers that shine by themselves (colour alpha 0), and falling apart into sand.
#include "res://src/light.gdshaderinc"
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float sun = 1.0;
uniform float ember = 0.35;
uniform float burn = 0.0;
uniform float gone : hint_range(0.0, 1.0) = 0.0;
uniform vec3 edge : source_color = vec3(1.0, 0.62, 0.34);
uniform vec4 sand : source_color = vec4(1.0, 0.72, 0.36, 0.0); // alpha: how much the body is made of sand
uniform vec4 dye : source_color = vec4(0.0); // another colour for the scarf round the neck
uniform vec3 wear = vec3(1.0); // what the clothes are dyed in
varying vec3 at;
varying vec3 near;
varying vec3 way;
void vertex() {
	at = VERTEX; vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL); way = n;
	near = vec3(1.0, 0.34, 0.09) * fire * 0.75 * near_light(w, n, FIRE, 4.2) + vec3(1.0, 0.27, 0.04) * 1.2 * lamp * near_light(w, n, LAMP, 3.6);
}
void fragment() {
	float g = texture(grain, at.xy * 1.3 + at.z).r;
	if (gone > 0.0 && g + (at.y - 0.8) * 0.18 < gone * 1.5 - 0.2) discard;
	vec3 n = normalize(way) * (FRONT_FACING ? 1.0 : -1.0);
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float side = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 2.6);
	vec3 paint = COLOR.g > COLOR.r * 2.2 ? mix(COLOR.rgb, dye.rgb, dye.a) : COLOR.rgb;
	vec3 c = paint * wear * 1.45 * (0.78 + 0.44 * g);
	vec3 light = mix(SUN_LIGHT * max(dot(n, SUN), 0.0), POOL_LIGHT * 0.9 * max(dot(n, vec3(-0.2, 0.75, 0.63)), 0.0), night) * sun + sky_light(n, at.y) * 1.25 + near;
	vec3 lit = c * light + mix(vec3(0.50, 0.46, 0.86), mix(edge * 1.25, vec3(0.62, 0.86, 1.35), night), sun) * side * (0.46 + 0.14 * clamp(n.y, 0.0, 1.0));
	lit = mix(lit, vec3(1.0, 0.36, 0.07) * (0.35 + 1.4 * side) * (0.7 + 0.6 * g), burn * 0.55);
	vec3 grains = sand.rgb * (0.62 + 0.34 * g + 1.5 * side) * (0.75 + 0.35 * max(dot(n, FILL), 0.0));
	lit = mix(lit, grains, sand.a);
	float self = 1.0 - COLOR.a;
	ALBEDO = film(mix(lit, vec3(1.0, 0.36, 0.08) * (ember + burn * 2.2) * (0.7 + 0.6 * g), self));
}
