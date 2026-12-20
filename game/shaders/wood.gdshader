shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform vec4 tint : source_color;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform int kind=0;
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
	vec2 st=UV;
	vec2 n=texture(grain,st*vec2(0.61,0.27)).rg;
	float w=sin(st.y*78.0+sin(st.x*8.0+st.y*5.0)*0.95+st.x*2.1);
	float k=1.0+0.36*(n.r-0.5)+0.22*(texture(grain,st*0.029).r-0.5);
	vec3 base=tint.rgb;
	if(kind==0||kind==1){
		k+=0.045*w+0.027*sin(st.y*134.0+st.x*5.6);
		k*=1.0-0.28*step(0.485,max(abs(st.x-0.5),abs(st.y-0.5)));
	}
	if(kind==2){
		vec2 tile=vec2(st.x*7.,st.y*6.0);
		float row=floor(tile.y);
		float tx=fract(tile.x+0.5*mod(row,2.0))-0.5;
		float ty=fract(tile.y);
		float scallop=0.36+0.54*sqrt(max(0.,1.0-tx*tx*3.95));
		k*=0.895+0.1*mod(row,2.0)+0.04*tx;
		float line=1.0-smoothstep(0.018,0.074,abs(scallop-ty));
		base=mix(base,vec3(1.0,0.68,0.36),line*0.8);
	}
	ALBEDO=base*k;
	ROUGHNESS=0.92;
	if(kind==3){EMISSION=base*(1.3+sin(TIME*4.7+wp.x)*0.15);}
	if(kind==4){EMISSION=base*0.5;}
}
