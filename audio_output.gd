extends Node
const FILE = "user://audio.cfg"
const SWITCH = Rect2(1170, 743, 420, 58)
const TEST = Rect2(1600, 743, 210, 58)
var player = AudioStreamPlayer.new()
var selected = "Default"
var notice = ""
var delay = -1.
var meter = -80.

func _ready():
	add_child(player)
	player.stream = preload("res://sfx/sonar.ogg")
	player.volume_db = -8.
	var cfg = ConfigFile.new()
	if cfg.load(FILE) == OK:
		var saved = str(cfg.get_value("audio","output","Default"))
		if saved in AudioServer.get_output_device_list():
			selected = saved
			AudioServer.output_device = saved
		else:
			notice = "Saved output unavailable. Using default."

func cycle():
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
	player.stop()
	player.play()

func _process(dt):
	var level = maxf(AudioServer.get_bus_peak_volume_left_db(0,0),AudioServer.get_bus_peak_volume_right_db(0,0))
	meter = maxf(clampf(level,-80.,0.),meter-36.*dt)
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
	var driver = AudioServer.get_driver_name()
	p.rect(1140,596,700,269,Color(.005,.037,.044,.95))
	p.labelat("AUDIO OUTPUT",1170,641,23,p.ICE,p.UI)
	p.labelat(driver+"  /  "+str(int(AudioServer.get_mix_rate()))+" Hz",1810,641,19,p.DULL,p.MONO,1)
	var device = selected if delay>=0. else AudioServer.output_device
	p.labelat(device.left(49)+("..." if device.length()>49 else ""),1170,685,20,p.WHITE)
	p.rect(1170,710,640,6,Color("224240"))
	p.rect(1170,710,640*clampf((meter+60.)/60.,0.,1.),6,p.ICE)
	for r in [SWITCH,TEST]:
		var hover = r.has_point(p.get_local_mouse_position())
		p.rect(r.position.x,r.position.y,r.size.x,r.size.y,p.ICE if hover else Color("123638"))
		p.labelat("F6   NEXT DEVICE" if r==SWITCH else "F7   TEST",r.get_center().x,780,21,p.BLACK if hover else p.ICE,p.MONO,.5)
	var msg = "No audio driver. Reconnect device and restart." if driver=="Dummy" else notice
	if msg=="":msg="Choose your speakers or headphones with F6."
	p.labelat(msg,1170,840,19,p.DULL)
