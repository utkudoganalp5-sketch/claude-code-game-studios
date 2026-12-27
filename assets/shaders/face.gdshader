shader_type spatial;
render_mode unshaded, cull_disabled;
// The close-up heads: one warm key light, deep violet shade and a cold rim, so they belong to
// the same evening as the silhouettes.
uniform sampler2D paint : source_color, filter_linear_mipmap;
uniform bool painted = false;
uniform bool is_eye = false;
uniform float side = 1.0; // where the key light stands: 1 right, -1 left
uniform vec3 key_way = vec3(0.62, 0.42, 0.66);
uniform vec3 key : source_color = vec3(1.0, 0.86, 0.66);
uniform vec3 shade : source_color = vec3(0.27, 0.17, 0.33);
uniform vec3 rim : source_color = vec3(1.0, 0.62, 0.36);
uniform vec3 iris : source_color = vec3(0.34, 0.2, 0.1);
// 1 turns the head into something that only sounds like a person.
uniform float hollow : hint_range(0.0, 1.0) = 0.0;
varying vec3 local;

void vertex() { local = VERTEX; }

void fragment() {
	vec3 n = normalize(NORMAL) * vec3(side, 1.0, 1.0);
	vec3 base = painted ? texture(paint, UV).rgb : COLOR.rgb;
	float gloss = painted ? 0.1 : 0.0;
	if (is_eye) {
		float off = acos(clamp(normalize(local).z, -1.0, 1.0));
		base = mix(vec3(0.7, 0.6, 0.55), iris * mix(1.7, 0.5, smoothstep(0.18, 0.5, off)), 1.0 - smoothstep(0.5, 0.56, off));
		base = mix(base, vec3(0.02, 0.01, 0.02), 1.0 - smoothstep(0.2, 0.25, off));
		gloss = 1.6;
	}
	float lit = smoothstep(-0.12, 0.62, dot(n, normalize(key_way)));
	lit = mix(lit, smoothstep(0.3, 0.52, lit), 0.45); // half way to a painted edge
	vec3 color = base * mix(shade * 0.85, key * 1.12, lit);
	color += base * vec3(0.5, 0.12, 0.05) * (painted ? 1.0 : 0.0) * smoothstep(0.0, 0.4, lit) * smoothstep(0.9, 0.4, lit) * 0.5; // blood under the skin where shade begins
	vec3 half_way = normalize(normalize(key_way) + vec3(0.0, 0.0, 1.0));
	color += key * gloss * pow(max(dot(n, half_way), 0.0), is_eye ? 90.0 : 14.0) * lit;
	float edge = pow(1.0 - clamp(n.z, 0.0, 1.0), 2.6) * smoothstep(0.1, 0.8, dot(n, normalize(vec3(-0.9, 0.35, 0.1))));
	color += rim * edge * 0.9;
	vec3 empty = mix(vec3(0.015, 0.03, 0.045), vec3(0.1, 0.42, 0.42), pow(1.0 - clamp(n.z, 0.0, 1.0), 2.2)) + base * 0.07 * lit;
	if (is_eye) empty = vec3(0.35, 0.95, 0.9) * (1.0 - smoothstep(0.1, 0.6, acos(clamp(normalize(local).z, -1.0, 1.0)))) ;
	ALBEDO = mix(color, empty, hollow);
}
