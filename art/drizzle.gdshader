shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform vec2 metres;
float hash(vec2 p){return fract(sin(dot(p,vec2(187.1,7.29)))*34289.83);}
void fragment(){
	vec2 p=UV*metres;
	vec2 a=p*vec2(83.,54.);
	vec2 id=floor(a);
	float noise=hash(id);
	vec2 q=fract(a)-.5;
	q.x+=.22*sin(noise*123.);
	float drop=(1.-smoothstep(.07,.18,length(q)))*step(.77,noise);
	vec2 b=p*vec2(57.,1.);
	float x=hash(vec2(floor(b.x),16.));
	float flow=fract(b.y-TIME*(.24+.78*x)+x*119.);
	float line=(1.-smoothstep(.006,.082,abs(fract(b.x)-.5+.13*sin(p.y*8.+x*32.))))*pow(flow,5.);
	ALBEDO=vec3(.26,.48,.51);
	ALPHA=.043+.22*drop+.34*line;
}

