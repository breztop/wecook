shader_type spatial;
render_mode cull_disabled;
uniform vec2 half_extent = vec2(5.31,4.72);
uniform float tide : hint_range(0.0,1.0) = 0.0;
varying vec3 local;
float hash(vec2 a){return fract(sin(dot(a,vec2(127.1,311.7)))*43758.5453);}
void vertex(){ local=VERTEX; }
void fragment(){
 vec2 q=local.xz;
 vec2 d=half_extent-abs(q);
 float ripple=.18*sin(q.y*1.6)+.09*cos(q.x*2.6+q.y);
 float edge=min(d.x,d.y)+ripple;
 float moisture=1.0-smoothstep(.1,1.7,edge-tide*3.0);
 float fine=hash(floor(q*92.0));
 float striation=0.5+0.5*sin(q.y*8.0+sin(q.x*2.7)*1.5);
 float variation=.5+.5*sin(q.x*1.6+q.y)*cos(q.y*2.0);
 vec3 dry=mix(vec3(.82,.66,.43),vec3(.87,.73,.51),variation);
 vec3 wet=mix(vec3(.55,.44,.30),vec3(.62,.51,.36),striation);
 vec3 color=mix(dry,wet,moisture*.86)*(0.985+.03*fine);
 float shore=1.0-smoothstep(.03,.15,abs(edge+.25-tide*2.0+.07*sin(TIME*1.9+q.y*2.4)));
 color=mix(color,vec3(.80,.91,.88),shore*.65);
 ALBEDO=OUTPUT_IS_SRGB?color:pow(color,vec3(2.2));
 ROUGHNESS=mix(.96,.52,moisture);
 SPECULAR=mix(.18,.38,moisture);
}
