shader_type spatial;
render_mode diffuse_burley;
uniform vec4 tone : source_color = vec4(0.65,0.61,0.53,1.0);
varying vec3 world_point;
void vertex() { world_point=(MODEL_MATRIX * vec4(VERTEX,1.0)).xyz; }
void fragment() {
	float a=sin(world_point.x*3.5+sin(world_point.y*4.8)*1.4);
	float b=sin(world_point.x*37.0+world_point.y*27.0);
	ALBEDO=tone.rgb*(0.98+0.012*a+0.003*b);
	ROUGHNESS=0.95;
}
