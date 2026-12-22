shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void vertex(){
 float s=length(MODEL_MATRIX[0].xyz);
 MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(INV_VIEW_MATRIX[0].xyz*s,0.),vec4(INV_VIEW_MATRIX[1].xyz*s,0.),INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
 vec2 d=(UV-.5)*2.;
 ALBEDO=vec3(.62,.85,.85);
 ALPHA=.4*COLOR.a*pow(max(0.,1.-dot(d,d)),2.);
}
