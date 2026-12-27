shader_type spatial;
render_mode diffuse_burley;
uniform vec4 oak : source_color = vec4(0.52,0.39,0.27,1.0);
varying vec3 world_point;
void vertex(){world_point=(MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;}
void fragment(){
	vec2 p=world_point.xz/vec2(2.8,0.74);
	p.x+=mod(floor(p.y),3.0)*0.333;
	vec2 f=fract(p);
	float edge=min(min(f.x,1.0-f.x),min(f.y,1.0-f.y));
	float seam=smoothstep(0.012,0.032,edge);
	float color_seed=fract(sin(dot(floor(p),vec2(12.91,31.47)))*43758.55);
	float grain=sin(world_point.z*14.0+sin(world_point.x*4.0)*2.0);
	vec3 board=oak.rgb*(0.94+0.11*color_seed+0.008*grain);
	ALBEDO=mix(board*0.76,board,seam);
	ROUGHNESS=0.80;
}
