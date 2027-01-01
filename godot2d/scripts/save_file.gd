extends RefCounted
## Only replace a file after closing it and checking the entire staging copy.
## All files live beside the original so renames stay on one filesystem.
const Gear := preload("res://scripts/gear.gd")
const PATH := "user://qcjy_save_v1.json"
const BACKUP := PATH + ".bak"
const VERSION := 1
enum FileState { MISSING, OK, DAMAGED, NEWER, UNREADABLE }

static func inspect(path: String, data: Dictionary) -> FileState:
	if not FileAccess.file_exists(path):
		return FileState.MISSING
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return FileState.UNREADABLE
	var json := JSON.new()
	if json.parse(f.get_as_text()) != OK or not json.data is Dictionary:
		return FileState.DAMAGED
	var d: Dictionary = json.data
	if not d.get("v") is float:
		return FileState.DAMAGED
	if d.v > VERSION:
		return FileState.NEWER
	if d.v != VERSION or not d.get("area") is String or not D.AREAS.has(d.area):
		return FileState.DAMAGED
	if d.get("from") != null and not d["from"] is String:
		return FileState.DAMAGED
	for key in ["hp", "bhp", "qi", "bqi", "lv", "xp", "silver", "atk", "pot", "al", "sw", "mhp", "mqi",
			"layout"]:
		if not d.get(key, 0.0) is float or not is_finite(d.get(key, 0.0)):
			return FileState.DAMAGED
	if not d.has_all(["hp", "lv", "silver", "eq", "f", "inv", "sk"]) or d.lv < 1:
		return FileState.DAMAGED
	for key in ["eq", "f", "sl", "st"]:
		if not d.get(key, {}) is Dictionary:
			return FileState.DAMAGED
	for value in d.get("st", {}).values():
		if not value is float or not is_finite(value):
			return FileState.DAMAGED
	for key in ["wep", "body", "head", "acc"]:
		var item = d.eq.get(key)
		if item == null and key in ["head", "acc"]:
			continue
		if not item is String or not D.EQ.has(item) or D.EQ[item].s != key:
			return FileState.DAMAGED
	for key in ["inv", "sk", "known", "clues", "ev"]:
		if not d.get(key, []) is Array:
			return FileState.DAMAGED
		for id in d.get(key, []):
			if not id is String:
				return FileState.DAMAGED
	for k in d.sk:
		if not D.SK.has(k):
			return FileState.DAMAGED
	for entry in d.get("sl", {}).values():
		if not entry is Dictionary or not entry.get("lv") is float or not entry.get("xp") is float:
			return FileState.DAMAGED
		if entry.lv < 1 or entry.lv > 10:
			return FileState.DAMAGED
	if not Gear.sound(d):
		return FileState.DAMAGED
	data.merge(d, true)
	return FileState.OK

static func replace_verified(path: String, text: String) -> bool:
	var staged := path + ".tmp"
	var f := FileAccess.open(staged, FileAccess.WRITE)
	if f == null:
		return false
	var written := f.store_string(text)
	f.flush()
	var error := f.get_error()
	f.close()
	if not written or error != OK or FileAccess.get_file_as_string(staged) != text:
		return false
	if inspect(staged, {}) != FileState.OK:
		return false
	return DirAccess.rename_absolute(staged, path) == OK

static func commit(state: Dictionary) -> bool:
	var status := inspect(PATH, {})
	if status == FileState.OK:
		var last := FileAccess.get_file_as_string(PATH)
		var next := JSON.stringify(state)
		if last == next:
			return true
		if not replace_verified(BACKUP, last):
			return false
	elif status != FileState.MISSING:
		return false
	return replace_verified(PATH, JSON.stringify(state))

## Preserve the rejected bytes even when the player explicitly starts over.
static func recover(restore: bool) -> bool:
	var status := inspect(PATH, {})
	if status != FileState.DAMAGED and status != FileState.MISSING:
		return false
	if restore and inspect(BACKUP, {}) != FileState.OK:
		return false
	if status == FileState.DAMAGED:
		var archive := PATH + ".damaged-" + str(int(Time.get_unix_time_from_system()))
		if FileAccess.file_exists(archive) or DirAccess.copy_absolute(PATH, archive) != OK:
			return false
		if FileAccess.get_sha256(archive) != FileAccess.get_sha256(PATH):
			return false
	if restore:
		return replace_verified(PATH, FileAccess.get_file_as_string(BACKUP))
	return status == FileState.MISSING or DirAccess.remove_absolute(PATH) == OK
