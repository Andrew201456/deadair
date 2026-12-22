extends RefCounted

# WaveOut operates only on the game's digital master mix. No input device.
const RESOURCE = "res://art/DeadAirAudio.dat"
const FRAMES = 512
var tap = AudioEffectCapture.new()
var worker = Thread.new()
var process = {}
var stopping = false
var mutex = Mutex.new()
var error = ""
var sent = 0

func open(test=false):
	if !FileAccess.file_exists(RESOURCE):
		error="Missing WaveOut component."
		return false
	var folder = OS.get_executable_path().get_base_dir()
	var path = folder.path_join("DeadAirAudio.exe")
	var digest=FileAccess.get_sha256(RESOURCE)
	if digest.is_empty():return false
	if !FileAccess.file_exists(path) or FileAccess.get_sha256(path)!=digest:
		var file=FileAccess.open(path,FileAccess.WRITE)
		if file==null:
			error="Need writable folder for DeadAirAudio.exe."
			return false
		file.store_buffer(FileAccess.get_file_as_bytes(RESOURCE))
		file.close()
		if FileAccess.get_sha256(path)!=digest:
			error="Audio component could not be verified."
			return false
	var args=PackedStringArray([str(int(AudioServer.get_mix_rate()))])
	if test:args.append("test-pipe")
	process=OS.execute_with_pipe(path,args,true)
	if process.is_empty():
		error="Windows could not start DeadAirAudio.exe."
		return false
	tap.buffer_length=.28
	AudioServer.add_bus_effect(0,tap)
	if worker.start(pump)!=OK:
		error="Could not start audio thread."
		close()
		return false
	return true

func pump():
	var pipe=process.stdio
	while true:
		mutex.lock()
		var done=stopping
		mutex.unlock()
		if done:break
		if tap.get_frames_available()<FRAMES:
			OS.delay_msec(2)
			continue
		var samples=tap.get_buffer(FRAMES)
		if !pipe.store_buffer(samples.to_byte_array()):break
		sent+=1
	pipe.close()

func close():
	mutex.lock()
	stopping=true
	mutex.unlock()
	if worker.is_started():worker.wait_to_finish()
	process.clear()
	for i in AudioServer.get_bus_effect_count(0):
		if AudioServer.get_bus_effect(0,i)==tap:
			AudioServer.remove_bus_effect(0,i)
			break
