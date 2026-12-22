extends Node3D
var dread=preload("res://dread.gd").new()
var updates = preload("res://updates.gd").new()
var output = preload("res://audio_output.gd").new()
var wrong=""
var dim=false
var soft=false
var rear:OmniLight3D
var cam = Camera3D.new()
var rig = preload("res://rig.gd").new()
var base = ShaderMaterial.new()
var hull: ShaderMaterial
var clock = 0.
var alarm: OmniLight3D
var glow: OmniLight3D
var beam: OmniLight3D
var terminal = SubViewport.new()
var damage = 0
var death = -1.
var hunt = preload("res://search_motion.gd").new()
var fear = 0.
var reduced = false
var mode = "menu"
var debug_shots = OS.has_feature("editor") and OS.get_cmdline_user_args().has("shots")
var frame = 0


func lamp(p, col, energy, reach):
	var l = OmniLight3D.new()
	l.position = p
	l.light_color = Color(col)
	l.light_energy = energy * .61
	l.omni_range = reach
	l.omni_attenuation = 1.35
	l.light_specular = .8
	add_child(l)
	return l


var quitting = false


func shutdown():
	if quitting:
		return
	quitting = true
	set_process(false)
	set_process_input(false)
	if updates.pending:
		updates.pending=false
		updates.cancel_request()
	# A close on the first frame may beat the first mixer callback. Let the
	# audio server register queued playbacks before clearing their streams.
	if frame < 2:
		await get_tree().create_timer(.12, true, false, true).timeout
	output.close()
	output.player.stop()
	hum.stop()
	hum.stream = null
	for layer in [dread.drone,dread.sea,dread.ring]:
		layer.stop()
		layer.stream = null
	for player in players:
		player.stop()
		player.stream = null
	samples.clear()
	# Let the audio mixer release the last Ogg packets before the tree is torn down.
	await get_tree().create_timer(.45, true, false, true).timeout
	get_tree().quit()


func _notification(what):
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree():
		shutdown()


func _ready():
	get_tree().auto_accept_quit = false
	add_child(updates)
	add_child(output)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	add_child(cam)
	cam.near = .023
	cam.far = 25
	cam.current = true
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("041318")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("82aebb")
	env.ambient_light_energy = .19
	env.fog_enabled = true
	env.fog_density = .079
	env.fog_light_color = Color("396a76")
	env.fog_light_energy = .35
	cam.environment = env
	terminal.size = Vector2i(1560, 308)
	terminal.disable_3d = true
	add_child(terminal)
	base.shader = preload("res://surface.gdshader")
	for tex in [
		"Hull_C",
		"Hull_N",
		"Hull_ORM",
		"Flood_N",
		"Hide_C",
		"Hide_N",
		"Hide_ORM",
		"Scale_C",
		"Scale_N"
	]:
		base.set_shader_parameter(tex, load("res://art/" + tex + ".webp"))
	base.set_shader_parameter("letters", preload("res://art/letters.png"))
	base.set_shader_parameter("crt", terminal.get_texture())
	hull = base.duplicate()
	hull.set_shader_parameter("fixed_geo", true)
	add_child(rig)
	rig.setup(base)
	for i in 4:
		var part = rig.mesh_node("deck" + str(i), hull, self)
		if i != 2:
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var occ = OccluderInstance3D.new()
	occ.occluder = BoxOccluder3D.new()
	occ.occluder.size = Vector3(1.09, .31, .26)
	occ.position = Vector3(0, 1.065, -.996)
	add_child(occ)
	rear=lamp(Vector3(0, 2.77, -7.2), "7af1ff", 5., 5.6)
	lamp(Vector3(-1.35, 1.76, -4.7), "ff571b", 2., 3.45)
	beam = lamp(Vector3(0, 2.69, -3.15), "acfffc", 3., 4.8)
	beam.shadow_enabled = true
	beam.shadow_bias = .046
	alarm = lamp(Vector3(1.08, 1.78, -1.23), "ff2d13", .4, 3.8)
	glow = lamp(Vector3(-.2, 1.27, -.55), "72ffda", .17, 1.5)
	lamp(Vector3(-.79, 1.89, .38), "ff8961", .88, 2.3)
	lamp(Vector3(.79, 1.97, 1.11), "57dfff", 1.4, 2.35)
	atmosphere()
	setup_game()


	add_child(dread)
	dread.setup(self)
	output.init_output()

func scene(dt):
	clock+=dt
	dread.drive(dt)

