class_name Update
extends Node
## 检查更新 on the settings page: which build this is, whether a newer one is out, and the way
## to it. The build's stamp is put in project.godot when it is made (tools/stamp_version.sh);
## the newest one's lies in version.txt, beside the downloads and on the browser version's site.
## Nothing is sent but the request for that file, and only when the button is pressed.

signal changed

enum { IDLE, ASKING, NEWEST, NEWER, FAILED }

const PAGE := "https://github.com/WeiKhjan/qingchuan-jianying/releases/download/godot2d-preview/"
const FILES := {"Android": "QingchuanJianying2D-Android.apk", "Windows": "QingchuanJianying2D-Windows.zip", "macOS": "QingchuanJianying2D-Mac.zip", "Linux": "QingchuanJianying2D-Linux.zip"}

var state := IDLE
var there := ""              # the newest build's stamp, once known
var page := PAGE             # a test asks elsewhere
var _http: HTTPRequest

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS    # the menu holds the game still
	_http = HTTPRequest.new()
	_http.timeout = 12.0
	_http.body_size_limit = 4096
	_http.request_completed.connect(_told)
	add_child(_http)

static func here() -> String:
	return str(ProjectSettings.get_setting("release/build", "dev"))

static func on_web() -> bool:
	return OS.has_feature("web")

## Where the newest stamp is read. The time at the end keeps an old copy from being handed back.
func ask_at() -> String:
	var t := "version.txt?t=%d" % int(Time.get_unix_time_from_system())
	if on_web():
		return str(JavaScriptBridge.eval("new URL('%s', location.href).href" % t, true))
	return page + t

## The download for the machine this runs on.
static func file_at(os := OS.get_name()) -> String:
	return PAGE + str(FILES.get(os, FILES["Windows"]))

func ask() -> void:
	if state == ASKING:
		return
	state = ASKING
	if _http.request(ask_at()) != OK:
		state = FAILED
	changed.emit()

func _told(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		hear("")
	else:
		hear(body.get_string_from_utf8())

## What came back: a stamp such as 2027.01.01.1623, or anything else (a sign-in page, say).
func hear(t: String) -> void:
	var re := RegEx.create_from_string("^\\d{4}\\.\\d{2}\\.\\d{2}\\.\\d{4}$")
	t = t.strip_edges()
	if re.search(t) == null:
		state = FAILED
	else:
		there = t
		state = NEWER if here() == "dev" or t > here() else NEWEST
	changed.emit()

## To the newer build: a browser loads the page again, other machines open the download.
func go() -> void:
	if on_web():
		# a moment for the browser to put the save away first
		await get_tree().create_timer(1.0, true, false, true).timeout
		JavaScriptBridge.eval("location.reload()", true)
	else:
		OS.shell_open(file_at())

func button_text() -> String:
	match state:
		ASKING: return "正在检查……"
		NEWER: return "换到新版" if on_web() else "下载新版"
	return "检查更新"

func line() -> String:
	match state:
		NEWEST: return "已是最新版本。"
		FAILED: return "没能查到，请看看网络，稍后再试。"
		NEWER:
			if on_web():
				return "有新版本了。点「换到新版」，页面会重新载入，存档会保留。"
			if OS.get_name() == "Android":
				return "有新版本了。下载后打开安装包，直接装在旧版上面，存档会保留。不要先卸载旧版。"
			return "有新版本了。下载后解压，用新的换掉旧的，存档会保留。"
	return ""
