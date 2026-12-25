class_name Status
## 属性异常: what the hero's arts (and some heavy weapon blows) do to a foe
## besides the damage. The state itself lives on each Enemy (Enemy.fx).
##
## Mixing them is where the fun is:
##   寒霜 three times over          -> 冰冻
##   a heavy blow on a frozen foe   -> 碎冰 (much more damage)
##   fire on a frozen or chilled foe -> 冰火 (a burst of steam that hurts)
##   fire on a poisoned foe         -> 毒爆 (poison bursts onto everyone near)
##   破甲                           -> every blow lands harder

## kind -> [name shown over the foe, colour]
const KINDS := {
	"freeze": ["冰冻", Color(0.55, 0.9, 1.0)],
	"seal": ["点穴", Color(1.0, 0.78, 0.3)],
	"stun": ["眩晕", Color(1.0, 0.9, 0.35)],
	"burn": ["灼烧", Color(1.0, 0.55, 0.18)],
	"poison": ["中毒", Color(0.55, 1.0, 0.3)],
	"bleed": ["流血", Color(1.0, 0.3, 0.3)],
	"chill": ["寒霜", Color(0.66, 0.88, 1.0)],
	"break": ["破甲", Color(0.95, 0.72, 0.55)],
}
## Statuses that stop a foe from acting. Bosses feel them for less time,
## then shake off the next one for a few seconds.
const CONTROL := ["freeze", "seal", "stun"]

## art or weapon -> [kind, seconds, damage per second (× attack), chance per hit]
const ARTS := {
	"arc": ["chill", 4.0, 0.0, 1.0],
	"juanchao": ["chill", 4.0, 0.0, 0.5],
	"palm": ["stun", 1.4, 0.0, 1.0],
	"bell": ["stun", 0.9, 0.0, 1.0],
	"xuan": ["stun", 0.8, 0.0, 0.6],
	"zhi": ["seal", 1.6, 0.0, 1.0],
	"fly": ["seal", 1.2, 0.0, 0.3],
	"tide": ["burn", 4.0, 0.35, 1.0],
	"chunyang": ["burn", 5.0, 0.5, 1.0],
	"claw": ["bleed", 4.0, 0.3, 1.0],
	"star": ["bleed", 3.5, 0.3, 1.0],
	"qingying": ["bleed", 4.0, 0.3, 1.0],
	"liuyun": ["bleed", 3.0, 0.12, 0.5],
	"qianxing": ["bleed", 3.0, 0.15, 0.5],
	"lie": ["break", 6.0, 0.0, 1.0],
	"fuhu": ["break", 6.0, 0.0, 1.0],
	"guajian": ["bleed", 4.0, 0.3, 1.0],
	"luoyan": ["break", 5.0, 0.0, 0.5],
	"pofeng": ["break", 6.0, 0.0, 0.4],
	"xingyu": ["poison", 5.0, 0.3, 1.0],
	"jili": ["bleed", 3.0, 0.2, 1.0],
	"hanfeng": ["chill", 4.0, 0.0, 1.0],
	"duanlang": ["break", 5.0, 0.0, 1.0],
	"hengsao": ["chill", 2.0, 0.0, 1.0],
	"chuanlin": ["break", 4.0, 0.0, 1.0],
	"chuanyun": ["break", 4.0, 0.0, 1.0],
	# weapons, on heavy blows only
	"blade": ["bleed", 3.5, 0.25, 0.35],
	"talon": ["bleed", 3.5, 0.25, 0.35],
	"glaive": ["break", 5.0, 0.0, 0.35],
	"spear": ["break", 5.0, 0.0, 0.35],
	"staff": ["stun", 0.8, 0.0, 0.35],
}
## Arts whose own code applies their status (so the table above leaves them out):
## 太极拳 L10 and 裂石拳 L10 daze, 般若梵音 and 蝎尾钩 daze, 寒月凝霜 freezes,
## 寒星毒掌 and 星砂毒雾 poison.
const OWN := {"fanyin": "stun", "xiegou": "stun", "hanyue": "freeze", "dupalm": "poison", "duwu": "poison", "lianhua": "stun", "binghe": "freeze",
	"xiewei": "poison", "dubao": "stun", "zuibu": "stun", "binglao": "freeze", "jianyu": "chill"}

static var _mats := {}

## Called for every blow the hero lands that the foe survives.
static func from_hit(e: Enemy, sk: String, heavy: bool, sure := false) -> void:
	if not ARTS.has(sk) or e.dead:
		return
	if Game.weapon_classes.has(sk) and not heavy:
		return
	var a: Array = ARTS[sk]
	if randf() > float(a[3]) and not sure:     # an 奥义 always lands its status
		return
	e.afflict(str(a[0]), float(a[1]), Game.attack() * float(a[2]) * Game.sk_mul(sk))

