extends Node
## Steam: achievements, and the player's Steam language on a first run.
##
## Only the Steam build packs the GodotSteam extension (see .github/workflows/steam.yml),
## and only a game started from Steam can reach it. Everywhere else (the web, phones,
## the plain desktop downloads, the editor) `on` stays false and nothing here runs.
##
## Achievements are read off the save rather than sent from the code that earns them:
## every few seconds, and at once when an ending is reached, each rule in
## data/achievements.json is checked against Game.state and the record kept across
## journeys (Saga).
##
## The App ID is the project setting steam/app_id. It stays 0 in the repository, so
## a game Steam starts uses the ID Steam gives it; the Steam build workflow writes the
## real one in from the STEAM_APP_ID repository variable. To test from the editor
## with Steam open, put the ID (or 480, Valve's test app) in steam/app_id. A save made before the Steam build therefore unlocks what it has
## already earned the first time it is played on Steam.

const LIST := "res://data/achievements.json"
## How often to look for newly earned achievements, in seconds.
const EVERY := 3.0

var on := false
var list: Array = []
var _steam: Object
var _pump := true      # run Steam's callbacks ourselves (no embedded callbacks)
var _done := {}        # achievement ids already unlocked or sent
var _wait := EVERY

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	list = _read_list()
	if not Engine.has_singleton("Steam"):
		set_process(false)
		return
	_steam = Engine.get_singleton("Steam")
	on = _init_steam()
	if not on:
		set_process(false)
		return
	_read_unlocked()
	# First run: follow the language the player picked for the game in Steam.
	var l := language()
	if l != "" and not FileAccess.file_exists(Lang.FILE):
		Lang.set_lang(l, false)
	Game.ended.connect(func(_k): _wait = 0.7)

func _read_list() -> Array:
	var f := FileAccess.open(LIST, FileAccess.READ)
	if f == null:
		return []
	var d = JSON.parse_string(f.get_as_text())
	return d if d is Array else []

## Start Steam. GodotSteam changed steamInitEx's arguments between releases, so the
## call is built from the method's own argument list.
func _init_steam() -> bool:
	if not _steam.has_method("steamInitEx"):
		return false
	var args := []
	for m in _steam.get_method_list():
		if m["name"] != "steamInitEx":
			continue
		for a in m["args"]:
			match str(a["name"]):
				"retrieve_stats": args.append(true)
				"app_id": args.append(int(ProjectSettings.get_setting("steam/app_id", 0)))
				"embed_callbacks":
					args.append(true)
					_pump = false
				_: args.append(a.get("default_value", null))
		break
	var r = _steam.callv("steamInitEx", args)
	var ok: bool = r is Dictionary and int(r.get("status", -1)) == 0
	if not ok:
		push_warning("Steam did not start: %s" % str(r))
		return false
	print("Steam: signed in as %s" % str(_steam.call("getPersonaName")))
	return true

func _read_unlocked() -> void:
	for a in list:
		var r = _steam.call("getAchievement", a["id"])
		if r is Dictionary and r.get("achieved", false):
			_done[a["id"]] = true

## Steam's language for the game, as the game's own code ("zh" or "en"), or "".
func language() -> String:
	if not on:
		return ""
	var l := str(_steam.call("getCurrentGameLanguage"))
	if l in ["schinese", "tchinese"]:
		return "zh"
	return "en" if l != "" else ""

func on_deck() -> bool:
	return on and _steam.has_method("isSteamRunningOnSteamDeck") and bool(_steam.call("isSteamRunningOnSteamDeck"))

func _process(dt: float) -> void:
	if _pump:
		_steam.call("run_callbacks")
	_wait -= dt
	if _wait > 0.0:
		return
	_wait = EVERY
	check()

## Unlock every achievement whose rule the current save meets.
func check() -> void:
	if Game.state.is_empty() or Game.at_title:
		return
	var sent := false
	for a in list:
		var id: String = a["id"]
		if _done.has(id) or not earned(a["rule"]):
			continue
		_done[id] = true
		if on:
			_steam.call("setAchievement", id)
			sent = true
	if sent:
		_steam.call("storeStats")

## Whether a rule from data/achievements.json holds for the current save.
static func earned(rule: Dictionary) -> bool:
	var st := Game.state
	if rule.has("stat"):
		return Game.stat_get(rule["stat"]) >= int(rule["n"])
	if rule.has("known"):
		return st.get("known", []).size() >= int(rule["known"])
	if rule.has("lv"):
		return int(st.get("lv", 1)) >= int(rule["lv"])
	if rule.has("sl"):
		for k in st.get("sl", {}):
			if int(st["sl"][k].get("lv", 0)) >= int(rule["sl"]):
				return true
		return false
	if rule.has("kc"):
		var kc: Dictionary = st.get("kc", {})
		for k in rule["kc"]:
			if int(kc.get(k, 0)) < 1:
				return false
		return true
	if rule.has("end"):
		return str(rule["end"]) in Saga.rec()["ends"]
	if rule.has("title"):
		return str(rule["title"]) in Saga.rec()["titles"]
	return false
