extends Node
# The signed-in user owns the portable folder. Never request elevation.
# A verified copy of the new build runs headless to swap the embedded game.
func _ready():
	var exe=OS.get_executable_path()
	var args=OS.get_cmdline_user_args()
	if OS.has_feature("windows") and !OS.has_feature("editor") and exe.get_file()=="DeadAir.pending.exe":
		if args.size()==3 and args[0]=="apply-release" and args[1].is_valid_int():
			install(exe,int(args[1]),args[2])
		get_tree().quit()
		return
	if OS.has_feature("windows") and !OS.has_feature("editor") and DisplayServer.get_name()!="headless" and !args.has("sound-restart") and AudioServer.get_driver_name()!="Dummy":
		if FileAccess.file_exists("user://output-mode.txt") and FileAccess.get_file_as_string("user://output-mode.txt")=="waveout":
			var flags=PackedStringArray(["--audio-driver","Dummy"])
			if RenderingServer.get_current_rendering_method()=="gl_compatibility":
				flags.append_array(["--rendering-method","gl_compatibility","--rendering-driver","opengl3"])
			flags.append_array(["--","sound-restart"])
			flags.append_array(args)
			OS.set_restart_on_exit(true,flags)
			get_tree().quit()
			return
	var game=load("res://Station.tscn").instantiate()
	add_child(game)
	if args.has("sound-check") and DisplayServer.get_name()=="headless":
		var probe=preload("res://audio_check.gd").new()
		add_child(probe)
		probe.run(game)
		return
	if OS.has_feature("windows") and !OS.has_feature("editor") and args.has("release-installed"):
		game.updates.message="Updated to v"+game.updates.current
		await get_tree().create_timer(2.).timeout
		var tmp=exe.get_base_dir().path_join("DeadAir.pending.exe")
		if FileAccess.file_exists(tmp) and FileAccess.get_sha256(tmp)==FileAccess.get_sha256(exe):
			DirAccess.remove_absolute(tmp)
	if args.has("release-reverted"):
		game.updates.message="Install failed. Previous version kept."

func install(exe:String, pid:int, driver:String):
	var dir=exe.get_base_dir()
	var live=dir.path_join("DeadAir.exe")
	var ready=dir.path_join("DeadAir.ready")
	var backup=dir.path_join("DeadAir.previous")
	var flags=PackedStringArray()
	if driver=="gl_compatibility":
		flags.append_array(["--rendering-method","gl_compatibility","--rendering-driver","opengl3"])
	if !FileAccess.file_exists(live):return
	for attempt in 200:
		if !OS.is_process_running(pid):break
		OS.delay_msec(100)
	if OS.is_process_running(pid):return
	var copied=DirAccess.copy_absolute(exe,ready)==OK
	if copied and FileAccess.get_sha256(exe)==FileAccess.get_sha256(ready):
		for attempt in 80:
			if DirAccess.rename_absolute(live,backup)==OK:
				if DirAccess.rename_absolute(ready,live)==OK:
					if OS.create_process(live,flags+PackedStringArray(["--","release-installed"]))>0:
						return
				DirAccess.rename_absolute(backup,live)
				break
			OS.delay_msec(100)
	if FileAccess.file_exists(ready):DirAccess.remove_absolute(ready)
	OS.create_process(live,flags+PackedStringArray(["--","release-reverted"]))
