class_name Coop
extends Node
## 同道共战: two to four players fight waves together, through a small relay on
## Cloudflare (see coop/ at the top of the repository).
##
## Everyone starts as a new hero with the starting gear and picks a sect, whose first
## art they bring into the fight. After each wave every hero
## gains a level and picks one reward: armour, a weapon, a new art, or two stages
## on an art already known.
##
## The first player in a room is the host. The host's game runs every enemy; the
## other games hold copies of them that follow what the host says. Each game judges
## only the blows that land on its own hero, so a dodge feels just as it does alone,
## and each game says which enemies its hero struck and how hard. Nothing is saved:
## each player brings their own hero, and the save is read back on leaving.

## The relay (coop/, deployed by .github/workflows/coop-server.yml); --coop=ws://host:port overrides it.
const URL := "wss://qingchuan-coop.chanweikhjan.workers.dev"
const SEND_HZ := 12.0
const SNAP_HZ := 10.0
## 金创药 handed to every hero as a wave begins, and the most one can carry here.
const SALVES := 3
const SALVE_MAX := 9
const WAVES := 12
const REST := 15.0              # seconds between waves: time to choose a reward
const MAPS := ["mountain", "temple", "kunlun"]
const MAP_NAMES := {"mountain": "武当山", "temple": "少林寺", "kunlun": "昆仑雪岭"}
const T1 := ["bandit", "pirate", "cultist", "scorpion", "gaidi", "tangdi"]
const T2 := ["disciple", "escort", "assassin", "monk", "hsdis", "shade", "kldi"]
const T3 := ["brute", "saber", "bronze", "puppet"]
const BOSSES := [["zhao", "yang", "ge", "liu"], ["huo", "gu", "tangqi", "nie"], ["he", "liaochen", "guimian"], ["shen", "zuoshi", "jianchi"]]
const CODE_CHARS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"

static var on := false          # a co-op fight is being played
static var host := false        # this game runs the enemies
static var I: Coop
const AID_R := 8.0                # 回春手, 归元诀, 金莲护法 and 金钟罩 reach allies this near
static var rx := false          # applying what came over the wire: do not send it back
static var depth := 0           # inside a status that sets off another: send only the first
static var pvp := false         # the fight is 门派争锋: two sides against each other (pvp.gd)

signal changed                  # who is in the room, or what the room is doing
signal said(text: String)
signal offered                  # rewards to choose from after a wave (see offer)

var main                        # main.gd
var ws: WebSocketPeer
var url := URL
var room := ""
var my_id := -1
var host_id := -1
var my_name := ""
var peers := {}                 # id -> {"name", "look", "lv", "ghost"}
var phase := "off"              # off, connecting, lobby, play, over
var map := "mountain"
var ping_ms := -1
var wave := 0
var live := false               # a wave is being fought
var rest_t := 0.0
var run_t := 0.0
var won := false
var why := ""                   # how the last run ended
var ents := {}                  # net id -> Enemy
var _was_open := false
var _wait := 0.0
var _ping_t := 0.0
var _send_t := 0.0
var _snap_t := 0.0
var _tg_t := 0.0
var _next_e := 1
var _arena := false             # the arena is built and the heroes are in it
var _queue: Array = []
var offer: Array = []           # this hero's choices after the last wave
var choosing_sect := false      # the fight has begun and this hero has not picked a sect
var sect := ""
var vs := false                 # this room is for 门派争锋
var side := -1                  # the side this player asked for (-1: either)
var pv: Pvp

func _init() -> void:
	I = self
	pv = Pvp.new()
	pv.co = self
	add_child(pv)
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--coop="):
			url = a.substr(7)

func _ready() -> void:
	Game.look_changed.connect(func():
		if phase in ["lobby", "play", "over"]:
			_send_me(-1))

func _exit_tree() -> void:
	if I == self:
		on = false
		host = false
		pvp = false

# ---------------------------------------------------------------- the room
static func new_code() -> String:
	var s := ""
	for i in 4:
		s += CODE_CHARS[randi() % CODE_CHARS.length()]
	return s

func create(nm: String, versus := false) -> void:
	vs = versus
	_open(new_code(), nm)

func join(code: String, nm: String, versus := false) -> void:
	vs = versus
	code = code.strip_edges().to_upper()
	if code.length() != 4:
		said.emit("房号是四个字母或数字")
		return
	_open(code, nm)

const ROOM_FILE := "user://coop_room.txt"

## The room joined in the last half hour, so a dropped player (a page reload,
## a sleeping phone) finds the code already filled in.
static func last_room() -> String:
	var f := FileAccess.open(ROOM_FILE, FileAccess.READ)
	if f == null:
		return ""
	var p := f.get_as_text().split(" ")
	if p.size() < 2 or Time.get_unix_time_from_system() - float(p[1]) > 1800.0:
		return ""
	return p[0]

func _open(code: String, nm: String) -> void:
	close()
	room = code
	var rf := FileAccess.open(ROOM_FILE, FileAccess.WRITE)
	if rf:
		rf.store_string("%s %d" % [code, int(Time.get_unix_time_from_system())])
	my_name = nm.strip_edges().left(12)
	ws = WebSocketPeer.new()
	ws.inbound_buffer_size = 1 << 18
	ws.outbound_buffer_size = 1 << 18
	var q := "?name=" + my_name.uri_encode() if my_name != "" else ""
	var err := ws.connect_to_url("%s/room/%s-%s%s" % [url, "3v" if vs else "3d", room, q])
	if err != OK:
		ws = null
		said.emit("连不上同道房间")
		return
	phase = "connecting"
	_wait = 10.0
	_was_open = false
	changed.emit()

