shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D panorama: source_color,filter_linear_mipmap;
void fragment(){
	vec2 uv=UV;
	float water=smoothstep(.63,.73,uv.y)*(1.-smoothstep(.79,.91,uv.y));
	uv.x+=.0012*water*sin(uv.y*837.+TIME*1.6+uv.x*17.);
	vec3 city=texture(panorama,uv).rgb;
	float flicker=sin(TIME*.9+floor(uv.y*197.)*43.+floor(uv.x*287.)*3.);
	ALBEDO=city*(1.12+.21*flicker*smoothstep(.25,.7,city.r));
}
