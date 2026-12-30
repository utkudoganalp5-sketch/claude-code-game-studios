shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A track that remembers: a real bare foot, a knee, a claw, a robe's hem or a bottle, drawn from distances,
// with light welling up in the hollow and a slow gleam that walks the way he walked.
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float strength = 0.4;
uniform float front = 99.0; // how many are uncovered so far
varying flat vec4 what; // kind, right side, order, seed
void vertex() { what = INSTANCE_CUSTOM; }
float blob(vec2 p, vec2 c, vec2 r) { return (length((p - c) / r) - 1.0) * min(r.x, r.y); }
float join(float a, float b, float k) { float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0); return mix(b, a, h) - k * h * (1.0 - h); }
void fragment() {
	vec2 p = (vec2(UV.x, 1.0 - UV.y) - 0.5) * 0.56; if (what.y > 0.5) p.y = -p.y;
	int kind = int(what.x + 0.5); float d;
	if (kind == 0) {
		d = join(blob(p, vec2(0.050, 0.002), vec2(0.048, 0.044)), blob(p, vec2(-0.085, 0.004), vec2(0.036, 0.030)), 0.02);
		d = join(d, blob(p, vec2(-0.02, -0.014), vec2(0.075, 0.017)), 0.025);
		d = min(d, blob(p, vec2(0.119, 0.026), vec2(0.021, 0.017)));
		d = min(d, blob(p, vec2(0.121, 0.001), vec2(0.014, 0.0115))); d = min(d, blob(p, vec2(0.113, -0.018), vec2(0.0125, 0.0105)));
		d = min(d, blob(p, vec2(0.101, -0.034), vec2(0.0115, 0.0095))); d = min(d, blob(p, vec2(0.085, -0.047), vec2(0.0105, 0.009)));
	} else if (kind == 1) { d = join(blob(p, vec2(0.02, 0.0), vec2(0.070, 0.058)), blob(p, vec2(-0.09, 0.0), vec2(0.07, 0.034)), 0.05);
	} else if (kind == 2) { d = blob(p, vec2(-0.045, 0.0), vec2(0.045, 0.036));
		for (int i = -1; i < 2; i++) { vec2 q = p - vec2(-0.02, 0.0); float a = float(i) * 0.42; q = vec2(q.x * cos(a) + q.y * sin(a), -q.x * sin(a) + q.y * cos(a)); d = min(d, blob(q, vec2(0.085, 0.0), vec2(0.075, 0.0105 * clamp(1.4 - q.x * 5.0, 0.3, 1.6)))); }
	} else if (kind == 3) { float r = length(p * vec2(1.0, 0.8)); float a = atan(p.y, p.x); d = abs(r - 0.15 - 0.008 * sin(a * 9.0)) - 0.012;
	} else if (kind == 5) { d = max(abs(p.y) - 0.022 - 0.006 * sin(p.x * 70.0), abs(p.x) - 0.262);
	} else if (kind == 6) { d = abs(length(p) - 0.19) - 0.014;
	} else if (kind == 7) { d = blob(p, vec2(-0.02, 0.0), vec2(0.046, 0.042)); for (int i = 0; i < 5; i++) { float a = -0.75 + float(i) * 0.36 + (i == 0 ? -0.35 : 0.0); vec2 q = p - vec2(-0.02, 0.0); q = vec2(q.x * cos(a) + q.y * sin(a), -q.x * sin(a) + q.y * cos(a)); d = min(d, blob(q, vec2(i == 0 ? 0.058 : 0.078, 0.0), vec2(0.034, 0.0095))); }
	} else { d = join(blob(p, vec2(-0.03, 0.0), vec2(0.055, 0.036)), blob(p, vec2(0.055, 0.0), vec2(0.036, 0.013)), 0.012); }
	float g = texture(grain, p * 3.0 + what.w).r; d += (g - 0.5) * 0.006;
	float inside = smoothstep(0.003, -0.004, d); float deep = smoothstep(0.0, -0.022, d);
	float rim = exp(-d * d / 0.000022); float halo = exp(-max(d, 0.0) / 0.030) * (1.0 - inside) * smoothstep(0.27, 0.12, length(p));
	float walk = fract(TIME * 0.22 - what.z * 0.055); float gleam = exp(-pow((walk - 0.5) * 7.0, 2.0));
	float here = smoothstep(what.z, what.z + 1.0, front);
	float grit = smoothstep(0.62, 0.70, texture(grain, p * 9.0 + what.w).r) * inside * (0.6 + 0.4 * sin(TIME * 3.0 + p.x * 90.0));
	vec3 c = vec3(1.0, 0.50, 0.14) * inside * mix(0.52, 0.24, deep) + vec3(1.0, 0.80, 0.46) * rim * 0.62 + vec3(1.0, 0.45, 0.12) * halo * 0.30 + vec3(1.0, 0.86, 0.6) * grit * 0.5;
	ALBEDO = c * strength * here * (0.75 + 0.75 * gleam);
}
