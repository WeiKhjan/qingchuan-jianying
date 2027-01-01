class_name PvpStruct
extends Enemy
## 门派争锋: a 箭楼 or a 大殿. It stands still, cannot be thrown or held, and a tower
## looses bolts at whoever of the other side comes in reach (pvp.gd says at whom).

var _mesh: Node3D
var _solid: StaticBody3D
var _ring: MeshInstance3D
var _hit_t := 0.0

func _ready() -> void:
	team = "foe"
	collision_layer = 0
	collision_mask = 0
	var hall := kind == "pvbase"
	sc = 3.0 if hall else 2.3
	hit_radius = 2.6 if hall else 1.3
	body = Node3D.new()
	add_child(body)
	var col: Color = Pvp.TCOL[tm]
	var flag := "flag_blue" if tm == 0 else "flag_red"
	var b := Kit.Batch.new()
	if hall:
		b.box("stone_blocks", Vector3(0, 0.3, 0), Vector3(5.6, 0.6, 4.6))
		b.box("plaster", Vector3(0, 2.0, 0), Vector3(4.6, 2.8, 3.6))
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				b.cyl("lacquer", Vector3(sx * 2.45, 0.6, sz * 1.95), 0.18, 2.9, 8)
		b.box("roof", Vector3(0, 3.6, 0), Vector3(6.2, 0.35, 5.0))
		b.box("roof", Vector3(0, 4.0, 0), Vector3(4.6, 0.5, 3.4))
		b.box(flag, Vector3(0, 4.5, 0), Vector3(3.0, 0.5, 1.8))
		b.box(flag, Vector3(0, 2.2, 1.85), Vector3(1.4, 2.0, 0.08))
	else:
		b.cyl("stone_blocks", Vector3(0, 0, 0), 1.25, 0.9, 10)
		b.box("wood_old", Vector3(0, 2.3, 0), Vector3(1.5, 2.8, 1.5))
		b.box("stone", Vector3(0, 3.8, 0), Vector3(2.0, 0.25, 2.0))
		b.box(flag, Vector3(0, 4.3, 0), Vector3(1.7, 0.75, 1.7))
		b.box("roof", Vector3(0, 4.8, 0), Vector3(2.4, 0.25, 2.4))
		b.cyl("wood_old", Vector3(0, 4.9, 0), 0.05, 1.3, 6)
		b.box(flag, Vector3(0.36, 5.9, 0), Vector3(0.7, 0.42, 0.04))
	_mesh = b.instance(body, "Struct")
	_solid = StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 2.6 if hall else 1.2
	sh.height = 4.0
	cs.shape = sh
	cs.position.y = 2.0
	_solid.add_child(cs)
	_solid.collision_layer = Game.L_WORLD
	add_child(_solid)
	# the reach of its bolts, drawn on the ground
	_ring = MeshInstance3D.new()
	var tr := TorusMesh.new()
	var R := Pvp.TOWER_R if not hall else 6.5
	tr.inner_radius = R - 0.07
	tr.outer_radius = R + 0.07
	tr.rings = 48
	tr.ring_segments = 4
	_ring.mesh = tr
	_ring.material_override = Fx.glow(col, 0.3, false)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.position.y = 0.06
	_ring.scale.y = 0.1
	add_child(_ring)
	var y := (5.6 if hall else 6.6)
	bar_bg = _bar_sprite(Enemy.bar_tex("bed", Color(0.62, 0.52, 0.4)), y, 0)
	bar_bg.offset = Vector2(-(BAR_W + 6) * 0.5, -(BAR_H + 6) * 0.5)
	bar_bg.region_enabled = false
	bar_lag = _bar_sprite(Enemy.bar_tex("lag", Color(1.0, 0.9, 0.72)), y, 1)
	bar_fg = _bar_sprite(Enemy.bar_tex("pv%d" % tm, col), y, 2)
	for s in [bar_bg, bar_lag, bar_fg]:
		s.pixel_size = BAR_PX * 2.4
		s.no_depth_test = true

func _process(_dt: float) -> void:
	pass

func _physics_process(dt: float) -> void:
	var W = Game.world
	if W == null or W.frozen() or not Coop.pvp:
		return
	var pvp: Pvp = Coop.I.pv
	if dead:
		dt_dead += dt
		if dt_dead < 1.6:
			body.position.y -= dt * 2.6
			body.rotation.z = minf(0.12, dt_dead * 0.1)
		return
	stun = 0.0
	dazed = 0.0
	sg = 0.0
	kvel = Vector3.ZERO
	iv = 1.0 if pvp.guarded(self) else 0.0
	_ring.visible = iv <= 0.0
	var hf := clampf(float(hp) / max_hp, 0.0, 1.0)
	_lag = hf if _lag < hf else maxf(hf, _lag - dt * 0.45)
	bar_fg.region_rect = Rect2(0, 0, BAR_W * hf, BAR_H)
	bar_lag.region_rect = Rect2(0, 0, BAR_W * _lag, BAR_H)
	bar_fg.modulate.a = 0.45 if iv > 0.0 else 1.0
	if _hit_t > 0.0:
		_hit_t -= dt
		body.position.x = randf_range(-0.04, 0.04) if _hit_t > 0.0 else 0.0
	if Coop.host and not pvp.over:
		pvp.tower(self, dt)

var _told := 0.0

func hit(dmg: float, _kb: float, _dir: Vector3, _heavy: bool, _pb := 1.0, o := {}) -> int:
	if not dead and not ally and Coop.pvp and not o.get("net", false) and Coop.I.pv.guarded(self) and Game.world.now > _told:
		_told = Game.world.now + 1.2           # say why nothing happens
		Fx.number(Game.world, global_position + Vector3(0, 3.4, 0), Lang.t("受护"), Color(0.85, 0.9, 1.0), 72)
		Game.say("先攻破外面的箭楼")
	if dead or not Coop.pvp or Coop.I.pv.guarded(self) or (ally and not o.get("net", false)):
		return 0
	if not o.get("net", false):
		dmg *= Coop.I.pv.siege_k(self)      # this hero's own blow (one from another game comes already weighed)
	var n := maxi(1, int(round(dmg)))
	hp -= n
	struck_show()
	return n

func struck_show() -> void:
	_hit_t = 0.12

func bleeds() -> bool:
	return false

func afflict(_k: String, _sec: float, _dps := 0.0) -> void:
	pass

func poison(_dps: float, _sec: float, _burst_on_death := false) -> void:
	pass

func daze(_sec: float) -> void:
	pass

func heat() -> void:
	pass

func _interrupt() -> void:
	pass

func die() -> void:
	dead = true
	dt_dead = 0.0
	if _solid:
		_solid.queue_free()
		_solid = null
	_ring.visible = false
	for s in [bar_bg, bar_lag, bar_fg]:
		s.visible = false
	var W = Game.world
	if W:
		Fx.burst(W, global_position + Vector3(0, 2.0, 0), 40, Color(0.8, 0.72, 0.6), 9.0, 0.9)
		Fx.dust(W, global_position, 14, Color(0.72, 0.66, 0.56), 3.0)
		Fx.ring(W, global_position, 6.0, Pvp.TCOL[tm], 0.6)
