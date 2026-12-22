class_name Ways
extends RefCounted
## The way round what is solid on a map. Foes walk straight at a hero while the ground
## between is open; only when a wall is in the way do they ask for a path.

const ROOM := 0.75           # clear ground kept round a path, for the largest of the bosses
var W                        # main.gd / combat.gd
var _grid: AStarGrid2D
var _seen := -1              # how many solids the grid was made from

func _init(world) -> void:
	W = world

func forget() -> void:
	_grid = null

func solid_at(x: float, z: float, r: float) -> bool:
	for c in W.COL:
		if c.get("actor", false):
			continue
		if c.get("b", false):
			if Vector2(maxf(0.0, absf(x - c.x) - c.hw), maxf(0.0, absf(z - c.z) - c.hd)).length() < r:
				return true
		elif Vector2(x - c.x, z - c.z).length() < c.r + r:
			return true
	return false

## (x, z) itself where there is room to stand, or else the nearest place that has it.
func open_spot(x: float, z: float, r := ROOM) -> Vector2:
	for ring in 41:
		for i in (16 if ring else 1):
			var an := TAU * i / 16.0
			var at := Vector2(x + sin(an) * ring * 0.5, z + cos(an) * ring * 0.5)
			if at.length() <= W.AR - r and not solid_at(at.x, at.y, r):
				return at
	return Vector2(x, z)

## Can one of width r walk straight from a to b?
func open_line(ax: float, az: float, bx: float, bz: float, r := 0.45) -> bool:
	var to := Vector2(bx - ax, bz - az)
	if to.length() < 0.1:
		return true
	var side := Vector2(to.y, -to.x).normalized() * r
	for s: float in [-1.0, 1.0]:
		if W.blocked(ax + side.x * s, az + side.y * s, bx + side.x * s, bz + side.y * s):
			return false
	return true

## The next point to walk to on the way from a to b, or null: walk straight at it.
func step(ax: float, az: float, bx: float, bz: float):
	if open_line(ax, az, bx, bz):
		return null
	_read()
	var from := _near(ax, az)
	var goal := _near(bx, bz)
	if from == goal or from.x == 1 << 20 or goal.x == 1 << 20:
		return null
	var path := _grid.get_point_path(from, goal, true)
	if path.size() < 2:
		return null
	# the furthest point of the path in a straight walk, so that corners are cut and not counted
	var best := path[1]
	for i in range(2, mini(path.size(), 40)):
		if not open_line(ax, az, path[i].x, path[i].y):
			break
		best = path[i]
	return best

func _read() -> void:
	if _grid != null and _seen == W.COL.size():
		return
	_seen = W.COL.size()
	var R := int(ceil(W.AR))
	_grid = AStarGrid2D.new()
	_grid.region = Rect2i(-R, -R, R * 2 + 1, R * 2 + 1)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for x in range(-R, R + 1):
		for z in range(-R, R + 1):
			if Vector2(x, z).length() > W.AR - ROOM:
				_grid.set_point_solid(Vector2i(x, z))
	# each solid marks the cells round it, so the cost is that of the solids and not of the map
	for c in W.COL:
		if c.get("actor", false):
			continue
		var bx: bool = c.get("b", false)
		var hw: float = (c.hw if bx else c.r) + ROOM
		var hd: float = (c.hd if bx else c.r) + ROOM
		for x in range(ceili(c.x - hw), floori(c.x + hw) + 1):
			for z in range(ceili(c.z - hd), floori(c.z + hd) + 1):
				if _grid.is_in_bounds(x, z) and (bx or Vector2(x - c.x, z - c.z).length() < hw):
					_grid.set_point_solid(Vector2i(x, z))

func _near(px: float, pz: float) -> Vector2i:
	var c := Vector2i(roundi(px), roundi(pz))
	var best := Vector2i(1 << 20, 0)
	var bd := INF
	for r in range(0, 5):
		for x in range(-r, r + 1):
			for z in range(-r, r + 1):
				var q := c + Vector2i(x, z)
				if maxi(absi(x), absi(z)) != r or not _grid.is_in_boundsv(q) or _grid.is_point_solid(q):
					continue
				var d := Vector2(q.x - px, q.y - pz).length()
				if d < bd:
					bd = d
					best = q
		if bd < INF:
			break
	return best
