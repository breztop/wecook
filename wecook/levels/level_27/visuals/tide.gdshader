shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float tide : hint_range(0.0,1.0) = 0.0;
varying vec2 p;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz;}
float shore(vec2 q){return mix(9.3,4.2,tide)+0.52*sin(q.y*.78)+0.20*cos(q.y*1.8);}
void fragment(){
 float zbank=6.6+0.47*cos(p.x*.44)+0.37*sin(p.x*1.15)+max(0.0,-p.x-8.8)*1.62;
 float depth=max(p.x-shore(p),abs(p.y)-zbank);
 float t=TIME*.8;
 float crest=.15*sin(p.y*2.1+t)+.07*sin(p.y*4.6-t);
 if(depth<crest){discard;}
 float dist=max(0.,depth-crest);
 vec2 q=p+vec2(.09*sin(p.y*2.+t),.05*cos(p.x*2.3-t));
 float swell=sin(q.x*1.35+q.y*1.8+t)*cos(q.y*1.95-t)*.5+.5;
 float detail=sin(q.x*8.1+t+sin(q.y*3.2))*cos(q.y*9.9-t)*.5+.5;
 float shallow=1.-smoothstep(.0,4.0,dist);
 vec3 sea=mix(vec3(.08,.39,.64),vec3(.11,.59,.73),swell);
 sea=mix(sea,vec3(.31,.82,.76),shallow*.74);
 float lines=smoothstep(.89,.99,detail)*smoothstep(.25,.80,swell);
 sea=mix(sea,vec3(.88,.98,.98),lines*.20);
 float foam=(1.-smoothstep(.035,.20,dist))*(.65+.35*sin(p.y*3.1+t)*sin(p.y*3.1+t));
 float swash=1.-smoothstep(.04,.13,abs(dist-.48-.15*sin(p.y*2.6-t)));
 sea=mix(sea,vec3(.98,.99,.94),max(foam,swash*.32));
 ALBEDO=OUTPUT_IS_SRGB?sea:pow(sea,vec3(2.2));
}
