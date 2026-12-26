shader_type spatial;
render_mode cull_disabled;
uniform vec4 original_color : source_color = vec4(1.0);
uniform float original_roughness=.5;
uniform float original_metallic=0.0;
// Chitin, crispy breading, sushi fibers, brushed metal.
uniform int finish=0;
uniform float grain_density=85.0;
uniform float detail_strength=.24;
varying vec3 object_meters;
void vertex() {
	object_meters=VERTEX*vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
}
// Nonperiodic, trilinearly interpolated value noise: no visible plaid
// or grid stripes across chitin, crumbs or rice.
float hash3(vec3 v) {
	v=fract(v*.1031);
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z)*2.0-1.0;
}
float lattice(vec3 p) {
	vec3 i=floor(p),f=fract(p);
	f=f*f*(3.0-2.0*f);
	float a=mix(hash3(i),hash3(i+vec3(1,0,0)),f.x);
	float b=mix(hash3(i+vec3(0,1,0)),hash3(i+vec3(1,1,0)),f.x);
	float c=mix(hash3(i+vec3(0,0,1)),hash3(i+vec3(1,0,1)),f.x);
	float d=mix(hash3(i+vec3(0,1,1)),hash3(i+vec3(1,1,1)),f.x);
	return mix(mix(a,b,f.y),mix(c,d,f.y),f.z);
}
void fragment() {
	vec3 q=object_meters*grain_density;
	float pixel=max(length(dFdx(q)),length(dFdy(q)));
	float detail_fade=1.0-smoothstep(.48,1.75,pixel);
	float n=lattice(q+vec3(5.2,1.8,4.6));
	float grain=lattice(q*1.87+vec3(1.1,4.2,2.5));
	float variation=0.0, polish=0.0;
	if (finish==0) {
		float lines=lattice(q*vec3(.77,.9,.34));
		variation=.46*n+.40*grain+.14*lines; polish=.14*variation;
	} else if (finish==1) {
		float pores=smoothstep(.24,.60,n*grain+.25*n);
		variation=.48*n+.25*grain-.38*pores; polish=.12*variation;
	} else if (finish==2) {
		variation=.70*lattice(q*vec3(1.5,.43,1.4))+.30*grain; polish=.05*variation;
	} else {
		variation=.64*lattice(q*vec3(.11,2.1,2.1))+.20*grain; polish=.10*variation;
	}
	ALBEDO=original_color.rgb*(1.0+detail_strength*detail_fade*variation);
	METALLIC=original_metallic;
	ROUGHNESS=clamp(original_roughness-polish*detail_fade,.08,1.0);
}
