class_name Air
## The light and air of each map: how strong and how warm the sun is, what colour the shade
## takes, where the haze begins, and the beams and mist that go with it.

## Laid over the area's own mood before the hour tints it.
## sun_e / amb: strength of the sun and of the shade's fill; fill: the shade's colour;
## clear, far: metres at which haze starts and is full; veil: how full; exp, con, sat: the
## picture's exposure, contrast and colour; beams, mist: strength; cloud: passing shadows.
const RAIN := ["dock", "marsh"]
const LIGHT := {
	"town": {"sun": Color(1.0, 0.84, 0.62), "sun_e": 2.8, "amb": 1.5, "fill": Color(0.6, 0.68, 0.9), "clear": 34.0, "far": 150.0, "veil": 0.75, "con": 1.05, "sat": 1.08, "cloud": 0.0},
	"bamboo": {"top": Color(0.24, 0.52, 0.6), "horizon": Color(0.86, 0.94, 0.74), "sun": Color(1.0, 0.97, 0.7), "sun_e": 2.9, "amb": 1.0, "fill": Color(0.46, 0.74, 0.66), "fog": Color(0.66, 0.83, 0.66), "clear": 14.0, "far": 74.0, "veil": 0.86, "con": 1.04, "sat": 1.03, "beams": 0.31, "mist": 0.4, "cloud": 0.2},
	"mountain": {"top": Color(0.2, 0.43, 0.76), "horizon": Color(0.98, 0.9, 0.8), "sun": Color(1.0, 0.89, 0.68), "sun_e": 3.1, "amb": 0.95, "fill": Color(0.55, 0.68, 0.94), "fog": Color(0.8, 0.86, 0.92), "clear": 24.0, "far": 120.0, "veil": 0.85, "con": 1.05, "sat": 1.05, "beams": 0.34, "mist": 0.55, "cloud": 0.34},
	"pvlane": {"top": Color(0.2, 0.43, 0.76), "horizon": Color(0.98, 0.9, 0.8), "sun": Color(1.0, 0.91, 0.74), "sun_e": 3.0, "amb": 0.95, "fill": Color(0.58, 0.7, 0.92), "fog": Color(0.8, 0.86, 0.92), "clear": 30.0, "far": 130.0, "veil": 0.8, "con": 1.05, "sat": 1.05, "mist": 0.4, "cloud": 0.0},
	"huashan": {"top": Color(0.24, 0.45, 0.76), "horizon": Color(0.95, 0.93, 0.92), "sun": Color(1.0, 0.92, 0.78), "sun_e": 3.1, "amb": 0.92, "fill": Color(0.58, 0.68, 0.95), "fog": Color(0.84, 0.88, 0.95), "clear": 22.0, "far": 105.0, "veil": 0.88, "con": 1.05, "sat": 1.08, "beams": 0.24, "mist": 0.75, "cloud": 0.34},
	"temple": {"top": Color(0.26, 0.42, 0.68), "horizon": Color(1.0, 0.86, 0.66), "sun": Color(1.0, 0.8, 0.52), "sun_e": 3.2, "amb": 0.92, "fill": Color(0.6, 0.64, 0.9), "fog": Color(0.9, 0.82, 0.72), "clear": 26.0, "far": 125.0, "veil": 0.82, "con": 1.05, "sat": 1.04, "beams": 0.34, "mist": 0.4, "cloud": 0.28},
	"dock": {"top": Color(0.22, 0.44, 0.62), "horizon": Color(0.88, 0.92, 0.9), "sun_e": 3.4, "amb": 0.95, "fill": Color(0.56, 0.72, 0.86), "fog": Color(0.74, 0.84, 0.88), "clear": 24.0, "far": 130.0, "veil": 0.82, "con": 1.05, "sat": 1.05, "mist": 0.5, "cloud": 0.3},
	"beggar": {"top": Color(0.3, 0.42, 0.64), "horizon": Color(1.0, 0.78, 0.5), "sun": Color(1.0, 0.76, 0.44), "sun_e": 3.1, "amb": 0.92, "fill": Color(0.62, 0.6, 0.86), "fog": Color(0.92, 0.74, 0.55), "clear": 22.0, "far": 115.0, "veil": 0.8, "con": 1.05, "sat": 1.05, "beams": 0.32, "mist": 0.4, "cloud": 0.26},
	"kunlun": {"top": Color(0.16, 0.4, 0.76), "horizon": Color(0.86, 0.92, 1.0), "sun": Color(1.0, 0.92, 0.8), "sun_e": 2.2, "amb": 0.72, "fill": Color(0.66, 0.77, 1.0), "fog": Color(0.76, 0.86, 0.98), "clear": 24.0, "far": 120.0, "veil": 0.85, "exp": 0.92, "con": 1.08, "sat": 1.0, "mist": 0.65, "cloud": 0.22},
	"valley": {"top": Color(0.2, 0.17, 0.4), "horizon": Color(1.0, 0.6, 0.4), "sun": Color(1.0, 0.62, 0.36), "sun_e": 2.9, "amb": 1.25, "fill": Color(0.46, 0.44, 0.86), "fog": Color(0.66, 0.44, 0.52), "clear": 20.0, "far": 100.0, "veil": 0.85, "con": 1.05, "sat": 1.0, "beams": 0.36, "mist": 0.45, "cloud": 0.0},
	"marsh": {"top": Color(0.16, 0.16, 0.3), "horizon": Color(0.52, 0.56, 0.6), "sun": Color(0.74, 0.86, 0.98), "sun_e": 2.1, "amb": 1.75, "fill": Color(0.46, 0.5, 0.78), "fog": Color(0.34, 0.36, 0.46), "clear": 14.0, "far": 78.0, "veil": 0.88, "exp": 1.16, "con": 1.05, "sat": 1.1, "beams": 0.3, "mist": 0.6, "cloud": 0.0},
	"cliff": {"amb": 1.7, "sun_e": 2.6, "fill": Color(0.42, 0.36, 0.66), "clear": 16.0, "far": 84.0, "veil": 0.85, "exp": 1.08, "con": 1.05, "sat": 0.94, "mist": 0.4, "cloud": 0.0},
	"firefly": {"top": Color(0.05, 0.1, 0.24), "horizon": Color(0.2, 0.34, 0.5), "sun": Color(0.62, 0.8, 1.0), "sun_e": 2.1, "amb": 1.5, "fill": Color(0.3, 0.48, 0.86), "fog": Color(0.13, 0.24, 0.36), "clear": 14.0, "far": 78.0, "veil": 0.9, "exp": 1.1, "con": 1.05, "sat": 1.14, "beams": 0.4, "mist": 0.55, "cloud": 0.0},
	"tang": {"top": Color(0.08, 0.08, 0.24), "horizon": Color(0.32, 0.27, 0.52), "sun": Color(0.7, 0.72, 1.0), "sun_e": 1.7, "amb": 1.25, "fill": Color(0.4, 0.4, 0.9), "fog": Color(0.2, 0.18, 0.36), "clear": 15.0, "far": 80.0, "veil": 0.9, "exp": 1.02, "con": 1.05, "sat": 1.04, "beams": 0.3, "mist": 0.5, "cloud": 0.0},
	"cave": {"sun_e": 0.7, "amb": 2.0, "fill": Color(0.4, 0.5, 0.92), "fog": Color(0.08, 0.11, 0.2), "clear": 14.0, "far": 70.0, "veil": 0.85, "exp": 1.0, "con": 1.05, "sat": 1.08, "cloud": 0.0},
}
const PLAIN := {"fill": Color(0.6, 0.68, 0.9), "clear": 24.0, "far": 120.0, "veil": 0.8, "exp": 1.0, "con": 1.05, "sat": 1.05, "beams": 0.0, "mist": 0.0, "cloud": 0.0}

