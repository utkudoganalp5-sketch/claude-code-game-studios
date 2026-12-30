shader_type canvas_item;
// The name of the game, blown together from sand: grains first, then letters with a slow gleam.
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float written = 0.0;
uniform vec2 wide = vec2(1280.0, 720.0);
varying vec2 at;
void vertex() { at = VERTEX; VERTEX.x -= (1.0 - smoothstep(0.0, 1.0, written * 1.8 - VERTEX.x / wide.x)) * 26.0; }
void fragment() {
	float a = texture(TEXTURE, UV).a; float x = at.x / wide.x;
	float k = clamp(written * 1.9 - x * 0.9, 0.0, 1.0);
	float g = texture(grain, at * vec2(0.021, 0.027)).r * 0.75 + texture(grain, at * 0.09).r * 0.25;
	float in_ = smoothstep(g - 0.05, g + 0.05, k * 1.25 - 0.12);
	float y = clamp((at.y - 18.0) / 76.0, 0.0, 1.0);
	vec3 c = mix(vec3(1.0, 0.93, 0.78), vec3(0.98, 0.56, 0.24), smoothstep(0.15, 1.0, y));
	c *= 0.90 + 0.20 * g; // still a little grain in it
	float gleam = exp(-pow((x - fract(TIME * 0.09) * 2.4 + 0.5 + y * 0.03) * 16.0, 2.0));
	c += vec3(1.0, 0.85, 0.6) * (gleam * 0.55 + (1.0 - k) * 0.4);
	COLOR = vec4(c, a * in_);
}
