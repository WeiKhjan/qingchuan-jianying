class_name Coop
extends Node
## 同道共战: two to four players fight waves together, through a small relay on
## Cloudflare (see coop/ at the top of the repository). The same rules and the
## same messages as the 3D game, with the room names starting "2d-".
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
const AID_R := 8.0              # 回春手, 归元诀, 金莲护法 and 金钟罩 reach allies this near
const REST := 15.0              # seconds between waves: time to choose a reward
const MAPS := ["mountain", "temple", "kunlun"]
const MAP_NAMES := {"mountain": "武当山", "temple": "少林寺", "kunlun": "昆仑雪岭"}
const T1 := ["bandit", "pirate", "cultist", "scorpion", "gaidi", "tangdi"]
const T2 := ["disciple", "escort", "assassin", "monk", "hsdis", "shade", "kldi"]
const T3 := ["brute", "saber", "bronze", "puppet"]
const BOSSES := [["zhao", "yang", "ge", "liu"], ["huo", "gu", "tangqi", "nie"], ["he", "liaochen", "guimian"], ["shen", "zuoshi", "jianchi"]]
const CODE_CHARS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const U := 16.0
const Chara := preload("res://scripts/chara.gd")
const Arts := preload("res://scripts/arts.gd")

static var on := false          # a co-op fight is being played
static var host := false        # this game runs the enemies
static var I: Coop
static var rx := false          # applying what came over the wire: do not send it back
static var depth := 0           # inside a status that sets off another: send only the first
static var fall := false        # the host said this copy falls
static var pvp := false         # the fight is 门派争锋: two sides against each other (pvp.gd)

signal changed                  # who is in the room, or what the room is doing
signal said(text: String)
signal offered                  # rewards to choose from after a wave (see offer)

var W                           # main.gd (which extends combat.gd)
var ws: WebSocketPeer
var url := URL
var room := ""
var my_id := -1
var host_id := -1
var my_name := ""
var peers := {}                 # id -> {"name", "look", "lv", "g": the other hero, a dict like P}
var phase := "off"              # off, connecting, lobby, play, over
var map := "mountain"
var ping_ms := -1
var wave := 0
var live := false               # a wave is being fought
var rest_t := 0.0
var run_t := 0.0
var won := false
var why := ""                   # how the last run ended
var ents := {}                  # net id -> enemy dict
var _was_open := false
var _wait := 0.0
var _ping_t := 0.0
var _send_t := 0.0
var _snap_t := 0.0
var _tg_t := 0.0
var _look_t := 0.0
var _look := ""
var _next_e := 1
var _arena := false             # the arena is built and the heroes are in it
var _queue: Array = []
var _rose := false              # a level gained and not yet shown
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

func _exit_tree() -> void:
	if I == self:
		on = false
		host = false
		pvp = false

static func hyp(a: float, b: float) -> float:
	return sqrt(a * a + b * b)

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
	var err := ws.connect_to_url("%s/room/%s-%s%s" % [url, "2v" if vs else "2d", room, q])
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
	_move_ghosts(dt)
	if _rose and _arena and offer.is_empty() and not W.P.dead:
		_rose = false
		W.rise(W.P)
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
		_look_t -= dt
		if _look_t <= 0.0 and phase != "connecting":
			_look_t = 1.0
			var lk := JSON.stringify(G.player_look())
			if lk != _look:
				_send_me(-1)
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
			said.emit("%s 进了房间" % str(o["name"]))
			changed.emit()
		"leave":
			var id2 := int(o["id"])
			var who_n := str(peers.get(id2, {}).get("name", ""))
			var was_host := id2 == host_id
			_drop_ghost(id2)
			peers.erase(id2)
			host_id = int(o["host"])
			host = my_id == host_id
			said.emit("%s 离开了" % who_n)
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
				p["look"] = _ints(o.get("look", {}))
				var rose: bool = _arena and int(o.get("lv", 1)) > int(p["lv"])
				p["lv"] = int(o.get("lv", 1))
				p["side"] = int(o.get("sd", -1))
				p["sect"] = str(o.get("sc", ""))
				if pvp and pv.slots.has(from):      # kept with the match: it outlasts one who leaves at the end
					pv.slots[from]["gear"] = Pvp.goods(o.get("it", []))
				var g = p.get("g")
				if g != null and is_instance_valid(g.ch):
					g.ch.setup(p["look"])
					if rose and not g.dead and not g.get("hid"):
						W.rise(g, 0.75)
				changed.emit()
		"start":
			if from == host_id:
				map = str(o.get("map", "mountain"))
				_start_play(o)
		"p":
			var g = ghost(from)
			if g != null:
				_rx_pos(g, o)
		"sw":
			_rx_swing(from, o)
		"cast":
			_rx_cast(from, o)
		"ar":
			_rx_arrows(from, o)
		"rn":
			_rx_rain(from, o)
		_:
			if phase == "play" and not _arena:
				_queue.append(o)        # the arena is still being built
			elif phase in ["play", "over"]:
				_play_msg(t, from, o)