## Leaves the room (and the fight, if one is on).
func close() -> void:
	if ws:
		ws.close(1000, "bye")
		ws.poll()
	ws = null
	for id in peers:
		_drop_ghost(id)
	peers.clear()
	my_id = -1
	host_id = -1
	host = false
	phase = "off"
	ping_ms = -1
	side = -1
	changed.emit()

func count() -> int:
	return peers.size() + 1

func connected() -> bool:
	return ws != null and ws.get_ready_state() == WebSocketPeer.STATE_OPEN

func send(o: Dictionary) -> void:
	if connected():
		ws.send_text(JSON.stringify(o))

func _process(dt: float) -> void:
	if ws == null:
		return
	ws.poll()
	var s := ws.get_ready_state()
	if s == WebSocketPeer.STATE_OPEN:
		_was_open = true
		while ws.get_available_packet_count() > 0:
			var txt := ws.get_packet().get_string_from_utf8()
			var o = JSON.parse_string(txt)
			if o is Dictionary:
				_msg(o)
		if ws == null:
			return
		_ping_t -= dt
		if _ping_t <= 0.0:
			_ping_t = 2.0
			send({"t": "ping", "c": Time.get_ticks_msec()})
		if phase in ["play", "over"]:
			_tick(dt)
	elif s == WebSocketPeer.STATE_CONNECTING:
		_wait -= dt
		if _wait <= 0.0:
			said.emit("连不上同道房间，请检查网络")
			_lost()
	elif s == WebSocketPeer.STATE_CLOSED:
		said.emit("与同道断开了" if _was_open else "连不上同道房间，请检查网络")
		_lost()

func _lost() -> void:
	var playing := on
	close()
	if playing:
		end_play()

# ---------------------------------------------------------------- what comes in
func _msg(o: Dictionary) -> void:
	var t := str(o.get("t", ""))
	var from := int(o.get("from", -1))
	match t:
		"hello":
			my_id = int(o["id"])
			host_id = int(o["host"])
			host = my_id == host_id
			for p in o.get("peers", []):
				peers[int(p["id"])] = {"name": str(p["name"]), "look": {}, "lv": 1}
			phase = "lobby"
			_send_me(-1)
			changed.emit()
		"join":
			var id := int(o["id"])
			peers[id] = {"name": str(o["name"]), "look": {}, "lv": 1}
			_send_me(id)
			said.emit(Lang.t("%s 进了房间") % str(o["name"]))
			changed.emit()
		"leave":
			var id2 := int(o["id"])
			var who := str(peers.get(id2, {}).get("name", ""))
			var was_host := id2 == host_id
			_drop_ghost(id2)
			peers.erase(id2)
			host_id = int(o["host"])
			host = my_id == host_id
			said.emit(Lang.t("%s 离开了") % who)
			if phase == "play" and was_host:
				why = "房主离开了，这一局到此为止"
				_over_local(false)
			elif pvp and phase == "play":
				pv.left(id2)
			changed.emit()
		"full", "started":
			said.emit(("房间已满（最多六人）" if vs else "房间已满（最多四人）") if t == "full" else "这个房间已经开打了")
			close()
		"pong":
			ping_ms = Time.get_ticks_msec() - int(o.get("c", 0))
			changed.emit()
		"me":
			if peers.has(from):
				var p: Dictionary = peers[from]
				p["look"] = o.get("look", {})
				var rose: bool = _arena and int(o.get("lv", 1)) > int(p["lv"])
				p["lv"] = int(o.get("lv", 1))
				p["side"] = int(o.get("sd", -1))
				p["sect"] = str(o.get("sc", ""))
				if pvp and pv.slots.has(from):      # kept with the match: it outlasts one who leaves at the end
					pv.slots[from]["gear"] = Pvp.goods(o.get("it", []))
				if p.get("ghost") and is_instance_valid(p["ghost"]):
					p["ghost"].dress(p["look"])
					if rose and p["ghost"].visible:
						LevelFx.play(p["ghost"], int(p["lv"]), false)
				changed.emit()
		"start":
			if from == host_id:
				map = str(o.get("map", "mountain"))
				_start_play(o)
		"p":
			var g := ghost(from)
			if g:
				g.state(o)
		"sw":
			_rx_swing(from, o)
		"cast":
			var g2 := ghost(from)
			if g2 and Game.world:
				SkillFx.cast(Game.world, g2, str(o["k"]), int(o["L"]), float(o["f"]), float(o["d"]))
		_:
			if phase == "play" and not _arena:
				_queue.append(o)        # the arena is still being built
			elif phase in ["play", "over"]:
				_play_msg(t, from, o)

