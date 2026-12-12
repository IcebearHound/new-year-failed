shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D broadcast : source_color, filter_linear;
uniform sampler2D broadcast_mouth : source_color, filter_linear, repeat_disable;
uniform sampler2D hallway : source_color, filter_linear;
uniform bool show_hallway = false;
uniform float broadcast_frame = 0.0;
uniform vec2 mouth_pose = vec2(0.0);
uniform float signal_mode = 0.0;
uniform float disturbance = 0.0;

vec3 animate_mouth(vec2 uv, vec3 studio) {
	// Match the camera movement baked into the broadcast's background frames.
	float angle = broadcast_frame * TAU / 48.0;
	float zoom = 1.025 + 0.018 * (0.5 - 0.5 * cos(angle));
	vec2 source_uv = (uv - vec2(0.5, 0.58)) / zoom + vec2(0.5, 0.58);
	source_uv.x += 0.004 * sin(angle);
	vec2 local = (source_uv * vec2(1672.0, 941.0) - vec2(836.0, 353.0)) / vec2(168.0, 112.0);
	float feather = 1.0 - smoothstep(0.61, 0.98, length(local * 2.0));
	vec2 shape = vec2(1.0 - 0.34 * mouth_pose.y, mix(0.58, 1.05, mouth_pose.x));
	vec3 mouth = texture(broadcast_mouth, local / shape + 0.5).rgb;
	return mix(studio, mouth, feather * smoothstep(0.035, 0.32, mouth_pose.x));
}

void fragment() {
	vec2 uv = UV;
	if (signal_mode == 0.0) {
		uv = (uv - vec2(0.5)) * (0.965 + 0.02 * sin(TIME * 0.33)) + vec2(0.5);
	}
	float row = floor(uv.y * 78.0);
	float tear = step(0.955, fract(sin(row * 18.77 + floor(TIME * 6.0)) * 43758.54));
	uv.x += (tear * 0.066 * sin(row) + sin(uv.y * 33.0 + TIME) * 0.002) * disturbance;
	if (signal_mode == 1.0) {
		uv.x = mix(0.22, 0.78, fract(uv.x * 2.0));
	}
	vec2 sample_uv = clamp(uv, vec2(0.0), vec2(1.0));
	vec2 grid = vec2(8.0, 6.0);
	vec2 cell = vec2(mod(broadcast_frame, grid.x), floor(broadcast_frame / grid.x));
	vec2 guard = 0.5 * grid / vec2(textureSize(broadcast, 0));
	vec2 broadcast_uv = (cell + mix(guard, 1.0 - guard, sample_uv)) / grid;
	vec3 picture = show_hallway ? texture(hallway, sample_uv).rgb : texture(broadcast, broadcast_uv).rgb;
	if (!show_hallway && signal_mode == 0.0 && mouth_pose.x > 0.035) {
		picture = animate_mouth(sample_uv, picture);
	}
	float scan = 0.91 + 0.09 * sin(UV.y * 440.0);
	float grain = fract(sin(dot(floor(UV * vec2(320.0, 188.0)), vec2(12.9898, 78.233)) + floor(TIME * 8.0)) * 43758.5453);
	if (signal_mode == 2.0) {
		picture = vec3(0.11, 0.025, 0.035) + grain * 0.06;
	}
	if (signal_mode == 3.0) {
		float figure = 1.0 - smoothstep(0.075, 0.087, length((UV - vec2(0.54, 0.34)) * vec2(1.0, 0.64)));
		figure = max(figure, (1.0 - smoothstep(0.13, 0.145, abs(UV.x - 0.54))) * step(0.47, UV.y));
		picture = vec3(0.076, 0.103, 0.115) - vec3(figure * 0.048);
	}
	ALBEDO = picture * scan + grain * (0.014 + 0.065 * disturbance);
}
