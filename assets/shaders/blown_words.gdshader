shader_type canvas_item;
// Words the wind takes grain by grain. front: how far it has come across the screen, 0 to 1.
uniform float front = -0.3;
uniform float soft = 0.22;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	float grain = hash(floor(FRAGCOORD.xy / 2.0));
	float there = clamp((SCREEN_UV.x - front) / soft, 0.0, 1.0);
	COLOR.a *= smoothstep(grain * 0.8, grain * 0.8 + 0.2, there);
}
