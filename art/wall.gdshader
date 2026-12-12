shader_type spatial;
render_mode cull_disabled;
uniform sampler2D plaster: source_color, filter_nearest, repeat_enable;
uniform bool hall = false;
varying vec3 world;
varying vec3 axis;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=abs(MODEL_NORMAL_MATRIX*NORMAL);
}
float hash(vec2 p) {
	vec3 p3=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	p3+=dot(p3,p3.yzx+33.33);
	return fract((p3.x+p3.y)*p3.z);
}
float noise(vec2 p) {
	vec2 a=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(a),hash(a+vec2(1,0)),f.x),mix(hash(a+vec2(0,1)),hash(a+1.),f.x),f.y);
}
void fragment(){
	float y=world.y;
	float w=axis.x>axis.z?world.z:world.x;
	vec2 uv=vec2(w,y);
	float streak=noise(uv*vec2(13.,1.7))*0.44+noise(uv*3.0)*0.35+noise(uv*63.)*0.21;
	float grime=smoothstep(0.42,0.8,streak);
	float edge=smoothstep(0.0,0.5,y)*smoothstep(0.,0.52,2.76-y);
	float damp=1.-smoothstep(1.87,2.54,y+grime*0.62);
	vec3 paper = texture(plaster,vec2(w*0.46,0.997-y*0.267)).rgb;
	vec3 paint = mix(paper*vec3(0.69,0.67,0.67),vec3(0.43,0.44,0.39),hall?0.95:0.24);
	paint*= (0.5+0.5*edge)*(0.68+0.3*damp)*(1.0-0.41*grime)*(0.95+0.1*hash(floor(uv*183.)));
	float corner = axis.x>axis.z?1.91-abs(world.z):2.24-abs(world.x);
	if (!hall) paint *= 0.58+0.42*smoothstep(0.,0.48,corner);
	ALBEDO = paint;
	ROUGHNESS=0.91;
}