const LEVELS = ["SHALLOWS", "THE DEEP", "ABYSS"]
const CUES = [
	[.35, "pull", "chair"],
	[.61, "slip"],
	[1.33, "in"],
	[1.57, "catch"],
	[1.94, "pull", "slip"],
	[2.35, "catch", "seal"],
	[2.94, "stop"],
	[3.19, "tick"],
	[3.35, "hinge", "rasp"],
	[3.92, "in"],
	[4.29, "cry", "pull"],
	[4.65, "stop", "contact", "bite", "cloth"],
	[5.35, "slip"],
	[5.87, "floor", "static"],
	[6.24, "stop", "tick"]
]
const PANEL = preload("res://panel.gd")
var hud = PANEL.new()
var screen = PANEL.new()
var stats = false
var renderer = ""
var smoothed = 16.67
var paused = false
var elapsed = 0.
var total_time = 0.
var errors = 0
var letters = 0
var bots = {}
var level = 1
var round_no = 0
var limit = 0.
var cursor = 0
var clean = true
var phrase = ""
var eliminated = ""
var hit = 0.
var stage = 0.
var final_time = 0.
var pulse_timer = 0.
var next_event = 4.
var players = []
var hum = AudioStreamPlayer.new()
var review = OS.get_cmdline_user_args().has("capture")
var review_time = 0.
var demo_i = 0
# F9 uses wall-clock samples, never the Movie Maker time step.
var delta_samples = []
var last_frame_us = 0
var testing = false
var injecting = false
var result = ""
var approach = []
var attack = []


func measure():
	var now = Time.get_ticks_usec()
	if last_frame_us > 0 and review_time > .6 and mode == "type":
		var ms = (now - last_frame_us) / 1000.
		delta_samples.append(ms)
		if death < 0.:
			approach.append(ms)
		else:
			attack.append(ms)
	last_frame_us = now


func avg_fps(t):
	if t.is_empty():
		return 0.
	return 1000. * t.size() / t.reduce(func(a, b): return a + b, 0.)


func finish_test():
	testing = false
	if delta_samples.is_empty():
		return
	delta_samples.sort()
	var p99 = delta_samples[ceil(delta_samples.size() * .99) - 1]
	result = (
		"TYPING %.1f FPS    ATTACK %.1f FPS    P99 %.1f ms"
		% [avg_fps(approach), avg_fps(attack), p99]
	)
	print(
		renderer,
		" ",
		RenderingServer.get_video_adapter_name(),
		" ",
		get_viewport().size,
		" ",
		result
	)
	mode = "menu"
	death = -1.
	damage = 0
	hum.volume_db = -6.
	sound("stop")


func setup_game():
	Engine.max_fps = 120
	renderer = "VULKAN" if RenderingServer.get_current_rendering_method() == "mobile" else "OPENGL"
	if review:
		seed(5302)
	screen.g = self
	screen.crt = true
	screen.size = Vector2(1560, 308)
	terminal.add_child(screen)
	hud.g = self
	hud.size = Vector2(1920, 1080)
	add_child(hud)
	add_child(hum)
	hum.stream = preload("res://sfx/room.ogg")
	hum.volume_db = -6
	hum.play()
	for i in 12:
		var p = AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	for s in [
		"pulse",
		"in",
		"out",
		"key0",
		"key1",
		"key2",
		"key3",
		"hit",
		"tick",
		"chair",
		"seal",
		"catch",
		"ear",
		"words",
		"step",
		"hinge",
		"slip",
		"gasp",
		"bite",
		"contact",
		"pull",
		"cry",
		"sonar",
		"ok"
	]:
		samples[s] = load("res://sfx/" + s + ".ogg")


var samples = {}


func sound(s, db = -4., pitch = 1.):
	if s!="stop" and dread.hush>0. and death<0.:return
	if s == "stop":
		for p in players:
			p.stop()
		return
	if !samples.has(s):
		samples[s] = load("res://sfx/" + s + ".ogg")
	for p in players:
		if !p.playing:
			p.bus="Bulkhead" if s in ["gate","fall","step","groan","knock","vent"] else "Master"
			p.stream = samples[s]
			p.pitch_scale = pitch
			p.volume_db = db
			p.play()
			break


func wpm():
	return int(12. * letters / maxf(total_time, .1))


func accuracy():
	return int(letters * 100. / maxi(1, letters + errors))


# Eliminate the slowest simulated operator when the player beats the deadline.
func transmit():
	elapsed = 0.
	stage = 0.
	cursor = 0
	wrong=""
	clean = true
	hit = 0.
	mode = "type"
	phrase = preload("res://signals.gd").LINES[round_no].pick_random()
	if review or testing:
		phrase = "THERE IS SOMETHING UNDER MY SKIN"
	limit = 0.
	for name in bots:
		var speed = (
			([10., 17., 31.][level] + [1.2, 2.3, 3.55][level] * round_no)
			* randf_range(.91, 1.56 - .058 * round_no)
		)
		bots[name] = randf_range(.75, 2.) + 12. * phrase.length() / speed
		if bots[name] > limit:
			limit = bots[name]
			eliminated = name
	if testing or review:limit=21.
	sound("sonar", -7.)


