class_name Ways
extends RefCounted
## What is solid on a map, and the way round it. Foes walk straight at a hero while
## the ground between is open; only when a wall is in the way do they ask for a path.

const CELL := 1.0
const ROOM := 0.55           # clear ground kept round a path, for the largest of the bosses
const BATCH := 700           # cells looked at in one frame while the map is first read
const EYE := 0.5             # low enough to meet a crate as well as a wall
var W                        # world.gd
var _grid: AStarGrid2D
var _next := 0               # the next cell to look at
var _shape := CylinderShape3D.new()
var _q := PhysicsShapeQueryParameters3D.new()

func _init(world) -> void:
	W = world
	_shape.height = 1.0
	_q.shape = _shape
	_q.collision_mask = Game.L_WORLD

## Something solid has come or gone: read the map again.
func forget() -> void:
	_grid = null
	_next = 0

func solid_at(p: Vector3, r: float) -> bool:
	_shape.radius = r
	_q.transform = Transform3D(Basis.IDENTITY, Vector3(p.x, 0.75, p.z))
	return not W.get_world_3d().direct_space_state.intersect_shape(_q, 1).is_empty()

func inside(p: Vector3) -> bool:
	var A = W.area
	if A.bounds.has_area():
		return A.bounds.has_point(Vector2(p.x, p.z))
	return Vector2(p.x, p.z).length() <= A.radius

## p itself where there is room to stand, or else the nearest place that has it.
func open_spot(p: Vector3, r := ROOM) -> Vector3:
	if not solid_at(p, r):
		return p
	for ring in range(1, 41):
		for i in 16:
			var an := TAU * i / 16.0
			var at := p + Vector3(sin(an), 0, cos(an)) * ring * 0.5
			if inside(at) and not solid_at(at, r):
				return at
	return p

## Can one of width r walk straight from a to b?
func open_line(a: Vector3, b: Vector3, r := 0.4) -> bool:
	var to := Vector3(b.x - a.x, 0, b.z - a.z)
	if to.length() < 0.1:
		return true
	var side := Vector3(to.z, 0, -to.x).normalized() * r
	for s: float in [-1.0, 1.0]:
		var from := Vector3(a.x, EYE, a.z) + side * s
		if W._blocked(from, from + to):
			return false
	return true

## The next point to walk to on the way from a to b. INF: walk straight at it.
func step(a: Vector3, b: Vector3) -> Vector3:
	if open_line(a, b) or not _read():
		return Vector3.INF
	var from := _near(a)
	var goal := _near(b)
	if from == goal or from.x == 1 << 20 or goal.x == 1 << 20:
		return Vector3.INF
	var path := _grid.get_point_path(from, goal, true)
	if path.size() < 2:
		return Vector3.INF
	# the furthest point of the path in a straight walk, so that corners are cut and not counted
	var best := path[1]
	for i in range(2, mini(path.size(), 40)):
		if not open_line(a, Vector3(path[i].x, 0, path[i].y)):
			break
		best = path[i]
	return Vector3(best.x, 0, best.y)

## Reads the map a part at a time, so no frame is held up. True once all of it is known.
func _read() -> bool:
	if _grid == null:
		var b: Rect2 = W.area.bounds
		if not b.has_area():
			var R: float = W.area.radius
			b = Rect2(-R, -R, R * 2.0, R * 2.0)
		_grid = AStarGrid2D.new()
		_grid.region = Rect2i(Vector2i((b.position / CELL).floor()), Vector2i((b.size / CELL).ceil()) + Vector2i.ONE)
		_grid.cell_size = Vector2(CELL, CELL)
		_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		_grid.update()
	var rg := _grid.region
	var all := rg.size.x * rg.size.y
	if _next >= all:
		return true
	if _frame == Engine.get_physics_frames():
		return false                # another foe has had this frame's share
	_frame = Engine.get_physics_frames()
	for i in range(_next, mini(all, _next + BATCH)):
		var c := rg.position + Vector2i(i % rg.size.x, i / rg.size.x)
		var p := Vector3(c.x * CELL, 0, c.y * CELL)
		if not inside(p) or solid_at(p, ROOM):
			_grid.set_point_solid(c)
	_next += BATCH
	return _next >= all

var _frame := -1

## The open cell nearest to p.
func _near(p: Vector3) -> Vector2i:
	var c := Vector2i(roundi(p.x / CELL), roundi(p.z / CELL))
	var best := Vector2i(1 << 20, 0)
	var bd := INF
	for r in range(0, 4):
		for x in range(-r, r + 1):
			for z in range(-r, r + 1):
				var q := c + Vector2i(x, z)
				if maxi(absi(x), absi(z)) != r or not _grid.is_in_boundsv(q) or _grid.is_point_solid(q):
					continue
				var d := Vector2(q.x * CELL - p.x, q.y * CELL - p.z).length()
				if d < bd:
					bd = d
					best = q
		if bd < INF:
			break
	return best
