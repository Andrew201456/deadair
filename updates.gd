extends HTTPRequest
# A release must have a usable Win64 build. Never open a URL received from JSON.
const API = "https://api.github.com/repos/Andrew201456/deadair/releases/latest"
const RELEASE = "https://github.com/Andrew201456/deadair/releases/download/"
const ZIP = "DeadAir-Win64.zip"
var current: String = ProjectSettings.get_setting("application/config/version")
var available = ""
var pending = false
var message = ""

func _ready():
	timeout = 12.
	body_size_limit = 512 * 1024
	max_redirects = 2
	request_completed.connect(_complete)

func caption() -> String:
	if pending: return "CHECKING..."
	if available != "": return "DOWNLOAD v" + available
	return "CHECK FOR UPDATES"

func activate():
	if pending: return
	if available != "":
		var err = OS.shell_open(RELEASE+"v"+available+"/"+ZIP)
		message = "Extract the new ZIP to a fresh folder." if err == OK else "Could not open browser."
		return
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
		else:
			message = "You're up to date."
		return
	message = "Windows build not ready. Retry later."
