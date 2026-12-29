shader_type spatial;
render_mode cull_disabled, shadows_disabled;

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p * vec2(1.0, 1.17));
	float a = atan(p.y, p.x);
	float contour = 0.72 + 0.11*sin(a*3.0 + 0.9) + 0.075*cos(a*5.0) + 0.045*sin(a*8.0);
	float main_blob = 1.0-smoothstep(contour-0.045,contour+0.02,r);
	float drops = max(1.0-smoothstep(0.10,0.145,length(p-vec2(0.78,0.28))),
		1.0-smoothstep(0.07,0.11,length(p-vec2(-0.64,-0.58))));
	float highlight = smoothstep(0.10,0.19,p.y) * (1.0-smoothstep(0.24,0.34,p.y));
	ALBEDO = mix(vec3(0.37,0.16,0.07),vec3(0.74,0.42,0.16),0.15+highlight*0.5);
	ROUGHNESS = 0.24;
	ALPHA = max(main_blob,drops)*0.83;
}
