extends Node
# Weight, cooldown in seconds, active duration. Incidents occupy a single slot.
const EVENTS={
	"outage":[6,22,1.56],"knock":[8,18,1.3],"shadow":[10,19,1.63],
	"reach":[3,29,2.4],"echo":[4,25,2.15],"voice":[9,13,2.25],
	"cracks":[4,34,2.1],"vent":[7,24,2.36],"drop":[5,45,1.87],
	"chair":[6,19,1.91],"rush":[4,27,2.11],"message":[4,29,1.93],
	"type":[7,20,2.7],"print":[7,23,2.54],"eyes":[6,25,1.97],
	"feint":[5,18,2.35],"vanish":[6,23,2.64],"nails":[8,17,2.2],
	"silence":[4,31,1.06],"slap":[5,26,2.81]
}
var g
var env
var art=preload("res://incidents.gd").new()
var event=""
var et=0.
var allowed={}
var last=[]
var next=1.5
var roll=RandomNumberGenerator.new()
var clock=0.
var kick=0.
var beat=0.
var pulse_age=3.
var breath=0.
var startled=0.
var speed=0.
var keyed=3.
var rest=0.
var wait=0.
var angle=0.
var lane=0.
var desired=0.
var offset=Vector3.ZERO
var tilt=0.
var gaze=0.
var touch=0.
var route=0
var prior=-1
var delay=0.
var entry=Transform3D.IDENTITY
var entry_fov=58.
var hush=0.
var sudden=0.
var peak=0.
var blink=0.
var drone
var ring
var sea
var cutoff=AudioEffectLowPassFilter.new()
var room_bus
var timers=[]
var first_voice=0.


func layer(stream,bus):
	var p=AudioStreamPlayer.new()
	g.add_child(p)
	p.stream=load("res://sfx/"+stream+".ogg")
	p.volume_db=-65.
	p.bus=bus
	p.play()
	return p


func setup(parent):
	g=parent
	env=g.cam.environment
	roll.randomize()
	room_bus=AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(room_bus,"Bulkhead")
	AudioServer.set_bus_send(room_bus,"Master")
	AudioServer.add_bus_effect(room_bus,cutoff)
	cutoff.cutoff_hz=16000.
	g.hum.bus="Bulkhead"
	var safety=AudioEffectLimiter.new()
	safety.ceiling_db=-2.0
	safety.threshold_db=-1.0
	AudioServer.add_bus_effect(0,safety)
	AudioServer.set_bus_volume_db(0,-3.)
	drone=layer("depth","Master")
	sea=layer("current","Bulkhead")
	ring=layer("tinnitus","Master")
	g.add_child(art)
	art.setup(g)
	g.glow.shadow_enabled=true
	g.glow.shadow_bias=.046
	g.glow.shadow_normal_bias=.34
	g.glow.omni_range=1.1
	g.glow.shadow_blur=1.2
	for name in ["sub","throb","gulp","choke","press","listen","still","slap","groan","nails","vent","fracture","fall","words","ear"]:
		g.samples[name]=load("res://sfx/"+name+".ogg")


func reset():
	if g.review or g.testing:roll.seed=7302
	event=""
	et=0.
	timers.clear()
	allowed.clear()
	last.clear()
	clock=0.
	peak=0.
	pulse_age=4.
	beat=0.
	kick=0.
	hush=0.
	breath=0.
	speed=0.
	keyed=3.
	rest=0.
	wait=1.
	angle=0.
	desired=0.
	lane=0.
	touch=0.
	art.fallen=-1.
	art.fractured=0.
	art.damp=0.
	next=roll.randf_range(1.05,2.65)
	g.sound("stop")
	g.rig.hands=[-1.,-1.]
	g.rig.gait.reset()
	startled=0.
	blink=0.
	sudden=0.
	offset=Vector3.ZERO
	gaze=0.
	tilt=0.


func key(_ch):
	speed=lerpf(speed,minf(11.,1./maxf(.094,keyed)),.38)
	keyed=0.
	if event=="type":after(.126,"key3",-10.,.79)


