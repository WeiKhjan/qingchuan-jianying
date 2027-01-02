## One description for the projected lanes and the blades they release.
## Kept on the caster so a stagger, death or phase change cancels the echo.
const SECOND_DELAY := 0.42
const SPOKES := 10
const BODY_MARGIN := 0.4
var radial: bool
var echo: bool
var speed: float
var lifetime: float
var radius: float
var origin := Vector2.INF
var bearing := INF
var count: int
var dirs := PackedVector2Array()
var ends := PackedFloat32Array()

func _init(at: Dictionary, second := false) -> void:
	radial = at.ty == "nova"
	echo = second
	count = SPOKES if radial else int(at.get("n", 1))
	speed = 9.5 if radial else 12.0
	lifetime = 1.5 if radial else 1.3
	radius = 0.9 if radial else 1.1

func aim(world: Node, e: Dictionary) -> void:
	var pos := Vector2(e.x, e.z)
	var step := TAU / SPOKES if radial else 0.35
	var angle: float = (step * 0.5 if echo else 0.0) if radial else e.face - step * (count - 1) * 0.5
	if origin.is_equal_approx(pos) and is_equal_approx(angle, bearing):
		return
	origin = pos
	bearing = angle
	dirs.clear()
	ends.clear()
	for i in count:
		var dir := Vector2(sin(angle + i * step), cos(angle + i * step))
		dirs.append(dir)
		ends.append(_extent(world, dir))

func _extent(world: Node, dir: Vector2) -> float:
	var reach := 1.0 + speed * lifetime
	var end := origin + dir * reach
	if not world.blocked(origin.x, origin.y, end.x, end.y):
		return reach + radius + BODY_MARGIN
	var lo := 0.0
	var hi := reach
	for j in 8:
		var mid := (lo + hi) * 0.5
		var p := origin + dir * mid
		if world.blocked(origin.x, origin.y, p.x, p.y):
			hi = mid
		else:
			lo = mid
	return lo

func release(world: Node, e: Dictionary, damage: float) -> void:
	var gh: bool = D.LOOK.get(e.k, {}).get("ghost", false)
	var color := 0x7ae8ff if gh else (0xff5a3a if radial else 0xff7a5a)
	var vis := {"t": "sector", "r0": 0.7, "r1": 1.2, "ang": 1.5} if radial else {"t": "sector", "r0": 0.9, "r1": 1.5, "ang": 1.7}
	for dir in dirs:
		world.proj({"x": origin.x + dir.x, "z": origin.y + dir.y, "dx": dir.x, "dz": dir.y,
			"sp": speed, "l": lifetime, "r": radius, "own": "e", "src": e, "dmg": damage, "col": color, "vis": vis})
	if radial:
		world.shock(origin.x, origin.y, 3.0, color, 0.35)
	world.sfx("swing")
