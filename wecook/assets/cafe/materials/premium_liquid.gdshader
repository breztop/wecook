shader_type spatial;
render_mode cull_back;
uniform vec4 lower_color : source_color = vec4(.67,.44,.25,1.0);
uniform vec4 upper_color : source_color = vec4(.76,.56,.35,1.0);
uniform vec4 syrup_color : source_color = vec4(.24,.085,.023,1.0);
uniform float opacity = .83;
uniform float bottom_clear = .35;
uniform float layering = .5;
uniform float marbling = 0.;
uniform float foam = 0.;
uniform float carbonation = 0.;
varying vec3 local_pos;
float hash(vec2 v){return fract(sin(dot(v,vec2(127.1,311.7)))*43758.5453);}
void vertex(){local_pos=VERTEX;}
void fragment(){
 float h=clamp((local_pos.y+.0825)/.165,0.,1.);
 float a=atan(local_pos.z,local_pos.x);
 float field=smoothstep(.12,.94,h+layering*.13*sin(a*3.0+h*9.0));
 vec3 c=mix(lower_color.rgb,upper_color.rgb,field);
 float tendril=sin(a*9.0+sin(h*10.0+a*2.0)*1.6+TIME*.05);
 float drips=smoothstep(.75,.98,tendril)*(1.0-smoothstep(.36,.98,h))*marbling;
 c=mix(c,syrup_color.rgb,drips*.95);
 float fizz=0.;
 if(carbonation>0.0){
   vec2 uv=vec2(a*9.0,h*25.0-TIME*.35);
   vec2 f=fract(uv)-.5;
   float seed=hash(floor(uv));
   fizz=1.-smoothstep(.05,.14,length(f-vec2(seed*.3-.15)));
   fizz*=step(.89,seed)*carbonation;
 }
 c+=fizz*.18;
 float top=smoothstep(.91,1.,h)*foam;
 c=mix(c,vec3(.91,.86,.69),top*.92);
 ALBEDO=c;ROUGHNESS=mix(.24,.46,top);SPECULAR=.45;
 ALPHA=mix(opacity*(1.-bottom_clear),opacity,smoothstep(.02,.30,h));
 ALPHA=max(ALPHA,top*.95);
}