func mistake():
	g.sound("sub",-4.)
	g.sound("gasp",-4.,1.+.085*g.damage)
	g.sound("hit",-11.)
	if g.damage==2:
		event=""
		et=0.
		timers.clear()
		next=7.6
		first_voice=0.
		hush=0.
		g.sound("seal",-6.,.73)
	else:g.sound("groan",-7.)
	kick=1.
	startled=1.
	sudden=.18
	rest=0.
	wait=1.
	angle=roll.randf_range(-.24,.24)
	g.pulse_timer=.096
	breath=.93


func fatal():
	entry=g.cam.transform
	entry_fov=g.cam.fov
	route=roll.randi()%3
	if prior==route:route=(route+1+roll.randi()%2)%3
	if g.review or g.testing:route=0
	prior=route
	delay=roll.randf_range(.04,.79) if !(g.review or g.testing) else .34
	timers.clear()
	event=""
	hush=0.
	for p in [ring,drone,sea,g.hum]:p.volume_db=-80.
	g.sound("stop")
	g.sound("tick",-6.)
	g.sound("ear",-5.,1.24)
	beat=0.
	kick=0.


func end_progress(dt):
	if delay<=0.:return dt
	var spare=maxf(0.,dt-delay)
	delay=maxf(0.,delay-dt)
	if delay==0.:g.sound("stop")
	return spare


func after(t,s,db,pitch=1.):
	timers.append([clock+t,s,db,pitch])


func trigger(id):
	event=id
	et=0.
	last.append(id)
	if last.size()>4:last.pop_front()
	allowed[id]=clock+EVENTS[id][1]
	next=EVENTS[id][2]+roll.randf_range(2.1,5.9)
	match id:
		"outage":
			g.sound("wipe",-6.)
			after(1.16,"seal",-7.)
		"knock":
			g.sound("knock",-4.,.77)
			after(.28,"chair",-10.)
			kick=.71
		"shadow","rush":
			g.sound("step",-9.,1.15)
			after(.33,"step",-7.,1.12)
		"reach":g.sound("nails",-8.)
		"echo":g.sound("still",-8.)
		"voice":g.sound(["listen","still","whisp2","whisp4"][roll.randi()%4],-5.)
		"cracks":
			g.sound("fracture",-4.)
			kick=.6
		"vent":
			art.plume.restart()
			g.sound("vent",-5.)
			kick=.56
		"drop":
			g.sound("slip",-5.)
			after(.56,"fall",-6.)
		"chair":
			g.sound("chair",-7.,.85)
			kick=.43
		"message":g.sound("static",-12.)
		"type":
			after(.25,"key0",-9.,.83)
			after(.46,"key3",-10.,.76)
			after(.85,"key1",-8.,.93)
		"print":
			art.print_uv=Vector2(roll.randf_range(.32,.68),.485)
			g.sound("cloth",-9.)
		"eyes":g.sound("breath",-9.)
		"feint":g.sound("rasp",-8.)
		"vanish":
			g.sound("gate",-10.)
			desired=1.13 if lane<0 else -1.13
		"nails":g.sound("nails",-6.)
		"silence":silent(.79)
		"slap":g.sound("step",-6.)


func silent(span):
	hush=span
	g.sound("stop")


func choose():
	var bag=[]
	var total=0.
	for id in EVENTS:
		if allowed.get(id,0.)>clock or last.has(id):continue
		if id=="drop" and art.fallen>=0.:continue
		if id=="cracks" and art.fractured>.03:continue
		if id in ["slap","feint","reach"] and g.damage==0:continue
		if g.damage==2 and id in ["slap","reach","vanish","feint","rush"]:continue
		if g.limit-g.elapsed<2.1 and id in ["outage","rush","slap","chair","vent"]:continue
		var w=EVENTS[id][0]
		if g.damage==0 and id in ["shadow","voice","eyes"]:w*=2
		if speed>4. and id in ["type","knock","feint"]:w*=2
		total+=w
		bag.append([total,id])
	var p=roll.randf()*total
	for pair in bag:
		if pair[0]>=p:
			trigger(pair[1])
			return
	next=2.


