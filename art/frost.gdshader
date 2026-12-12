shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D atlas:source_color;
void fragment(){
	vec2 d=abs(UV-.5);
	float border=smoothstep(.30,.52,max(d.x,d.y));
	float grime=texture(atlas,vec2(.51,.01)+UV*.48).g;
	float streak=texture(atlas,vec2(.51,.01)+vec2(UV.x,UV.y*.13)*.48).r;
	ALBEDO=vec3(.41,.59,.69);
	ALPHA=(.018+border*border*.27)*(1.3-grime)+.033*streak;
}
