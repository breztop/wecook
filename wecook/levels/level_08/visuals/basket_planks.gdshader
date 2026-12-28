shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

varying vec2 deck;
float hash21(vec2 p){
	return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);
}
void vertex(){
	deck = VERTEX.xz;
}
void fragment(){
	float row = floor(deck.y/0.59);
	vec2 tile = vec2((deck.x+mod(row,2.0)*1.298)/2.596,deck.y/.59);
	vec2 edge = min(fract(tile),1.0-fract(tile));
	vec2 aa = max(fwidth(tile),vec2(.0006));
	float seam = 1.0-min(smoothstep(.005-aa.x,.005+aa.x,edge.x),smoothstep(.012-aa.y,.012+aa.y,edge.y));
	float r = hash21(floor(tile));
	float grain = sin(deck.y*89.0+sin(deck.x*2.4)*1.8)*.022;
	float fine = sin(deck.y*182.0+deck.x*2.0)*.009;
	vec3 wood = mix(vec3(.68,.43,.23),vec3(.80,.55,.31),r)*(1.0+grain+fine);
	ALBEDO = mix(wood,vec3(.39,.23,.13),seam*.80);
	ROUGHNESS=.87;
	SPECULAR=.17;
}