func tick(dt):
	clock+=dt
	keyed+=dt
	speed*=exp(-dt*1.35)
	kick*=exp(-dt*8.6)
	startled*=exp(-dt*3.1)
	sudden=maxf(0.,sudden-dt)
	hush=maxf(0.,hush-dt)
	blink=maxf(0.,blink-dt)
	if event!="":
		et+=dt
		if et>=EVENTS[event][2]:event=""
	if g.hunt.active:
		beat=pow(maxf(0.,cos(g.hunt.time*TAU*2.7)),6.)
		breath=fposmod(breath+dt*1.72,1.)
		return
	if g.mode!="type" or g.death>=0.:
		timers.clear()
		event=""
		return
	for item in timers.duplicate():
		if clock>=item[0]:
			if hush<=0.:g.sound(item[1],item[2],item[3])
			timers.erase(item)
	next-=dt
	if next<=0. and event=="":
		if g.review or g.testing:
			if clock<2.:trigger("shadow")
			elif clock<5.:trigger("cracks")
			else:next=7.
		else:choose()
	if event=="print" and et<1.:art.damp=smoothstep(.03,.93,et)
	if event in ["slap","feint"] and et>=1.04 and et-dt<1.04:
		contact(event=="slap")
	if g.damage==2:
		var t=g.final_time
		g.final_time+=dt
		for mark in [[1.14,"slam"],[1.69,"fracture"],[2.45,"nails"],[3.11,"gap"],[3.54,"ear"],[4.13,"press"],[6.39,"gulp"]]:
			if t<mark[0] and g.final_time>=mark[0]:
				match mark[1]:
					"gap":silent(.29)
					"slam":contact(true)
					"press":g.sound("press",.5)
					"fracture":
						art.fractured=.39
						g.sound("fracture",-9.)
						blink=.13
					_:g.sound(mark[1],-6.)
		if t>7. and first_voice<=t:
			g.sound("ear",-7.,roll.randf_range(.78,1.09))
			first_voice=t+roll.randf_range(3.,5.)
	if hush>0.:return
	g.pulse_timer-=dt
	pulse_age+=dt
	if g.pulse_timer<=0.:
		g.pulse_timer=lerpf(1.27,.382,g.fear)+roll.randf_range(-.022,.022)
		pulse_age=0.
		g.sound("throb",[-28.,-9.,-1.6][g.damage],.96+g.fear*.1)
	beat=exp(-pulse_age*15.)+(.62*exp(-absf(pulse_age-.142)*27.))
	var prev=breath
	breath=fposmod(breath+dt*lerpf(.36,1.65,g.fear),1.)
	if prev>breath:
		g.sound("in",[-22.,-10.,-5.][g.damage],roll.randf_range(.93,1.11)+g.fear*.27)
		if g.damage>0 and roll.randf()<.12:g.sound("choke",-10.)
	if prev<.42 and breath>=.42:g.sound("out",[-24.,-13.,-7.][g.damage],.84+.4*g.fear)


func contact(print_hand):
	kick=.91
	blink=.085
	g.sound("slap",-4.)
	g.sound("sub",-8.,1.32)
	if print_hand:
		art.damp=1.
		art.print_uv=g.rig.finger.wet_center


func window(x,a,b,c,d):
	return smoothstep(a,b,x)*(1.-smoothstep(c,d,x))


