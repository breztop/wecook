shader_type spatial;
render_mode diffuse_burley, cull_disabled;
uniform vec4 band_a : source_color = vec4(.82,.21,.14,1);
uniform vec4 band_b : source_color = vec4(.96,.83,.56,1);
void fragment(){
	float band=UV.x*10.0;
	float stripe=mod(floor(band),2.0);
	float seam=1.0-smoothstep(.001,.035,abs(fract(band)-.5));
	vec3 cloth=mix(band_a.rgb,band_b.rgb,stripe);
	float stitch=1.0-smoothstep(.012,.04,min(fract(band),1.0-fract(band)));
	cloth*=1.0-stitch*.12-seam*.025;
	ALBEDO=cloth;
	ROUGHNESS=.86;
	SPECULAR=.22;
}
