shader_type spatial;
uniform sampler2D atlas: source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform vec3 tint: source_color;
uniform int kind;
uniform float scale_uv;
varying vec3 point;
varying vec3 axis;
float h(vec2 p){return fract(sin(dot(p,vec2(17.5,73.7)))*43758.545);}
void vertex(){
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=abs(mat3(MODEL_MATRIX)*NORMAL);
}
void fragment(){
	bool horiz=axis.y>max(axis.x,axis.z);
	vec2 p=horiz?point.xz:vec2(axis.x>axis.z?point.z:point.x,-point.y);
	vec2 q=abs(fract((p+.173)*scale_uv*.5)*2.-1.);
	vec2 cell=vec2(float(kind%2),float(kind/2))*.5;
	vec3 col=texture(atlas,cell+.007+q*.486).rgb;
	float lum=dot(col,vec3(.3,.55,.15));
	float wet=texture(atlas,vec2(.519,.036)+.38*abs(fract(p*.095)*2.-1.)).r;
	float seam=1.;
	if(kind==2 || kind==0){
		vec2 size=kind==2?vec2(.86):vec2(.31,.155);
		vec2 tile=abs(fract(p/size)-.5)*size;
		vec2 edge=size*.5-tile;
		if(kind==2 || (!horiz && point.y<1.14)){
			seam=smoothstep(.001,.005,min(edge.x,edge.y));
			col*=.94+.13*h(floor(p/size));
		}
	}
	float ht=lum*(kind==2?.23:1.)+.19*seam;
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 rx=cross(dy,NORMAL),ry=cross(NORMAL,dx);
	float det=dot(dx,rx);
	vec3 slope=sign(det)*(dFdx(ht)*rx+dFdy(ht)*ry)/max(.0000001,abs(det));
	NORMAL=normalize(NORMAL-clamp(slope*(kind==2?.002:.004),vec3(-.38),vec3(.38)));
	ALBEDO=col*tint*(.34+.66*seam);
	ROUGHNESS=kind==2?clamp(.12+wet*.88,.13,.5):(kind==3?.37:(kind==1?.44:.72));
	METALLIC=kind==1?.43:(kind==2?.14:.02);
}