## JSON brings every number back as a float: colours in a look must be whole again.
static func _ints(d) -> Dictionary:
	var r := {}
	if d is Dictionary:
		for k in d:
			var v = d[k]
			r[k] = int(v) if v is float and v == floorf(v) and k != "scale" else v
	return r

func _play_msg(t: String, from: int, o: Dictionary) -> void:
	if W == null:
		return
	var e = ents.get(int(o.get("e", -1)))
	if pvp and pv.msg(t, from, o):
		return
	match t:
		"said":
			said.emit(str(o.get("s", "")))
		"sp":
			if not host:
				_rx_spawn(o)
		"wd":
			if e != null and not e.dead and e.get("remote", false):
				_rx_wind(e, o)
		"s":
			if not host:
				_rx_snap(o)
				if pvp:
					pv.rx_snap(o)
		"die":
			if e != null and not e.dead:
				if pvp:
					pv.on_die(e, int(o.get("by", -1)))
				rx = true
				fall = true
				W.kill_enemy(e)
				fall = false
				rx = false
			if int(o.get("by", -1)) == my_id and D.SK.has(str(o.get("sk", ""))):
				W.refund(str(o["sk"]))
			ents.erase(int(o.get("e", -1)))
		"hit":
			if e != null:
				_rx_hit(e, from, o)
		"af":
			if e != null and not e.dead:
				rx = true
				if str(o["k"]) == "poison":
					W.poison_e(e, float(o["d"]), float(o["s"]), bool(o.get("bd", false)))
				else:
					W.afflict(e, str(o["k"]), float(o["s"]), float(o.get("d", 0.0)))
				rx = false
		"cl":
			if e != null and not e.dead:
				W.clash_on(e, float(o["dx"]), float(o["dz"]))
		"hold":
			if e != null and not e.dead:
				e.daze = maxf(e.daze, float(o["s"]))
				e.stun = maxf(e.stun, float(o["s"]))
		"exd":
			if e != null and not e.dead:
				e.daze = 0.0
				e.sg = 0.0
				e.sgm *= 1.25
				e.stun = 0.6
				W.steady(e)
		"stg":
			if e != null and not e.dead and e.get("remote", false):
				rx = true
				W._boss_stage(e)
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
		"over":
			if not host:
				wave = int(o["n"])
				won = bool(o.get("win", false))
				run_t = float(o.get("rt", run_t))
				why = "十二波尽数击退！" if won else "同道尽数倒下"
				_over_local(won)

# ---------------------------------------------------------------- the other heroes
## The other player's hero, a dict shaped like P (x, z, face, dead), or null.
func ghost(id: int):
	var p: Dictionary = peers.get(id, {})
	return p.get("g")

func ghosts() -> Array:
	var r := []
	for id in peers:
		var g = ghost(id)
		if g != null:
			r.append(g)
	return r

## Who an enemy is after, in this game: this hero (P) or another player's.
func target_of(e: Dictionary) -> Dictionary:
	if pvp:
		return pv.target_of(e)
	var id := int(e.get("tg", -1))
	if id >= 0 and id != my_id:
		var g = ghost(id)
		if g != null:
			return g
	return W.P

func _drop_ghost(id: int) -> void:
	var g = ghost(id)
	if g != null and is_instance_valid(g.ch):
		g.ch.queue_free()
	if peers.has(id):
		peers[id].erase("g")

func _make_ghost(id: int) -> Dictionary:
	var p: Dictionary = peers[id]
	var ch := Node2D.new()
	ch.set_script(Chara)
	W.ents.add_child(ch)
	var lk: Dictionary = p["look"] if not (p["look"] as Dictionary).is_empty() else {"robe": 0x3d6fa8, "trim": 0xeadcbc, "scarf": 0xb8322a, "wep": "sword"}
	ch.setup(lk)
	ch.hpc = Color(0.42, 0.86, 0.5)
	var at: Vector2 = _start_spot(id)
	var g := {"id": id, "name": str(p["name"]), "ch": ch, "x": at.x, "z": at.y, "tx": at.x, "tz": at.y, "face": PI, "dead": false, "hp": 1, "mh": 1}
	p["g"] = g
	ch.position = Vector2(g.x * U, g.z * U)
	return g

func _send_me(to: int) -> void:
	var lk := G.player_look()
	_look = JSON.stringify(lk)
	var o := {"t": "me", "look": lk, "lv": int(G.S.get("lv", 1)), "sd": side, "sc": sect}
	if pvp:
		o["it"] = pv.bought
	if to >= 0:
		o["to"] = to
	send(o)