func _play_msg(t: String, from: int, o: Dictionary) -> void:
	var W = Game.world
	if W == null:
		return
	var e: Enemy = ents.get(int(o.get("e", -1)))
	if e != null and not is_instance_valid(e):
		e = null
	if pvp and pv.msg(t, from, o):
		return
	match t:
		"said":
			said.emit(str(o.get("s", "")))
		"sp":
			if not host:
				if o.has("uk"):
					pv.rx_spawn(o)
				else:
					_rx_spawn(o)
		"wd":
			if e and not e.dead and e.remote:
				e.target = who(int(o.get("tg", -1)))
				e.stun = 0.0
				e.down = 0.0
				e.dash = {}
				var pts := []
				for p in o.get("pts", []):
					pts.append(Vector3(float(p[0]), 0, float(p[1])))
				e._wind(o["at"], float(o["w"]), Vector3(float(o["tx"]), 0, float(o["tz"])), pts)
		"s":
			if not host:
				_rx_snap(o)
				if pvp:
					pv.rx_snap(o)
		"die":
			if e and not e.dead:
				if pvp:
					pv.on_die(e, int(o.get("by", -1)))
				rx = true
				W.kill_enemy(e, pvp and int(o.get("by", -1)) != my_id)
				rx = false
			if int(o.get("by", -1)) == my_id and Game.skills.has(str(o.get("sk", ""))) and main and main.hero:
				main.hero.refund(str(o["sk"]))
			ents.erase(int(o.get("e", -1)))
		"hit":
			if e:
				_rx_hit(e, from, o)
		"af":
			if e and not e.dead:
				rx = true
				if str(o["k"]) == "poison" and o.has("bd"):
					e.poison(float(o["d"]), float(o["s"]), bool(o["bd"]))
				else:
					e.afflict(str(o["k"]), float(o["s"]), float(o.get("d", 0.0)))
				rx = false
		"cl":
			if e and not e.dead:
				Brawl.clash_on(e, Vector3(float(o["dx"]), 0, float(o["dz"])))
		"hold":
			if e and not e.dead:
				e.dazed = maxf(e.dazed, float(o["s"]))
				e.stun = maxf(e.stun, float(o["s"]))
		"exd":
			if e and not e.dead:
				e.dazed = 0.0
				e.sg = 0.0
				e.sgm *= 1.25
				e.stun = 0.6
				e.steady()
		"stg":
			if e and not e.dead and e.remote:
				rx = true
				Brawl.boss_stage(e)
				rx = false
		"wave":
			if not host:
				wave = int(o["n"])
				live = true
				_announce_wave()
		"rest":
			if not host:
				wave = int(o["n"])
				live = false
				rest_t = float(o.get("t2", REST))
				_cleared()
		"aid":
			_rx_aid(from, o)
		"cskip":
			if W.film != null:
				W.film.aye(from)
		"over":
			if not host:
				wave = int(o["n"])
				won = bool(o.get("win", false))
				run_t = float(o.get("rt", run_t))
				why = "十二波尽数击退！" if won else "同道尽数倒下"
				_over_local(won)

## Who a player id means in this game: this hero, or another player's ghost.
func who(id: int) -> Actor:
	if id == my_id:
		return Game.world.hero if Game.world else null
	return ghost(id)

func ghost(id: int) -> CoopGhost:
	var p: Dictionary = peers.get(id, {})
	var g = p.get("ghost")
	return g if g != null and is_instance_valid(g) else null

func _drop_ghost(id: int) -> void:
	var g := ghost(id)
	if g:
		g.queue_free()
	if peers.has(id):
		peers[id].erase("ghost")

func _send_me(to: int) -> void:
	var o := {"t": "me", "look": Looks.hero_look(), "lv": int(Game.state.get("lv", 1)), "sd": side, "sc": sect}
	if pvp:
		o["it"] = pv.bought
	if to >= 0:
		o["to"] = to
	send(o)

# ---------------------------------------------------------------- starting and ending a fight
## The host starts the fight (or another one, after the last).
func start() -> void:
	if not host or not connected():
		return
	var o := {"t": "start", "map": map}
	if vs:
		o["pv"] = pv.plan()
	send(o)
	_start_play(o)

func _start_play(o := {}) -> void:
	phase = "play"
	on = true
	pvp = vs and o.get("pv") is Dictionary
	if pvp:
		map = Pvp.MAP
		pv.main = main
		pv.begin(o["pv"])
	wave = 0
	live = false
	won = false
	why = ""
	run_t = 0.0
	rest_t = REST                   # time to pick a sect before the first wave
	_next_e = 1
	_arena = false
	_queue.clear()
	offer.clear()
	sect = ""
	choosing_sect = false
	offered.emit()
	changed.emit()
	if main:
		main.coop_play(map)

## main.gd: the arena is built and the heroes can be placed.
func arena_ready() -> void:
	var W = Game.world
	_clear_foes()
	for id in peers:
		_drop_ghost(id)
		var g := CoopGhost.new()
		g.setup(id, str(peers[id]["name"]))
		W.add_child(g)
		g.global_position = _start_spot(id)
		if not (peers[id]["look"] as Dictionary).is_empty():
			g.dress(peers[id]["look"])
		peers[id]["ghost"] = g
	var h: Actor = W.hero
	h.global_position = _start_spot(my_id)
	_send_me(-1)
	if pvp:
		pv.arena()
	_arena = true
	if sect == "":
		choosing_sect = true
		offered.emit()
	var q := _queue.duplicate()
	_queue.clear()
	for o in q:
		_play_msg(str(o.get("t", "")), int(o.get("from", -1)), o)
	changed.emit()

