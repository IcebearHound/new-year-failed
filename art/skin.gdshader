shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 cell;
uniform float span=.5;
uniform int kind;
uniform vec3 dye: source_color=vec3(1.);
void fragment(){
	vec2 q = cell + span*(.006 + clamp(UV,.0,1.)*.988);
	vec3 c = texture(sheet,q).rgb*dye;
	float v = dot(c,vec3(.31,.57,.12));
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 rx=cross(dy,NORMAL), ry=cross(NORMAL,dx);
	float det=dot(dx,rx);
	vec3 slope=sign(det)*(dFdx(v)*rx+dFdy(v)*ry)/max(1.e-10,abs(det));
	NORMAL=normalize(NORMAL-clamp(slope*(kind<4?.004:.0014),vec3(-.27),vec3(.27)));
	ALBEDO=c*(kind==0?1.48:1.03);
	ROUGHNESS=clamp((kind==2?.33:(kind==3?.42:.55))-v*.37,.24,.68);
	SPECULAR=kind>=4?mix(.035,.25,smoothstep(.012,.22,v)):.32;
	RIM=kind==3?.21:.07;
	RIM_TINT=.4;
	if(kind>=4){
		EMISSION=c*(kind==5?.34:.15);
		ALBEDO*=1.12;
	}
}


