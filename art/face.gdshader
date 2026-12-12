shader_type spatial;

uniform sampler2D portrait : source_color, filter_linear;
varying vec3 object_position;

void vertex() {
	object_position = VERTEX;
}

void fragment() {
	vec3 p = object_position;
	vec2 projected = vec2(p.x * 0.87 + 0.5, 0.50 - p.y * 0.92);
	vec3 projected_face = texture(portrait, projected).rgb;
	float blend = smoothstep(0.035, 0.27, p.z);
	vec3 side = mix(vec3(0.27, 0.21, 0.19), vec3(0.056, 0.052, 0.054), smoothstep(0.02, 0.32, p.y));
	ALBEDO = mix(side, projected_face, blend);
	ROUGHNESS = 0.96;
}
