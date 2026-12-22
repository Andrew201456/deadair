shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
uniform sampler2D Hull_C;
uniform sampler2D Hull_N;
uniform sampler2D Hull_ORM;
uniform sampler2D Flood_N;
uniform sampler2D Hide_C;
uniform sampler2D Hide_N;
uniform sampler2D Hide_ORM;
uniform sampler2D Scale_C;
uniform sampler2D Scale_N;
uniform sampler2D letters : filter_linear;
uniform sampler2D crt : filter_linear;
uniform float alarm;
uniform sampler2D echo_view : filter_linear;
uniform float ghost;
uniform bool distress;
uniform float loss;
uniform float watch;
uniform float dark;
uniform float fatal;
uniform float voltage=1.;
uniform bool fixed_geo;
uniform float seal;
uniform float clock;
uniform bool actor;
varying vec3 wp;
varying flat int kind;
void vertex(){
 kind=int(UV2.x+.5);
 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 if(fixed_geo && wp.z < -12.56 && wp.z > -13.1 && abs(wp.x)<1.55){
   VERTEX.x+=sign(wp.x)*.31*(.5+.5*sin(clock*.63));
 }
}
vec3 lin(vec3 c){return OUTPUT_IS_SRGB?c:c*c;}
void fragment(){
 vec3 tint=COLOR.rgb;
 vec3 c=tint;
 vec3 glow=vec3(0.);
 float metal=0.,r=.46;
 vec3 n=normalize(NORMAL);
 vec3 wnorm=(INV_VIEW_MATRIX*vec4(n,0.)).xyz;
 vec2 st=UV;
 if(fixed_geo && kind<3){
  vec3 a=abs(wnorm);
  st=(a.x>a.y&&a.x>a.z?wp.zy:(a.y>a.z?wp.xz:wp.xy))*.82;
 }
 vec3 bump=vec3(.5);
 if(kind<4 || kind==14 || kind==26){
  vec3 pat=texture(Hull_C,st).rgb;
  vec3 orm=texture(Hull_ORM,st).rgb;
  bump=texture(Hull_N,st).rgb;
  c*=mix(vec3(1.),pat*2.,kind==2?.27:.73);
  metal=kind==2?.07:orm.b*.72;
  r=orm.g*.84+.04;
  if(kind==14){metal=.73;r=.115;c*=.52;bump=vec3(.5);}
  if(kind==26)c=tint;
 }else if(kind==4){
  float red=step(tint.g,tint.r);
  glow=c*(1.08+red*alarm*2.)*mix(voltage,1.,red);
  if(actor) glow*=1.26*(1.-smoothstep(.0,.13,seal));
  if(!actor)glow=mix(glow,vec3(1.0,.047,.015)*(1.+alarm*.75),alarm)*(1.-loss)*(1.-fatal);
  c*=.14;
 }else if(kind==5){
  vec2 uv=vec2(UV.x,1.-UV.y);
  glow=texture(crt,uv).rgb*(.99+.036*sin(uv.y*830.));
  if(ghost>0.){
   vec3 glint=texture(echo_view,vec2(1.-uv.x,uv.y)).rgb;
   glow+=glint*ghost*.58*(1.-smoothstep(.19,.62,glow.g));
  }
  c=vec3(.009);r=.45;
 }else if(kind==6){
  st=wp.xz*.43;
  vec2 rip=texture(Flood_N,st+vec2(clock*.013,clock*.019)).rg-.5;
  float x=wp.x+rip.x*.9;
  float z=wp.z+2.*rip.y;
  float pool=exp(-x*x*1.6)*pow(max(0.,cos((z+.3)*1.59)),3.);
  glow=vec3(.32,.68,.71)*pool*.74*voltage+vec3(.62,.11,.027)*exp(-25.*pow(abs(abs(x)-1.51),2.))*(.36+alarm);
  r=.13;metal=.56;bump.xy+=rip;
 }else if(kind==11){
  vec2 p=UV-.5;
  float a=atan(p.y,p.x);
  float d=length(p);
  float needle=abs(p.x+.49*p.y+.022*sin(clock*2.7));
  glow=vec3(.87,.64,.34)*(.7+.24*sin(a*37.)*step(.33,d))*(1.-step(.46,d));
  if(needle<.016 && p.y>-.05)glow=vec3(.32,.031,.007);
  c*=.19;
 }else if(kind==12){
  float y=abs(UV.y-.5-.17*sin(UV.x*28.+clock*3.)*sin(UV.x*7.+clock*2.));
  glow=vec3(.13,1.,.76)*(.11+exp(-y*70.));if(distress)glow=vec3(.07,.013,.007);c*=.022;
 }else if(kind==16){
  float glyph=texture(letters,UV).r;
  if(glyph<.3)discard;
  glow=tint*.8;
 }else if(kind==17){
  vec3 om=texture(Hide_ORM,UV).rgb;
  c=texture(Hide_C,UV).rgb*(.21+.79*tint.r)*om.r*1.22;
  bump=texture(Hide_N,UV).rgb;
  r=clamp(om.g+.01-.14*tint.g,.21,.65);
 }else if(kind==18){
  float d=length(UV),a=atan(UV.y,UV.x);
  float fibers=.55+.11*cos(62.*a+sin(d*6.))+.085*sin(89.*a+d*9.);
  float veins=abs(sin(UV.y*12.+sin(UV.x*9.+UV.y*6.)*1.35+cos(UV.x*25.+UV.y*31.)*.4));
  vec3 sclera=mix(vec3(.58,.47,.45),vec3(.4,.1,.09),(1.-smoothstep(.0,.14,veins))*smoothstep(.9,2.1,d));
  vec3 iris=mix(vec3(.018,.056,.076),vec3(.67,.89,.95),fibers)*(1.-.7*smoothstep(.72,1.,d));
  c=mix(mix(vec3(.014),iris,smoothstep(.31,.37,d)),sclera,smoothstep(.98,1.06,d))*(.28+.72*tint.r);
  glow=c*.27+vec3(.89,.99,1.)*exp(-99.*dot(UV-vec2(.21,.32),UV-vec2(.21,.32)));
  r=.095;
 }else if(kind>=19&&kind<=22){
  c*=.92+.08*sin(UV.y*41.+3.*sin(UV.x*11.));r=kind==21?.23:.16;
 }else if(kind>=23){
  c*=.63+.75*texture(Scale_C,UV).rgb;bump=texture(Scale_N,UV).rgb;
  if(kind==25){c=tint*(.69+.46*texture(Hull_C,UV*4.).r);bump=texture(Hull_N,UV*3.).rgb;}
  r=kind==25?.49:.27;
 }
 vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
 vec2 du=dFdx(st),dv=dFdy(st);
 vec3 t=dx*dv.y-dy*du.y, b=dy*du.x-dx*dv.x;
 vec3 nor=normalize(n+sign(du.x*dv.y-du.y*dv.x)*((bump.r-.5)*t+(bump.g-.5)*b)*1.25*inversesqrt(max(1.e-16,max(dot(t,t),dot(b,b)))));
 NORMAL=nor;
 float fres=pow(1.-clamp(dot(nor,VIEW),0.,1.),3.);
 vec3 ref=reflect(-VIEW,nor);
 float strip=exp(-90.*abs(ref.y-.54))+.4*exp(-54.*abs(ref.x+.79));
 glow+=vec3(.4,.73,.81)*(strip*(.08+.24*fres)+fres*.11)*(1.-r)*voltage;
 if(fixed_geo&&kind<3)glow+=c*vec3(.20,.29,.35)*voltage;
 if(kind!=5 && kind!=16){
  float wet=.1+pow(1.-r,2.);
  c=mix(c,c*vec3(1.18,.45,.37),alarm*.68);
  glow+=vec3(.78,.036,.014)*alarm*wet*(.104+fres*.54);
  if(kind==25||kind==26){
   vec3 spill=mix(vec3(.11,.77,.66),vec3(.89,.11,.03),alarm);
   glow+=spill*(.074+.15*fres+.093*max(0.,ref.z))*voltage;
  }
  if(kind==6)glow+=vec3(.85,.022,.006)*alarm*pow(abs(sin(wp.z*1.6+bump.x)),7.);
  float off=loss*(kind==12 && distress?0.:1.);
  if(actor)off=max(off,dark);
  c*=1.-off;glow*=1.-off;
  if(actor&&kind==4)glow*=1.+watch;
 }
 EMISSION=lin(glow);
 ALBEDO=lin(c);ROUGHNESS=r;METALLIC=metal;
}