func _start_spot(id: int) -> Vector3:
	if pvp:
		return pv.home(pv.team_of(id), id)
	var A = Game.world.area
	var c: Vector3 = A.entry_point("")
	var side := Vector3(cos(A.entry_yaw("")), 0, -sin(A.entry_yaw("")))
	return c + side * (float(id) - 1.5) * 1.6

func _clear_foes() -> void:
	var W = Game.world
	if W == null:
		return
	rx = true
	W.coming.clear()
	for e in W.enemies.duplicate():
		if is_instance_valid(e) and not e.dead:
			W.kill_enemy(e, true)
	rx = false
	ents.clear()

## Back to the saved game.
func leave() -> void:
	close()
	end_play()

func end_play() -> void:
	if not on:
		return
	on = false
	host = false
	pvp = false
	phase = "off" if ws == null else "lobby"
	ents.clear()
	_arena = false
	_queue.clear()
	changed.emit()
	if main:
		main.coop_exit()

func _over_local(win: bool) -> void:
	won = win
	live = false
	phase = "over"
	changed.emit()

## The host goes again with whoever is still in the room.
func again() -> void:
	if host and phase == "over":
		_clear_foes()
		start()

# ---------------------------------------------------------------- every frame of a fight
func _tick(dt: float) -> void:
	var W = Game.world
	if W == null or main == null or main.moving or W.area == null:
		return
	var h: Actor = W.hero
	_send_t -= dt
	if _send_t <= 0.0:
		_send_t = 1.0 / SEND_HZ
		_send_hero(h)
	if phase != "play":
		return
	run_t += dt
	if pvp and _arena:
		pv.tick(dt)
	if host and _arena:
		_host_tick(dt)

func _send_hero(h) -> void:
	var st := Game.state
	var o := {"t": "p", "x": snappedf(h.global_position.x, 0.01), "y": snappedf(h.global_position.y, 0.01), "z": snappedf(h.global_position.z, 0.01),
		"f": snappedf(h.model.rotation.y if h.model else h.facing, 0.01), "a": h.cur_anim, "s": snappedf(h.anim.get_playing_speed() if h.anim else 1.0, 0.01),
		"hp": int(ceil(float(st["hp"]))), "mh": int(st["mhp"]), "dd": h.dead}
	send(o)

func _host_tick(dt: float) -> void:
	var W = Game.world
	if pvp:
		pv.host_tick(dt)
		return
	_snap_t -= dt
	if _snap_t <= 0.0:
		_snap_t = 1.0 / SNAP_HZ
		_snapshot()
	_tg_t -= dt
	if _tg_t <= 0.0:
		_tg_t = 0.4
		_retarget()
	if live and W.alive() == 0 and W.coming.is_empty():
		live = false
		if wave >= WAVES:
			_finish(true)
			return
		rest_t = REST
		send({"t": "rest", "n": wave, "t2": rest_t})
		_cleared()
	elif not live:
		rest_t -= dt
		if rest_t <= 0.0:
			_next_wave()
	if live and _all_down():
		_finish(false)

func _all_down() -> bool:
	if not Game.world.hero.dead:
		return false
	for id in peers:
		var g := ghost(id)
		if g and not g.dead:
			return false
	return true

func _finish(win: bool) -> void:
	why = "十二波尽数击退！" if win else "同道尽数倒下"
	send({"t": "over", "n": wave, "win": win, "rt": run_t})
	_over_local(win)

## Each enemy goes after the nearest standing hero, and keeps to one it is close to.
func _retarget() -> void:
	var W = Game.world
	var heroes: Array = [W.hero]
	for id in peers:
		var g := ghost(id)
		if g:
			heroes.append(g)
	for e in W.enemies:
		if not is_instance_valid(e) or e.dead or e.remote:
			continue
		var best: Actor = null
		var bd := INF
		for h in heroes:
			if h.dead:
				continue
			var d := World._d2(h.global_position, e.global_position)
			if h == e.target:
				d -= 2.5
			if d < bd:
				bd = d
				best = h
		e.target = best if best != null else W.hero

func _id_of(a) -> int:
	if a == null or not is_instance_valid(a):
		return my_id
	if a is CoopGhost:
		return a.pid
	return my_id

func _snapshot() -> void:
	var W = Game.world
	var es := []
	for e in W.enemies:
		if not is_instance_valid(e) or e.dead or e.nid == 0:
			continue
		es.append([e.nid, snappedf(e.global_position.x, 0.01), snappedf(e.global_position.z, 0.01), snappedf(e.rotation.y, 0.01),
			e.hp, snappedf(e.sg, 0.1), snappedf(e.dazed, 0.05), 1 if e.st == "wind" else 0, _id_of(e.target), e.cur_anim])
	send({"t": "s", "es": es})

func _rx_snap(o: Dictionary) -> void:
	for r in o.get("es", []):
		var e: Enemy = ents.get(int(r[0]))
		if e == null or not is_instance_valid(e) or e.dead:
			continue
		e.net_pos = Vector3(float(r[1]), e.global_position.y, float(r[2]))
		e.net_ry = float(r[3])
		e.hp = maxi(1, int(r[4]))
		e.sg = float(r[5])
		var dz := float(r[6])
		if dz > 0.0 and e.dazed <= 0.0:
			Brawl.wind_out(e)
		if dz > 0.0 or e.dazed > 0.6:
			e.dazed = dz
		if int(r[7]) == 0 and e.st == "wind" and e.t > 0.12:
			e._interrupt()           # the host's copy was stopped before it struck
		e.target = who(int(r[8]))
		e.net_anim = str(r[9])

