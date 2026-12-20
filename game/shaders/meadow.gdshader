shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap_anisotropic;
uniform float seed_offset=0.0;
uniform float frost : hint_range(0,1) = 0;
uniform float summer : hint_range(0,1) = 0;
uniform float spring : hint_range(0,1) = 0;
uniform float damp=0.0;
uniform bool cave=false;
uniform bool ocean=false;
uniform vec3 islands[8];
uniform vec2 hull=vec2(-240.0);
uniform vec2 heading=vec2(1.,0.);
uniform float planing=0.;
varying vec2 pos;
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}
float river(float x){
	return -4.6+2.8*sin(x*0.102)+1.25*(sin(seed_offset+x*0.19)-sin(seed_offset));
}
float bank(vec2 p){
	float d=abs(p.y-river(p.x))-1.34;
	d=min(d,length(p-vec2(25.,10.))-4.4);
	d=min(d,length(p-vec2(-18.,-26.))-3.7);
	d=min(d,length(p-vec2(39.,-23.))-3.4);
	d=min(d,length(p-vec2(15.,43.))-3.1);
	return d;
}
float path_dist(vec2 p){
	return min(abs(p.x-2.1*sin((p.y+4.6)*0.16)),min(abs(p.y-0.9-1.3*sin(p.x*0.17)),abs(p.y+13.8-1.55*sin(p.x*0.18))));
}
float speck(vec2 p){
	return texture(grain,p/512.0).r-0.5;
}
float sandbar(vec2 p){
	float land=-200.;
	for(int i=0; i<8; i++){
		land=max(land,islands[i].z-length(p-islands[i].xy));
	}
	return land+.75*sin(seed_offset+p.x*.52)+.45*cos(p.y*.64+p.x*.11);
}
vec3 sea_paper(vec2 p,float grain1,float fiber,float ink){
	float n=sandbar(p)+.19*grain1+.04*fiber;
	float t=TIME;
	float swell=.15*sin(t*1.9+p.x*.88)+.05*cos(t*3.3+p.y*1.97);
	float tide=n+swell*.72;
	vec3 grass=mix(vec3(.343,.501,.154),vec3(.599,.638,.19),.41+ink*.41);
	vec3 sand=vec3(.918,.724,.427)+grain1*.12;
	vec3 c=mix(sand,grass,smoothstep(1.93,2.16,n+grain1*.7+ink*.95));
	c=mix(c,vec3(.985,.879,.626),1.-smoothstep(.06,.29,tide));
	c*=1.+.18*ink;
	if(tide<0.){
		float sun=sin(11.*p.y+2.4*sin(p.x*1.8+p.y*1.13+t*1.37)+t*1.8-2.9*grain1);
		float cur=sin(3.21*p.y+1.25*sin(p.x*.88+p.y*.44+t*.84)+t*.93+grain1*.79);
		float shallows=smoothstep(-12.,.25,n+.86*cur+2.13*ink);
		c=mix(vec3(.014,.182,.231),vec3(.021,.432,.408),shallows);
		c=mix(c,vec3(.107,.633,.512),smoothstep(-2.55,.0,tide+.44*ink+.21*grain1));
		c*=1.+sun*.048+cur*.079+grain1*.25+ink*.11;
		float s=speck(p*vec2(.78,9.81)+vec2(-t*.91,t*.6));
		float glint=smoothstep(.94,1.,sun)*smoothstep(.015,.269,s+.20*ink)*smoothstep(-.31,.78,cur);
		float rim=1.-smoothstep(.02,.135,abs(tide));
		float w=abs(fract(.5+tide*1.09+.45*t+.24*grain1)-.5);
		rim+=.72*(1.-smoothstep(.02,.07,w))*smoothstep(-1.174,-.2,tide);
		vec2 d=p-hull;
		float tail=-dot(d,heading)+1.1;
		float side=abs(dot(d,vec2(-heading.y,heading.x)));
		float wake=abs(side-.18-.367*tail-.05*sin(9.*tail-t*11.)-.21*grain1);
		float spray=smoothstep(-.25,.35,grain1+.33*s+.15*sin(8.7*tail+4.1*side-12.*t));
		float spread=(1.-smoothstep(.019,.085+.034*max(tail,0.),wake))*smoothstep(.13,.74,tail)*(1.-smoothstep(1.55,5.11,tail))*(.35+.7*spray);
		spread+=clamp(1.-abs(side)/.65,0.,1.)*smoothstep(1.,2.52,tail)*(1.-smoothstep(2.5,5.67,tail))*(.094+.39*spray);
		c=mix(c,vec3(.796,.962,.846),clamp(rim+glint*.69+planing*spread*.92,0.,1.));
		float edge=max(abs(p.x),abs(p.y));
		c=mix(c,vec3(.69,.9,.8),.69*(1.-smoothstep(.01,.085,abs(edge-69.69))));
	}
	return c;
}
void fragment(){
	vec2 p=pos;
	float sm=speck(p*0.55);
	float noise=0.55*sm+0.3*speck(p*1.96)+0.15*speck(p*9.1);
	float fiber=speck(p*46.)*0.55+speck(p*24.)*0.25+speck(p*7.)*0.20;
	float z=p.y+4.8*sin(p.x*0.105+seed_offset)+1.5*cos(p.x*0.26)+noise;
	float x=p.x+3.4*sin(p.y*0.157+seed_offset*0.5)+noise;
	float north=1.0-smoothstep(-33.25,-32.75,z);
	float south=smoothstep(32.7,33.3,z);
	float west=1.0-smoothstep(-24.,-22.,x);
	float east=smoothstep(20.45,21.55,x);
	float marsh=smoothstep(13.62,14.38,x)*smoothstep(1.7,2.3,p.y);
	float snowy=max(north,frost*(1.0-0.7*south));
	vec3 meadow=vec3(0.427,0.458,0.247);
	meadow=mix(meadow,vec3(0.407,0.563,0.245),spring);
	meadow=mix(meadow,vec3(0.631,0.54,0.233),summer);
	meadow=mix(meadow,vec3(0.213,0.318,0.204),west);
	meadow=mix(meadow,vec3(0.402,0.544,0.225),east);
	meadow=mix(meadow,vec3(0.225,0.356,0.226),marsh);
	meadow=mix(meadow,vec3(0.83,0.524,0.193),south);
	meadow=mix(meadow,vec3(0.733,0.776,0.843),snowy);
	float fields=speck(p*0.22)+0.33*speck(p*0.1);
	meadow*=1.0+0.21*fields+0.23*noise;
	float paper=1.0+fiber*0.29+noise*0.16+speck(p*vec2(2.,15.))*0.047;
	vec3 c=meadow;
	float wet=bank(p)+noise*0.18+0.02*fiber;
	float trail=path_dist(p)+noise*0.52+fiber*0.07+0.085*sin(p.x*1.6+p.y*1.34);
	float shore=abs(wet);
	if(ocean){
		c=sea_paper(p,noise,fiber,fields);
	}else if(cave){
		vec2 plates=p+noise*0.09;
		float marks=sin(plates.x*2.2+sin(plates.y*2.3))+cos(plates.y*3.4);
		c=vec3(0.235,0.193,0.251)*(1.0+0.35*fields+0.28*noise+0.05*marks);
	}else{
		vec3 road=mix(vec3(0.815,0.693,0.471),vec3(0.553,0.659,0.793),snowy);
		road+=vec3(0.078,0.077,0.052)*noise;
		c=mix(c,road,1.-smoothstep(0.927,1.0,trail));
		c=mix(c,vec3(0.264,0.156,0.065),0.23*(1.-smoothstep(0.0,0.035,abs(trail-0.985))));
		c=mix(c,mix(vec3(0.96,0.84,0.56),vec3(0.91,0.945,0.97),snowy),1.0-smoothstep(0.12,0.17,shore));
		if(wet<0.0){
			float rip=sin(p.y*35.0+p.x*1.6+sin(p.x*2.6+TIME*0.43)*2.2+TIME*1.08+noise*2.2);
			float spark=texture(grain,vec2(p.x*0.0025-TIME*0.0005,p.y*0.022)).g;
			float foamy=smoothstep(0.78,1.0,rip)*smoothstep(0.59,0.87,spark);
			vec3 water=mix(vec3(0.025,0.219,0.221),vec3(0.048,0.446,0.432),smoothstep(-1.3,0.0,wet)+noise*0.5);
			water=mix(water,vec3(0.44,0.823,0.667),foamy+0.7*(1.-smoothstep(0.,0.08,shore)));
			c=water*(1.+0.07*rip+0.32*noise);
		}
		float edge=max(abs(p.x),abs(p.y));
		c=mix(c,vec3(0.476,0.35,0.175),smoothstep(69.62,69.71,edge)*0.48);
		c=mix(c,vec3(0.19,0.125,0.059),0.55*(1.-smoothstep(0.0,0.055,abs(edge-69.68))));
	}
	ALBEDO=c*paper*(1.-0.18*damp);
	ROUGHNESS=1.0;
	EMISSION=c*0.014;
}
