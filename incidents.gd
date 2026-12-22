extends Node3D
# Small prop rigs are shared by all incidents. Only the reflection needs a second view.
var g
var shadow=Node3D.new()
var limbs=[]
var watchers=Node3D.new()
var aux=Label3D.new()
var bottle=Node3D.new()
var pipe=Node3D.new()
var plume=CPUParticles3D.new()
var mirror=SubViewport.new()
var bell:Skeleton3D
var message=false
var fallen=-1.
var fractured=0.
var damp=0.
var print_uv=Vector2(.59,.43)


func prop(parent,mesh,where,colour,conductive=.0,light=.0):
	var n=MeshInstance3D.new()
	n.mesh=mesh
	var m=StandardMaterial3D.new()
	m.albedo_color=Color(colour)
	m.metallic=conductive
	m.roughness=.28
	if light>0.:
		m.emission_enabled=true
		m.emission=m.albedo_color
		m.emission_energy_multiplier=light
	n.material_override=m
	n.position=where
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n


func cylinder(parent,r,height,y,color):
	var c=CylinderMesh.new()
	c.height=height
	c.top_radius=r
	c.bottom_radius=r
	return prop(parent,c,Vector3(0,y,0),color,.64)


func setup(game):
	g=game
	add_child(shadow)
	shadow.visible=false
	for i in 6:
		var geo=CapsuleMesh.new()
		geo.radius=[.202,.113,.054,.054,.085,.085][i]
		geo.height=[.76,.31,.674,.674,.87,.87][i]
		var n=prop(shadow,geo,Vector3(0,[1.22,1.73,1.18,1.18,.48,.48][i],0),"02090b")
		n.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		n.material_override.disable_fog=true
		if i>1:n.position.z=(-1 if i%2 else 1)*(.18 if i<4 else .099)
		limbs.append(n)
	add_child(watchers)
	for i in [-1,1]:
		var eye=SphereMesh.new()
		eye.radius=.049
		eye.height=.057
		prop(watchers,eye,Vector3(i*.107,0,0),"cdecbe",2.,3.)
		var pupil=SphereMesh.new()
		pupil.radius=.022
		pupil.height=.05
		prop(watchers,pupil,Vector3(i*.107,0,.037),"020509")
	watchers.visible=false
	aux.text="IT'S\nBEHIND YOU"
	aux.font=preload("res://art/DejaVuSansMono-Bold.ttf")
	aux.font_size=68
	aux.pixel_size=.00072
	aux.modulate=Color("ff6639")
	aux.outline_size=9
	aux.position=Vector3(-.772,1.098,-.884)
	aux.rotation.y=.31
	aux.visible=false
	add_child(aux)
	add_child(bottle)
	cylinder(bottle,.035,.126,0.,"49766d")
	cylinder(bottle,.037,.021,.055,"cd9958")
	cylinder(bottle,.037,.012,-.056,"996148")
	cylinder(bottle,.026,.026,.07,"42504d")
	cylinder(bottle,.036,.031,0.,"bbaf82")
	bottle.position=Vector3(.576,.948,-.56)
	add_child(pipe)
	pipe.position=Vector3(1.81,1.47,-3.17)
	pipe.rotation.z=PI*.5
	cylinder(pipe,.089,.235,0.,"4e5e58")
	cylinder(pipe,.105,.054,.107,"ad6542")
	cylinder(pipe,.081,.013,.141,"061116")
	add_child(plume)
	plume.position=Vector3(1.653,1.47,-3.17)
	plume.emitting=false
	plume.one_shot=true
	plume.amount=92
	plume.lifetime=1.35
	plume.explosiveness=.74
	plume.direction=Vector3(-1,.11,.08)
	plume.spread=14.
	plume.initial_velocity_min=.85
	plume.initial_velocity_max=2.7
	plume.gravity=Vector3(0,.39,0)
	plume.scale_amount_min=.051
	plume.scale_amount_max=.28
	plume.mesh=QuadMesh.new()
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://jet.gdshader")
	plume.material_override=mat
	plume.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var grad=Gradient.new()
	grad.colors=PackedColorArray([Color(1,1,1,.69),Color(1,1,1,0)])
	plume.color_ramp=grad
	# Mirror a skinned bell on an isolated layer. No image is recorded or played back.
	mirror.size=Vector2i(320,128)
	mirror.own_world_3d=true
	mirror.transparent_bg=true
	mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(mirror)
	var cam=Camera3D.new()
	mirror.add_child(cam)
	cam.position=Vector3(0,0,1.21)
	cam.fov=52
	cam.current=true
	var light=DirectionalLight3D.new()
	light.rotation=Vector3(-.45,-.76,0)
	mirror.add_child(light)
	var brass=StandardMaterial3D.new()
	brass.vertex_color_use_as_albedo=true
	brass.emission_enabled=true
	brass.emission=Color("466d67")
	brass.emission_energy_multiplier=.3
	bell=g.rig.skeleton("bell",brass,0,49)
	bell.reparent(mirror,false)
	g.rig.diver=g.rig.body.get_child(0)
	g.hull.set_shader_parameter("echo_view",mirror.get_texture())
	g.glass.set_shader_parameter("traces",preload("res://art/traces.png"))