func _rx_pos(g: Dictionary, o: Dictionary) -> void:
	g.tx = float(o["x"])
	g.tz = float(o["z"])
	g.face = float(o.get("f", g.face))
	g.hp = int(o.get("hp", 1))
	g.mh = maxi(1, int(o.get("mh", 1)))
	g.dead = bool(o.get("dd", false))
	var ch = g.ch
	if not is_instance_valid(ch):
		return
	ch.face = g.face
	ch.mv = float(o.get("mv", 0.0))
	ch.roll = float(o.get("rl", 0.0))
	ch.lift = float(o.get("lf", 0.0))
	ch.dead = 1.0 if g.dead else 0.0
	var a = o.get("a")
	ch.act = a if a is Dictionary else null
	ch.hp = clampf(float(g.hp) / float(g.mh), 0.0, 1.0)

func _move_ghosts(dt: float) -> void:
	for g in ghosts():
		if not is_instance_valid(g.ch):
			continue
		if hyp(g.tx - g.x, g.tz - g.z) > 6.0:
			g.x = g.tx
			g.z = g.tz
		else:
			var k := minf(1.0, dt * 14.0)
			g.x += (g.tx - g.x) * k
			g.z += (g.tz - g.z) * k
		g.ch.position = Vector2(g.x * U, g.z * U)

## An act pose is a small dict of numbers and words: keep only what goes through JSON.
static func _act(a):
	if not (a is Dictionary):
		return null
	var r := {}
	for k in a:
		var v = a[k]
		if v is float or v is int or v is String or v is bool:
			r[k] = v
	return r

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
		pv.W = W
		pv.begin(o["pv"])
	wave = 0
	live = false
	won = false
	why = ""
	run_t = 0.0
	rest_t = REST                   # time to pick a sect before the first wave
	_next_e = 1
	_arena = false
	_rose = false
	_queue.clear()
	offer.clear()
	sect = ""
	choosing_sect = false
	offered.emit()
	changed.emit()
	if W:
		W.coop_play(map)

## main.gd: the arena is built and the heroes can be placed.
func arena_ready() -> void:
	_clear_foes()
	for id in peers:
		_drop_ghost(id)
		_make_ghost(id)
	var at := _start_spot(my_id)
	W.P.x = at.x
	W.P.z = at.y
	W._sync_p()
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

func _start_spot(id: int) -> Vector2:
	if pvp:
		return pv.home(pv.team_of(id), id)
	var s: Array = D.AREAS[map].start
	var c := Vector2(float(s[0]), float(s[1]))
	var face := atan2(-c.x, -c.y)
	var side := Vector2(cos(face), -sin(face))
	return c + side * (float(id) - 1.5) * 1.6

func _clear_foes() -> void:
	if W == null:
		return
	rx = true
	fall = true
	W.coming.clear()
	for e in W.EN.duplicate():
		if not e.dead:
			W.kill_enemy(e, true)
	fall = false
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
	pvp = false
	host = false
	phase = "off" if ws == null else "lobby"
	ents.clear()
	_arena = false
	_queue.clear()
	for id in peers:
		_drop_ghost(id)
	changed.emit()
	if W:
		W.coop_exit()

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
	if W == null or W.transit or W.player_ch == null:
		return
	_send_t -= dt
	if _send_t <= 0.0:
		_send_t = 1.0 / SEND_HZ
		_send_hero()
	if phase != "play":
		return
	run_t += dt
	if pvp and _arena:
		pv.tick(dt)
	if host and _arena:
		_host_tick(dt)

func _send_hero() -> void:
	var P: Dictionary = W.P
	var ch = W.player_ch
	var o := {"t": "p", "x": snappedf(P.x, 0.01), "z": snappedf(P.z, 0.01), "f": snappedf(P.face, 0.01),
		"mv": snappedf(ch.mv, 0.01), "rl": snappedf(ch.roll, 0.01), "lf": snappedf(ch.lift, 0.01), "a": _act(ch.act),
		"hp": int(ceil(float(G.S.hp))), "mh": int(G.S.mhp), "dd": P.dead}
	send(o)

func _host_tick(dt: float) -> void:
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
	if live and _alive() == 0 and W.coming.is_empty():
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

func _alive() -> int:
	var n := 0
	for e in W.EN:
		if not e.dead:
			n += 1
	return n

func _all_down() -> bool:
	if not W.P.dead:
		return false
	for g in ghosts():
		if not g.dead:
			return false
	return true

func _finish(win: bool) -> void:
	why = "十二波尽数击退！" if win else "同道尽数倒下"
	send({"t": "over", "n": wave, "win": win, "rt": run_t})
	_over_local(win)

## Each enemy goes after the nearest standing hero, and keeps to one it is close to.
func _retarget() -> void:
	var heroes := [[my_id, W.P]]
	for id in peers:
		var g = ghost(id)
		if g != null:
			heroes.append([id, g])
	for e in W.EN:
		if e.dead or e.get("remote", false):
			continue
		var best := my_id
		var bd := INF
		for h in heroes:
			var a: Dictionary = h[1]
			if a.dead:
				continue
			var d := hyp(a.x - e.x, a.z - e.z)
			if int(h[0]) == int(e.get("tg", -1)):
				d -= 2.5
			if d < bd:
				bd = d
				best = int(h[0])
		e.tg = best

