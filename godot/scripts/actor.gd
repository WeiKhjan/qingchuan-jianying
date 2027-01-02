class_name Actor
extends CharacterBody3D
## Anything that can be hit: the hero, enemies, the training dummy.
## Subclasses move and animate; this holds health, teams and taking damage.

signal got_hurt(amount: int, from: Node3D)
signal died(actor: Actor)

var team := "foe"       # "hero" or "foe"; actors do not hit their own team
var max_hp := 100
var hp := 100
var invulnerable := 0.0 # seconds left
var hit_radius := 0.45  # how wide the body is for melee checks
var dead := false
var hold := 0.0         # a blow has just met: this body stands still for that long

func _enter_tree() -> void:
	add_to_group("actors")
	collision_layer = Game.L_ACTOR
	collision_mask = Game.L_WORLD

func tick_actor(dt: float) -> void:
	invulnerable = maxf(0.0, invulnerable - dt)

## Returns the damage actually dealt.
func take_hit(amount: int, from: Node3D = null) -> int:
	if dead or invulnerable > 0.0:
		return 0
	amount = maxi(1, amount)
	hp = maxi(0, hp - amount)
	got_hurt.emit(amount, from)
	_on_hurt(amount, from)
	if hp <= 0:
		dead = true
		died.emit(self)
		_on_died()
	return amount

func _on_hurt(_amount: int, _from: Node3D) -> void:
	pass

func _on_died() -> void:
	pass

## Every living actor of another team inside a forward arc (degrees) and reach.
static func in_arc(tree: SceneTree, who: Actor, origin: Vector3, forward: Vector3, reach: float, arc_deg: float) -> Array[Actor]:
	var out: Array[Actor] = []
	var cos_half := cos(deg_to_rad(arc_deg) * 0.5)
	var f := Vector3(forward.x, 0, forward.z).normalized()
	for n in tree.get_nodes_in_group("actors"):
		var a := n as Actor
		if a == null or a == who or a.dead or a.team == who.team:
			continue
		var d := a.global_position - origin
		d.y = 0.0
		var dist := d.length()
		if dist > reach + a.hit_radius:
			continue
		if dist > 0.6 and d.normalized().dot(f) < cos_half:
			continue
		out.append(a)
	return out
