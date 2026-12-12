shader_type spatial;
render_mode unshaded;

uniform sampler2D mirror_image : source_color, filter_linear, repeat_disable;

void fragment() {
	vec2 reflected_uv = vec2(1.0 - UV.x, UV.y);
	vec3 reflected = texture(mirror_image, reflected_uv).rgb;
	ALBEDO = reflected * vec3(0.84, 0.88, 0.90);
}
