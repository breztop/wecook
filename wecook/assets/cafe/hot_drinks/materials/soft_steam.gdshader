shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform vec4 vapor : source_color = vec4(.95,.97,.96,1.);
uniform float intensity = .22;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
void fragment(){
 float y=1.-UV.y;float x=UV.x-.5;
 float drift=.13*sin(y*7.5+TIME*.8)+.045*sin(y*18.-TIME*.9);
 float core=1.-smoothstep(.018,.16+y*.11,abs(x-drift));
 float fade=smoothstep(.03,.20,y)*(1.-smoothstep(.52,.98,y));
 float noise=.58+.42*sin(y*13.-TIME*1.5+x*4.);
 ALBEDO=vapor.rgb;ALPHA=core*fade*noise*intensity;
}