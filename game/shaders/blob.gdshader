shader_type spatial;
render_mode unshaded, blend_mul, cull_disabled, depth_draw_never, fog_disabled;
void fragment(){
	float d=length(UV*2.0-1.0);
	float a=1.0-smoothstep(0.0,1.0,d);
	ALBEDO=vec3(1.0)-a*vec3(0.36,0.405,0.46);
	ALPHA=1.0;
}