func _snapshot() -> void:
	var es := []
	for e in W.EN:
		if e.dead or int(e.get("nid", 0)) == 0:
			continue
		es.append([e.nid, snappedf(e.x, 0.01), snappedf(e.z, 0.01), snappedf(e.face, 0.01), e.hp, snappedf(e.sg, 0.1),
			snappedf(e.daze, 0.05), 1 if e.st == "wind" else 0, int(e.get("tg", my_id))])
	send({"t": "s", "es": es})

func _rx_snap(o: Dictionary) -> void:
	for r in o.get("es", []):
		var e = ents.get(int(r[0]))
		if e == null or e.dead:
			continue
		e.nx = float(r[1])
		e.nz = float(r[2])
		e.nface = float(r[3])
		e.hp = maxi(1, int(r[4]))
		e.sg = float(r[5])
		var dz := float(r[6])
		if dz > 0.0 and e.daze <= 0.0:
			W.daze(e)
		if dz > 0.0 or e.daze > 0.6:
			e.daze = dz
		if int(r[7]) == 0 and e.st == "wind" and e.tw - e.t > 0.12:
			e.st = "chase"              # the host's copy was stopped before it struck
			e.a = null
			W.clear_tele(e)
		e.tg = int(r[8])

# ---------------------------------------------------------------- waves (the host)
func _next_wave() -> void:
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
		var row: Dictionary = D.ED[k]
		var isb := G.truthy(row.get("boss", 0))
		var o := {"hp_mul": hp_mul * ((1.0 + 0.75 * (n - 1)) / (1.0 + 0.6 * (n - 1)) if isb else 1.0), "dmg_mul": dmg_mul, "pages": 0.0}
		o["elite"] = not boss and i == 0 and not G.truthy(row.get("scorp", 0)) and (wave >= 8 or (wave >= 4 and randf() < 0.5) or (n >= 3 and wave >= 2))
		var an := away + (float(i) / ks.size() - 0.5) * 2.2
		var dist := 10.0 if isb else randf_range(8.0, 12.0)
		var at := _foe_spot(centre, an, dist)
		if i == 0:
			W.spawn_enemy(k, at.x, at.z, o)
		else:
			W.come(k, at.x, at.z, o)
	send({"t": "wave", "n": wave})
	_announce_wave()

## Where a foe comes in: that far from the middle of the heroes and that way, or as near
## to it as there is open ground one of them can see. Never in a house or behind it.
func _foe_spot(centre: Vector2, an: float, dist: float) -> Dictionary:
	var heroes: Array = ([W.P] + ghosts()).filter(func(a): return not a.dead)
	for i in 72:                # all the way round, then twice more, each time nearer
		var k := i % 24
		var turn := (0.26 * ((k + 1) / 2)) * (1.0 if k % 2 == 1 else -1.0)
		var r: float = dist * [1.0, 0.7, 0.4][i / 24]
		var x := centre.x + sin(an + turn) * r
		var z := centre.y + cos(an + turn) * r
		if Vector2(x, z).length() > W.AR - 0.8 or W.ways.solid_at(x, z, 0.8):
			continue
		for h in heroes:
			if W.ways.open_line(x, z, h.x, h.z):
				return {"x": x, "z": z}
	var p: Vector2 = W.ways.open_spot(centre.x + sin(an) * dist, centre.y + cos(an) * dist)
	return {"x": p.x, "z": p.y}

func _mob() -> String:
	if wave <= 2:
		return T1.pick_random()
	if wave <= 5:
		return (T1 + T2).pick_random()
	return T3.pick_random() if randf() < 0.3 else (T1 + T2).pick_random()

## The middle of where the standing heroes are.
func _crowd() -> Vector2:
	var c := Vector2.ZERO
	var n := 0
	for a in [W.P] + ghosts():
		if not a.dead:
			c += Vector2(a.x, a.z)
			n += 1
	if n > 0:
		return c / n
	var s: Array = D.AREAS[map].start
	return Vector2(float(s[0]), float(s[1]))

func _supply() -> void:
	G.S.pot = mini(SALVE_MAX, int(G.S.pot) + SALVES)
	if W:
		W.toast("补给：金创药 +%d，身上 %d 瓶" % [SALVES, int(G.S.pot)], 4)

func _announce_wave() -> void:
	if choosing_sect:
		pick_sect(sects()[0])   # no sect chosen in time: the first
	if not offer.is_empty():
		pick(0)                 # no choice made in time: take the first
	_supply()
	var boss := wave % 3 == 0
	if G.U:
		G.U.banner("第 %d 波" % wave, "强敌来袭" if boss else "共 %d 波" % WAVES)
	if W:
		W.sfx("warn")
	changed.emit()

