class_name PvpPuppet
extends Enemy
## 门派争锋: another player's hero of the other side, as something this hero's blows
## and arts can land on. It has no body of its own: it stands where their ghost
## stands (coop_ghost.gd), and what lands on it is sent to their game to judge.

func _ready() -> void:
	team = "foe"
	collision_layer = 0
	collision_mask = 0
	sc = 1.0
	hit_radius = 0.45
	body = Node3D.new()
	add_child(body)

func _ghost() -> CoopGhost:
	return Coop.I.ghost(int(pv.get("pid", -1))) if Coop.I else null

func _process(_dt: float) -> void:
	pass

func _physics_process(_dt: float) -> void:
	var g := _ghost()
	if g == null or not Coop.pvp:
		queue_free()
		return
	global_position = g.global_position
	rotation.y = g.facing
	max_hp = maxi(1, g.max_hp)
	hp = maxi(1, g.hp)
	dead = g.dead or g.hid
	stun = 0.0
	dazed = 0.0
	sg = 0.0
	kvel = Vector3.ZERO
	fx.clear()
	mark = 0

func hit(dmg: float, _kb: float, _dir: Vector3, heavy: bool, _pb := 1.0, o := {}) -> int:
	if dead or not Coop.pvp:
		return 0
	var n := maxi(1, int(round(dmg)))
	Coop.I.pv.struck_hero(int(pv["pid"]), n, heavy, str(o.get("sk", "")))
	var g := _ghost()
	if g:
		g.flinch()
	return n

func struck_show() -> void:
	pass

func afflict(k: String, sec: float, dps := 0.0) -> void:
	if k == "poison":
		pv["psn"] = Game.world.now + sec          # 万蛊噬心 asks whether they are poisoned
	if not dead and Coop.pvp:
		Coop.I.pv.afflict_hero(int(pv["pid"]), k, sec, dps)

func poison(dps: float, sec: float, _burst_on_death := false) -> void:
	pv["psn"] = Game.world.now + sec
	if not dead and Coop.pvp:
		Coop.I.pv.afflict_hero(int(pv["pid"]), "poison", sec, dps)

func daze(_sec: float) -> void:
	pass

func heat() -> void:
	pass

func _interrupt() -> void:
	pass

func die() -> void:
	pass
