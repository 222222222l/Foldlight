shader_type canvas_item;
render_mode unshaded;
uniform sampler2D view_tex : hint_screen_texture,repeat_disable,filter_linear_mipmap;
uniform float amount=0.65;
uniform float cold=0.0;
uniform float hit=0.0;
uniform float fear=0.0;
uniform float throb=0.;
uniform float night=0.;
void fragment(){
	vec2 uv=SCREEN_UV;
	float band=abs(uv.y-0.52);
	float blur=amount*smoothstep(0.255,0.53,band)*2.77;
	vec3 c=textureLod(view_tex,uv,blur).rgb;
	float vig=dot((uv-0.5)*vec2(1.0,1.12),(uv-0.5)*vec2(1.0,1.12));
	c*=1.0-vig*(0.49+night*0.55+fear*0.38);
	c=mix(c,c*vec3(0.72,0.82,1.02)+vec3(0.07,0.1,0.15),cold*vig);
	c+=vec3(0.85,0.11,0.015)*hit*vig;
	c=mix(c,vec3(dot(c,vec3(0.29,0.58,0.13))),0.58*fear);
	float grain=fract(sin(dot(floor(FRAGCOORD.xy),vec2(12.9898,78.233)))*43758.545);
	c+=(grain-0.5)*0.021;
	COLOR=vec4(c+throb*vec3(0.6,0.69,0.81),1.0);
}