# ---------------------------------------------------------------- waves (the host)
func _next_wave() -> void:
	var W = Game.world
	wave += 1
	live = true
	var n := count()
	var boss := wave % 3 == 0
	var ks := []
	if boss:
		var tier: Array = BOSSES[mini(wave / 3 - 1, BOSSES.size() - 1)]
		ks.append(tier.pick_random())
		for i in 1 + wave / 4 + (n - 1) / 2:
			ks.append(_mob())
	else:
		# Each extra hero brings one more foe, and room for one more on the field.
		for i in mini(8 + (n - 1), 2 + wave / 2 + (n - 1)):
			ks.append(_mob())
	# Foes are tougher and hit harder the more heroes stand against them.
	var hp_mul := (1.0 + 0.6 * (n - 1)) * (1.0 + 0.08 * (wave - 1))
	var dmg_mul := (1.0 + 0.12 * (n - 1)) * (1.0 + 0.05 * (wave - 1))
	var centre := _crowd()
	var away := randf() * TAU
	for i in ks.size():
		var k: String = ks[i]
		var row: Dictionary = Game.enemies[k]
		var o := {"hp_mul": hp_mul * ((1.0 + 0.75 * (n - 1)) / (1.0 + 0.6 * (n - 1)) if row.has("boss") else 1.0), "dmg_mul": dmg_mul, "pages": 0.0}
		o["elite"] = not boss and i == 0 and not row.has("scorp") and (wave >= 8 or (wave >= 4 and randf() < 0.5) or (n >= 3 and wave >= 2))
		var an := away + (float(i) / ks.size() - 0.5) * 2.2
		var dist := 10.0 if row.has("boss") else randf_range(8.0, 12.0)
		if i == 0:
			W.spawn_enemy(k, _foe_spot(centre, an, dist), o)
		else:
			W.come(k, _foe_spot(centre, an, dist), o)
	send({"t": "wave", "n": wave})
	_announce_wave()

## Where a foe comes in: that far from the middle of the heroes and that way, or as near
## to it as there is open ground one of them can see. Never in a house or behind it.
func _foe_spot(centre: Vector3, an: float, dist: float) -> Vector3:
	var W = Game.world
	var heroes := _standing()
	for i in 72:                # all the way round, then twice more, each time nearer
		var k := i % 24
		var turn := (0.26 * ((k + 1) / 2)) * (1.0 if k % 2 == 1 else -1.0)
		var at: Vector3 = centre + Vector3(sin(an + turn), 0, cos(an + turn)) * dist * [1.0, 0.7, 0.4][i / 24]
		if not W.ways.inside(at) or W.ways.solid_at(at, Ways.ROOM):
			continue
		for h in heroes:
			if W.ways.open_line(at, h.global_position):
				return at
	var p := centre + Vector3(sin(an), 0, cos(an)) * dist
	var tmp := Node3D.new()
	W.add_child(tmp)
	tmp.global_position = p
	W.keep_inside(tmp)
	p = tmp.global_position
	tmp.queue_free()
	return W.ways.open_spot(p)

func _standing() -> Array:
	return ([Game.world.hero] + peers.keys().map(func(id): return ghost(id))).filter(func(a): return a != null and not a.dead)

func _mob() -> String:
	if wave <= 2:
		return T1.pick_random()
	if wave <= 5:
		return (T1 + T2).pick_random()
	return T3.pick_random() if randf() < 0.3 else (T1 + T2).pick_random()

## The middle of where the standing heroes are.
func _crowd() -> Vector3:
	var W = Game.world
	var c := Vector3.ZERO
	var n := 0
	for a in [W.hero] + peers.keys().map(func(id): return ghost(id)):
		if a != null and not a.dead:
			c += a.global_position
			n += 1
	return c / n if n > 0 else W.area.entry_point("")

func _supply() -> void:
	if pvp:
		return
	var st := Game.state
	st["pot"] = mini(SALVE_MAX, int(st["pot"]) + SALVES)
	Game.say(Lang.t("补给：金创药 +%d，身上 %d 瓶") % [SALVES, int(st["pot"])])
	Game.state_changed.emit()

func _announce_wave() -> void:
	if choosing_sect:
		pick_sect(sects()[0])   # no sect chosen in time: the first
	if not offer.is_empty():
		pick(0)                 # no choice made in time: take the first
	_supply()
	var boss := wave % 3 == 0
	if boss and main and not pvp:
		for e in Game.world.enemies:
			if is_instance_valid(e) and not e.dead and e.d.has("boss") and main.boss_entrance(e):
				changed.emit()
				return
	if main and main.ui:
		main.ui.banner(Lang.t("第 %d 波") % wave, Lang.t("强敌来袭") if boss else Lang.t("共 %d 波") % WAVES)
	Sfx.play("warn")
	changed.emit()

