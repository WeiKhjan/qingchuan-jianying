class_name Turf
extends MultiMeshInstance3D
## The short grass underfoot in the wild areas: one travelling carpet (see turf.gdshader).
## It only dresses the ground; nothing in play depends on it.

const SHADER := preload("res://shaders/turf.gdshader")
const PX := 4.0
const SIZE := 288

## the ends of the blades: [colour, height]
const TIPS := {
	"mountain": [Color("b9d07c"), 1.0], "pvlane": [Color("b2cc78"), 0.62], "bamboo": [Color("a9cf74"), 0.95],
	"dock": [Color("c3d484"), 0.95], "temple": [Color("c6cf7c"), 0.8], "huashan": [Color("bfc79a"), 0.75],
	"beggar": [Color("e2bc62"), 1.05], "valley": [Color("d2a276"), 0.9], "marsh": [Color("8f9a72"), 1.1],
	"firefly": [Color("7fb8a0"), 1.05], "tang": [Color("8794a8"), 0.85],
}

static var _clump: ArrayMesh
var _id := ""
var _sown := 0

## `keep_out`: [x, z, radius] of the area's own clearings; `rects`: laid floors.
static func grow(area: GameArea, ground: Material, keep_out: Array, rects: Array) -> void:
	if not TIPS.has(area.area_id) or ground == null:
		return
	var t := Turf.new()
	t.name = "Turf"
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.render_priority = -4
	var look: Dictionary = Terrain.LOOKS.get(area.area_id, {})
	m.set_shader_parameter("low", look["g"][0] if not look.is_empty() else Color(0.31, 0.5, 0.41))
	m.set_shader_parameter("high", look["g"][1] if not look.is_empty() else Color(0.54, 0.68, 0.4))
	m.set_shader_parameter("tip", TIPS[area.area_id][0])
	var sm := ground as ShaderMaterial
	for k in ["soil", "trails"]:
		m.set_shader_parameter(k, sm.get_shader_parameter(k))
	var pond := area.area_id == "firefly"
	m.set_shader_parameter("night_grass", pond)
	m.set_shader_parameter("room", _room(keep_out, rects, area.lamp_lights if pond else []))
	t.material_override = m
	t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t.custom_aabb = AABB(Vector3(-200, -2, -200), Vector3(400, 6, 400))      # it is wherever the camera is
	t._id = area.area_id
	t.sow()
	area.add_child(t)
	area.turf = t

## Lays the carpet for the current quality level (again, when the player or a slow frame
## rate changes it): how many clumps, over how many metres.
func sow() -> void:
	var plan: Array = ([[0, 15.0], [900, 15.0], [2000, 19.0]] if Q.is_mobile else [[1300, 17.0], [4200, 26.0], [9000, 34.0]])[clampi(Q.level, 0, 2)]
	visible = plan[0] > 0
	if not visible or _sown == plan[0]:
		return
	_sown = plan[0]
	var tile: float = plan[1]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("turf" + _id)
	var side := int(sqrt(float(_sown)))
	var step := tile / side
	var tall: float = TIPS[_id][1]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _clump_mesh()
	mm.instance_count = side * side
	for i in side * side:
		var x := (i % side + rng.randf_range(0.05, 0.95)) * step
		var z := (int(i / float(side)) + rng.randf_range(0.05, 0.95)) * step
		var wide := step / 0.36 * rng.randf_range(0.85, 1.2)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(wide, tall * rng.randf_range(0.7, 1.3), wide))
		mm.set_instance_transform(i, Transform3D(b, Vector3(x, 0.0, z)))
	multimesh = mm
	(material_override as ShaderMaterial).set_shader_parameter("tile", tile)

func _process(_dt: float) -> void:
	var w = Game.world
	if w and is_instance_valid(w) and is_instance_valid(w.hero):
		(material_override as ShaderMaterial).set_shader_parameter("feet", w.hero.global_position)

## White where grass may grow, black on laid floors and in the clearings.
static func _room(keep_out: Array, rects: Array, lamps: Array = []) -> ImageTexture:
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_L8 if lamps.is_empty() else Image.FORMAT_RG8)
	img.fill(Color.WHITE if lamps.is_empty() else Color.RED)
	var half := SIZE * 0.5
	for q in keep_out:
		if float(q[2]) < 3.3:
			continue             # trunks, stones and people: grass grows up to them
		var c := Vector2(q[0], q[1]) * PX + Vector2.ONE * half
		var r := float(q[2]) * PX
		for y in range(maxi(0, int(c.y - r)), mini(SIZE, int(c.y + r) + 1)):
			for x in range(maxi(0, int(c.x - r)), mini(SIZE, int(c.x + r) + 1)):
				var v := smoothstep(r - 4.0, r, Vector2(x + 0.5, y + 0.5).distance_to(c))
				if v < img.get_pixel(x, y).r:
					img.set_pixel(x, y, Color(v, v, v) if lamps.is_empty() else Color(v,0,0))
	for q in rects:
		var a := (Vector2(q.position) * PX + Vector2.ONE * half).floor()
		var s := Rect2i(Vector2i(a), Vector2i((Vector2(q.size) * PX).ceil()))
		img.fill_rect(s.intersection(Rect2i(0, 0, SIZE, SIZE)), Color.BLACK)
	# On the night path, bake lamp pools into the spare channel once. The red
	# clearance mask and the number of blades remain identical at every hour.
	for lamp: OmniLight3D in lamps:
		var at := Vector2(lamp.position.x,lamp.position.z)*PX + Vector2.ONE*half
		var reach := lamp.omni_range * 0.6 * PX
		for y in range(maxi(0,floori(at.y-reach)),mini(SIZE,ceili(at.y+reach))):
			for x in range(maxi(0,floori(at.x-reach)),mini(SIZE,ceili(at.x+reach))):
				var glow := 1.0-smoothstep(0.8*PX,reach,Vector2(x+0.5,y+0.5).distance_to(at))
				var c := img.get_pixel(x,y)
				img.set_pixel(x,y,Color(c.r,maxf(c.g,glow),0))
	return ImageTexture.create_from_image(img)

## Seven blades spread over a hand's breadth.
static func _clump_mesh() -> ArrayMesh:
	if _clump != null:
		return _clump
	var r := RandomNumberGenerator.new()
	r.seed = 23
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 7:
		var a := TAU * i / 7.0 + r.randf_range(-0.4, 0.4)
		var root := Vector3(cos(a), 0, sin(a)) * r.randf_range(0.03, 0.2)
		var turn := r.randf() * TAU
		var side := Vector3(cos(turn), 0, sin(turn)) * r.randf_range(0.014, 0.022)
		var tall := r.randf_range(0.13, 0.25)
		var over := Vector3(cos(a), 0, sin(a)) * tall * r.randf_range(0.15, 0.5)
		var knee := root + over * 0.35 + Vector3.UP * tall * 0.55
		var top := root + over + Vector3.UP * tall
		for v in [[root - side, 0.0], [root + side, 0.0], [knee + side * 0.8, 0.55], [root - side, 0.0], [knee + side * 0.8, 0.55], [knee - side * 0.8, 0.55], [knee - side * 0.8, 0.55], [knee + side * 0.8, 0.55], [top, 1.0]]:
			st.set_color(Color(v[1], 0, 0))
			st.set_normal(Vector3.UP)
			st.add_vertex(v[0])
	_clump = st.commit()
	return _clump