func track(dt,damage,menu):
	var r=g.rig
	if menu:
		offset=Vector3.ZERO
		gaze=sin(clock*.72)*.045
		tilt=sin(clock*.83)*.11
		return 329.+18.*sin(clock*.69)
	if g.hunt.active:
		touch=0.
		r.walk=move_toward(r.walk,415.,dt*360.) if r.walk<400. else r.walk
		return r.walk
	var playing=g.death<0. and g.mode=="type"
	if playing:
		rest-=dt
		wait-=dt
		if wait<=0.:
			wait=roll.randf_range(1.8,4.1)
			rest=roll.randf_range(.18,.81)
			angle=roll.randf_range(-.47,.47)
			desired=roll.randf_range(-.74,.81)
		var rate=59.
		var goal=219.+g.round_no*5.
		if damage==1:goal=361.
		if event in ["feint","slap","reach"]:
			goal=lerpf(goal,486.,window(et,.32,.94,1.18,1.79))
			rate=350.
		if damage==2:
			goal=lerpf(482.,415.,smoothstep(1.72,3.22,g.final_time))
			rate=290.
			if g.final_time<1.2:rate=maxf(rate,(482.-r.walk)/maxf(.04,1.04-g.final_time))
		elif rest>0. and not event in ["slap","feint","reach"]:rate=0.
		# Bound playback by the actual displacement in the authored clip.
		var f=move_toward(r.walk,goal,rate*dt)
		var source=r.pose(0,r.walk).origin
		var budget=(4.8 if damage==2 or event in ["slap","feint","reach"] else 2.45)*dt
		for i in 5:
			var dist=source.distance_to(r.pose(0,f).origin)
			if dist <= budget+.0001:break
			f=lerpf(r.walk,f,budget/dist)
		r.walk=f
	var t=g.final_time
	var handoff=damage>=2 and playing
	touch=window(t,.59,1.135,1.57,1.99) if handoff else window(et,.61,1.04,1.62,2.08) if event=="slap" else 0.
	if event=="reach":touch=window(et,.72,1.1,1.49,1.93)
	var side=desired
	if event=="rush":side=lerpf(-2.44,2.76,smoothstep(.05,1.39,et))
	if event=="vanish":side=signf(desired)*1.23
	if damage==2 or event in ["slap","reach"]:side=0.
	lane=move_toward(lane,side,dt*(3.45 if event in ["rush","vanish"] else 1.92 if damage==2 or touch>0. else .66))
	tilt=lerpf(tilt,angle*(.95 if rest>0. else .27)+sin(clock*1.47)*.073+startled*.23,1.-exp(-dt*5.))
	gaze=lerpf(gaze,clampf(-lane*.128+.035*sin(clock*.81),-.35,.35),1.-exp(-dt*3.))
	offset=Vector3(lane,.012*sin(clock*2.35),-.12*startled)
	if event=="feint":offset.z+=.091*window(et,.78,1.01,1.14,1.35)
	return r.walk


func mix_layers():
	var alive=g.death<0. and g.mode=="type"
	var mute=g.death>=0. or hush>0.
	var active=g.fear if alive else 0.
	cutoff.cutoff_hz=lerpf(16000.,760.,active)
	g.hum.volume_db=-80. if mute else -7.-active*9.
	drone.volume_db=-80. if mute else (-12.+active*7. if alive else -19.)
	sea.volume_db=-80. if mute else -9.-active*10.
	ring.volume_db=-80. if mute else -55.+peak*43.


