shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform sampler2D streak;
uniform sampler2D traces;
uniform float time;
uniform float shatter;
uniform float stain;
uniform vec2 palm=vec2(.55,.53);
uniform float red;
void fragment(){
 vec2 uv=UV*vec2(2.1,1.);
 vec2 drops=texture(streak,uv-vec2(.0,.017*time)).rg-.5;
 float rim=pow(abs(UV.x-.5)*2.,2.)+.54*pow(abs(UV.y-.5)*2.,3.);
 float vein=sin(uv.x*341.+4.*sin(uv.y*7.+time*.27));
 vec2 q=(UV-palm)*vec2(3.66,1.61);
 vec2 smudge=q*vec2(2.8,1.96)+.5;
 float mark=texture(traces,clamp(smudge,.002,.998)).r*stain;
 vec2 crack=vec2((UV.x-.595)*2.65,(UV.y-.44)*1.21);
 float split=texture(traces,clamp(crack+.5,.002,.998)).g*(1.-smoothstep(shatter*.64,shatter*.64+.018,length(crack)))*step(.001,shatter);
 float shine=abs(drops.y)*1.25+dot(drops,drops)*1.3+.04*max(0.,vein);
 vec3 rgb=mix(vec3(.38,.77,.76),vec3(.99,.33,.13),max(red*.74,smoothstep(.72,.93,UV.x)));
 rgb+=.48*split;
 ALBEDO=OUTPUT_IS_SRGB?rgb:rgb*rgb;
 ALPHA=min(.88,shine*rim+mark*(.39+shine)+split*.83);
}