## A wave is beaten: the fallen stand back up with half their health.
func _cleared() -> void:
	var W = Game.world
	if W and W.hero.dead:
		_revive_me()
	if main and main.ui and wave < WAVES:
		main.ui.banner(Lang.t("第 %d 波 · 击退") % wave, Lang.t("修为精进，择一奖赏"))
		_reward()
	changed.emit()

# ---------------------------------------------------------------- the sect, at the start
## Sects a hero can start in (each has a first art).
static func sects() -> Array:
	if pvp:
		return Pvp.KIT.keys()
	return (Game.sects["arts"] as Dictionary).keys().filter(func(sec): return Game.skills.has(Game.sects["arts"][sec][0]))

## The hero joins a sect and brings its first art into the fight.
func pick_sect(sec: String) -> void:
	if not choosing_sect or not sec in sects():
		return
	choosing_sect = false
	sect = sec
	if pvp:
		pv.picked(sec)
	else:
		Game.learn(str(Game.sects["arts"][sec][0]))
	# The fight's hero wears that sect's body and clothes (this state is never saved).
	Game.state["origin"] = sec
	Game.sect_arm(sec)                 # with the weapon its arts are made for
	Game.look_changed.emit()
	_send_me(-1)
	offered.emit()
	changed.emit()

# ---------------------------------------------------------------- rewards between waves
## Each wave beaten: a level for this hero, and a choice of rewards.
func _reward() -> void:
	var st := Game.state
	st["lv"] = int(st["lv"]) + 1
	st["bhp"] = int(st["bhp"]) + 15
	st["atk"] = int(st["atk"]) + 2
	Game.recalc()
	st["hp"] = minf(float(st["mhp"]), float(st["hp"]) + 15.0)
	Game.state_changed.emit()
	Sfx.play("lvl")
	Game.rose.emit(int(st["lv"]))
	offer = options(wave)
	offered.emit()
	if _arena:
		_send_me(-1)

## Up to four rewards after wave w: armour, a weapon, a new art, two stages on a known
## art. Better gear comes later in the fight.
static func options(w: int, rng: RandomNumberGenerator = null) -> Array:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var tier := clampi(1 + w / 3, 1, 4)
	var out := []
	for slots in [["body", "head", "acc"], ["wep"]]:
		var id := _gear_pick(slots, tier, rng)
		if id != "":
			out.append({"kind": "gear", "id": id})
	var new_arts: Array = Game.skills.keys().filter(func(k): return not Game.has(k) and not Game.skills[k].get("pv", false))
	# Half the time the new art is the next one the hero's own sect teaches.
	var own: Array = []
	if I and I.sect != "":
		own = (Game.sects["arts"][I.sect] as Array).filter(func(k): return Game.skills.has(k) and not Game.has(k))
	if not own.is_empty() and rng.randf() < 0.5:
		out.append({"kind": "art", "id": own[0]})
	elif not new_arts.is_empty():
		var at_hand: Array = new_arts.filter(func(k): return Arts.fits(k))      # of use with the weapon in hand
		if not at_hand.is_empty():
			new_arts = at_hand
		out.append({"kind": "art", "id": new_arts[rng.randi() % new_arts.size()]})
	var ups: Array = (Game.state["known"] as Array).filter(func(k): return Game.skills.has(k) and Game.slv(k) < 10)
	if Game.slv(Game.wc_cur()) < 10:
		ups.append(Game.wc_cur())
	if not ups.is_empty():
		out.append({"kind": "up", "id": ups[rng.randi() % ups.size()]})
	return out

## How good a piece of gear is, 1 to 4 (its rarity, or judged from its numbers).
static func gear_tier(it: Dictionary) -> int:
	if it.has("r"):
		return int(it["r"])
	var p := float(it.get("atk", 0)) + float(it.get("def", 0)) * 1.4 + float(it.get("hp", 0)) / 5.0 + float(it.get("qi", 0)) / 6.0 + float(it.get("crit", 0)) * 100.0
	return clampi(ceili(p / 6.0), 1, 4)

static func _gear_pick(slots: Array, tier: int, rng: RandomNumberGenerator) -> String:
	var starter: Array = Game.fresh()["inv"]
	var best := []
	var near := []
	for id in Game.gear:
		var it: Dictionary = Game.gear[id]
		if not (str(it["s"]) in slots) or id in starter or it.has("start") or id in Game.state["inv"]:
			continue
		if it["s"] == "wep" and I and I.sect != "" and not _for_sect(id):
			continue
		var r := gear_tier(it)
		if r == tier:
			best.append(id)
		elif r < tier and r >= tier - 1:
			near.append(id)
	var pool := best if not best.is_empty() else near
	return str(pool[rng.randi() % pool.size()]) if not pool.is_empty() else ""

## Is this weapon one that the sect's own arts can be used with?
static func _for_sect(id: String) -> bool:
	var wc := Game.wc_of(id)
	var arts: Array = (Game.sects["arts"][I.sect] as Array).filter(func(k): return not Arts.wield(k).is_empty())
	return wc == Arts.SECT_WC.get(I.sect, "sword") if arts.is_empty() else arts.any(func(k): return wc in Arts.wield(k))

