shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float phase = 0.0;
uniform sampler2D cloud_noise : repeat_enable, filter_linear_mipmap;
varying vec2 at;
void vertex(){at=VERTEX.xz;}
void fragment(){
	vec2 p=at*.0175+vec2(phase*.0035,phase*.0012);
	// One small reusable seamless noise resource, two bilinear texture samples.
	// The second is a displaced "lighting" sample, no per-pixel fractal loop.
	float n=texture(cloud_noise,p).r;
	float lower=texture(cloud_noise,p+vec2(.026,-.019)).r;
	float mass=smoothstep(.43,.68,n);
	float light=smoothstep(.45,.72,n+.36*(n-lower));
	vec3 sky=mix(vec3(.19,.44,.72),vec3(.43,.69,.87),clamp((at.y+20.0)/52.0,0.0,1.0));
	vec3 cloud=mix(vec3(.60,.76,.88),vec3(.96,.98,1.0),light);
	float silver=smoothstep(.42,.45,n)-smoothstep(.45,.50,n);
	ALBEDO=mix(sky,cloud,mass)+silver*.045;
}
