shader_type spatial;
render_mode specular_schlick_ggx;
uniform sampler2D prints : filter_linear, repeat_disable, hint_default_black;
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 field = vec4(-12.0, -0.8, 40.0, 1.6); // where the prints lie: x, z, width, depth
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
// Height and slope of the wind's ripples, from one reading.
vec3 ripple(vec2 p) {
	vec2 k = vec2(21.0, 9.45); float slow = texture(grain, p * 0.013 + 0.4).r;
	float a = dot(p, k) + texture(grain, p * 0.045).r * 17.6 + slow * 28.8;
	float deep = 0.35 + 0.65 * smoothstep(0.38, 0.6, slow);
	return vec3(sin(a) * 0.5 + 0.5, k * cos(a) * 0.5) * deep;
}
void fragment() {
	float far = length(CAMERA_POSITION_WORLD - at); vec2 p = at.xz;
	vec3 wave = ripple(p); float r = wave.x; vec2 g = wave.yz * 0.0135 * (1.0 - smoothstep(16.0, 46.0, far));
	vec2 t = (p - field.xy) / field.zw; float trod = 0.0;
	if (t.x > 0.0 && t.x < 1.0 && t.y > 0.0 && t.y < 1.0) {
		vec2 px = 1.0 / vec2(textureSize(prints, 0)); float h = texture(prints, t).r;
		vec2 q = vec2(texture(prints, t + vec2(px.x, 0.0)).r - texture(prints, t - vec2(px.x, 0.0)).r, texture(prints, t + vec2(0.0, px.y)).r - texture(prints, t - vec2(0.0, px.y)).r);
		trod = max(0.5 - h, 0.0) * step(0.01, h); g = mix(g, vec2(0.0), clamp(trod * 3.0, 0.0, 1.0)); g += q * 1.7;
	}
	float fine = texture(grain, p * 1.7).r; float big = texture(grain, p * 0.03).r;
	vec3 n = normalize((VIEW_MATRIX * vec4(normalize(vec3(-g.x, 0.0, -g.y)), 0.0)).xyz * length(g) + NORMAL);
	NORMAL = n;
	ALBEDO = COLOR.rgb * (0.80 + 0.28 * fine) * (0.86 + 0.28 * big) * (0.93 + 0.12 * r) * (1.0 - trod * 0.75);
	float spark = step(0.988, texture(grain, p * 6.1).r * texture(grain, p * 9.7 + 0.3).r * 2.35);
	ROUGHNESS = mix(0.93, 0.35, spark * (1.0 - smoothstep(6.0, 22.0, far))); SPECULAR = 0.35;
}
