shader_type spatial;
render_mode unshaded;
#include "res://src/light.gdshaderinc"
uniform sampler2D prints : filter_linear, repeat_disable, hint_default_white;
uniform sampler2D shade : filter_linear, repeat_disable, hint_default_white;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec4 field = vec4(-12.0, -0.8, 40.0, 1.6); // where the prints lie: x, z, width, depth
uniform vec2 laid = vec2(-14.0, 44.0); // where the picture of the shade lies: left end, width
uniform float front = 1e5; // the wind has filled the prints right of here
uniform float ink = 0.0; // what is drawn glows
varying vec3 at;
varying vec3 up;
void vertex() { at = VERTEX; up = NORMAL; }
void fragment() {
	vec2 p = at.xz; float far = -VERTEX.z;
	float slow = texture(grain, p * 0.013 + 0.4).r; vec2 k = vec2(21.0, 9.45);
	float a = dot(p, k) + texture(grain, p * 0.045).r * 17.6 + slow * 28.8; float deep = 0.35 + 0.65 * smoothstep(0.38, 0.6, slow);
	float wave = sin(a) * 0.5 + 0.5; float r = wave * wave * (3.0 - 2.0 * wave) * deep; vec2 g = k * cos(a) * 0.5 * deep * 0.0115 * (1.0 - smoothstep(8.0, 34.0, far));
	vec2 t = (p - field.xy) / field.zw; float trod = 0.0;
	if (t.y > 0.0 && t.y < 1.0 && t.x > 0.0 && t.x < 1.0) {
		vec2 px = 1.0 / vec2(textureSize(prints, 0)); float h = textureLod(prints, t, 0.0).r;
		vec2 q = vec2(textureLod(prints, t + vec2(px.x, 0.0), 0.0).r, textureLod(prints, t + vec2(0.0, px.y), 0.0).r) - h;
		float kept = 1.0 - smoothstep(front - 0.3, front + 0.3, p.x + (texture(grain, p * 0.9).r - 0.5) * 0.7);
		trod = clamp((0.5 - h) * 3.0, 0.0, 1.0) * kept; q *= kept; g = g * (1.0 - trod) + q * 2.6;
	}
	vec3 n = normalize(up + vec3(-g.x, 0.0, -g.y));
	vec2 m = vec2((p.x - laid.x) / laid.y, 1.0 - (9.0 - p.y) / 22.0);
	float sun = COLOR.a; if (m.x > 0.0 && m.x < 1.0 && m.y > 0.0 && m.y < 1.0) sun = textureLod(shade, vec2(m.x, m.y), 0.0).r;
	sun *= open_sky(at);
	vec3 eye = normalize(CAMERA_POSITION_WORLD - at); // low sun glances off the grains
	vec3 light = key_light() * (max(dot(n, SUN), 0.0) * 1.15 + 0.55 * pow(max(dot(reflect(-SUN, n), eye), 0.0), 3.0)) * sun + AMBIENT * 1.35 + vec3(0.02, 0.015, 0.06) + FILL_LIGHT * max(dot(n, FILL), 0.0) + vec3(0.42, 0.11, 0.02) * fire * near_light(at, n, FIRE, 4.2);
	float pool = pools(at); light += POOL_LIGHT * pool * (0.55 + 0.45 * max(dot(n, vec3(-0.35, 0.55, 0.76)), 0.0)); light *= mix(1.0, 0.72 + 0.28 * pool, night);
	float grit = texture(grain, p * 17.0).r; float soft = 0.04 + fwidth(grit); float glint = smoothstep(0.74 - soft, 0.74 + soft, grit) * 0.5 * sun * smoothstep(17.0, 7.0, far); // grains that catch the sun
	light += mix(vec3(1.5, 1.2, 0.8), vec3(0.9, 1.2, 1.8), night) * max(glint, pool * 0.5 * smoothstep(0.76 - soft, 0.76 + soft, grit));
	light += vec3(3.4, 1.9, 0.62) * ink * smoothstep(0.25, 0.9, trod);
	ALBEDO = film(by_night(COLOR.rgb) * light * (0.80 + 0.28 * texture(grain, p * 1.7).r) * (0.95 + 0.10 * r * (1.0 - smoothstep(8.0, 30.0, far))) * mix(vec3(1.0), vec3(1.10, 0.93, 0.80), smoothstep(0.4, 0.65, texture(grain, p * 0.021 + 0.7).r)) * (1.0 - trod * 0.3));
}
