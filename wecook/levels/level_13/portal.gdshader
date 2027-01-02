shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform float clock;
uniform float transit = -10.0;
uniform bool incoming;
uniform float switch_in = 9.2;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y,p.x+0.00001);
	float dir = incoming ? 1.0 : -1.0;
	float t = clock * dir;
	float arc = a * 49.0 - t * 6.0 + r * 15.0;
	float spark = pow(max(0.0,cos(arc)),9.0);
	float radius = 0.66 + 0.016*sin(11.0*a+t*5.0);
	float rim = exp(-45.0*abs(r-radius));
	float wave = fract(r*4.0+t*1.7+sin(a*6.0)*0.08);
	float flash = max(0.0,1.0-(clock-transit)*2.8);
	float arrow = abs(p.x)-0.38;
	float mark = 1.0-smoothstep(0.025,0.055,abs(arrow-dir*abs(p.y))) ;
	mark *= 1.0-smoothstep(0.11,0.16,abs(p.y));
	float warning = (1.0 - smoothstep(0.0,1.2,switch_in)) * (0.45 + 0.55*sin(clock*18.0)*sin(clock*18.0));
	vec3 gate_color = incoming ? mix(vec3(1.0,0.39,0.02),vec3(1.0,0.85,0.22),warning) : vec3(0.035,0.58,1.0);
	ALBEDO = mix(gate_color,vec3(1.0),rim*0.6+flash*0.4);
	ALPHA = clamp(rim+mark+spark*exp(-9.0*abs(r-radius))+(0.18*wave+flash)*smoothstep(0.0,0.45,1.0-r),0.0,1.0);
}