## A wave is beaten: the fallen stand back up with half their health.
func _cleared() -> void:
	if W and W.P.dead:
		_revive_me()
	if wave < WAVES:
		_reward()           # the reward cards carry the wave's title
	changed.emit()

# ---------------------------------------------------------------- the sect, at the start
## Sects a hero can start in (each has a first art).
static func sects() -> Array:
	return D.SECT_ART.keys().filter(func(sec): return D.SK.has(D.SECT_ART[sec][0]))

## The hero joins a sect and brings its first art into the fight.
func pick_sect(sec: String) -> void:
	if not choosing_sect or not sec in sects():
		return
	choosing_sect = false
	sect = sec
	if pvp:
		pv.picked(sec)
	else:
		G.learn(str(D.SECT_ART[sec][0]))
	G.sect_arm(sec)                 # 神箭山庄 comes with the bow in hand
	# The fight's hero wears that sect's body and robe (this state is never saved).
	G.S.origin = sec
	if W:
		W.rebuild_player()
	_send_me(-1)
	offered.emit()
	changed.emit()

# ---------------------------------------------------------------- rewards between waves
## Each wave beaten: a level for this hero, and a choice of rewards.
func _reward() -> void:
	var st := G.S
	st.lv = int(st.lv) + 1
	st.bhp = int(st.bhp) + 15
	st.atk = int(st.atk) + 2
	G.recalc()
	st.hp = mini(int(st.mhp), int(st.hp) + 15)
	A.sfx("lvl")
	_rose = true                    # shown when the reward is chosen and the field is seen again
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
	var new_arts: Array = D.SK.keys().filter(func(k): return k != "dash" and not G.has(k) and not D.SK[k].get("pv", false))
	# Half the time the new art is the next one the hero's own sect teaches.
	var own: Array = []
	if I and I.sect != "":
		own = (D.SECT_ART[I.sect] as Array).filter(func(k): return D.SK.has(k) and not G.has(k))
	if not own.is_empty() and rng.randf() < 0.5:
		out.append({"kind": "art", "id": own[0]})
	elif not new_arts.is_empty():
		var at_hand: Array = new_arts.filter(func(k): return Arts.fits(k))      # of use with the weapon in hand
		if not at_hand.is_empty():
			new_arts = at_hand
		out.append({"kind": "art", "id": new_arts[rng.randi() % new_arts.size()]})
	var ups: Array = (G.S.known as Array).filter(func(k): return D.SK.has(k) and G.slv(k) < 10)
	if G.slv(G.wc_cur()) < 10:
		ups.append(G.wc_cur())
	if not ups.is_empty():
		out.append({"kind": "up", "id": ups[rng.randi() % ups.size()]})
	return out

## How good a piece of gear is, 1 to 4 (its rarity, or judged from its numbers).
static func gear_tier(it: Dictionary) -> int:
	if it.has("r"):
		return int(it.r)
	var p := float(it.get("atk", 0)) + float(it.get("def", 0)) * 1.4 + float(it.get("hp", 0)) / 5.0 + float(it.get("qi", 0)) / 6.0 + float(it.get("crit", 0)) * 100.0
	return clampi(ceili(p / 6.0), 1, 4)

static func _gear_pick(slots: Array, tier: int, rng: RandomNumberGenerator) -> String:
	var starter: Array = G.fresh().inv
	var best := []
	var near := []
	for id in D.EQ:
		var it: Dictionary = D.EQ[id]
		if not (str(it.s) in slots) or id in starter or it.has("start") or id in G.S.inv:
			continue
		if it.s == "wep" and I and I.sect != "" and not _for_sect(id):
			continue
		var r := gear_tier(it)
		if r == tier:
			best.append(id)
		elif r < tier and r >= tier - 1:
			near.append(id)
	var pool := best if not best.is_empty() else near
	if pool.is_empty():
		# the 2D game has fewer pieces: take the closest one still to find, a little above
		for id in D.EQ:
			var it: Dictionary = D.EQ[id]
			if str(it.s) in slots and not (id in starter) and not it.has("start") and (it.s != "wep" or not I or I.sect == "" or _for_sect(id)) and not (id in G.S.inv) and gear_tier(it) <= tier + 1:
				pool.append(id)
	return str(pool[rng.randi() % pool.size()]) if not pool.is_empty() else ""

## Is this weapon one that the sect's own arts can be used with?
static func _for_sect(id: String) -> bool:
	var wc := G.wc_of(id)
	var arts: Array = (D.SECT_ART[I.sect] as Array).filter(func(k): return not Arts.wield(k).is_empty())
	return wc == Arts.SECT_WC.get(I.sect, "sword") if arts.is_empty() else arts.any(func(k): return wc in Arts.wield(k))

