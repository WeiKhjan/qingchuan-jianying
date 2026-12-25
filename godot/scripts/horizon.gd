extends RefCounted
## Scenery outside the walkable border. A separate seed keeps encounter
## rolls, road clearances and the layout of the playable map unchanged.

static func build(area: GameArea) -> void:
	if area.area_id == "marsh":
		_marsh(area)
		return
	if area.area_id in ["cave","dock","firefly","cliff"]:
		return
	var town := area.area_id == "town"
	var winter := area.area_id == "kunlun"
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("skyline" + area.area_id)
	var distance := 49.0 if town else maxf(48,area.radius + 7.0)
	var border := Kit.Batch.new()
	# Cypress silhouettes break the straight edge where the floor ends.
	var tree := Kit.Batch.new()
	tree.cyl("deadwood",Vector3.ZERO,0.14,4.4,6)
	for i in 4:
		var r := 1.48 - 0.25*i
		_spray(tree, "pine" if not winter else "snow_pine", Vector3.UP * (0.95 + i * 1.03), r, 2.3, i)
	var forest := MultiMesh.new()
	forest.transform_format = MultiMesh.TRANSFORM_3D
	forest.mesh = tree.build()
	forest.instance_count = 140 if Q.is_mobile else 260
	var alpine := area.area_id in ["mountain","huashan","kunlun","valley"]
	for i in forest.instance_count:
		var a := TAU * i / forest.instance_count
		var radius := distance + rng.randf_range(1.0,16.0)
		var width := rng.randf_range(0.84,1.94)
		var height := (0.9 + 0.29*cos(7*a) + 0.24*sin(15*a))*rng.randf_range(0.65,1.7)
		# Overlapping outcrops form a middle slope beyond the play space.
		var rise := 0.5 + 0.32*cos(5*a + 1.0) + 0.18*sin(9*a)
		height *= 0.63 + 0.41*rise
		var p := Vector3(cos(a)*radius,-0.08,sin(a)*radius)
		# Interleave angular positions so the low-detail prefix covers the
		# entire horizon. 97 is coprime to both ring sizes.
		forest.set_instance_transform((i * 97) % forest.instance_count, Transform3D(Basis(Vector3.UP,a).scaled(Vector3(width,height,width)),p))
		if i % 6 == 0:
			var crest := 1.2 + rise * (10.0 if alpine else 3.6)
			# Leave the sightline along the valley road open behind the gold stele.
			if area.area_id == "valley":
				crest *= 1.0 + smoothstep(0.48,0.96,absf(cos(a))) * (0.31+0.46*cos(13*a))
			var shelf := p + Vector3(cos(a),0,sin(a))*5.5
			border.crag("rock_dark", shelf, 8.5, crest, rng, 8, 4, 0.45, 0.23, "snow_pine" if winter else "moss")
			if alpine and i % 12 == 0:
				border.crag("rock",p,4.6,crest*0.54,rng,7,3,0.52)
	var grove := MultiMeshInstance3D.new()
	grove.name = "OuterGrove"
	grove.multimesh = forest
	grove.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	area.add_child(grove)
	if town:
		_pagoda(border, Vector3(-17,0,53),5)
		_pagoda(border, Vector3(37,0,-34),3)
	elif area.area_id in ["temple","mountain","huashan","kunlun"]:
		_pagoda(border,Vector3(0,0,-distance), 7 if area.area_id == "temple" else 4)
	border.instance(area, "DistantLandmarks").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Two broken banks overlap in the mist, with a sparse line of bare trees.
