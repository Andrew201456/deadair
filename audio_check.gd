extends Node
# Release smoke check for the Win64 runner without physical speakers.
func run(game):
	var capture=AudioEffectCapture.new()
	capture.buffer_length=2.
	AudioServer.add_bus_effect(0,capture)
	var bridge=preload("res://sound_bridge.gd").new()
	var windows=OS.has_feature("windows")
	var opened=bridge.open(true) if windows else false
	var levels=[]
	for phase in 3:
		if phase==1:game.output.test_sound()
		if phase==2:
			game.start()
			game.press(game.phrase[0])
		await get_tree().create_timer(.72).timeout
		var b=capture.get_buffer(capture.get_frames_available())
		var peak=0.
		for frame in b:
			peak=maxf(peak,maxf(absf(frame.x),absf(frame.y)))
		levels.append(peak)
	var code=OS.get_process_exit_code(bridge.process.pid) if opened else -1
	var ok=levels.min()>.001 and (!windows or (opened and code==0))
	var report="peaks=%s driver=%s pipe=%d frames=%d %s" % [levels,AudioServer.get_driver_name(),code,bridge.sent*512,bridge.error]
	print(report)
	if windows:
		var file=FileAccess.open(OS.get_executable_path().get_base_dir().path_join("mix-test.txt"),FileAccess.WRITE)
		if file:
			file.store_line(("PASS " if ok else "FAIL ")+report)
			file.close()
	bridge.close()
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	game.shutdown()