## The player chose reward i.
func pick(i: int) -> void:
	if i < 0 or i >= offer.size():
		return
	var o: Dictionary = offer[i]
	offer.clear()
	offered.emit()
	var id := str(o.id)
	match str(o.kind):
		"gear":
			if not (id in G.S.inv):
				G.S.inv.append(id)
			G.equip(id)
			G.toast("换上「%s」" % str(D.EQ[id].n))
			if _arena:
				_send_me(-1)
		"art":
			G.learn(id)
		"up":
			if not G.S.sl.has(id):
				G.S.sl[id] = {"lv": 1, "xp": 0}
			var sl: Dictionary = G.S.sl[id]
			sl.lv = mini(10, int(sl.lv) + 2)
			sl.xp = 0
			G.toast("%s 第%s重" % [G.sk_name(id), D.CN[int(sl.lv)]])
			if G.U:
				G.U.build_skills()
	A.sfx("lvl")

## How a reward reads: [name, what it gives].
static func describe(o: Dictionary) -> Array:
	var id := str(o.id)
	match str(o.kind):
		"gear":
			var it: Dictionary = D.EQ[id]
			var slot: String = {"wep": "兵器", "body": "衣甲", "head": "头饰", "acc": "佩饰"}[str(it.s)]
			return [str(it.n), slot + " · " + G.stat_txt(it)]
		"art":
			return [str(D.SK[id].n), "新武学 · " + G.sk_cat(id)]
		_:
			var lv := G.slv(id)
			var to := mini(10, lv + 2)
			return [G.sk_name(id), "武学精进 · 第%s重 → 第%s重" % [D.CN[lv], D.CN[to]]]

func _revive_me() -> void:
	G.S.hp = maxi(1, int(round(float(G.S.mhp) * 0.5)))
	W.P.dead = false
	W.P.dt = 0.0
	W.P.inv = 1.5
	W.player_ch.dead = 0.0
	W.burst(W.P.x, 1, W.P.z, 24, 0x9affb0, 5, {"life": 0.6, "gr": 2})
	W.shock(W.P.x, W.P.z, 2.4, 0x9affb0, 0.5)

# ---------------------------------------------------------------- enemies over the wire
## combat.gd: the host made an enemy. Clients make a copy with the same number.
func spawned(e: Dictionary) -> void:
	if not on:
		return
	if pvp and pv.mute:
		return
	if pvp and e.has("uk"):
		pv.spawned(e)
	if int(e.get("nid", 0)) == 0:
		if not host:
			return
		e.nid = _next_e
		_next_e += 1
		e.tg = -1 if pvp else my_id
		var o := {"t": "sp", "e": e.nid, "k": e.k, "x": snappedf(e.x, 0.01), "z": snappedf(e.z, 0.01), "f": snappedf(e.face, 0.01),
			"el": e.elite, "trt": e.trait, "mh": e.mhp, "sgm": e.sgm, "dm": snappedf(e.dmm, 0.001)}
		if pvp and e.has("uk"):
			pv.sp_extra(e, o)
		send(o)
	ents[e.nid] = e
	if G.truthy(e.d.get("boss", 0)) and G.U:
		G.U.boss_bar(e)

func _rx_spawn(o: Dictionary) -> void:
	var so := {"elite": bool(o.get("el", false)), "trait": str(o.get("trt", "")), "nid": int(o["e"]),
		"hp_mul": 1.0, "dmg_mul": float(o.get("dm", 1.0))}
	if pvp and o.has("uk"):
		so.merge(pv.sp_opts(o))
	var e: Dictionary = W.spawn_enemy(str(o["k"]), float(o["x"]), float(o["z"]), so)
	e.mhp = int(o["mh"])
	e.hp = e.mhp
	e.sgm = float(o.get("sgm", e.sgm))
	e.face = float(o.get("f", e.face))
	e.nx = e.x
	e.nz = e.z
	e.nface = e.face

## combat.gd: the host's enemy winds up a blow. Every copy winds up the same one.
func wound(e: Dictionary, a: Dictionary, want: float) -> void:
	if not (on and host) or rx or e.get("remote", false) or int(e.get("nid", 0)) == 0:
		return
	var ai: int = e.d.atks.find(a)
	var o := {"t": "wd", "e": e.nid, "f": snappedf(want, 0.01), "x": snappedf(e.x, 0.01), "z": snappedf(e.z, 0.01),
		"tx": snappedf(e.tx, 0.01), "tz": snappedf(e.tz, 0.01), "tg": int(e.get("tg", my_id))}
	if ai < 0:
		ai = int(a.get("ai", -1))
		if a.has("ch"):
			o["ch"] = int(a["ch"])
		o["at"] = a                 # a blow that follows on another is in nobody's list: send it whole
	o["ai"] = ai
	if e.extra:
		o["ex"] = e.extra
	send(o)

