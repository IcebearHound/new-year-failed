shader_type spatial;

uniform vec4 tone : source_color = vec4(0.62, 0.57, 0.49, 1.0);
uniform int kind = 0;
varying vec3 surface_position;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	surface_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 p = surface_position;
	float finish = 1.0;
	if (kind == 1) {
		vec2 q = p.xz * vec2(5.9, 0.77);
		float board = floor(q.x + 0.5);
		q.y += hash(vec2(board, 3.4));
		float seams = smoothstep(0.008, 0.023, abs(fract(q.x) - 0.5));
		seams *= smoothstep(0.006, 0.016, abs(fract(q.y) - 0.5));
		float grain = noise(p.xz * vec2(95.0, 4.0)) + 0.5 * noise(p.xz * vec2(240.0, 15.0));
		finish = (0.80 + hash(vec2(board, floor(q.y + 0.5))) * 0.19 + 0.12 * grain) * mix(0.59, 1.0, seams);
	} else if (kind == 2) {
		float warp = sin((p.x + p.z) * 340.0) * sin((p.y + p.z) * 325.0);
		float fold = sin(p.z * 30.0 + p.x * 5.0 + sin(p.x * 11.0));
		finish = 0.92 + 0.07 * fold + 0.06 * warp;
	} else {
		vec2 q = vec2(p.x + 0.71 * p.z, p.y + p.z * 0.42);
		float mottled = noise(q * 9.5) * 0.06 + noise(q * 99.0) * 0.10;
		float wear = smoothstep(0.06, 0.59, p.y) * 0.12;
		finish = 0.76 + mottled + wear;
	}
	ALBEDO = tone.rgb * finish;
	ROUGHNESS = 0.88;
}