## What each status does, for the arts page.
const TX := {
	"freeze": "冰冻：动弹不得；这时重击可以碎冰，伤害大增。",
	"seal": "点穴：被定在原地，动弹不得。",
	"stun": "眩晕：头昏眼花，一时出不了手。",
	"burn": "灼烧：持续掉血；烧到冰冻的敌人化作冰火，烧到中毒的敌人引发毒爆。",
	"poison": "中毒：持续掉血；再被火烧会毒爆，毒波及四周。",
	"bleed": "流血：持续掉血，最多叠三层，敌人走动时流得更快。",
	"chill": "寒霜：动作变慢，叠满三层就冻住。",
	"break": "破甲：受到的伤害多三成，重甲也更容易打破。",
}

## The status an art (or a weapon's heavy blows) brings: "" when none.
static func kind_of(sk: String) -> String:
	if ARTS.has(sk):
		return str(ARTS[sk][0])
	return str(OWN.get(sk, ""))

static func col(k: String) -> Color:
	return KINDS[k][1]

## The glow laid over a body that suffers `k`.
static func mat(k: String) -> Material:
	if not _mats.has(k):
		var a := {"freeze": 0.42, "seal": 0.2, "burn": 0.22, "chill": 0.18, "poison": 0.16}
		_mats[k] = Fx.glow(col(k), float(a.get(k, 0.2)), true)
	return _mats[k]

# ---------------------------------------------------------------- how each one looks
static var _dot: Texture2D
static var _star_mesh: Mesh

## A five-pointed star, flat, for the stars that circle a stunned head.
static func star_mesh() -> Mesh:
	if _star_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var pts := []
		for i in 10:
			var r := 1.0 if i % 2 == 0 else 0.45
			var a := PI * 0.5 + i * TAU / 10.0
			pts.append(Vector3(cos(a) * r, sin(a) * r, 0.0))
		for i in 10:
			st.add_vertex(Vector3.ZERO)
			st.add_vertex(pts[i])
			st.add_vertex(pts[(i + 1) % 10])
		_star_mesh = st.commit()
	return _star_mesh

## Soft glowing motes that keep coming while the status lasts.
static func _motes(col: Color, amount: int, size: float, life: float, box: Vector3, vel: Vector3, grav: Vector3, add := true) -> CPUParticles3D:
	if _dot == null:
		_dot = load("res://assets/gen/dot.png")
	var p := CPUParticles3D.new()
	p.amount = maxi(2, amount / 2 if Q.is_mobile else amount)
	p.lifetime = life
	p.lifetime_randomness = 0.4
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = box
	p.direction = vel.normalized() if vel.length() > 0.0 else Vector3.UP
	p.spread = 25.0
	p.initial_velocity_min = vel.length() * 0.5
	p.initial_velocity_max = vel.length()
	p.gravity = grav
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var cv := Curve.new()
	cv.add_point(Vector2(0, 0.3))
	cv.add_point(Vector2(0.2, 1.0))
	cv.add_point(Vector2(1, 0.0))
	p.scale_amount_curve = cv
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := Fx.glow(col, 0.95, add)
	if add:
		m.albedo_color = Color(col.r * 1.6, col.g * 1.6, col.b * 1.6, 0.95)
	m.albedo_texture = _dot
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = m
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = true
	return p

