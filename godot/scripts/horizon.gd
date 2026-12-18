extends RefCounted
## Scenery outside the walkable border. A separate seed keeps encounter
## rolls, road clearances and the layout of the playable map unchanged.

static func build(area: GameArea) -> void:
	if area.area_id in ["cave","dock","marsh","firefly","cliff"]:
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
		tree.lathe("pine" if not winter else "snow_pine",Vector3.UP * (1.05 + i * 1.03),
			[Vector2(0.05,0.18),Vector2(r,0),Vector2(0.71*r,0.5),Vector2(0.12,2.4)],8)
	var forest := MultiMesh.new()
	forest.transform_format = MultiMesh.TRANSFORM_3D
	forest.mesh = tree.build()
	forest.instance_count = 260 if Q.level > 0 and not Q.is_mobile else 140
	for i in forest.instance_count:
		var a := TAU * i / forest.instance_count
		var radius := distance + rng.randf_range(1.0,16.0)
		var width := rng.randf_range(0.62,1.6)
		var height := (0.9 + 0.29*cos(7*a) + 0.24*sin(15*a))*rng.randf_range(0.65,1.7)
		var p := Vector3(cos(a)*radius,-0.08,sin(a)*radius)
		forest.set_instance_transform(i, Transform3D(Basis(Vector3.UP,a).scaled(Vector3(width,height,width)),p))
		if i % 6 == 0:
			border.lathe("rock_dark", p, [Vector2(4.9,-0.2),Vector2(3.3,1.1*height),Vector2(0.15,1.9*height)],7)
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

static func _pagoda(b: Kit.Batch, base: Vector3, floors: int) -> void:
	b.xf = Transform3D(Basis.IDENTITY,base)
	b.lathe("stone_blocks",Vector3.ZERO,[Vector2(5.4,0),Vector2(4.3,2.4),Vector2(3.8,2.6)],8)
	for level in floors:
		var r := 3.35 - level * 0.265
		var y := 2.55 + 3.18 * level
		b.cyl("plaster",Vector3.UP*y,r,2.74,8)
		b.cyl("wood",Vector3.UP*y,r + 0.24,0.23,8)
		for i in 8:
			var a := TAU*i/8.0
			var direction := Vector3(cos(a),0,sin(a))
			b.cyl("lacquer",direction*r+Vector3.UP*y,0.16,2.65,6)
			var face := Basis(Vector3.UP,-a-PI/8.0)
			b.box("wood",face.x * (r*0.926) + Vector3.UP*(y+1.58),Vector3(0.09,1.32,r*0.45),face)
			for j in 4:
				var edge := []
				var normals := []
				for k in [0,1,2,3]:
					var t := (j + (1.0 if k in [1,2] else 0.0))*0.25
					var f := 0.0 if k < 2 else 1.0
					var side := direction.lerp(direction.rotated(Vector3.UP,-PI*0.25), t)
					var lift := pow(absf(t*2.0 - 1.0),3.0) * (1.0-f)
					edge.append(side * (r+1.8+lift*0.35 - f*2.24) + Vector3.UP*(y+2.34+f*1.12+lift*0.54))
					normals.append((Vector3.UP+side*0.47).normalized())
				b.quad("roof",edge,normals,[Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN])
	var top := Vector3.UP * (2.55 + floors*3.18)
	b.lathe("roof",top,[Vector2(3.1-floors*0.265,0),Vector2(0.2,2.65)],8)
	b.cyl("bronze",top+Vector3.UP*2.6,0.095,2.2)
	for i in 4:
		b.cyl("gold",top+Vector3.UP*(2.8+i*0.35),0.45-i*0.07,0.11)
	b.xf = Transform3D.IDENTITY