func _rx_wind(e: Dictionary, o: Dictionary) -> void:
	var atks: Array = e.d.atks
	var ai := int(o.get("ai", -1))
	var a: Dictionary
	if o.get("at") is Dictionary and (o["at"] as Dictionary).has_all(["ty", "w", "rec"]):
		a = o["at"]
	elif ai >= 0 and ai < atks.size():
		a = atks[ai]
	else:
		return
	e.tg = int(o.get("tg", -1))
	e.stun = 0.0
	e.dash = null
	if hyp(float(o["x"]) - e.x, float(o["z"]) - e.z) > 1.5:
		e.x = float(o["x"])
		e.z = float(o["z"])
	var ex = null
	if o.has("ex"):
		ex = []
		for p in o["ex"]:
			ex.append([float(p[0]), float(p[1])])
	rx = true
	W.begin_wind(e, a, float(o["f"]), float(o["tx"]), float(o["tz"]), ex, o.has("ch"))
	rx = false

## combat.gd: this hero landed a blow. Everyone else shows it; the host counts it.
func struck(e: Dictionary, n: int, kb: float, nx: float, nz: float, heavy: bool, pb: float, sk: String, crit: bool, exe: bool) -> void:
	if not on or rx or int(e.get("nid", 0)) == 0:
		return
	if pvp:
		if e.get("uk", "") == "hero":
			pv.struck_hero(e, n, heavy, sk)
			return
		pv.dealt(e, n)
	e.last_by = my_id
	e.last_sk = sk
	send({"t": "hit", "e": e.nid, "n": n, "kb": snappedf(kb, 0.01), "dx": snappedf(nx, 0.01), "dz": snappedf(nz, 0.01), "hv": heavy,
		"pb": snappedf(pb, 0.01), "sk": sk, "cr": crit, "ex": exe})

func _rx_hit(e: Dictionary, from: int, o: Dictionary) -> void:
	if e.dead:
		return
	e.last_by = from
	e.last_sk = str(o.get("sk", ""))
	rx = true
	W.hit_e(e, float(o["n"]), float(o["kb"]), float(o["dx"]), float(o["dz"]), bool(o.get("hv", false)),
		{"exact": true, "net": true, "sk": str(o.get("sk", "")), "exe": bool(o.get("ex", false)), "cr": bool(o.get("cr", false)), "pb": float(o.get("pb", 1.0))})
	rx = false

## combat.gd: an enemy falls in the host's game.
func fell(e: Dictionary) -> void:
	if on and host and not e.get("remote", false) and int(e.get("nid", 0)) != 0:
		send({"t": "die", "e": e.nid, "by": int(e.get("last_by", -1)), "sk": str(e.get("last_sk", ""))})
		if pvp:
			pv.on_die(e, int(e.get("last_by", -1)))
		ents.erase(e.nid)

## combat.gd: a status taken hold on this side.
func afflicted(e: Dictionary, k: String, sec: float, dps: float, bd = null) -> void:
	if not on or rx or depth > 0 or int(e.get("nid", 0)) == 0 or e.dead:
		return
	var o := {"t": "af", "e": e.nid, "k": k, "s": snappedf(sec, 0.01), "d": snappedf(dps, 0.01)}
	if bd != null:
		o["bd"] = bd
	send(o)

## combat.gd: this hero turned an enemy's blow (拼招).
func clashed(e: Dictionary, dx: float, dz: float) -> void:
	if on and not rx and int(e.get("nid", 0)) != 0:
		send({"t": "cl", "e": e.nid, "dx": snappedf(dx, 0.01), "dz": snappedf(dz, 0.01)})

func held(e: Dictionary, sec: float) -> void:
	if on and int(e.get("nid", 0)) != 0:
		send({"t": "hold", "e": e.nid, "s": sec})

func exe_done(e: Dictionary) -> void:
	if on and int(e.get("nid", 0)) != 0:
		send({"t": "exd", "e": e.nid})

func staged(e: Dictionary) -> void:
	if on and host and not rx and not e.get("remote", false) and int(e.get("nid", 0)) != 0:
		send({"t": "stg", "e": e.nid})

# ---------------------------------------------------------------- the other heroes' moves
func swung(r: float, ang: float, heavy: bool) -> void:
	if on:
		send({"t": "sw", "r": snappedf(r, 0.01), "ang": snappedf(ang, 0.01), "hv": heavy})

func cast(k: String, L: int) -> void:
	if on:
		send({"t": "cast", "k": k, "L": L})

## Arrows off this hero's bow, and 箭雨 coming down: the others see them. Who is hurt is
## still counted by the archer's own game, like every blow.
func shot(faces: Array, reach: float, pierce: bool) -> void:
	if on:
		send({"t": "ar", "f": faces.map(func(a): return snappedf(float(a), 0.01)), "r": snappedf(reach, 0.1), "pc": pierce})

func rain(x: float, z: float, r: float) -> void:
	if on:
		send({"t": "rn", "x": snappedf(x, 0.01), "z": snappedf(z, 0.01), "r": snappedf(r, 0.1)})

