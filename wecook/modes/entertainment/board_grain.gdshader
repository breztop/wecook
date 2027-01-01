shader_type spatial;
render_mode cull_disabled;
uniform vec4 honey : source_color = vec4(0.67,0.44,0.23,1.0);
uniform vec4 dark : source_color = vec4(0.38,0.22,0.11,1.0);
varying vec3 world_pos;
void vertex() { world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float grain(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.0),f.x),f.y);
}
void fragment() {
	vec2 p=(world_pos.xz+vec2(5.925,3.46))/vec2(11.85,6.92);
	float broad=grain(vec2(p.x*4.0,p.y*24.0));
	float warp=grain(vec2(p.x*7.0,p.y*5.0));
	float fine=grain(vec2(p.x*15.0,p.y*340.0+warp*18.0));
	float threads=grain(vec2(p.x*45.0,p.y*910.0+warp*18.0));
	float fibers=sin(p.y*1180.0+warp*16.0)*0.035;
	float rings=sin(p.y*180.0+warp*8.0)*0.045;
	ALBEDO=mix(dark.rgb,honey.rgb,clamp(0.23+broad*.34+fine*.22+threads*.10+fibers+rings,0.0,1.0));
	ROUGHNESS=.63;
}
