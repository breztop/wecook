shader_type spatial;
render_mode cull_disabled;
uniform vec4 broth_color : source_color = vec4(.80,.596,.329,1.0);
uniform vec4 oil_color : source_color = vec4(.863,.667,.40,1.0);
uniform bool heated = false;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	// Radius 100.1 mm on a zero-thickness 200.2 mm plane, original y=79mm.
	// It meets the original K_BOWL inner wall, not a thick floating puck.
	if (r > 1.0) { discard; }
	float t = TIME * (heated ? 1.15 : .16);
	float angle = atan(p.y, p.x);
	float wave = .5 + .5*sin(24.0*r - t + 2.0*sin(angle*4.0+t*.21));
	vec3 liquid = broth_color.rgb * (.978 + .043*wave);
	float edge = smoothstep(.962,.982,r) * (1.0-smoothstep(.989,1.0,r));
	liquid = mix(liquid, oil_color.rgb,edge*.28);
	// Match the original 17 oil droplets; their small rounded highlights
	// are procedural at the original golden-angle layout, not 17 baked spheres.
	float oil = 0.0;
	float highlight = 0.0;
	for (int i=0;i<17;i++) {
		float fi=float(i);
		float a=fi*2.39996;
		float rr=.8492*sqrt((fi+.5)/17.0);
		vec2 center=rr*vec2(cos(a),-sin(a));
		center+=.004*vec2(sin(t+fi),cos(t+fi*.73));
		vec2 q=p-center;
		vec2 v=vec2(cos(a)*q.x-sin(a)*q.y,sin(a)*q.x+cos(a)*q.y);
		float d=length(v/vec2(.05994,.03796));
		oil=max(oil,1.0-smoothstep(.73,1.0,d));
		float glint=length((v-vec2(-.015,-.010))/vec2(.026,.014));
		highlight=max(highlight,1.0-smoothstep(.45,1.0,glint));
	}
	liquid=mix(liquid,oil_color.rgb,oil*.72);
	liquid+=highlight*.040;
	// Soft original meniscus arcs and scalar heated-only bubbles.
	float arc_gate=smoothstep(.16,.23,-angle)*(1.0-smoothstep(.77,.92,-angle));
	float arcs=0.0;
	for (int j=0;j<3;j++) {
		float rr=.48+.14*float(j);
		arcs=max(arcs,1.0-smoothstep(.002,.010,abs(r-rr)));
	}
	liquid+=arcs*arc_gate*.018;
	float bubbles=0.0;
	if (heated) {
		for (int j=0;j<5;j++){
			float fj=float(j);float u=fract(TIME*.92+fj*.193);
			vec2 center=(.26+.115*fj)*vec2(cos(fj*2.41),sin(fj*2.41));
			float ring=1.0-smoothstep(.005,.013,abs(length(p-center)-(.015+.038*u)));
			bubbles=max(bubbles,ring*sin(u*3.141593));
		}
		liquid+=bubbles*.095;
	}
	ALBEDO=liquid;
	ROUGHNESS=mix(.21,.14,oil);
	SPECULAR=.38;
}