## The player chose reward i.
func pick(i: int) -> void:
	if i < 0 or i >= offer.size():
		return
	var o: Dictionary = offer[i]
	offer.clear()
	offered.emit()
	var id := str(o["id"])
	match str(o["kind"]):
		"gear":
			if not (id in Game.state["inv"]):
				Game.state["inv"].append(id)
			Game.equip(id)
			Game.leveled.emit("换上 " + str(Game.gear[id]["n"]))
			if _arena:
				_send_me(-1)
		"art":
			Game.learn(id)
		"up":
			if not Game.state["sl"].has(id):
				Game.state["sl"][id] = {"lv": 1, "xp": 0}
			var sl: Dictionary = Game.state["sl"][id]
			sl["lv"] = mini(10, int(sl["lv"]) + 2)
			sl["xp"] = 0
			Game.leveled.emit("%s 第%s重" % [Game.sk_name(id), Game.CN[int(sl["lv"])]])
			Game.skills_changed.emit()
	Sfx.play("lvl")

## How a reward reads on its button, in the player's language: [name, what it gives].
static func describe(o: Dictionary) -> Array:
	var id := str(o["id"])
	match str(o["kind"]):
		"gear":
			var it: Dictionary = Game.gear[id]
			var slot: String = {"wep": "兵器", "body": "衣甲", "head": "头饰", "acc": "佩饰"}[str(it["s"])]
			return [Lang.t(str(it["n"])), Lang.t(slot) + " · " + Lang.t(Game.stat_txt(it))]
		"art":
			return [Lang.t(str(Game.skills[id]["n"])), Lang.t("新武学") + " · " + Lang.t(Game.sk_cat(id))]
		_:
			var lv := Game.slv(id)
			var to := mini(10, lv + 2)
			if Lang.en:
				return [Lang.t(Game.sk_name(id)), "Art training · Stage %d → Stage %d" % [lv, to]]
			return [Game.sk_name(id), "武学精进 · 第%s重 → 第%s重" % [Game.CN[lv], Game.CN[to]]]

func _revive_me() -> void:
	var st := Game.state
	st["hp"] = maxf(1.0, round(float(st["mhp"]) * 0.5))
	main.hero.revive()
	Game.state_changed.emit()
	Fx.ring(Game.world, main.hero.global_position, 2.4, Color(0.6, 1.0, 0.7), 0.5)

# ---------------------------------------------------------------- enemies over the wire
## world.gd: the host made an enemy. Clients make a copy with the same number.
func spawned(e: Enemy) -> void:
	if not on:
		return
	if e.nid == 0:
		if not host:
			return
		e.nid = _next_e
		_next_e += 1
		var o := {"t": "sp", "e": e.nid, "k": e.kind, "x": snappedf(e.global_position.x, 0.01), "z": snappedf(e.global_position.z, 0.01),
			"ry": snappedf(e.rotation.y, 0.01), "el": e.elite, "trt": e.trt, "mh": e.max_hp, "sgm": e.sgm}
		if pvp:
			pv.sp_extra(e, o)
		send(o)
	ents[e.nid] = e

func _rx_spawn(o: Dictionary) -> void:
	var W = Game.world
	var e: Enemy = W.spawn_enemy(str(o["k"]), Vector3(float(o["x"]), 0, float(o["z"])), {"elite": bool(o.get("el", false)), "trait": str(o.get("trt", "")), "nid": int(o["e"])})
	e.max_hp = int(o["mh"])
	e.hp = e.max_hp
	e.sgm = float(o.get("sgm", e.sgm))
	e.rotation.y = float(o.get("ry", e.rotation.y))
	e.net_pos = e.global_position
	e.net_ry = e.rotation.y

## enemy.gd: the host's enemy winds up a blow. Every copy winds up the same one.
func wound(e: Enemy, at: Dictionary, want: float, target: Vector3) -> void:
	if not (on and host) or e.remote or e.nid == 0:
		return
	var pts := []
	for p in e.blast_pts:
		pts.append([snappedf(p.x, 0.01), snappedf(p.z, 0.01)])
	send({"t": "wd", "e": e.nid, "at": at, "w": snappedf(want, 0.001), "tx": snappedf(target.x, 0.01), "tz": snappedf(target.z, 0.01), "pts": pts, "tg": _id_of(e.target)})

## world.gd: this hero landed a blow. Everyone else shows it; the host counts it.
func struck(e: Enemy, n: int, kb: float, dir: Vector3, heavy: bool, pb: float, sk: String, crit: bool, exe: bool) -> void:
	if not on or rx or e.nid == 0:
		return
	e.last_by = my_id
	e.last_sk = sk
	if pvp:
		pv.dealt(e, n)
	send({"t": "hit", "e": e.nid, "n": n, "kb": snappedf(kb, 0.01), "dx": snappedf(dir.x, 0.01), "dz": snappedf(dir.z, 0.01), "hv": heavy, "pb": snappedf(pb, 0.01), "sk": sk, "cr": crit, "ex": exe})

