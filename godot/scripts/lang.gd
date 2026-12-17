extends Node
## Language switch: 中文 or English. The game's text is written in Chinese;
## in English every piece of text is looked up in data/en.json just before it
## is shown. Labels and buttons do this by themselves (Godot asks SmartTr for
## each text); text drawn by hand calls Lang.t().
##
## Lookup order: the whole text; a template with %d / %s holes
## ("获得线索：%s（%d/3）"); then piece by piece, longest known piece first.

const FILE := "user://lang.txt"

class SmartTr extends Translation:
	func _get_message(src: StringName, _ctx: StringName) -> StringName:
		var s := String(src)
		var o: String = Lang.t(s)
		return StringName("" if o == s else o)

var en := false
var _dict := {}                # Chinese -> English
var _tpl: Array = []           # [RegEx, English template]
var _by_first := {}            # first character -> keys, longest first
var _cache := {}
var _cjk := RegEx.new()
var _hole := RegEx.new()
var _tr: SmartTr
var _theme: Theme
var _latin: FontVariation

func _ready() -> void:
	_cjk.compile("[\\x{4e00}-\\x{9fff}]")
	_hole.compile("%[-0-9.]*[sdf%]")
	var saved := FileAccess.get_file_as_string(FILE).strip_edges() if FileAccess.file_exists(FILE) else ""
	if saved == "":
		# First run: follow the device, Chinese devices get Chinese.
		saved = "zh" if OS.get_locale_language() == "zh" else "en"
	set_lang(saved, false)

func _exit_tree() -> void:
	# SmartTr calls back into this autoload. Release it before script teardown.
	if _tr:
		TranslationServer.remove_translation(_tr)

func code() -> String:
	return "en" if en else "zh"

func set_lang(l: String, save := true) -> void:
	en = l == "en"
	if en and _dict.is_empty():
		_load()
	if _tr == null:
		_tr = SmartTr.new()
		_tr.locale = "en"
		TranslationServer.add_translation(_tr)
	TranslationServer.set_locale("en" if en else "zh_CN")
	if save:
		var f := FileAccess.open(FILE, FileAccess.WRITE)
		if f:
			f.store_string(code())
	DisplayServer.window_set_title(t("青川剑影"))
	_apply_font()

## Load both fonts here. A custom project font would be requested before
## a clean checkout has imported the font data.
## English uses a plain serif for readability.
## Chinese characters inside English text still fall back to the brush face.
func _apply_font() -> void:
	if _theme == null:
		_theme = Theme.new()
		var base: FontFile = load("res://assets/fonts/Caladea-Regular.ttf")
		_latin = FontVariation.new()
		_latin.base_font = base
		_latin.fallbacks = [load("res://assets/fonts/MaShanZheng-Regular.ttf")]
		get_tree().root.theme = _theme
	var brush: Font = load("res://assets/fonts/MaShanZheng-Regular.ttf")
	var f: Font = _latin if en else brush
	_theme.default_font = f
	ThemeDB.fallback_font = f
	ThemeDB.get_default_theme().default_font = f   # the project font lives here; the UI sits on a CanvasLayer
	for ty in ["Label", "Button", "LineEdit"]:
		_theme.set_font("font", ty, f)
	for nm in ["normal_font", "bold_font", "italics_font"]:
		_theme.set_font(nm, "RichTextLabel", f)

func _load() -> void:
	var raw = JSON.parse_string(FileAccess.get_file_as_string("res://data/en.json"))
	if not (raw is Dictionary):
		push_warning("data/en.json is missing or broken: English is unavailable")
		return
	_dict = raw
	for k in _dict:
		var key: String = k
		if _hole.search(key):
			var re := RegEx.new()
			if re.compile("^" + _pattern(key) + "$") == OK:
				_tpl.append([re, str(_dict[k])])
		var c := key.substr(0, 1)
		if not _by_first.has(c):
			_by_first[c] = []
		_by_first[c].append(key)
	for c in _by_first:
		_by_first[c].sort_custom(func(a, b): return a.length() > b.length())

## Turns "获得%s（%d/3）" into a pattern that matches the filled-in text.
func _pattern(key: String) -> String:
	var out := ""
	var at := 0
	for m in _hole.search_all(key):
		out += _esc(key.substr(at, m.get_start() - at))
		var h := m.get_string()
		if h == "%%":
			out += "%"
		elif h.ends_with("d"):
			out += "(-?\\d+)"
		elif h.ends_with("f"):
			out += "(-?[\\d.]+)"
		else:
			out += "([\\s\\S]+?)"
		at = m.get_end()
	return out + _esc(key.substr(at))

func _esc(s: String) -> String:
	var o := ""
	for ch in s:
		o += ("\\" + ch) if ch in "\\.^$|?*+()[]{}" else ch
	return o

## The text in the current language.
func t(s: String) -> String:
	if not en or s == "" or _cjk.search(s) == null:
		return s
	if _cache.has(s):
		return _cache[s]
	var o := _one(s)
	if _cache.size() > 6000:
		_cache.clear()
	_cache[s] = o
	return o

func _one(s: String) -> String:
	if _dict.has(s):
		return _dict[s]
	if s.contains("\n"):
		var lines := PackedStringArray()
		for ln in s.split("\n"):
			lines.append(t(ln))
		return "\n".join(lines)
	for p in _tpl:
		var m: RegExMatch = p[0].search(s)
		if m:
			return _fill(p[1], m)
	return _pieces(s)

func _fill(tpl: String, m: RegExMatch) -> String:
	var out := ""
	var at := 0
	var g := 1
	for h in _hole.search_all(tpl):
		out += tpl.substr(at, h.get_start() - at)
		if h.get_string() == "%%":
			out += "%"
		else:
			out += t(m.get_string(g))
			g += 1
		at = h.get_end()
	return out + tpl.substr(at)

## Longest known piece first; anything unknown passes through unchanged.
func _pieces(s: String) -> String:
	var out := ""
	var i := 0
	var n := s.length()
	while i < n:
		var hit := ""
		for k in _by_first.get(s.substr(i, 1), []):
			if (k as String).length() < 2 and n > 1 and (_is_cjk(s, i - 1) or _is_cjk(s, i + 1)):
				continue    # a lone character inside a Chinese sentence is too easy to mistake
			if _hole.search(k) == null and s.substr(i, (k as String).length()) == k:
				hit = k
				break
		if hit != "":
			var e: String = _dict[hit]
			if out != "" and e != "" and _wordy(out.right(1)) and _wordy(e.left(1)):
				out += " "
			out += e
			i += hit.length()
		else:
			out += s.substr(i, 1)
			i += 1
	return out

func _is_cjk(s: String, i: int) -> bool:
	return i >= 0 and i < s.length() and _cjk.search(s.substr(i, 1)) != null

func _wordy(c: String) -> bool:
	return c != "" and (c.to_lower() != c.to_upper() or c.is_valid_int() or c in ".,!?:;)\"'")
