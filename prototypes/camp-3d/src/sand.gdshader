shader_type spatial;
render_mode unshaded;
#include "res://src/light.gdshaderinc"
uniform sampler2D prints : filter_linear, repeat_disable, hint_default_white;
uniform sampler2D shade : filter_linear, repeat_disable, hint_default_white;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec4 field = vec4(-12.0, -0.8, 40.0, 1.6); // where the prints lie: x, z, width, depth
uniform vec4 told = vec4(0.0, 0.0, 0.0, 0.0); // tracks that shine: x from, x to, strength, unused
varying vec3 at;
varying vec3 up;
void vertex() { at = VERTEX; up = NORMAL; }
void fragment() {
	vec2 p = at.xz; float far = -VERTEX.z;
	float slow = texture(grain, p * 0.013 + 0.4).r; vec2 k = vec2(21.0, 9.45);
	float a = dot(p, k) + texture(grain, p * 0.045).r * 17.6 + slow * 28.8; float deep = 0.35 + 0.65 * smoothstep(0.38, 0.6, slow);
	float r = (sin(a) * 0.5 + 0.5) * deep; vec2 g = k * cos(a) * 0.5 * deep * 0.0135 * (1.0 - smoothstep(16.0, 46.0, far));
	vec2 t = (p - field.xy) / field.zw; float trod = 0.0;
	if (t.y > 0.0 && t.y < 1.0 && t.x > 0.0 && t.x < 1.0) {
		vec2 px = 1.0 / vec2(textureSize(prints, 0)); float h = textureLod(prints, t, 0.0).r;
		vec2 q = vec2(textureLod(prints, t + vec2(px.x, 0.0), 0.0).r, textureLod(prints, t + vec2(0.0, px.y), 0.0).r) - h;
		trod = clamp((0.5 - h) * 3.0, 0.0, 1.0); g = g * (1.0 - trod) + q * 2.6;
	}
	vec3 n = normalize(up + vec3(-g.x, 0.0, -g.y));
	vec2 m = vec2((p.x + 14.0) / 44.0, 1.0 - (9.0 - p.y) / 22.0);
	float sun = COLOR.a; if (m.x > 0.0 && m.x < 1.0 && m.y > 0.0 && m.y < 1.0) sun = textureLod(shade, vec2(m.x, m.y), 0.0).r;
	vec3 eye = normalize(CAMERA_POSITION_WORLD - at); // low sun glances off the grains
	vec3 light = SUN_LIGHT * (max(dot(n, SUN), 0.0) * 1.15 + 0.55 * pow(max(dot(reflect(-SUN, n), eye), 0.0), 3.0)) * sun + AMBIENT + FILL_LIGHT * max(dot(n, FILL), 0.0) + vec3(0.42, 0.11, 0.02) * fire * near_light(at, n, FIRE, 4.2);
	float here = smoothstep(told.x - 0.3, told.x, p.x) * smoothstep(told.y + 0.3, told.y, p.x);
	float glint = smoothstep(0.66, 0.74, texture(grain, p * 19.0).r) * sun * smoothstep(17.0, 7.0, far); // grains that catch the sun
	light += vec3(1.5, 1.2, 0.8) * glint;
	ALBEDO = film(COLOR.rgb * light * (0.80 + 0.28 * texture(grain, p * 1.7).r) * (0.93 + 0.12 * r) * (1.0 - trod * 0.3) + vec3(1.0, 0.56, 0.16) * here * trod * told.z);
}