func start():
	hunt.clear()
	dread.reset()
	wrong=""
	result = ""
	bots = {"ORCA": 0, "DELTA": 0, "NEMO": 0, "VEGA": 0, "ARGOS": 0, "ECHO": 0, "HYDRA": 0}
	total_time = 0.
	letters = 0
	damage = 0
	errors = 0
	death = -1.
	rig.walk = 0.
	fear = 0.
	round_no = 0
	pulse_timer = .4
	final_time = 0.
	paused = false
	hum.volume_db = -5
	transmit()


func fail():
	hunt.clear()
	death=0.
	mode="type"
	hit=.5
	dread.fatal()

func press(ch: String):
	if death >= 0. or paused or mode != "type":
		return
	if hunt.missed: return
	rig.strike(ch)
	dread.key(ch)
	if ch != phrase[cursor]:
		wrong=ch
		hit = .4
		errors += 1
		if hunt.active:
			hunt.missed=true
			sound("hit",-7.)
			return
		damage += 1
		clean = false
		if damage >= 3:
			hunt.begin(self)
			return
		dread.mistake()
		pulse_timer = .09
		if damage == 2:
			final_time = 0.
		return
	sound("key" + str(randi() % 4), -3., randf_range(.95, 1.05))
	hit = 0.
	cursor += 1
	letters += 1
	if cursor == phrase.length():
		if hunt.active:
			hunt.clear()
			damage=2
			final_time=0.
			dread.next=7.6
			dread.first_voice=0.
		elif clean:
			damage = maxi(damage - 1, 0)
		mode = "pass"
		stage = 0.
		sound("ok")


func _input(e):
	if updates.pending:
		if updates.verify.is_started():return
		if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
			updates.cancel_request()
			updates.pending=false
			updates.downloading=false
			updates.message="Cancelled."
		return
	if mode=="menu" and !testing and !review:
		if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
			if output.OTHER.has_point(e.position):
				output.toggle_driver()
			elif output.SWITCH.has_point(e.position):
				output.cycle()
			elif output.TEST.has_point(e.position):
				output.test_sound()
			elif hud.UPDATE_RECT.has_point(e.position):
				updates.activate()
			elif Rect2(110,706,568,81).has_point(e.position):
				start()
			elif Rect2(110,798,568,70).has_point(e.position):
				level=posmod(level+(-1 if e.position.x<394 else 1),3)
			return
		if e is InputEventKey and e.pressed and !e.echo:
			match e.keycode:
				KEY_F5:
					updates.activate()
					return
				KEY_F10:
					output.toggle_driver()
					return
				KEY_F6:
					output.cycle()
					return
				KEY_F7:
					output.test_sound()
					return
	if not e is InputEventKey or not e.pressed or e.echo:
		return
	var k = e.keycode
	if testing and !injecting:
		if k == KEY_ESCAPE:
			testing = false
			damage = 0
			death = -1.
			mode = "menu"
			hunt.clear()
			hum.volume_db = -6.
			sound("stop")
		return
	if k == KEY_F9 and mode == "menu":
		delta_samples.clear()
		approach.clear()
		attack.clear()
		result = ""
		last_frame_us = 0
		review_time = 0.
		demo_i = 0
		testing = true
		stats = true
		return
	if k == KEY_F8:
		stats = !stats
		return
	if k==KEY_F3:
		dim=!dim
		return
	if k==KEY_F4:
		soft=!soft
		return
	if k == KEY_F2:
		reduced = !reduced
		dim=reduced
		soft=reduced
		sound("key0")
		return
	if k == KEY_F11:
		DisplayServer.window_set_mode(
			(
				DisplayServer.WINDOW_MODE_WINDOWED
				if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
				else DisplayServer.WINDOW_MODE_FULLSCREEN
			)
		)
		return
	if k == KEY_ESCAPE:
		if mode == "menu":
			shutdown()
		elif paused or death >= 0. or mode in ["lost", "won"]:
			sound("stop")
			mode = "menu"
			hunt.clear()
			death = -1.
			damage = 0
			paused = false
			hum.volume_db = -6.
		else:
			paused = true
		return
	if paused:
		if k == KEY_ENTER:
			paused = false
		return
	if mode in ["menu", "lost", "won"]:
		if k == KEY_ENTER or k == KEY_KP_ENTER:
			start()
		elif k in [KEY_LEFT, KEY_RIGHT]:
			level = posmod(level + (-1 if k == KEY_LEFT else 1), 3)
			sound("key2")
		return
	var letter = e.physical_keycode
	if letter < KEY_A or letter > KEY_Z:
		letter = k
	if (letter >= KEY_A and letter <= KEY_Z) or letter == KEY_SPACE:
		press(String.chr(letter))


