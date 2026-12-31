#include "res://src/light.gdshaderinc"
uniform sampler2D skin : filter_linear_mipmap_anisotropic, repeat_enable; // red, green: lean; blue: height
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec2 skin_scale = vec2(0.45);
uniform float bump = 1.0;
uniform float worn = 0.5; // how much darker the hollows are
uniform float dusty = 0.0; // sand the wind has left on ledges and against the foot
uniform float through = 0.0; // how much sun comes through, for cloth and leaves
uniform float amount = 0.0; // sway
uniform float from_height = 0.0;
uniform float reach = 1.0; // for things that move: the sun where they stand
uniform vec3 tint = vec3(1.0);
varying vec3 nears;
varying vec3 at;
varying vec3 way;
varying float sunlit;
#ifdef ERA
uniform float gone = 0.0; // 1: not of this time
#endif
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; way = normalize(mat3(MODEL_MATRIX) * NORMAL);
	sunlit = COLOR.a * reach * open_sky(at);
	nears = vec3(0.42, 0.11, 0.02) * fire * near_light(at, way, FIRE, 4.2) + vec3(1.0, 0.27, 0.04) * 1.7 * lamp * near_light(at, way, LAMP, 3.6);
	if (amount > 0.0) {
		vec3 w = at; float k = max(w.y - from_height, 0.0) * amount * (0.6 + 0.4 * sin(TIME * 0.5 + w.x * 0.15));
		VERTEX += vec3(sin(TIME * 1.7 + w.x * 1.3 + w.z), 0.35 * sin(TIME * 2.9 + w.x * 3.0 + w.z * 2.0), 0.6 * sin(TIME * 1.3 + w.x * 0.9)) * k;
	}
}
void fragment() {
#ifdef ERA
	float left = texture(grain, at.xy * 0.21 + at.z * 0.13).r * 0.7 + texture(grain, at.xy * 1.3 + at.z).r * 0.3 - gone * 1.3 + 0.12;
	if (gone > 0.0 && left < 0.0) discard;
#endif
	vec3 eye = normalize(CAMERA_POSITION_WORLD - at);
	vec3 n = normalize(way); n *= dot(n, eye) < 0.0 ? -1.0 : 1.0; // thin and open things are lit on the side one sees
	vec3 a = abs(n); vec3 t = vec3(1.0, 0.0, 0.0); vec3 b = vec3(0.0, 1.0, 0.0); vec2 uv = at.xy;
	if (a.y > a.x && a.y > a.z) { uv = at.xz; b = vec3(0.0, 0.0, 1.0); } else if (a.x > a.z) { uv = at.zy; t = vec3(0.0, 0.0, 1.0); }
	vec3 s = texture(skin, uv * skin_scale).rgb; float broad = texture(grain, uv * 0.16 + 0.3).r;
	float close = smoothstep(60.0, 18.0, -VERTEX.z); vec2 d = (s.rg - 0.5) * 2.0 * bump * close;
	n = normalize(n + t * d.x + b * d.y);
	float face = dot(n, SUN); float sun = max(face, 0.0) + max(-face, 0.0) * through;
	vec3 c = max(COLOR.rgb, vec3(0.055, 0.034, 0.024)) * tint * (0.72 + 0.56 * broad) * (1.0 - worn + worn * 1.5 * s.b);
	c = mix(c, c * vec3(1.12, 0.98, 0.84), broad); // patches the sun has bleached
	float lies = dusty * max(smoothstep(0.55, 0.95, normalize(way).y + (s.b - 0.5) * 0.5 + (broad - 0.5) * 0.9), smoothstep(0.55, 0.0, at.y + (s.b - 0.4) * 0.5 + (broad - 0.5) * 1.2) * 0.75);
	float shut = clamp(max(COLOR.r, 0.02) / 0.36, 0.25, 1.0);
	c = mix(c, vec3(0.64, 0.36, 0.135) * shut * (0.85 + 0.3 * s.b), lies);
	c = by_night(c); vec3 light = key_light() * sun * sunlit + POOL_LIGHT * pools(at) * (0.25 + 0.75 * max(dot(n, vec3(-0.2, 0.75, 0.63)), 0.0)) + sky_light(n, at.y) + nears;
	float edge = pow(1.0 - clamp(dot(normalize(way) * sign(dot(way, eye)), eye), 0.0, 1.0), 3.0);
	light += key_light() * 0.55 * edge * (0.25 + 0.75 * sunlit) * (0.6 + 0.8 * s.b);
	c *= light;
#ifdef ERA
	if (gone > 0.0) c += vec3(1.6, 0.85, 0.30) * smoothstep(0.07, 0.0, left); // it falls apart in glowing sand
#endif
	ALBEDO = film(c);
}
