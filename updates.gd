extends HTTPRequest
# A release must have a usable Win64 build. Never open a URL received from JSON.
const API = "https://api.github.com/repos/Andrew201456/deadair/releases/latest"
const RELEASE = "https://github.com/Andrew201456/deadair/releases/download/"
const ZIP = "DeadAir-Win64.zip"
var current: String = ProjectSettings.get_setting("application/config/version")
var available = ""
var pending = false
var message = ""
var downloading = false
var verify=Thread.new()
var expected_size = 0
var digest = ""
var archive = "user://windows-update.zip"
var staging = OS.get_executable_path().get_base_dir().path_join("DeadAir.pending.exe")

func _ready():
	timeout = 12.
	body_size_limit = 512 * 1024
	max_redirects = 2
	request_completed.connect(_complete)

func caption() -> String:
	if downloading:
		return "DOWNLOADING  %d%%" % clampi(int(get_downloaded_bytes()*100./maxi(expected_size,1)),0,100)
	if verify.is_started():return "VERIFYING..."
	if pending: return "CHECKING..."

	return "CHECK FOR UPDATES"

func activate():
	if pending: return
	available = ""
	timeout=15.
	body_size_limit=512*1024
	download_file=""
	pending = true
	message = "Connecting to GitHub..."
	if request(API,["Accept: application/vnd.github+json","User-Agent: DeadAir/"+current]) != OK:
		pending = false
		message = "Connection failed. Try again."

func parse_version(value: String) -> Array:
	var result = []
	var parts = value.split(".")
	if parts.size() != 3: return []
	for part in parts:
		if part.length() > 8 or !part.is_valid_int() or str(int(part)) != part or int(part) < 0:
			return []
		result.append(int(part))
	return result

func newer(candidate: String) -> bool:
	var a = parse_version(candidate)
	var b = parse_version(current)
	if a.is_empty() or b.is_empty(): return false
	for i in 3:
		if a[i] != b[i]: return a[i] > b[i]
	return false

func _complete(result, status, _headers, bytes):
	if downloading:
		downloading=false
		message="Verifying download..."
		finish_download.call_deferred(result,status)
		return
	pending = false
	available = ""
	message = "Update check failed. Try again."
	if result != HTTPRequest.RESULT_SUCCESS: return
	if status == 404:
		message = "No public release yet."
		return
	if status == 403 or status == 429:
		message = "GitHub limit reached. Try later."
		return
	if status != 200: return
	var data = JSON.parse_string(bytes.get_string_from_utf8())
	if !(data is Dictionary) or data.get("draft",true) or data.get("prerelease",true): return
	var tag = str(data.get("tag_name",""))
	if !tag.begins_with("v") or parse_version(tag.substr(1)).is_empty(): return
	if !(data.get("assets") is Array): return
	for item in data.assets:
		if !(item is Dictionary) or item.get("name") != ZIP or item.get("state") != "uploaded": continue
		if item.get("browser_download_url") != RELEASE+tag+"/"+ZIP: continue
		if newer(tag.substr(1)):
			available = tag.substr(1)
			message = "New version available."
			if OS.has_feature("windows") and !OS.has_feature("editor"):
				pending=true
				start_download.call_deferred(item)
		else:
			message = "You're up to date."
		return
	message = "Windows build not ready. Retry later."

func start_download(item):
	if !pending:return
	pending=false
	message="Invalid release metadata."
	var hash_text=str(item.get("digest",""))
	if !hash_text.begins_with("sha256:"):return
	digest=hash_text.substr(7)
	expected_size=int(item.get("size",0))
	if digest.length()!=64 or !digest.is_valid_hex_number(false) or expected_size<1 or expected_size>256*1024*1024:return
	if OS.get_executable_path().get_file()!="DeadAir.exe":
		message="Keep the name DeadAir.exe to update."
		return
	message="Use a writable game folder."
	var probe=FileAccess.open(staging,FileAccess.WRITE)
	if probe==null:return
	probe.close()
	DirAccess.remove_absolute(staging)
	timeout=300.
	body_size_limit=expected_size
	max_redirects=5
	download_file=archive
	accept_gzip=false
	message="Updating to v"+available+"..."
	pending=true
	downloading=true
	if request(RELEASE+"v"+available+"/"+ZIP,["User-Agent: DeadAir/"+current])!=OK:
		downloading=false
		pending=false
		message="Download failed. Retry."

func unpack() -> bool:
	var file=FileAccess.open(archive,FileAccess.READ)
	if file==null or file.get_length()!=expected_size:return false
	file.close()
	if FileAccess.get_sha256(archive)!=digest:return false
	var zip=ZIPReader.new()
	if zip.open(archive)!=OK:return false
	var payload=zip.read_file("DeadAir.exe")
	zip.close()
	if payload.size()<1048576 or payload[0]!=77 or payload[1]!=90:return false
	var output=FileAccess.open(staging,FileAccess.WRITE)
	if output==null:return false
	var ok=output.store_buffer(payload)
	output.close()
	var check=HashingContext.new()
	check.start(HashingContext.HASH_SHA256)
	check.update(payload)
	return ok and FileAccess.get_sha256(staging)==check.finish().hex_encode()

func finish_download(result,status):
	if !pending:return
	var ok=false
	if result==HTTPRequest.RESULT_SUCCESS and status==200 and verify.start(unpack)==OK:
		while verify.is_alive():
			await get_tree().process_frame
		ok=verify.wait_to_finish()
		if !pending or get_parent().quitting:return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(archive))
	download_file=""
	if !ok:
		pending=false
		message="Download or verification failed. Retry."
		if FileAccess.file_exists(staging):DirAccess.remove_absolute(staging)
		return
	var args=PackedStringArray(["--headless","--","apply-release",str(OS.get_process_id()),RenderingServer.get_current_rendering_method()])
	if OS.create_process(staging,args)<=0:
		message="Install blocked. Current version kept."
		pending=false
		return
	message="Restarting Dead Air..."
	get_parent().shutdown()

func _exit_tree():
	if verify.is_started():verify.wait_to_finish()
