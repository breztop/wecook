shader_type spatial;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
	float grain=sin(p.z*2200.0+sin(p.x*80.0)*1.6)*.06+sin(p.y*1700.0+p.x*45.0)*.045;
	ALBEDO=mix(vec3(.12,.055,.024),vec3(.29,.14,.064),.58+grain);
	METALLIC=.05;ROUGHNESS=.44;
}