func simulate(dt):
	if paused:return
	dread.tick(dt)
	if mode == "pass":
		stage += dt
		if stage > 1.63:
			bots.erase(eliminated)
			if round_no == 6:
				mode = "won"
				sound("light")
			else:
				round_no += 1
				transmit()
		return
	if mode != "type":
		return
	if death >= 0.:
		var was = death
		death += dread.end_progress(dt)
		if dread.route==1 and was<.842 and death>=.842:
			sound("shard",-4.)
			sound("sub",-6.)
		if dread.route==2 and was<.94 and death>=.94:
			sound("contact",-6.)
			sound("key2")
		for cue in CUES:
			if was < cue[0] and death >= cue[0]:
				for j in range(1, cue.size()):
					sound("rasp" if cue[j]=="chair" and dread.route!=0 else cue[j])
		if death >= 6.5:
			mode = "lost"
			hum.volume_db = -11.
		return
	elapsed += dt
	total_time += dt
	hit = maxf(0., hit - dt)
	if elapsed >= limit:
		wrong=""
		fail()
		return
	if hunt.active:hunt.step(self,dt)

# Send the same English key events through the normal gameplay path for benchmark and capture.
func replay(dt):
	review_time += dt
	var events = [
		[.61,""],[1.13,"T"],[1.47,"H"],[1.79,"E"],[2.26,"R"],[2.75,"K"],
		[3.46,"E"],[3.74," "],[4.12,"I"],[4.64,"S"],[5.08," "],[5.49,"X"],
		[6.1,"S"],[6.62,"O"],[7.12,"M"],[7.69,"E"],[8.35,"T"],[9.05,"H"],[9.54,"I"],
		[11.57,"N"],[12.15,"G"],[12.86,"Z"]]
	while demo_i < events.size() and review_time >= events[demo_i][0]:
		var ch = events[demo_i][1]
		var ev = InputEventKey.new()
		ev.pressed = true
		ev.keycode = KEY_ENTER if ch == "" else ch.unicode_at(0)
		injecting = true
		_input(ev)
		injecting = false
		demo_i += 1
	if review_time > 23.83:
		if testing:
			finish_test()
		else:
			shutdown()


func _process(dt):
	var mouse = Input.MOUSE_MODE_VISIBLE if mode=="menu" and !testing and !review else Input.MOUSE_MODE_HIDDEN
	if Input.mouse_mode != mouse: Input.mouse_mode = mouse
	frame += 1
	smoothed = lerpf(smoothed, dt * 1000., .08)
	if testing:
		measure()
	if testing or review:
		replay(dt)
	if debug_shots:
		if frame == 4:
			start()
		if frame >= 7:
			death = [1.54, 2.8, 3.86, 4.36, 4.64, 5.92][mini(5, (frame - 7) / 3)]
		if frame % 3 == 0:
			RenderingServer.frame_post_draw.connect(shot, CONNECT_ONE_SHOT)
		if frame > 24:
			shutdown()
	else:
		simulate(dt)
	if !paused and !quitting:
		scene(dt)
	screen.queue_redraw()
	hud.queue_redraw()


func shot():
	get_viewport().get_texture().get_image().save_png("user://shot" + str(frame) + ".png")


var glass = ShaderMaterial.new()
var lens = ShaderMaterial.new()


func atmosphere():
	var panel = MeshInstance3D.new()
	var q = QuadMesh.new()
	q.size = Vector2(3.66, 1.61)
	panel.mesh = q
	panel.position = Vector3(0, 1.58, -1.89)
	glass.shader = preload("res://pane.gdshader")
	glass.set_shader_parameter("streak", preload("res://art/Drops_N.webp"))
	panel.material_override = glass
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(panel)
	var overlay = ColorRect.new()
	overlay.size = Vector2(1920, 1080)
	lens.shader = preload("res://lens.gdshader")
	overlay.material = lens
	add_child(overlay)
	var mist = CPUParticles3D.new()
	mist.amount = 340
	mist.lifetime = 11.
	mist.preprocess = 8.
	mist.position = Vector3(0, 1.2, -4.8)
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	mist.emission_box_extents = Vector3(2., 1.54, 3.8)
	mist.gravity = Vector3(.003, .002, 0.)
	mist.initial_velocity_min = .03
	mist.initial_velocity_max = .07
	mist.direction = Vector3.UP
	mist.randomness = .6
	mist.mesh = QuadMesh.new()
	mist.scale_amount_min = .001
	mist.scale_amount_max = .007
	var dust = StandardMaterial3D.new()
	dust.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dust.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	dust.billboard_keep_scale = true
	dust.albedo_color = Color("82adac")
	mist.material_override = dust
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mist)


func _exit_tree():
	hum.stop()
	sound("stop")
