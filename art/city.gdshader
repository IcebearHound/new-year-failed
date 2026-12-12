shader_type spatial;
render_mode unshaded, cull_disabled;
uniform bool stopped = false;
uniform bool figure = false;
uniform bool celebration = false;
uniform bool reduced = false;

float hash(float n) { return fract(sin(n * 127.1) * 43758.5453); }

void fragment() {
	vec2 uv = UV;
	vec3 night = mix(vec3(0.045, 0.065, 0.105), vec3(0.15, 0.20, 0.255), uv.y);
	for (int i = 0; i < 3; i++) {
		float band = float(i);
		float x = uv.x * (10.0 + band * 5.0) + band * 0.58;
		float seed = floor(x) + band * 21.0;
		float rooftop = 0.43 + band * 0.13 + 0.22 * hash(seed);
		if (uv.y > rooftop) {
			float rows = (uv.y - rooftop) * (24.0 + band * 8.0);
			float cols = fract(x) * (2.0 + band);
			float lit = step(0.56, hash(floor(cols) * 23.0 + floor(rows) * 17.0 + seed));
			float glass = step(0.22, fract(cols)) * step(fract(cols), 0.69) * step(0.19, fract(rows)) * step(fract(rows), 0.64);
			night = vec3(0.035, 0.052, 0.072) * (1.09 - band * 0.16);
			night += lit * glass * mix(vec3(0.42, 0.32, 0.14), vec3(0.17, 0.27, 0.35), hash(seed + floor(rows)));
		}
	}
	float interval = celebration ? 3.1 : 10.0;
	float t = stopped ? 0.52 : mod(TIME, interval);
	vec2 center = vec2(0.29 + hash(floor(TIME / interval)) * 0.4, 0.30);
	if (stopped) { center.x = 0.58; }
	for (int i = 0; i < 32; i++) {
		float n = float(i);
		float a = n * 2.39996;
		float radius = (0.045 + 0.10 * hash(n + 1.0)) * sqrt(max(t, 0.0));
		vec2 p = center + vec2(cos(a), sin(a) * 0.84) * radius + vec2(0.0, t * t * 0.018);
		float point = 1.0 - smoothstep(0.001, 0.007, distance(uv, p));
		night += point * vec3(0.63, 0.38 + 0.32 * hash(n), 0.25) * max(0.0, 1.0 - t * 0.72) * (reduced ? 0.34 : 0.82);
	}
	if (figure) {
		float head = 1.0 - smoothstep(0.074, 0.078, length((uv - vec2(0.68, 0.47)) * vec2(1.0, 0.82)));
		float body = (1.0 - smoothstep(0.12, 0.126, abs(uv.x - 0.68))) * smoothstep(0.52, 0.64, uv.y);
		night = mix(night, vec3(0.018, 0.024, 0.035), max(head, body));
	}
	ALBEDO = night;
}
