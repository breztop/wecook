shader_type spatial;
render_mode cull_back;
uniform vec4 base_color : source_color = vec4(.27,.075,.024,1.0);
uniform vec4 crema_color : source_color = vec4(.72,.42,.17,1.0);
uniform float radius = .05;
uniform int art = 0;
uniform float strength = .70;
varying vec3 local_pos;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
void vertex(){local_pos=VERTEX;}
void fragment(){
 vec2 q=local_pos.xz/radius;
 float r=length(q);float a=atan(q.y,q.x);
 float grains=hash(floor(q*70.));
 float rim=smoothstep(.68,.99,r);
 vec3 c=mix(base_color.rgb,crema_color.rgb,.42+rim*.35+(grains-.5)*.07);
 if(art==1){
  vec2 h=q*2.24;h.y=-h.y+.08;
  float heart_eq=pow(h.x*h.x+h.y*h.y-1.,3.)-h.x*h.x*h.y*h.y*h.y;
  float heart=1.-smoothstep(-.07,.035,heart_eq);
  c=mix(c,vec3(.87,.82,.66),heart*strength);
 }
 if(art==2){
  float leaf=0.;
  for(int i=0;i<6;i++){
    float f=float(i);float y=-.52+f*.184;float w=.29*(.72+.28*sin(f*.62));
    vec2 l=vec2(abs(q.x)-w*.68,q.y-y+.30*abs(q.x));
    float v=length(vec2(l.x/w,l.y/.095));
    leaf=max(leaf,1.-smoothstep(.78,.98,v));
  }
  float stem=(1.-smoothstep(.025,.045,abs(q.x)))*(1.-smoothstep(.63,.77,abs(q.y)));
  c=mix(c,vec3(.89,.82,.65),max(leaf,stem)*strength);
 }
 if(art==3){
  float ribbons=1.-smoothstep(.10,.19,abs(sin(r*23.+a*1.4)));
  c=mix(c,vec3(.23,.05,.017),ribbons*strength*(1.-rim));
 }
 ALBEDO=c;ROUGHNESS=.42;SPECULAR=.40;
}