shader_type canvas_item;
// A memory: warm light creeping in from the edges, with a slow breath.
uniform float clock = 0.0;
void fragment() {
	vec2 at = (UV - 0.5) * 2.0;
	float edge = smoothstep(0.25, 1.35, length(at * vec2(0.9, 1.0)) + 0.05 * sin(clock * 1.3 + at.x * 3.0));
	vec3 warm = mix(vec3(0.55, 0.24, 0.1), vec3(1.0, 0.72, 0.36), 0.35 + 0.3 * at.y);
	COLOR = vec4(warm, COLOR.a * (0.1 + edge * 0.44));
}
