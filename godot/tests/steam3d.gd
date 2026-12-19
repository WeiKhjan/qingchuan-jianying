extends Node
## The Steam achievements: every rule in data/achievements.json names something the
## game really records, and each rule unlocks on the save that earns it. Runs without
## Steam, as every build but the Steam one does.
var n := 0
var fails := 0

func ok(c: bool, m: String) -> void:
	n += 1
	if not c:
		fails += 1
		print("FAIL " + m)

func _ready() -> void:
	var B = SteamBridge
	ok(not B.on, "Steam stays off without the extension")
	ok(B.list.size() == 43, "43 achievements, got %d" % B.list.size())
	var ids := {}
	for a in B.list:
		var id: String = a["id"]
		ok(not ids.has(id), "unique id " + id)
		ids[id] = 1
		ok(id == id.to_upper() and id.length() <= 32, "id is an upper-case Steam name: " + id)
		for k in ["zh", "en", "dzh", "den"]:
			ok(str(a.get(k, "")) != "", "%s has %s" % [id, k])
		var r: Dictionary = a["rule"]
		ok(r.size() >= 1 and ["stat", "known", "lv", "sl", "kc", "end", "title"].any(func(k): return r.has(k)), "known rule for " + id)
		for k in r.get("kc", []):
			ok(Game.enemies.has(k) and Game.enemies[k].has("boss"), "%s names a boss: %s" % [id, k])
		if r.has("end"):
			ok(Story.ENDS.has(r["end"]), "%s names an ending" % id)
		if r.has("title"):
			ok(Saga.TITLES.has(r["title"]), "%s names a title" % id)
		if r.has("stat"):
			ok(r["stat"] in ["kills", "perf", "combo", "exe", "ao", "deaths", "t"], "%s names a recorded stat" % id)
	ok(B.list.filter(func(a): return a["rule"].has("end")).size() == Story.ENDS.size(), "one achievement per ending")
	ok(B.list.filter(func(a): return a["rule"].has("title")).size() == Saga.TITLES.size(), "one achievement per title")

	# A fresh journey has earned nothing.
	Game.state = Game.fresh()
	Saga.meta = {"ends": [], "origins": [], "titles": [], "best": 0, "runs": 0}
	for a in B.list:
		ok(not B.earned(a["rule"]), "fresh save has not earned " + a["id"])
	# Each kind of rule unlocks once the save records it.
	var by := {}
	for a in B.list:
		by[a["id"]] = a["rule"]
	Game.stat("kills")
	ok(B.earned(by.FIRST_BLOOD), "first kill")
	Game.stat_max("combo", 30)
	ok(B.earned(by.COMBO_30), "30 combo")
	Game.state["known"] = ["dash", "palm"]
	ok(B.earned(by.ART_FIRST) and not B.earned(by.ARTS_10), "second art only")
	Game.state["sl"] = {"palm": {"lv": 10, "xp": 0}}
	ok(B.earned(by.ART_PEAK), "an art at its tenth stage")
	Game.state["lv"] = 12
	ok(B.earned(by.LEVEL_10) and not B.earned(by.LEVEL_20), "level 12")
	Game.state["kc"] = {"zhao": 1, "gu": 1, "ge": 1, "tangqi": 1}
	ok(B.earned(by.BOSS_ZHAO), "Zhao defeated")
	ok(not B.earned(by.BOSS_MASTERS), "three of four masters is not enough")
	Game.state["kc"]["nie"] = 2
	ok(B.earned(by.BOSS_MASTERS), "all four masters")
	Saga.meta["ends"] = ["hero"]
	Saga.meta["titles"] = ["nodeath"]
	ok(B.earned(by.END_HERO) and not B.earned(by.END_LOST), "the hero ending only")
	ok(B.earned(by.TITLE_NODEATH) and not B.earned(by.TITLE_ENDS), "the unbeaten title only")
	Game.at_title = false
	B.check()
	ok(B._done.has("END_HERO") and not B._done.has("END_LOST"), "check() records what is earned")
	print("STEAM DONE: %d checks, %d failures" % [n, fails])
	get_tree().quit(1 if fails else 0)
