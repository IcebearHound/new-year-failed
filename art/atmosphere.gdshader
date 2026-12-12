shader_type canvas_item;
uniform sampler2D frame : hint_screen_texture, filter_linear, repeat_disable;
uniform bool reduced = false;
uniform bool negative = false;
uniform float intensity = 0.2;
uniform float tracking = 0.0;
uniform float danger = 0.0;
uniform bool menu = false;
float rand2(vec2 v) {
	return fract(sin(dot(v, vec2(37.03,68.77)))*4234.273);
}
void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 p = (uv-0.5)*vec2(1.0,0.88);
	float edge = smoothstep(0.20,0.68,length(p));
	float t = floor(TIME*18.0);
	float row = floor(uv.y * 230.0);
	float roll = 1.0-smoothstep(0.0,0.027,abs(fract(uv.y-TIME*0.097)-0.54));
	float loss = reduced ? 0.0 : tracking + 0.12*danger + (menu? 0.026 : 0.0);
	float noise = rand2(vec2(row,t));
	float grit = rand2(floor(FRAGCOORD.xy)+t);
	uv.x += loss*(noise-0.5)*(0.012+roll*0.12+step(0.944,noise)*0.047);
	float fringe = loss * 0.005 + (menu? 0.00064:0.0002);
	vec3 image = texture(frame,uv).rgb;
	image.r = texture(frame,uv+vec2(fringe,0.0)).r;
	image.b = texture(frame,uv-vec2(fringe,0.0)).b;
	if (!menu) {
		float lum = dot(image,vec3(.27,.60,.13));
		image = max(vec3(0.),(image-.08)*1.07+.075);
		image += vec3(-.018,.012,.026)*(1.-smoothstep(.08,.42,lum));
	}
	if (negative) {
		float y = dot(image,vec3(.28,.6,.12));
		image = mix(vec3(0.016,0.046,0.066),vec3(.72,.97,.87),pow(y,0.73));
	}
	float scan = 0.5+0.5*cos(FRAGCOORD.y*3.14159);
	image *= 1.0-edge*intensity-scan*(menu || negative? 0.085 : 0.03);
	image += (grit-.5)*((reduced? 0.013:0.029)+loss*0.19) + roll*(reduced?0.:0.012);
	image += vec3(.29,.002,.009)*edge*danger;
	COLOR = vec4(image, 1.0);
}
