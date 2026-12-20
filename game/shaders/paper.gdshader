shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 region;
instance uniform vec4 trim = vec4(0.0,0.0,1.0,1.0);
instance uniform vec4 detail = vec4(0.0,0.0,1.0,0.0);
instance uniform vec4 dye = vec4(1.0,1.0,1.0,0.0);
instance uniform float flip = 0.0;
varying vec3 worldpos;
void vertex(){
	vec3 center=MODEL_MATRIX[3].xyz;
	float w=sin(TIME*1.54+center.z*1.25+center.x*0.91)+0.45*sin(TIME*3.15+center.x*1.81);
	VERTEX.x+=w*detail.x*(VERTEX.y*VERTEX.y);
	VERTEX.z+=detail.x*1.4*VERTEX.y*w;
	worldpos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment(){
	vec2 uv=UV;
	if(flip>0.5)uv.x=1.0-uv.x;
	uv=trim.xy+uv*trim.zw;
	vec2 a=region.xy+region.zw*uv;
	vec4 c=texture(sheet,a);
	if(c.a<0.52)discard;
	if(detail.z<0.99){
		float stipple=fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(0.06711056,0.00583715))));
		if(stipple>detail.z)discard;
	}
	vec2 stepv=vec2(1.12)/vec2(textureSize(sheet,0));
	float edge=texture(sheet,a-stepv*vec2(1,0)).a+texture(sheet,a-stepv*vec2(0,1)).a;
	vec3 pigment=c.rgb*dye.rgb;
	pigment=mix(pigment,vec3(1.0,0.82,0.50),max(0.0,1.95-edge)*0.29);
	float crease=exp(-abs(uv.x-0.5)*170.0);
	float shade=1.0-0.13*smoothstep(0.75,1.0,uv.y);
	pigment*=shade;
	pigment=mix(pigment,vec3(1.0,0.89,0.66),dye.w);
	ALBEDO=pigment;
	vec3 n=FRONT_FACING?NORMAL:-NORMAL;
	vec3 up=normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz);
	NORMAL=normalize(mix(n,up,0.61));
	ROUGHNESS=0.98;
	EMISSION=pigment*(0.035+detail.w)+detail.y*(vec3(0.28,0.18,0.055)+vec3(0.94,0.61,0.22)*max(0.0,1.95-edge));
}
