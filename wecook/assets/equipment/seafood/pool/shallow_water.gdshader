shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec2 point;
void vertex(){point=VERTEX.xz;}
void fragment(){
	vec2 p=point*4.0;
	float t=TIME*.8;
	float a=sin(p.x*2.3+sin(p.y*2.1+t)*1.0+t);
	float b=cos(p.y*2.5+sin(p.x*1.8-t)*.8-t*.9);
	float wave=(a*b*.5+.5);
	float lines=pow(max(0.0,1.0-abs(a+b)),4.0);
	vec3 color=mix(vec3(.07,.43,.55),vec3(.24,.76,.77),wave);
	color+=vec3(.15,.21,.19)*lines;
	float rim=smoothstep(.72,1.0,max(abs(point.x),abs(point.y)));
	color=mix(color,vec3(.12,.55,.61),rim*.4);
	ALBEDO=OUTPUT_IS_SRGB?color:pow(color,vec3(2.2));
}
