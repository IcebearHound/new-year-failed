shader_type spatial;
render_mode cull_disabled;
uniform sampler2D city:source_color,filter_linear_mipmap,repeat_enable;
varying vec3 p;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	float n=sin(12.*p.x+4.*p.z+TIME*2.)*.3+.37*sin(p.z*41.+12.*cos(p.x*2.+TIME)+TIME*3.)+.22*cos(p.x*22.+p.z*28.-TIME);
	vec3 dir=normalize(p-CAMERA_POSITION_WORLD);
	vec2 uv=vec2(.5+atan(dir.x,-dir.z)/2.3+n*.018,.65+.36*abs(dir.y)+.031*n);
	vec3 water=texture(city,uv).rgb;
	ALBEDO=vec3(.018,.049,.054);
	EMISSION=water*(.6+.38*n);
	METALLIC=.66;
	ROUGHNESS=.2+.08*n;
	NORMAL=normalize(NORMAL+vec3(.032*n,.0,.041*sin(21.*p.z+TIME)));
}

