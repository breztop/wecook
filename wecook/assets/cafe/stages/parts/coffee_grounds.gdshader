shader_type spatial;
render_mode cull_back;
varying vec3 local_pos;
float jitter(vec2 p){return fract(sin(dot(p,vec2(33.148,71.718)))*43758.54);}
void vertex(){local_pos=VERTEX;}
void fragment(){
 vec2 p=local_pos.xz*950.0;
 vec2 g=floor(p),f=fract(p)-.5;
 float a=jitter(g),b=jitter(g+vec2(4,7));
 float particle=1.0-smoothstep(.25,.57,length(f+vec2(a-.5,b-.5)*.24));
 ALBEDO=mix(vec3(.075,.028,.012),vec3(.31,.126,.042),a*.55+particle*.45);
 ROUGHNESS=.94;
}
