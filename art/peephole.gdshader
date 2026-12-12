shader_type canvas_item;

void fragment() {
	float radius = length((UV - vec2(0.5, 0.48)) * vec2(1.7778, 1.0));
	float dark = smoothstep(0.205, 0.305, radius);
	float ring = smoothstep(0.307, 0.313, radius) * (1.0 - smoothstep(0.313, 0.325, radius));
	COLOR = vec4(vec3(0.016, 0.024, 0.034) + ring * 0.055, dark);
}