static func mood(id: String, m: Dictionary) -> void:
	m.merge(PLAIN)
	m.merge(LIGHT.get(id, {}), true)

## Tells every shader that includes air.gdshaderinc about the place and the hour.
static func tell(m: Dictionary, sun: DirectionalLight3D, ink: Color) -> void:
	var rs := RenderingServer
	rs.global_shader_parameter_set("air_sky", m["horizon"])
	rs.global_shader_parameter_set("air_top", m["top"])
	rs.global_shader_parameter_set("air_sun", (m["sun"] as Color) * (0.55 if m["night"] else 1.0))
	rs.global_shader_parameter_set("air_ink", ink)
	rs.global_shader_parameter_set("air_dir", sun.global_basis.z.normalized())
	rs.global_shader_parameter_set("air_cloud", 0.0 if m["night"] else float(m["cloud"]))

## The beams and the mist of a wild map.
static func dress(area: GameArea) -> void:
	var l: Dictionary = LIGHT.get(area.area_id, {})
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("air" + area.area_id)
	if float(l.get("beams", 0.0)) > 0.0:
		var at: Array = []
		for i in 9 if Q.is_mobile else 20:
			var a := rng.randf() * TAU
			var d := sqrt(rng.randf_range(0.06, 1.0)) * (area.radius + 4.0)
			at.append(Transform3D(Basis.from_scale(Vector3(rng.randf_range(1.6, 4.2), rng.randf_range(12.0, 18.0), 1.0)), Vector3(cos(a) * d, 0.0, sin(a) * d)))
		cards(area, "Beams", "res://shaders/shafts.gdshader", at).set_shader_parameter("power", l["beams"])
	if float(l.get("mist", 0.0)) > 0.0:
		var at2: Array = []
		for i in 12 if Q.is_mobile else 22:
			var a := TAU * (i + rng.randf_range(-0.35, 0.35)) / (12 if Q.is_mobile else 22)
			var d := area.radius + rng.randf_range(3.0, 17.0)
			at2.append(Transform3D(Basis.from_scale(Vector3(rng.randf_range(20.0, 34.0), rng.randf_range(3.0, 7.0), 1.0)), Vector3(cos(a) * d, -0.3, sin(a) * d)))
		area.mist = cards(area, "Mist", "res://shaders/mist.gdshader", at2)
		area.mist.set_shader_parameter("power", l["mist"])

static func cards(area: GameArea, nm: String, shader: String, at: Array) -> ShaderMaterial:
	var q := QuadMesh.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = q
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, at[i])
	var m := ShaderMaterial.new()
	m.shader = load(shader)
	m.render_priority = -6
	var mi := MultiMeshInstance3D.new()
	mi.name = nm
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-90, -2, -90), Vector3(180, 40, 180))
	mi.visible = Q.level > 0
	area.add_child(mi)
	area.airs.append(mi)
	return m
