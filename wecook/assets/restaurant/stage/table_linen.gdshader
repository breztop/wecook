shader_type spatial;
render_mode cull_back;

// Reusable woven dining mat, same single mesh and collision as the old mat.
uniform vec4 linen_tint : source_color = vec4(0.48,0.56,0.61,1.0);
varying vec2 fabric;

void vertex() {
	fabric = VERTEX.xz;
}
void fragment() {
	float r = length(fabric);
	float border = smoothstep(0.34,0.35,r) * (1.0-smoothstep(0.395,0.405,r));
	float hem = smoothstep(0.412,0.419,r);
	float weave = sin(fabric.x*150.0)*sin(fabric.y*150.0);
	vec3 base = mix(linen_tint.rgb,vec3(0.91,0.84,0.71),0.29);
	base = mix(base,vec3(0.90,0.82,0.67),border*0.86);
	base = mix(base,linen_tint.rgb*0.81,hem);
	ALBEDO = base * (0.98+0.02*weave);
	ROUGHNESS = 0.96;
}
