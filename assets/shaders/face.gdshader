shader_type spatial;
render_mode unshaded, cull_disabled;
// The close-up heads: one warm key light, deep violet shade and a cold rim, so they belong to
// the same evening as the silhouettes.
uniform sampler2D paint : source_color, filter_linear_mipmap;
uniform bool painted = false;
uniform bool is_eye = false;
uniform float side = 1.0; // where the key light stands: 1 right, -1 left
uniform vec3 key_way = vec3(0.62, 0.42, 0.66);
uniform vec3 key : source_color = vec3(1.0, 0.9, 0.76);
uniform vec3 shade : source_color = vec3(0.36, 0.27, 0.42);
uniform vec3 rim : source_color = vec3(1.0, 0.62, 0.36);
uniform vec3 iris : source_color = vec3(0.34, 0.2, 0.1);
// 1 turns the head into something that only sounds like a person.
uniform float hollow : hint_range(0.0, 1.0) = 0.0;
// Tears on both cheeks, one slower than the other.
uniform float tears : hint_range(0.0, 1.0) = 0.0;
varying vec3 local;

void vertex() { local = VERTEX; }

void fragment() {
	vec3 n = normalize(NORMAL) * vec3(side, 1.0, 1.0);
	vec3 base = painted ? texture(paint, UV).rgb : COLOR.rgb;
	float gloss = painted ? 0.1 : 0.0;
	if (is_eye) {
		float off = acos(clamp(normalize(local).z, -1.0, 1.0));
		base = mix(vec3(0.80, 0.74, 0.70), iris * mix(2.2, 0.6, smoothstep(0.18, 0.5, off)), 1.0 - smoothstep(0.56, 0.62, off));
		base = mix(base, vec3(0.02, 0.01, 0.02), 1.0 - smoothstep(0.2, 0.25, off));
		gloss = 1.6;
	}
	float lit = smoothstep(-0.45, 0.75, dot(n, normalize(key_way))); // light creeps round skin
	lit = mix(lit, smoothstep(0.34, 0.66, lit), 0.35); // part of the way to a painted edge
	vec3 color = base * mix(shade, key * 1.2, lit);
	color += base * vec3(0.16, 0.2, 0.32) * max(0.0, dot(n, normalize(vec3(-0.8, 0.25, 0.4)))) * (1.0 - lit); // the evening sky from the other side
	color += base * vec3(0.5, 0.12, 0.05) * (painted ? 1.0 : 0.0) * smoothstep(0.0, 0.4, lit) * smoothstep(0.9, 0.4, lit) * 0.28; // blood under the skin where shade begins
	vec3 half_way = normalize(normalize(key_way) + vec3(0.0, 0.0, 1.0));
	color += key * gloss * pow(max(dot(n, half_way), 0.0), is_eye ? 90.0 : 14.0) * lit;
	if (tears > 0.0 && local.z > 0.6) {
		float down = (5.88 - local.y) / 0.95;
		float path = 0.29 + 0.07 * down + 0.012 * sin(local.y * 19.0 + sign(local.x));
		float off_path = abs(abs(local.x) - path);
		float reach_down = tears * (local.x > 0.0 ? 1.0 : 0.62);
		float wet = smoothstep(0.034, 0.012, off_path) * smoothstep(0.0, 0.05, down) * smoothstep(reach_down, reach_down - 0.06, down);
		float bead_at = fract(TIME * 0.23 + (local.x > 0.0 ? 0.0 : 0.45)) * reach_down;
		float bead = smoothstep(0.045, 0.015, length(vec2(off_path, (down - bead_at) * 0.6))) * step(down, reach_down);
		color += key * (0.05 + 0.13 * lit) * wet + key * (0.2 + 0.4 * lit) * bead;
	}
	float edge = pow(1.0 - clamp(n.z, 0.0, 1.0), 2.6) * smoothstep(0.1, 0.8, dot(n, normalize(vec3(-0.9, 0.35, 0.1))));
	color += rim * edge * 0.9;
	vec3 empty = mix(vec3(0.015, 0.03, 0.045), vec3(0.1, 0.42, 0.42), pow(1.0 - clamp(n.z, 0.0, 1.0), 2.2)) + base * 0.07 * lit;
	if (is_eye) empty = vec3(0.35, 0.95, 0.9) * (1.0 - smoothstep(0.1, 0.6, acos(clamp(normalize(local).z, -1.0, 1.0)))) ;
	ALBEDO = mix(color, empty, hollow);
}