func _rx_arrows(from: int, o: Dictionary) -> void:
	var g = ghost(from)
	if g == null or W == null or not on or not o.get("f") is Array:
		return
	var reach := clampf(float(o.get("r", 14.0)), 1.0, 40.0)
	var pierce := bool(o.get("pc", false))
	var tm := pv.team_of(from) if pvp else -9
	var col: int = D.WC.bow.col
	for fv in (o["f"] as Array).slice(0, 3):
		var f := float(fv)
		var dx := sin(f)
		var dz := cos(f)
		var ln := reach
		for i in range(1, int(reach) + 1):       # a wall stops it
			if W.blocked(g.x, g.z, g.x + dx * i, g.z + dz * i):
				ln = float(i)
				break
		if not pierce:
			# and so does the first one standing in its way
			var marks: Array = W.EN.filter(func(e): return not e.dead and (not pvp or int(e.get("tm", -1)) != tm))
			if pvp and pv.team != tm and not W.P.dead:
				marks.append(W.P)
			for e in marks:
				var ex: float = float(e.x) - float(g.x)
				var ez: float = float(e.z) - float(g.z)
				var along := ex * dx + ez * dz
				if along > 0.0 and along < ln and absf(ex * dz - ez * dx) < 0.55 + float(e.get("rad", 0.4)):
					ln = along
		W.PROJ.append({"x": g.x + dx * 0.9, "z": g.z + dz * 0.9, "dx": dx, "dz": dz, "sp": W.ARROW_SP, "l": maxf(0.02, (ln - 0.9) / W.ARROW_SP),
			"r": 0.0, "own": "v", "col": col, "colc": D.col(col), "y": 1.2, "hit": {}, "vis": {"t": "shaft", "big": pierce}})
	if hyp(W.P.x - g.x, W.P.z - g.z) < 14.0:
		W.sfx("bow_heavy" if pierce else "bow")

func _rx_rain(from: int, o: Dictionary) -> void:
	if ghost(from) == null or W == null or not on:
		return
	var x := float(o.get("x", 0.0))
	var z := float(o.get("z", 0.0))
	var r := clampf(float(o.get("r", 3.4)), 1.0, 6.0)
	var col: Color = D.col(D.SKCOL.get("jianyu", 0xe8f0a0))
	W.fx_lo.add({"k": "haz", "x": x, "z": z, "r": r, "col": col, "l": 0.3 + 6 * 0.25})
	for i in 6:
		W.later(0.3 + i * 0.25, func():
			for j in 10:
				var a := randf() * TAU
				var rr := (r - 0.1) * sqrt(randf())
				W.fx_hi.add({"k": "afall", "x": x + cos(a) * rr, "z": z + sin(a) * rr, "col": col, "l": 0.7, "dl": randf() * 0.14, "lean": 0.05 + randf() * 0.15}))

## A healing or guarding art was cast at (x, z): every ally that near gets it too.
func aid(k: String, L: int, pw: float, x: float, z: float, col: int) -> void:
	if not on or phase != "play":
		return
	send({"t": "aid", "k": k, "L": L, "pw": snappedf(pw, 0.01), "x": snappedf(x, 0.01), "z": snappedf(z, 0.01)})
	for g in ghosts():
		if W and Vector2(g.x - x, g.z - z).length() <= AID_R:
			W.burst(g.x, 1.0, g.z, 18, col, 4, {"life": 0.7, "gr": 2, "up": 2})

func _rx_aid(from: int, o: Dictionary) -> void:
	if W == null or W.P.dead or (pvp and pv.team_of(from) != pv.team):
		return
	if Vector2(float(W.P.x) - float(o["x"]), float(W.P.z) - float(o["z"])).length() > AID_R:
		return
	W.aided(str(o["k"]), int(o["L"]), float(o.get("pw", 1.0)), str(peers.get(from, {}).get("name", "")))

func _rx_swing(from: int, o: Dictionary) -> void:
	var g = ghost(from)
	if g == null or W == null or not on:
		return
	W.slash(g.x, g.z, g.face, 0.6, float(o["r"]) + 0.6, float(o["ang"]) + 0.3, 0xcfe8ff, 1.1, 0.18, 0)
	if hyp(W.P.x - g.x, W.P.z - g.z) < 12.0:
		W.sfx("swing")

func _rx_cast(from: int, o: Dictionary) -> void:
	var g = ghost(from)
	if g == null or W == null or not on:
		return
	var k := str(o.get("k", ""))
	var col = D.SKCOL.get(k, 0xffffff)
	var L := int(o.get("L", 1))
	W.shock(g.x, g.z, 2.2 + L * 0.2, col, 0.45)
	W.burst(g.x, 1.0, g.z, 14 + L * 2, col, 5, {"life": 0.6, "gr": 2, "up": 2})
	if D.SK.has(k):
		W.num(g.x, 2.8, g.z, str(D.SK[k].n), "t")
