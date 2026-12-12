shader_type spatial;
render_mode cull_disabled;
uniform sampler2D atlas: source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform int kind;
uniform float frequency;
uniform float polish;
uniform vec4 dye: source_color;
varying vec3 local;
varying vec3 axis;
void vertex(){
	local = VERTEX + MODEL_MATRIX[3].xyz;
	axis = abs(NORMAL);
}
void fragment(){
	vec2 p=axis.y>max(axis.x,axis.z)? local.zx : vec2(axis.x>axis.z?local.z:local.x, -local.y);
	if(kind==3) p=UV;
	vec2 q=abs(fract(p*frequency*.5)*2.-1.);
	vec2 corner=vec2(float(kind%2),float(kind/2))*.5;
	vec3 tx=texture(atlas,corner+.012+q*.476).rgb;
	float ht=dot(tx,vec3(.3,.55,.15));
	vec3 n=NORMAL;
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 rx=cross(dy,n),ry=cross(n,dx);
	float det=dot(dx,rx);
	vec3 slope=sign(det)*(dFdx(ht)*rx+dFdy(ht)*ry)/max(.0000001,abs(det));
	NORMAL=normalize(n-clamp(slope*(kind==1?.003:.0016),vec3(-.32),vec3(.32)));
	ALBEDO=tx*dye.rgb*(kind==2?2.1:1.0);
	ROUGHNESS=clamp(polish+.15-ht*.4,.11,.99);
	METALLIC=kind==2?.24:0.;
}
