extends MultiMeshInstance3D
## A single draw call for nearby weather. Move the emitter with the player
## and wrap the field in the shader to keep the flakes fixed in world space.
var anchor: Node3D

func start(target: Node3D, area: String) -> void:
	anchor = target
	name = "LocalWeather"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var snow := area == "kunlun"
	var rain := area in ["marsh","dock"]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(area)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/weather.gdshader")
	mat.set_shader_parameter("weather",2 if snow else 1 if rain else 0)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.011,0.44) if rain else Vector2(0.045,0.045) if snow else Vector2(0.055,0.155)
	quad.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = quad
	mm.instance_count = 480 if rain else 270 if snow else 64
	for i in mm.instance_count:
		var p := Vector3(rng.randf_range(-10,10),rng.randf_range(0,10),rng.randf_range(-10,10))
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,p))
	multimesh = mm
	custom_aabb = AABB(Vector3(-26,-9,-26),Vector3(52,26,52))
	set_quality(Q.level)
	Q.changed.connect(set_quality)

func set_quality(level: int) -> void:
	visible = level > 0
	multimesh.visible_instance_count = multimesh.instance_count if level == 2 else int(multimesh.instance_count*0.46)

func _process(_dt: float) -> void:
	if is_instance_valid(anchor):
		global_position = anchor.global_position.snapped(Vector3(20,10,20))