func update(dt,ev,t,death,alarm):
	shadow.visible=ev=="shadow" and t<1.6
	if shadow.visible:
		shadow.position=Vector3(lerpf(-2.39,2.4,t/1.6),.02*abs(sin(t*11)), -5.42)
		for i in range(2,6):limbs[i].rotation.z=.39*sin(t*12.+PI*(i%2)+(.0 if i>3 else PI))
	watchers.visible=ev=="eyes" and t<1.84 and abs(t-.95)>.08
	watchers.position=Vector3(-.94+.08*sin(2*t),1.87+.02*cos(4*t),-4.1)
	aux.visible=ev=="message" and t<1.85
	g.hull.set_shader_parameter("distress",aux.visible)
	if ev=="drop" and fallen<0.:fallen=0.
	if fallen>=0.:
		fallen+=dt
		var a=minf(fallen,.95)
		bottle.position=Vector3(.576+.18*a,.948-minf(.913,4.905*pow(maxf(0.,a-.22),2.)),-.56+.83*a)
		bottle.rotation=Vector3(minf(a*5.,PI*1.5),a*3.,.0)
		bottle.visible=fallen<1.
	else:
		bottle.visible=true
		bottle.position=Vector3(.576,.948,-.56)
		bottle.rotation=Vector3.ZERO
	if ev=="vent":pipe.rotation.z=PI*.5+.053*exp(-3*t)*sin(t*43.)
	if ev=="cracks":fractured=maxf(fractured,smoothstep(.04,1.,t))
	if g.dread.route==1 and death>.835:fractured=1.
	var in_tank=ev=="echo" and t<2.1
	mirror.render_target_update_mode=SubViewport.UPDATE_ALWAYS if in_tank else SubViewport.UPDATE_DISABLED
	var weight=0.
	if in_tank:
		var skull=Transform3D(Basis(Vector3.FORWARD,.3*sin(3.*t))*Basis(Vector3.UP,-.51+.27*t),Vector3(-.83+.73*t,.10*sin(t*2.),.24))
		bell.set_bone_pose(4,skull)
		bell.set_bone_pose(6,skull.translated_local(Vector3(.209,0,.248)))
		weight=smoothstep(.04,.44,t)*(1.-smoothstep(1.58,2.1,t))
	g.hull.set_shader_parameter("ghost",weight)
	damp=maxf(0.,damp-dt*.069)
	g.glass.set_shader_parameter("palm",print_uv)
	g.glass.set_shader_parameter("stain",damp)
	g.glass.set_shader_parameter("shatter",fractured)
	g.glass.set_shader_parameter("red",alarm)
	g.glass.set_shader_parameter("time",g.clock)
