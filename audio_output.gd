extends Node
const FILE = "user://audio.cfg"
const SWITCH = Rect2(1170, 743, 420, 58)
const TEST = Rect2(1600, 743, 210, 58)
var player = AudioStreamPlayer.new()
var selected = "Default"
var notice = ""
var delay = -1.
var meter = -80.
var bridge = preload("res://sound_bridge.gd").new()
var fallback = false
var checking = false
var elapsed = 0.
var previous_peak = -80.
var last_mix = AudioEffectCapture.new()
const OTHER=Rect2(1170,865,640,51)

func init_output():
	AudioServer.set_bus_mute(0,false)
	last_mix.buffer_length=.15
	AudioServer.add_bus_effect(0,last_mix)
	if !OS.has_feature("windows") or OS.has_feature("editor") or DisplayServer.get_name()=="headless":return
	if AudioServer.get_driver_name()=="Dummy":
		fallback=bridge.open()
		notice="Windows default device" if fallback else bridge.error
		if fallback:test_sound()

func toggle_driver():
	if !OS.has_feature("windows") or OS.has_feature("editor"):return
	var preference=FileAccess.open("user://output-mode.txt",FileAccess.WRITE)
	if preference:
		preference.store_string("wasapi" if fallback else "waveout")
		preference.close()
	var args=PackedStringArray(["--audio-driver","WASAPI" if fallback else "Dummy"])
	if RenderingServer.get_current_rendering_method()=="gl_compatibility":
		args.append_array(["--rendering-method","gl_compatibility","--rendering-driver","opengl3"])
	args.append_array(["--","sound-restart"])
	OS.set_restart_on_exit(true,args)
	get_parent().shutdown()

func close():
	bridge.close()

func _exit_tree():
	close()


func _ready():
	add_child(player)
	player.stream = preload("res://sfx/sonar.ogg")
	player.volume_db = -8.
	var cfg = ConfigFile.new()
	if AudioServer.get_driver_name()!="Dummy" and cfg.load(FILE) == OK:
		var saved = str(cfg.get_value("audio","output","Default"))
		if saved in AudioServer.get_output_device_list():
			selected = saved
			AudioServer.output_device = saved
		else:
			notice = "Saved output unavailable. Using default."

func cycle():
	if fallback:
		notice="WaveOut follows Windows default device."
		return
	var devices = AudioServer.get_output_device_list()
	if devices.size() < 2:
		notice = "Only default detected. Check Windows output."
		test_sound()
		return
	selected = devices[(devices.find(selected)+1)%devices.size()]
	AudioServer.output_device = selected
	delay = .55
	notice = "Switching output..."

func test_sound():
	checking=true
	previous_peak=-80.
	elapsed=0.
	player.stop()
	player.play()

func _process(dt):
	var level = maxf(AudioServer.get_bus_peak_volume_left_db(0,0),AudioServer.get_bus_peak_volume_right_db(0,0))
	meter = maxf(clampf(level,-80.,0.),meter-36.*dt)
	var count=last_mix.get_frames_available()
	if count>0:
		var frames=last_mix.get_buffer(count)
		var peak=0.
		for i in range(0,frames.size(),12):
			peak=maxf(peak,frames[i].length_squared())
		meter=maxf(meter,linear_to_db(sqrt(peak*.5)))
	if checking:
		previous_peak=maxf(previous_peak,meter)
		elapsed+=dt
		if elapsed>.95:
			checking=false
			notice="Signal detected: %d dB" % int(previous_peak) if previous_peak>-60. else "No mix signal. Press F10 to switch driver."
	if fallback and !bridge.process.is_empty() and !OS.is_process_running(bridge.process.pid):
		notice="WaveOut error %s. F10 for WASAPI." % OS.get_process_exit_code(bridge.process.pid)
	if delay<0.:return
	delay-=dt
	if delay<=0.:
		delay=-1.
		if AudioServer.output_device==selected:
			var cfg = ConfigFile.new()
			cfg.set_value("audio","output",selected)
			notice = "Output saved." if cfg.save(FILE)==OK else "Output set for this session."
		else:
			notice = "Output unavailable. Try another device."
			selected = AudioServer.output_device
		test_sound()

func draw_menu(p):
	var driver = "WaveOut" if fallback else AudioServer.get_driver_name()
	p.rect(1140,596,700,269,Color(.005,.037,.044,.95))
	p.labelat("AUDIO OUTPUT",1170,641,23,p.ICE,p.UI)
	p.labelat(driver+"  /  "+str(int(AudioServer.get_mix_rate()))+" Hz",1810,641,19,p.DULL,p.MONO,1)
	var device = "Windows default playback" if fallback else selected if delay>=0. else AudioServer.output_device
	p.labelat(device.left(49)+("..." if device.length()>49 else ""),1170,685,20,p.WHITE)
	p.rect(1170,710,640,6,Color("224240"))
	p.rect(1170,710,640*clampf((meter+60.)/60.,0.,1.),6,p.ICE)
	for r in [SWITCH,TEST]:
		var hover = r.has_point(p.get_local_mouse_position())
		p.rect(r.position.x,r.position.y,r.size.x,r.size.y,p.ICE if hover else Color("123638"))
		p.labelat(("WINDOWS DEFAULT" if fallback else "F6   NEXT DEVICE") if r==SWITCH else "F7   TEST",r.get_center().x,780,21,p.BLACK if hover else p.ICE,p.MONO,.5)
	var msg = notice if driver!="Dummy" or bridge.error=="" else bridge.error
	if msg=="":msg="Choose your speakers or headphones with F6."
	p.labelat(msg,1170,840,19,p.DULL)
	var hover_alt=OTHER.has_point(p.get_local_mouse_position())
	p.rect(1170,865,640,51,p.ICE if hover_alt else Color("123638"))
	p.labelat("F10   SWITCH TO "+("WASAPI" if fallback else "WAVEOUT")+"   /   RESTART",1490,899,19,p.BLACK if hover_alt else p.ICE,p.MONO,.5)