func drive(dt):
	var cam=g.cam
	var menu=g.mode=="menu"
	var alive=g.mode=="type" and g.death<0.
	var death=g.death
	var target=[0.,.48,1.][mini(g.damage,2)] if alive else 0.
	g.fear=move_toward(g.fear,target,dt*(1.03 if alive else 1.88))
	peak=move_toward(peak,1. if alive and g.damage>=2 else 0.,dt*(1.14 if alive else 3.8))
	var move=.135 if g.reduced else 1.
	var flashes=.115 if g.dim else 1.
	var effect=.4 if g.soft else 1.
	var pulse=beat*flashes if alive and hush<=0. else 0.
	var e=et
	var timed=event=="outage"
	var off=window(e,.0,.10,.95,1.42) if timed else window(e,.0,.25,1.63,1.96)*.88 if event=="eyes" else 0.
	var blackout=off*(.36 if g.dim else 1.)
	var conceal=window(e,.04,.62,1.57,2.38) if event=="vanish" else .0
	var blood=peak*(.68+.29*pulse)
	var t=g.clock
	var breath_arc=sin(TAU*(breath-.24)) if alive else sin(t*1.72)
	var jump=kick*move if alive else 0.
	var panic=g.fear
	var lean_in=peak*smoothstep(.03,3.8,g.final_time)*(.31 if g.reduced else 1.)
	var recoil=window(e,0.,.26,.69,1.82) if event=="chair" else 0.
	cam.position=Vector3(move*(.003*sin(t)+.0016*panic*sin(24.*t)),1.46-.032*lean_in+move*breath_arc*(.0036+panic*.005)+.012*jump,-.024*panic-.049*lean_in+.047*jump+.104*recoil*move)
	cam.rotation=Vector3(-.233-.058*panic-.045*lean_in+move*breath_arc*(.003+panic*.005)+.031*jump,.002*move*sin(t*.71)+.011*jump,move*(.0028*sin(t)+.004*panic*sin(14*t))+.041*jump)
	cam.fov=58.-(3.1*panic+4.3*lean_in)*(.29 if g.reduced else 1.)
	if menu:
		cam.position=Vector3(.32,1.48,-.13)
		cam.rotation=Vector3(-.09,.41+.022*sin(t*.5)*move,-.025)
		cam.fov=46.
	if g.hunt.active:g.hunt.look(cam,g.reduced)
	g.rig.animate(dt,mini(2,g.damage),death,cam,panic,g.reduced,menu)
	art.update(dt,event,et,death,blood)
	mix_layers()
	var fatal=death>=0.
	var dimmer=1.-blackout
	var flicker=1.-flashes*(.029*sin(t*16.)+.16*pow(maxf(0.,cos(t*1.59)),97.)*absf(sin(29*t)))
	var dying=1.-smoothstep(.15,.83,death) if fatal else 0.
	var volts=flicker*(1.-.26*panic-.23*peak)*dimmer*(1.-.86*dying)
	env.ambient_light_energy=.16*volts
	env.fog_light_color=Color("2d626b").lerp(Color("760906"),blood)
	env.fog_light_energy=.37*volts
	g.alarm.light_energy=0. if fatal else (.16+.46*panic+peak*(1.16+1.17*pulse))*dimmer
	g.beam.position.x=.17*sin(t*1.71)
	g.beam.light_color=Color("acfffc").lerp(Color("ff1a11"),blood)
	g.beam.light_energy=1.48*volts
	g.rear.light_color=Color("76e6f4").lerp(Color("ff2319"),blood)
	g.rear.light_energy=2.91*volts
	g.glow.light_energy=.105+.073*blood if !fatal else .054+.165*smoothstep(3.21,3.58,death)
	g.glow.position=cam.position+cam.global_basis.x*.18+Vector3.UP*.17 if fatal else Vector3(-.11,1.301,-.665)
	g.glow.light_color=Color("cef2f5") if fatal else Color("75eedd").lerp(Color("ff5944"),blood*.48)
	g.glow.shadow_enabled=!fatal
	g.glow.omni_range=1.24 if !fatal else 1.5
	for mat in [g.base,g.hull,g.rig.actor_mat,g.rig.glove]:
		mat.set_shader_parameter("clock",t)
		mat.set_shader_parameter("alarm",blood if !fatal else 0.)
		mat.set_shader_parameter("voltage",volts)
		mat.set_shader_parameter("loss",blackout*.987)
		mat.set_shader_parameter("dark",conceal*.999)
		mat.set_shader_parameter("fatal",1. if fatal else 0.)
		mat.set_shader_parameter("watch",startled)
	# Reproject the physical display. The glyphs are always sampled at native resolution.
	var safe=Vector4(0.,0.,0.,0.)
	if !menu and (!fatal or death<.36):
		var low=Vector2.ONE
		var high=Vector2.ZERO
		var size=cam.get_viewport().get_visible_rect().size
		for x in [-.493,.493]:
			for y in [1.01,1.202]:
				var point=cam.unproject_position(Vector3(x,y,-.811))/size
				low=low.min(point)
				high=high.max(point)
		safe=Vector4(low.x,low.y,high.x,high.y)
	g.lens.set_shader_parameter("safe_zone",safe)
	g.lens.set_shader_parameter("alarm",peak if !fatal else 0.)
	g.lens.set_shader_parameter("fear",panic)
	g.lens.set_shader_parameter("force_fx",effect)
	g.lens.set_shader_parameter("beat",pulse)
	g.lens.set_shader_parameter("pulse_time",t)
	g.lens.set_shader_parameter("hit",maxf(sudden*4.,jump*.56)*flashes if alive else 0.)
	g.lens.set_shader_parameter("shutter",blink*flashes*5.7 if alive else 0.)
	g.lens.set_shader_parameter("blank",dying*.82 if fatal else .32*blackout)
