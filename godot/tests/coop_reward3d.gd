extends Node
## 同道共战 rewards: a fight starts from a new hero, and every wave offers armour, a
## weapon, a new art and a step up on a known art that really change the hero.
var n := 0
var fails := 0

func ok(c: bool, m: String) -> void:
	n += 1
	if not c:
		fails += 1
		print("FAIL " + m)

func _ready() -> void:
	# A seasoned hero with settings of their own.
	Game.state = Game.fresh()
	Game.state["lv"] = 30
	Game.state["known"] = ["dash", "arc", "palm"]
	Game.state["inv"].append("w14")
	Game.state["eq"]["wep"] = "w14"
	Game.state["sens"] = 4
	Game.state["mus"] = false
	Coop.on = true
	Game.coop_fresh()
	var st := Game.state
	ok(int(st["lv"]) == 1, "co-op starts at level 1")
	ok(st["known"] == ["dash"], "co-op starts with the first art only")
	ok(str(st["eq"]["wep"]) == "w0", "co-op starts with the starting sword")
	ok(int(st["sens"]) == 4 and st["mus"] == false, "the player's settings carry over")
	ok(float(st["hp"]) == float(st["mhp"]), "full health")

	var co := Coop.new()
	add_child(co)
	# The sect comes first: its first art joins the bar.
	ok(Coop.sects().size() == 13, "thirteen sects to choose from, got %d" % Coop.sects().size())
	co.choosing_sect = true
	co.pick_sect("峨眉")
	ok(not co.choosing_sect and co.sect == "峨眉", "picked 峨眉")
	ok(Game.has("fly") and "fly" in st["sk"], "峨眉's first art is on the bar")
	co.pick_sect("少林")
	ok(not Game.has("bell"), "a second pick does nothing")
	var own_offered := false
	var rng := RandomNumberGenerator.new()
	for w in range(1, Coop.WAVES):
		rng.seed = w * 7
		var before_lv := int(st["lv"])
		co.wave = w
		co._reward()
		ok(int(st["lv"]) == before_lv + 1, "wave %d gives a level" % w)
		co.offer = Coop.options(w, rng)
		var kinds: Array = co.offer.map(func(o): return o["kind"])
		for o in co.offer:
			if o["kind"] == "art" and o["id"] in ["qingying", "hanyue"]:
				own_offered = true
		ok(co.offer.size() >= 3, "wave %d offers at least three rewards, got %s" % [w, str(kinds)])
		ok("up" in kinds, "wave %d offers a step on a known art" % w)
		for o in co.offer:
			var d: Array = Coop.describe(o)
			ok(str(d[0]) != "" and str(d[1]) != "", "reward reads: %s" % str(d))
			if o["kind"] == "gear":
				var it: Dictionary = Game.gear[o["id"]]
				ok(Coop.gear_tier(it) <= clampi(1 + w / 3, 1, 4), "gear %s fits wave %d" % [o["id"], w])
				ok(not (o["id"] in st["inv"]), "gear %s is new" % o["id"])
		# Take each kind in turn so all four are tried.
		var want: String = ["gear", "art", "up", "gear"][w % 4]
		var i := kinds.find(want)
		if i < 0:
			i = 0
		var o: Dictionary = co.offer[i]
		var id := str(o["id"])
		var lv0 := Game.slv(id)
		var atk0 := Game.attack()
		var def0 := Game.defense()
		var mhp0 := int(st["mhp"])
		co.pick(i)
		ok(co.offer.is_empty(), "the choice is used up")
		match str(o["kind"]):
			"gear":
				var slot := str(Game.gear[id]["s"])
				ok(str(st["eq"][slot]) == id, "gear %s is worn" % id)
				ok(Game.attack() > atk0 or Game.defense() > def0 or int(st["mhp"]) > mhp0 or Game.crit() > 0.15 or slot == "acc" or slot == "head", "gear %s helps" % id)
			"art":
				ok(Game.has(id), "learned " + id)
				ok(id in st["sk"] or st["sk"].size() == 4, "a new art goes on the bar when there is room")
			"up":
				ok(Game.slv(id) == mini(10, lv0 + 2), "%s went up two stages" % id)
	ok(own_offered, "the sect's own arts are offered")
	# No sect chosen: the first wave joins the first sect.
	co.sect = ""
	co.choosing_sect = true
	co.wave = 1
	Game.state["pot"] = 2
	co._announce_wave()
	ok(int(Game.state["pot"]) == 5, "the first wave brings three salves to the two carried, got %d" % int(Game.state["pot"]))
	ok(co.sect == Coop.sects()[0], "no choice joins %s" % Coop.sects()[0])
	# No choice made: the next wave takes the first for the player.
	co.wave = 5
	co.offer = Coop.options(5, rng)
	var first: Dictionary = co.offer[0]
	co._announce_wave()
	ok(co.offer.is_empty(), "the next wave takes the first reward")
	ok(int(Game.state["pot"]) == 8, "and brings three more, got %d" % int(Game.state["pot"]))
	co._announce_wave()
	ok(int(Game.state["pot"]) == Coop.SALVE_MAX, "up to %d" % Coop.SALVE_MAX)
	if first["kind"] == "art":
		ok(Game.has(first["id"]), "the first reward was given")
	ok(not Game.save_game(), "nothing is saved in co-op")
	Coop.on = false
	await Sfx.finish_review()
	print("COOP REWARD DONE: %d checks, %d failures" % [n, fails])
	get_tree().quit(1 if fails else 0)
