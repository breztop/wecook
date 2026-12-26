shader_type spatial;
render_mode cull_disabled;
uniform float tide : hint_range(0.0,1.0) = 0.0;
varying vec2 p;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz;}
float shore(vec2 q){return mix(9.3,4.2,tide)+0.52*sin(q.y*0.78)+0.20*cos(q.y*1.8);}
float rand(vec2 q){return fract(sin(dot(q,vec2(127.1,311.7)))*43758.5453);}
void fragment(){
 float edge=shore(p)-p.x;
 float wet=1.0-smoothstep(0.02,2.25,edge);
 float grains=rand(floor(p*83.0));
 float strips=sin(p.y*7.0+sin(p.x*3.7)*1.2)*.5+.5;
 float var=sin(p.x*1.8+p.y)*sin(p.y*2.3-p.x)*.5+.5;
 vec3 dry=mix(vec3(0.79,.61,.38),vec3(.92,.78,.50),var);
 vec3 dam=mix(vec3(.38,.28,.19),vec3(.54,.42,.28),strips);
 vec3 sand=mix(dry,dam,wet*.84)*(0.96+0.06*grains);
 ALBEDO=OUTPUT_IS_SRGB?sand:pow(sand,vec3(2.2));
 ROUGHNESS=mix(.96,.64,wet);
}
