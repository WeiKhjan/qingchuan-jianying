extends Node
## Is data/map_stock.json what the maps really load? Run like arts_t.gd; QC_WRITE=1 writes it anew.
var fails := 0
func ok(c: bool, s: String) -> void:
	print(("PASS " if c else "FAIL ") + s)
	if not c: fails += 1
func _ready() -> void:
	await get_tree().create_timer(0.3).timeout
	var m = get_parent()
	var out := {}
	var roads := {}
	for a in m.AREAS:
		Stock.log_to = {}
		var ar = GameArea.new()
		ar.set_script(load(m.AREAS[a]))
		ar.area_id = a
		m.add_child(ar)
		Kit._cache.clear()
		ar.build()
		out[a] = Stock.log_to.keys()
		out[a].sort()
		roads[a] = ar.exits.map(func(e): return str(e["to"]))
		ar.queue_free()
		await get_tree().process_frame
	if OS.get_environment("QC_WRITE") == "1":
		var f := FileAccess.open(Stock.LIST, FileAccess.WRITE)
		f.store_string(JSON.stringify(out, "\t", true) + "\n")
		f.close()
	var had: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Stock.LIST))
	for a in out:
		ok(had.get(a, []) == out[a], "%s: the list names what it loads (%d files)" % [a, out[a].size()])
	Stock.near("town", roads["town"])
	var n := 0
	var most := 0
	while Stock.pending() and n < 5000:
		var t := Time.get_ticks_usec()
		Stock.tick(false)
		most = maxi(most, Time.get_ticks_usec() - t)
		n += 1
		await get_tree().process_frame
	ok(Stock.pending() == 0 and Stock._held.size() > 30, "the roads out of town are read ahead: %d files, at most %.1f ms in a frame" % [Stock._held.size(), most / 1000.0])
	for a in [roads["town"][0], "dock", "pvlane"]:
		for pass_ in 2:
			Kit._cache.clear()
			Stock.near(a if pass_ else "cave", [])
			while Stock.pending(): 
				Stock.tick(false)
				await get_tree().process_frame
			var ar = GameArea.new()
			ar.set_script(load(m.AREAS[a])); ar.area_id = a
			m.add_child(ar)
			var t := Time.get_ticks_msec()
			ar.build()
			print("BUILD %s %s %d ms" % [a, "ahead" if pass_ else "as it was", Time.get_ticks_msec() - t])
			ar.queue_free()
			await get_tree().process_frame
	Stock.near("cave", [])
	ok(Stock._held.size() < 30, "and let go when they are far (%d held)" % Stock._held.size())
	Stock.log_to = null
	await Sfx.finish_review()
	print("STOCK DONE fails=%d" % fails)
	get_tree().quit(1 if fails else 0)
