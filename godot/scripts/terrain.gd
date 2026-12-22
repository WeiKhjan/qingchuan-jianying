class_name Terrain
extends RefCounted
## Paints one mask from a map's own paths and floors and dresses its ground with it, so
## paths, paving and bare earth melt into each other. What the player walks on is unchanged.

const SCALE := 4.0        # mask pixels a metre
const SIZE := 288
const TEX := "res://assets/polyhaven/textures/"

## ground: dark and light of the open ground, path: dark and light of the trodden earth,
## tex / pave: texture ids, snow: 0 to 1.
const LOOKS := {
	"mountain": {"g": [Color("4f7a50"), Color("9ab468")], "p": [Color("b0977a"), Color("efd6ac")]},
	"pvlane": {"g": [Color("4f7a50"), Color("9ab468")], "p": [Color("b0977a"), Color("efd6ac")]},
	"marsh": {"g": [Color("38443b"), Color("6d7751")], "p": [Color("4b443c"), Color("86775f")]},
	"valley": {"g": [Color("585064"), Color("9a8a80")], "p": [Color("8a7070"), Color("d0ae98")]},
	"dock": {"g": [Color("547a45"), Color("a6b768")], "p": [Color("b0977a"), Color("efd6ac")]},
	"temple": {"g": [Color("557a48"), Color("a8b566")], "p": [Color("b8977a"), Color("f2d2a4")]},
	"firefly": {"g": [Color("24443a"), Color("4d6f52")], "p": [Color("4b443c"), Color("8a7a62")]},
	"huashan": {"g": [Color("64746a"), Color("a9b08c")], "p": [Color("8a8478"), Color("d2cbb8")]},
	"beggar": {"g": [Color("766a3c"), Color("bda660")], "p": [Color("b08a66"), Color("ecc690")]},
	"tang": {"g": [Color("2f4a3c"), Color("62764f")], "p": [Color("463f46"), Color("7d7068")]},
	"kunlun": {"g": [Color("5c6670"), Color("8f98a0")], "p": [Color("66707c"), Color("a8b2bc")], "snow": 0.86, "pave": "stone_wall"},
	"cave": {"g": [Color("4d535f"), Color("7a8290")], "p": [Color("5a5550"), Color("958a7c")], "tex": "stone_wall"},
	"cliff": {"g": [Color("4f4a50"), Color("80746e")], "p": [Color("5f5048"), Color("a08672")], "tex": "stone_wall"},
}

static func _stroke(img: Image, start: Vector3, end: Vector3, r: float, ch: int, soft := 0.95) -> void:
	var half := Vector2.ONE * SIZE * 0.5
	var a := Vector2(start.x, start.z) * SCALE + half
	var b := Vector2(end.x, end.z) * SCALE + half
	var radius := r * SCALE
	var edge := soft * SCALE
	var lo := Vector2i((a.min(b) - Vector2.ONE * (radius + edge)).floor()).clamp(Vector2i.ZERO, Vector2i.ONE * SIZE)
	var hi := Vector2i((a.max(b) + Vector2.ONE * (radius + edge)).ceil()).clamp(Vector2i.ZERO, Vector2i.ONE * SIZE)
	var ab := b - a
	var len2 := maxf(ab.length_squared(), 0.001)
	for y in range(lo.y, hi.y):
		for x in range(lo.x, hi.x):
			var p := Vector2(x + 0.5, y + 0.5)
			var d := p.distance_to(a + ab * clampf((p - a).dot(ab) / len2, 0.0, 1.0))
			if d > radius + edge:
				continue
			_put(img, x, y, ch, smoothstep(-edge, edge, radius - d))

static func _slab(img: Image, r: Rect2, ch: int, soft := 0.7) -> void:
	var half := SIZE * 0.5
	var lo := Vector2i(((r.position - Vector2.ONE * soft) * SCALE + Vector2.ONE * half).floor()).clamp(Vector2i.ZERO, Vector2i.ONE * SIZE)
	var hi := Vector2i(((r.end + Vector2.ONE * soft) * SCALE + Vector2.ONE * half).ceil()).clamp(Vector2i.ZERO, Vector2i.ONE * SIZE)
	for y in range(lo.y, hi.y):
		for x in range(lo.x, hi.x):
			var p := (Vector2(x + 0.5, y + 0.5) - Vector2.ONE * half) / SCALE
			var inside := minf(minf(p.x - r.position.x, r.end.x - p.x), minf(p.y - r.position.y, r.end.y - p.y))
			_put(img, x, y, ch, smoothstep(-soft, soft, inside))

static func _put(img: Image, x: int, y: int, ch: int, v: float) -> void:
	var c := img.get_pixel(x, y)
	if v > c[ch]:
		c[ch] = v
		img.set_pixel(x, y, c)

## paths: [from, to, width, paved]; floors: Rect2; bare: [centre, radius].
static func material(id: String, paths: Array, floors: Array, bare: Array) -> ShaderMaterial:
	var look: Dictionary = LOOKS[id]
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	for p in paths:
		_stroke(img, p[0], p[1], float(p[2]) * 0.5, 1 if p[3] else 0, 0.7 if p[3] else 0.95)
	for r in floors:
		_slab(img, r, 1)
		# earth trodden up to the stones
		_slab(img, (r as Rect2).grow(0.5), 0, 0.8)
	for q in bare:
		_stroke(img, q[0], q[0], q[1], 2, 1.2)
	img.generate_mipmaps()
	var tex: String = TEX + str(look.get("tex", "forrest_ground_01"))
	var pave: String = TEX + str(look.get("pave", "cobblestone_large_01"))
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/terrain.gdshader")
	m.set_shader_parameter("trails", ImageTexture.create_from_image(img))
	m.set_shader_parameter("soil", load(tex + "/diff.jpg"))
	m.set_shader_parameter("relief", load(tex + "/nor.jpg"))
	m.set_shader_parameter("pave", load(pave + "/diff.jpg"))
	m.set_shader_parameter("pave_relief", load(pave + "/nor.jpg"))
	m.set_shader_parameter("span", SIZE / SCALE)
	m.set_shader_parameter("low", look["g"][0])
	m.set_shader_parameter("high", look["g"][1])
	m.set_shader_parameter("path_low", look["p"][0])
	m.set_shader_parameter("path_high", look["p"][1])
	m.set_shader_parameter("snow", look.get("snow", 0.0))
	return m
