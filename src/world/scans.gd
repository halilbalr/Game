class_name Scans
extends RefCounted
## Photoscanned stones from Poly Haven (CC0; https://polyhaven.com), reduced
## by tools/polyhaven/models.py into assets/polyhaven/models/: field stones
## for the plain, boulders for the shores and faces of rock for the steepest
## slopes. Each lies as the procedural stone did (Clutter.stone_mesh): its
## widest side across the ground 0.6 m, a fifth of its height below 0, so a
## caller's transforms serve for both. A face of rock looks along +Z.
##
## Drawn with assets/shaders/scan.gdshader, toned to the stone of the place
## (a "look": [constant PLAIN] or [constant ISLAND]) as the photographed walls
## are (see Mats.photo_params). Off with the photographed materials
## (Mats.photo_wanted): the callers then draw their own stone.

const DIR := "res://assets/polyhaven/models/"
const INDEX := "res://assets/polyhaven/models.json"
const SHADER := "res://assets/shaders/scan.gdshader"
## The plain before Troy: grey-brown limestone with the dry earth's dust on top.
const PLAIN := {"tone": Color(0.56, 0.53, 0.47), "dust": Color(0.55, 0.47, 0.34), "dust_amount": 0.35}
## The islands: their cliffs' pale rock (island.gdshader's rock), and the
## maquis's green in the tops' hollows.
const ISLAND := {"tone": Color(0.64, 0.61, 0.55), "dust": Color(0.36, 0.38, 0.22), "dust_amount": 0.3}

static var _index: Dictionary = {}
static var _meshes: Dictionary = {}
static var _materials: Dictionary = {}


## Whether the scans are drawn: with the photographed materials.
static func wanted() -> bool:
	return Mats.photo_wanted()


## Every stone on disk, by name: its asset, role, triangles and mean colour
## (assets/polyhaven/models.json).
static func index() -> Dictionary:
	if _index.is_empty() and FileAccess.file_exists(INDEX):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(INDEX))
		if parsed is Dictionary:
			_index = parsed
	return _index


## The stones of [param role] ("field", "boulder" or "crag") whose files are
## all on disk, in name order.
static func sets(role: String) -> Array[String]:
	var out: Array[String] = []
	var all := index()
	for name: String in all:
		if str((all[name] as Dictionary).get("role", "")) != role:
			continue
		var ok := true
		for f in ["mesh.glb", "albedo.jpg", "normal.jpg", "arm.jpg"]:
			ok = ok and ResourceLoader.exists(DIR + name + "/" + f)
		if ok:
			out.append(name)
	out.sort()
	return out


## The mesh of the stone [param set_name] (with the levels of detail Godot
## made on import), or null.
static func mesh(set_name: String) -> Mesh:
	if _meshes.has(set_name):
		return _meshes[set_name]
	var found: Mesh = null
	var scene := load(DIR + set_name + "/mesh.glb") as PackedScene
	if scene != null:
		var root := scene.instantiate()
		var stack: Array[Node] = [root]
		while found == null and not stack.is_empty():
			var n: Node = stack.pop_back()
			if n is MeshInstance3D:
				found = (n as MeshInstance3D).mesh
			stack.append_array(n.get_children())
		root.free()
	_meshes[set_name] = found
	return found


## The material of the stone [param set_name] toned by [param look]: one
## per stone and look.
static func material(set_name: String, look: Dictionary) -> ShaderMaterial:
	var key := "%s|%s" % [set_name, look]
	if _materials.has(key):
		return _materials[key]
	var m := ShaderMaterial.new()
	m.shader = load(SHADER)
	m.set_shader_parameter("scan_albedo", load(DIR + set_name + "/albedo.jpg"))
	m.set_shader_parameter("scan_normal", load(DIR + set_name + "/normal.jpg"))
	m.set_shader_parameter("scan_arm", load(DIR + set_name + "/arm.jpg"))
	var mean: Array = (index().get(set_name, {}) as Dictionary).get("mean_albedo", [0.3, 0.3, 0.3])
	m.set_shader_parameter("scan_mean", Vector3(float(mean[0]), float(mean[1]), float(mean[2])))
	m.set_shader_parameter("tone", look["tone"])
	m.set_shader_parameter("dust_color", look["dust"])
	m.set_shader_parameter("dust", look["dust_amount"])
	_materials[key] = m
	return m


## Which of [param choices] a stone at [param at] is: a hash of where it
## lies, so the same world always gets the same stones.
static func pick(choices: Array[String], at: Vector3) -> String:
	var h := absf(sin(at.x * 12.9898 + at.z * 78.233 + at.y * 37.719) * 43758.5453)
	return choices[int(h) % choices.size()]


## Scatters the stones of [param role] over [param xforms] under
## [param parent], each transform drawn once with one of the role's scans,
## toned by [param look]; as Clutter._scatter, in tiles of [param tile] m
## drawn to [param range_end] m. False (and nothing added) when there are
## none: the caller then draws its own stone.
static func scatter(parent: Node3D, role: String, xforms: Array[Transform3D], node_name: String, range_end: float,
		shadow: bool, tile: float, look: Dictionary) -> bool:
	var choices := sets(role)
	if choices.is_empty() or xforms.is_empty():
		return false
	var by_set := {}
	for xf in xforms:
		var name := pick(choices, xf.origin)
		if not by_set.has(name):
			by_set[name] = [] as Array[Transform3D]
		(by_set[name] as Array[Transform3D]).append(xf)
	for name: String in by_set:
		Clutter._scatter(parent, mesh(name), by_set[name], "%s_%s" % [node_name, name], range_end, shadow, tile,
			material(name, look))
	return true


## Forgets what was loaded (for tests).
static func reset() -> void:
	_index = {}
	_meshes = {}
	_materials = {}