func _rx_hit(e: Enemy, from: int, o: Dictionary) -> void:
	var W = Game.world
	if e.dead:
		return
	var dir := Vector3(float(o["dx"]), 0, float(o["dz"]))
	var heavy := bool(o.get("hv", false))
	var crit := bool(o.get("cr", false))
	rx = true
	var n := e.hit(float(o["n"]), float(o["kb"]), dir, heavy, float(o.get("pb", 1.0)), {"exact": true, "net": true, "sk": str(o.get("sk", "")), "exe": bool(o.get("ex", false))})
	rx = false
	if n <= 0:
		return
	e.show_number(str(n), "c" if crit else "", Color.WHITE if crit else Color(0.75, 0.92, 1.0), 0.8)
	var mid := e.global_position + Vector3(0, 1.15 * e.sc if not e.scorp else 0.4, 0) - dir * e.hit_radius * 0.6
	Fx.impact(W, mid, dir, Color(0.85, 0.92, 1.0), heavy or crit)
	if e.bleeds() and Brawl.blood_on() and heavy:
		Fx.blood(W, mid, dir, false)
	e.last_by = from
	e.last_sk = str(o.get("sk", ""))
	if e.hp <= 0:
		if host:
			W.kill_enemy(e, pvp)
		else:
			e.hp = 1

## world.gd: an enemy falls in the host's game.
func fell(e: Enemy) -> void:
	if on and host and not e.remote and e.nid != 0:
		send({"t": "die", "e": e.nid, "by": e.last_by, "sk": e.last_sk})
		ents.erase(e.nid)
		if pvp:
			pv.on_die(e, e.last_by)

## enemy.gd: a status taken hold on this side.
func afflicted(e: Enemy, k: String, sec: float, dps: float, bd = null) -> void:
	if not on or rx or depth > 0 or e.nid == 0:
		return
	var o := {"t": "af", "e": e.nid, "k": k, "s": snappedf(sec, 0.01), "d": snappedf(dps, 0.01)}
	if bd != null:
		o["bd"] = bd
	send(o)

## brawl.gd: this hero turned an enemy's blow (拼招).
func clashed(e: Enemy, to: Vector3) -> void:
	if on and not rx and e.nid != 0:
		send({"t": "cl", "e": e.nid, "dx": snappedf(to.x, 0.01), "dz": snappedf(to.z, 0.01)})

func held(e: Enemy, sec: float) -> void:
	if on and e.nid != 0:
		send({"t": "hold", "e": e.nid, "s": sec})

func exe_done(e: Enemy) -> void:
	if on and e.nid != 0:
		send({"t": "exd", "e": e.nid})

func staged(e: Enemy) -> void:
	if on and host and not rx and not e.remote and e.nid != 0:
		send({"t": "stg", "e": e.nid})

# ---------------------------------------------------------------- the other heroes' moves
func swung(c: Dictionary, face := 0.0) -> void:
	if not on:
		return
	var o := {"t": "sw", "r": float(c.get("r", 2.4)), "ang": float(c.get("ang", 120)), "hv": bool(c.get("hv", false))}
	if c.get("fx") == "shot":
		o["bow"] = [snappedf(face, 0.01), int(c.get("n", 1))]     # an arrow, not a cut
	send(o)

func cast(k: String, L: int, face: float, dur: float) -> void:
	if on:
		send({"t": "cast", "k": k, "L": L, "f": snappedf(face, 0.01), "d": snappedf(dur, 0.01)})

## A healing or guarding art was cast at `at`: every ally that near gets it too.
func aid(k: String, L: int, pw: float, at: Vector3, col: Color) -> void:
	if not on or phase != "play":
		return
	send({"t": "aid", "k": k, "L": L, "pw": snappedf(pw, 0.01), "x": snappedf(at.x, 0.01), "z": snappedf(at.z, 0.01)})
	var W = Game.world
	for id in peers:
		var g := ghost(id)
		if g and W and _flat(g.global_position - at) <= AID_R:
			Fx.burst(W, g.global_position + Vector3(0, 1.0, 0), 18, col, 4.0, 0.7)

func _rx_aid(from: int, o: Dictionary) -> void:
	var W = Game.world
	var h = W.hero if W else null
	if h == null or h.dead or (pvp and pv.team_of(from) != pv.team):
		return
	if _flat(h.global_position - Vector3(float(o["x"]), 0, float(o["z"]))) > AID_R:
		return
	h.aided(str(o["k"]), int(o["L"]), float(o.get("pw", 1.0)), str(peers.get(from, {}).get("name", "")))

static func _flat(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()

func _rx_swing(from: int, o: Dictionary) -> void:
	var g := ghost(from)
	var W = Game.world
	if g == null or W == null:
		return
	var col := Color(0.8, 0.94, 1.0)
	if o.get("bow") is Array and (o["bow"] as Array).size() == 2:
		# another archer's arrows are only drawn here: their own game works out the hits
		var n := clampi(int(o["bow"][1]), 1, 3)
		for i in n:
			var a := float(o["bow"][0]) + (i - (n - 1) * 0.5) * 0.17
			var dir := Vector3(sin(a), 0, cos(a))
			Fx.arrow_fly(W, g.global_position + dir + Vector3(0, 1.0, 0), dir, clampf(float(o["r"]), 2.0, 22.0) - 1.0, 34.0, Color(0.84, 0.92, 0.44))
		if W.hero and W.hero.global_position.distance_to(g.global_position) < 16.0:
			Sfx.play("bow")
		return
	Fx.slash(W, g.global_position, g.facing, float(o["r"]) + 0.15, deg_to_rad(float(o["ang"])) * 0.9, col, 0.2, 1.05, 0.42 if randf() < 0.5 else -0.42)
	if W.hero and W.hero.global_position.distance_to(g.global_position) < 12.0:
		Sfx.play("swing_heavy" if o.get("hv", false) else "swing")
