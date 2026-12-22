shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D capture : hint_screen_texture, filter_linear, repeat_disable;
uniform vec4 safe_zone = vec4(.2,.48,.8,.82);
uniform float fear;
uniform float alarm;
uniform float beat;
uniform float hit;
uniform float blank;
uniform float pulse_time;
uniform float force_fx;
uniform float shutter;
void fragment(){
 vec2 uv=SCREEN_UV;
 vec2 p=uv*2.-1.;
 vec2 outside=max(safe_zone.xy-uv,uv-safe_zone.zw);
 float free=smoothstep(.002,.072,max(outside.x,outside.y));
 float r=dot(p,p*vec2(.88,1.08));
 float side=smoothstep(.29,1.43,r+beat*.081);
 float peak=alarm*force_fx;
 vec3 c=texture(capture,uv).rgb;
 float peripheral=free*peak*smoothstep(.42,1.26,r);
 if(peripheral>.001){
  vec2 stepv=SCREEN_PIXEL_SIZE*p*(1.9+1.6*beat+shutter*2.7)*peripheral;
  vec3 a=texture(capture,uv-stepv).rgb;
  vec3 b=texture(capture,uv+stepv).rgb;
  vec3 k=texture(capture,uv+vec2(-stepv.y,stepv.x)).rgb;
  c=mix(c,(vec3(a.r,b.g,b.b)*.45+(a+b+k)*.15+c*.1),peripheral*.88);
 }
 float y=dot(c,vec3(.29,.57,.14));
 float lava=.5+.24*sin(p.y*9.+pulse_time*1.05)+.26*sin(p.x*8.-pulse_time*1.35);
 vec3 red=vec3(c.r*.73+y*.47+.032,.25*c.g+.044*y,.22*c.b+.045*y);
 c=mix(c,red,peak*free*.79);
 float vign=smoothstep(.21,1.83,r+.14*peak*beat);
 c*=1.-vign*(.69+.22*peak);
 float ring=(.11*fear+.38*peak+.25*peak*beat+.46*hit)*side;
 c+=vec3(.84,.018,.009)*ring*(.68+.26*lava)*(1.-smoothstep(1.13,1.87,r))*free;
 c+=vec3(.17,.015,.006)*hit*free;
 c*=1.-free*min(1.,blank+shutter*.42);
 COLOR=vec4(c,1.);
}
