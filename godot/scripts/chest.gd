class_name Chest
extends Node3D
## 试剑洞's chest: it comes up after enough foes have fallen in the cave, and opens to whoever
## walks up to it.
var opened := -1.0               # seconds since the lid went up, or -1
var _lid: Node3D
var _light: OmniLight3D
var _t := 0.0

func _init() -> void:
	name = "Chest"
	var b := Kit.Batch.new()
	b.box("lacquer", Vector3(0, 0.3, 0), Vector3(1.05, 0.56, 0.68))
	b.box("dark", Vector3(0, 0.585, 0), Vector3(0.95, 0.02, 0.58))
	for x in [-0.47, 0.0, 0.47]:
		b.box("gold", Vector3(x, 0.3, 0), Vector3(0.1, 0.6, 0.73))
	b.box("gold", Vector3(0, 0.05, 0), Vector3(1.12, 0.1, 0.75))
	b.box("gold", Vector3(0, 0.44, 0.36), Vector3(0.2, 0.24, 0.05))
	b.instance(self, "Box")
	_lid = Node3D.new()
	_lid.position = Vector3(0, 0.6, -0.34)
	add_child(_lid)
	var l := Kit.Batch.new()
	# a low arched lid, hinged at the back
	for i in 5:
		var a := PI * (i + 0.5) / 5.0
		var turn := Basis(Vector3.RIGHT, a - PI * 0.5)
		l.box("lacquer", Vector3(0, sin(a) * 0.24, 0.34 - cos(a) * 0.3), Vector3(1.05, 0.06, 0.24), turn)
		for x in [-0.47, 0.0, 0.47]:
			l.box("gold", Vector3(x, sin(a) * 0.255, 0.34 - cos(a) * 0.315), Vector3(0.1, 0.07, 0.25), turn)
	l.instance(_lid, "Lid")
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.8, 0.42)
	_light.light_energy = 2.2
	_light.omni_range = 5.0
	_light.position.y = 1.2
	add_child(_light)

func open() -> void:
	opened = 0.0
	var tw := create_tween()
	tw.tween_property(_lid, "rotation:x", -1.95, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)

## True once it is gone.
func tick(dt: float) -> bool:
	_t += dt
	if opened < 0.0:
		_light.light_energy = 2.2 + 0.7 * sin(_t * 4.0)
		return false
	opened += dt
	_light.light_energy = maxf(0.0, 4.0 - opened * 1.2)
	if opened > 3.0:
		scale = Vector3.ONE * maxf(0.01, 1.0 - (opened - 3.0) / 0.6)
	return opened > 3.55