## Use a private stream so this cannot move a spawn or a walkable rock.
static func _marsh(area: GameArea) -> void:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = hash("marsh shoreline")
	var bank := Kit.Batch.new()
	for tier in 2:
		var count := 38 if tier == 0 else 31
		for i in count:
			var a := TAU * (i + tier * 0.45 + rnd.randf_range(-0.14,0.14)) / count
			var outward := Vector3(cos(a),0,sin(a))
			var side := outward.cross(Vector3.UP)
			var p := outward * (area.radius + 22.0 + 16.0*tier + rnd.randf_range(-2.0,2.0))
			var height := 2.4 + 1.2*sin(7*a) + rnd.randf_range(0.4,2.3)
			bank.crag("rock_dark" if tier else "dirt_dark",p-Vector3.UP*0.46,
				9.8 + tier*2.9,height*(1.0 + tier*1.4),rnd,8,3,0.32,0.18)
			if tier or i % 3 == 2:
				continue
			var foot := p - outward*8.0
			var lean := side * rnd.randf_range(-1.6,1.6)
			var fork := foot + lean + Vector3.UP*rnd.randf_range(3.2,6.1)
			bank.rod("deadwood",foot,fork,0.48,0.21,6)
			for sign_: int in [-1,1]:
				var elbow := fork + side*sign_*rnd.randf_range(1.0,2.6) + Vector3.UP*rnd.randf_range(0.7,2.2)
				bank.rod("deadwood",fork,elbow,0.22,0.11,5)
				bank.rod("deadwood",elbow,elbow+lean*0.63+Vector3.UP*1.72,0.12,0.015,4)
				bank.rod("deadwood",elbow,elbow+side*sign_*1.4+outward,0.09,0.016,4)
	bank.instance(area, "MarshBanks").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _pagoda(b: Kit.Batch, base: Vector3, floors: int) -> void:
	b.xf = Transform3D(Basis.IDENTITY,base)
	b.lathe("stone_blocks",Vector3.ZERO,[Vector2(5.4,0),Vector2(4.3,2.4),Vector2(3.8,2.6)],8)
	for level in floors:
		var r := 3.35 - level * 0.265
		var y := 2.55 + 3.18 * level
		b.cyl("plaster",Vector3.UP*y,r,2.74,8)
		b.cyl("wood",Vector3.UP*y,r + 0.24,0.23,8)
		b.cyl("wood",Vector3.UP*(y+2.08),r+0.45,0.22,8)
		b.cyl("lacquer",Vector3.UP*(y+2.3),r+0.77,0.27,8)
		for i in 8:
			var a := TAU*i/8.0
			var direction := Vector3(cos(a),0,sin(a))
			b.cyl("lacquer",direction*r+Vector3.UP*y,0.16,2.65,6)
			var face := Basis(Vector3.UP,-a-PI/8.0)
			b.box("wood",face.x * (r*0.926) + Vector3.UP*(y+1.58),Vector3(0.09,1.32,r*0.45),face)
		b.eaves("roof", Vector3.UP * (y + 2.3), 8, r - 0.45, r + 1.75, 1.2, 0.0, 0.62, 0.0, "", 4, 3, "wood")
	var top := Vector3.UP * (2.55 + floors*3.18)
	b.lathe("roof",top,[Vector2(3.1-floors*0.265,0),Vector2(0.2,2.65)],8)
	b.cyl("bronze",top+Vector3.UP*2.6,0.095,2.2)
	for i in 4:
		b.cyl("gold",top+Vector3.UP*(2.8+i*0.35),0.45-i*0.07,0.11)
	b.xf = Transform3D.IDENTITY

## One skirt of a distant fir: boughs of uneven length that droop at the tips.
static func _spray(b: Kit.Batch, key: String, c: Vector3, r: float, h: float, turn: int) -> void:
	var n := 14
	var crown := c + Vector3.UP * h
	for i in n:
		var pts := []
		for k in 2:
			var j := i + k
			var a := TAU * j / n + turn * 0.7
			var out := r * (1.0 if j % 2 == 0 else 0.62) * (0.86 + 0.14 * sin(j * 5.1 + turn))
			pts.append(c + Vector3(cos(a) * out, -0.28 * r if j % 2 == 0 else 0.1, sin(a) * out))
		var nn: Vector3 = ((pts[0] + pts[1]) * 0.5 - c).normalized() + Vector3.UP * 0.45
		b.quad(key, [pts[0], pts[1], crown, crown], [nn, nn, nn, nn], [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN])
