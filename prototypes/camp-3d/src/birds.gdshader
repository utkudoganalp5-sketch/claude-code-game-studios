shader_type spatial;
render_mode unshaded, cull_disabled;
// A flock that wheels far off; each bird beats its wings in its own time.
void vertex() {
	float id = float(INSTANCE_ID); float t = TIME * 0.16; vec3 mid = vec3(sin(t) * 17.0, sin(t * 2.3) * 1.4, cos(t) * 6.0);
	float way = atan(cos(t) * 17.0, -sin(t) * 6.0); // turned the way it flies
	float beat = sin(TIME * (7.0 + mod(id, 3.0)) + id * 2.1) * (0.55 + 0.45 * sin(TIME * 0.7 + id));
	vec3 v = VERTEX; v.y += UV.x * beat * 0.36; v.z *= 1.0 - UV.x * abs(beat) * 0.2;
	float a = way - 1.5708; v.xz = vec2(v.x * cos(a) + v.z * sin(a), -v.x * sin(a) + v.z * cos(a));
	VERTEX = v + mid + vec3(sin(TIME * 0.5 + id) * 0.4, sin(TIME * 0.8 + id * 1.3) * 0.3, 0.0);
}
void fragment() { ALBEDO = vec3(0.10, 0.04, 0.09); }