static func _mesh(mesh: Mesh, mat: Material, at := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at
	return mi

## The thing that shows `k` on a foe of height `h` (metres) and girth `w`.
## Returns null for statuses shown by the glow and the name alone.
static func visual(k: String, h: float, w: float) -> Node3D:
	var n := Node3D.new()
	n.name = "Status_" + k
	match k:
		"freeze":
			# A block of ice with the body inside, shards at its foot, frost on the ground.
			var im := StandardMaterial3D.new()
			im.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			im.albedo_color = Color(0.72, 0.92, 1.0, 0.34)
			im.emission_enabled = true
			im.emission = Color(0.3, 0.6, 0.9)
			im.emission_energy_multiplier = 0.5
			im.roughness = 0.05
			im.metallic_specular = 1.0
			im.rim_enabled = true
			im.rim = 1.0
			im.rim_tint = 0.2
			im.cull_mode = BaseMaterial3D.CULL_DISABLED
			var bm := BoxMesh.new()
			bm.size = Vector3(w * 2.0, h * 1.06, w * 2.0)
			var block := _mesh(bm, im, Vector3(0, h * 0.53, 0))
			block.rotation = Vector3(0.04, randf() * TAU, -0.03)
			n.add_child(block)
			for i in 6:
				var sm := PrismMesh.new()
				var s := randf_range(0.18, 0.34) * maxf(h / 2.0, 0.6)
				sm.size = Vector3(s * 0.6, s * 1.6, s * 0.6)
				var a := i * TAU / 6.0 + randf() * 0.5
				var sh := _mesh(sm, im, Vector3(cos(a) * w * 1.15, s * 0.6, sin(a) * w * 1.15))
				sh.rotation = Vector3(randf_range(-0.5, 0.5), randf() * TAU, randf_range(-0.5, 0.5))
				n.add_child(sh)
			var fm := Fx.glow(Color(0.8, 0.95, 1.0), 0.35, true)
			var disc := CylinderMesh.new()
			disc.top_radius = w * 2.4
			disc.bottom_radius = w * 2.4
			disc.height = 0.02
			n.add_child(_mesh(disc, fm, Vector3(0, 0.03, 0)))
			n.add_child(_motes(Color(0.85, 0.97, 1.0), 8, 0.08, 1.2, Vector3(w, h * 0.5, w), Vector3(0, 0.3, 0), Vector3(0, -0.4, 0)))
			n.get_child(n.get_child_count() - 1).position.y = h * 0.5
		"stun":
			# Stars circling the head, each one turning as it goes.
			var ring := Node3D.new()
			ring.name = "Spin"
			ring.position.y = h * 0.98
			ring.set_meta("spin", 6.0)
			ring.rotation.x = 0.18
			n.add_child(ring)
			var sm := Fx.glow(Color(1.0, 0.88, 0.3), 1.0, true)
			sm.albedo_color = Color(1.6, 1.4, 0.45, 1.0)
			for i in 4:
				var a := i * TAU / 4.0
				var s := _mesh(star_mesh(), sm, Vector3(cos(a), 0, sin(a)) * maxf(w * 1.05, 0.32))
				s.scale = Vector3.ONE * (0.12 if i % 2 else 0.16) * maxf(h / 1.9, 0.7)
				s.set_meta("twirl", 9.0)
				ring.add_child(s)
		"seal":
			# Golden rings locked around the body: the pressure points are sealed.
			var gm := Fx.glow(Color(1.0, 0.8, 0.3), 0.85, true)
			for i in 2:
				var tm := TorusMesh.new()
				tm.inner_radius = w * 1.2
				tm.outer_radius = w * 1.3
				tm.rings = 24
				var r := _mesh(tm, gm, Vector3(0, h * (0.42 + i * 0.25), 0))
				r.name = "Spin%d" % i
				r.set_meta("spin", 2.5 if i == 0 else -2.5)
				r.rotation.x = 0.25 if i == 0 else -0.25
				n.add_child(r)
			n.add_child(_motes(Color(1.0, 0.85, 0.4), 6, 0.1, 0.9, Vector3(w, h * 0.4, w), Vector3(0, 0.2, 0), Vector3.ZERO))
			n.get_child(n.get_child_count() - 1).position.y = h * 0.55
		"burn":
			var f := _motes(Color(1.0, 0.5, 0.12), 26, 0.3, 0.7, Vector3(w * 0.8, h * 0.35, w * 0.8), Vector3(0, 1.6, 0), Vector3(0, 1.2, 0))
			f.position.y = h * 0.45
			n.add_child(f)
			var s := _motes(Color(1.0, 0.85, 0.3), 10, 0.08, 0.9, Vector3(w * 0.6, h * 0.3, w * 0.6), Vector3(0, 2.4, 0), Vector3(0, 0.5, 0))
			s.position.y = h * 0.6
			n.add_child(s)
		"poison":
			var b := _motes(Color(0.5, 1.0, 0.25), 12, 0.16, 1.4, Vector3(w * 0.8, h * 0.3, w * 0.8), Vector3(0, 0.6, 0), Vector3(0, 0.5, 0))
			b.position.y = h * 0.5
			n.add_child(b)
			var mist := _motes(Color(0.35, 0.7, 0.15), 8, 0.6, 1.6, Vector3(w, 0.1, w), Vector3(0, 0.2, 0), Vector3.ZERO, false)
			mist.position.y = 0.2
			n.add_child(mist)
		"bleed":
			var dr := _motes(Color(0.75, 0.04, 0.04), 12, 0.09, 0.7, Vector3(w * 0.5, h * 0.2, w * 0.5), Vector3(0, -0.5, 0), Vector3(0, -6.0, 0), false)
			dr.position.y = h * 0.55
			n.add_child(dr)
		"chill":
			var fl := _motes(Color(0.85, 0.95, 1.0), 12, 0.09, 1.3, Vector3(w * 1.1, h * 0.45, w * 1.1), Vector3(0, -0.3, 0), Vector3(0, -0.5, 0))
			fl.position.y = h * 0.55
			n.add_child(fl)
			var fm := Fx.glow(Color(0.75, 0.92, 1.0), 0.3, true)
			var disc := CylinderMesh.new()
			disc.top_radius = w * 1.6
			disc.bottom_radius = w * 1.6
			disc.height = 0.02
			n.add_child(_mesh(disc, fm, Vector3(0, 0.03, 0)))
		"break":
			# Bits of broken armour dropping off.
			var sh := _motes(Color(0.7, 0.62, 0.55), 8, 0.12, 0.8, Vector3(w * 0.6, h * 0.25, w * 0.6), Vector3(0, 0.6, 0), Vector3(0, -5.0, 0), false)
			sh.position.y = h * 0.6
			n.add_child(sh)
		_:
			n.free()
			return null
	return n

## Turns the parts that turn (call every frame).
static func animate(n: Node, dt: float) -> void:
	for c in n.get_children():
		if c.has_meta("spin"):
			c.rotation.y += float(c.get_meta("spin")) * dt
		if c.has_meta("twirl"):
			c.rotation.y += float(c.get_meta("twirl")) * dt
		if c.get_child_count() > 0 and not (c is CPUParticles3D):
			animate(c, dt)
