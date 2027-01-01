class_name Stock
## 备景: while the hero walks one map, the models and textures of the maps its roads lead to
## are read from disk in the background, one file at a time, and held until they are needed.
## What each map uses is listed in data/map_stock.json, written by tests/stock_t.gd.
## A browser reads on the same thread as the game and has little memory: nothing is held there.

const LIST := "res://data/map_stock.json"
static var _list := {}
static var _held := {}          # path -> Resource
static var _want: Array = []    # still to be read
static var _now := ""           # being read
static var log_to = null        # tests/stock_t.gd: what was asked for

static func take(path: String) -> Resource:
	if log_to != null:
		log_to[path] = true
	if _held.has(path):
		return _held[path]
	if path == _now:
		_now = ""
		return ResourceLoader.load_threaded_get(path)
	return load(path)

## The hero has come to map `id`, with roads to `next`.
static func near(id: String, next: Array) -> void:
	if OS.has_feature("web") or DisplayServer.get_name() == "headless" and log_to == null:
		return
	if _list.is_empty():
		_list = JSON.parse_string(FileAccess.get_file_as_string(LIST))
	var all := {}
	for a in [id] + next:
		for p in _list.get(a, []):
			all[p] = true
	for p in _held.keys():
		if not all.has(p):
			_held.erase(p)
	_want = all.keys().filter(func(p): return not _held.has(p) and p != _now)

## A little every frame. Waits while the game is busy.
static func tick(busy: bool) -> void:
	if _now != "":
		var st := ResourceLoader.load_threaded_get_status(_now)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			_held[_now] = ResourceLoader.load_threaded_get(_now)
		_now = ""
	elif not busy and not _want.is_empty():
		var p: String = _want.pop_front()
		if ResourceLoader.exists(p) and ResourceLoader.load_threaded_request(p) == OK:
			_now = p

static func pending() -> int:
	return _want.size() + (1 if _now != "" else 0)
