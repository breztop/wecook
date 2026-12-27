shader_type spatial;
render_mode diffuse_burley;
uniform vec4 wood_tint : source_color = vec4(0.37,0.22,0.13,1.0);
varying vec3 grain_pos;
void vertex(){grain_pos=VERTEX;}
void fragment(){
	float grain = sin(grain_pos.x*31.0 + sin(grain_pos.y*13.0+grain_pos.z*9.0)*1.5);
	float fine = sin(grain_pos.x*107.0+sin(grain_pos.z*17.0)*2.0);
	ALBEDO=wood_tint.rgb*(0.93+0.045*grain+0.018*fine);
	ROUGHNESS=0.83;
}
