class_name HorseHide
extends RefCounted
## What the horses are drawn with ([TeamHorse]): the skin shaped by
## tools/animals/bake_horse.py (assets/animals/horse.bin), one mesh for every
## horse, and the coats it comes in; and the hair of mane, forelock and tail,
## in locks on the strands' picture the people's hair is drawn from.

const DIR := "res://assets/animals/"
## The coats, by name: the hair on the body, on the "points" (lower legs, ear
## tips), of mane and tail (all sRGB), the skin where it is bare, and how far
## the coat is dappled.
const COATS := {
	# "Whiter than snow" (Iliad 10.437).
	"white": {"coat": Color(0.8, 0.785, 0.75), "points": Color(0.62, 0.59, 0.55), "mane": Color(0.74, 0.7, 0.62), "skin": Color(0.27, 0.22, 0.215), "dapple": 0.12},
	"bay": {"coat": Color(0.42, 0.235, 0.125), "points": Color(0.075, 0.06, 0.055), "mane": Color(0.05, 0.042, 0.04), "skin": Color(0.1, 0.08, 0.078), "dapple": 0.12},
	"chestnut": {"coat": Color(0.52, 0.285, 0.14), "points": Color(0.46, 0.25, 0.13), "mane": Color(0.62, 0.4, 0.2), "skin": Color(0.2, 0.15, 0.13), "dapple": 0.05},
	"dapple": {"coat": Color(0.5, 0.49, 0.48), "points": Color(0.2, 0.19, 0.19), "mane": Color(0.3, 0.29, 0.285), "skin": Color(0.12, 0.105, 0.105), "dapple": 0.75},
	"black": {"coat": Color(0.115, 0.095, 0.088), "points": Color(0.075, 0.065, 0.062), "mane": Color(0.05, 0.045, 0.045), "skin": Color(0.085, 0.072, 0.07), "dapple": 0.08},
	"dun": {"coat": Color(0.62, 0.49, 0.32), "points": Color(0.13, 0.1, 0.08), "mane": Color(0.1, 0.08, 0.07), "skin": Color(0.13, 0.105, 0.1), "dapple": 0.05},
}
## The strands' picture holds this many strips side by side.
const STRIPS := 8

static var _index: Dictionary = {}
static var _bytes := PackedByteArray()
static var _mesh: ArrayMesh
static var _locks: Dictionary = {}
static var _hides: Dictionary = {}
static var _hairs: Dictionary = {}


static func index() -> Dictionary:
	if _index.is_empty():
		_index = JSON.parse_string(FileAccess.get_file_as_string(DIR + "horse.json"))
		_bytes = FileAccess.get_file_as_bytes(DIR + "horse.bin")
	return _index


static func _floats(name: String) -> PackedFloat32Array:
	var at: Array = index()["arrays"][name]
	return _bytes.slice(int(at[0]), int(at[0]) + int(at[1]) * 4).to_float32_array()


static func _points(name: String) -> PackedVector3Array:
	var f := _floats(name)
	var out := PackedVector3Array()
	out.resize(f.size() / 3)
	for i in out.size():
		out[i] = Vector3(f[i * 3], f[i * 3 + 1], f[i * 3 + 2])
	return out


## The skin of a horse, standing with his head toward -Z on y = 0, weighted
## to the joints of horse.json in their order.
static func mesh() -> ArrayMesh:
	if _mesh != null:
		return _mesh
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var at := _points("vertex")
	arrays[Mesh.ARRAY_VERTEX] = at
	arrays[Mesh.ARRAY_NORMAL] = _points("normal")
	var lie := _points("lie")
	var tangent := PackedFloat32Array()
	var own := PackedFloat32Array()
	tangent.resize(at.size() * 4)
	own.resize(at.size() * 4)
	for i in at.size():
		tangent[i * 4] = lie[i].x
		tangent[i * 4 + 1] = lie[i].y
		tangent[i * 4 + 2] = lie[i].z
		tangent[i * 4 + 3] = 1.0
		own[i * 4] = at[i].x
		own[i * 4 + 1] = at[i].y
		own[i * 4 + 2] = at[i].z
	arrays[Mesh.ARRAY_TANGENT] = tangent
	arrays[Mesh.ARRAY_CUSTOM0] = own
	var c: Array = index()["arrays"]["colour"]
	var colours := PackedColorArray()
	colours.resize(at.size())
	for i in at.size():
		var o := int(c[0]) + i * 4
		colours[i] = Color8(_bytes[o], _bytes[o + 1], _bytes[o + 2], _bytes[o + 3])
	arrays[Mesh.ARRAY_COLOR] = colours
	var b := int((index()["arrays"]["bones"] as Array)[0])
	var w := int((index()["arrays"]["weights"] as Array)[0])
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	bones.resize(at.size() * 4)
	weights.resize(at.size() * 4)
	for i in bones.size():
		bones[i] = _bytes[b + i]
		weights[i] = _bytes[w + i] / 255.0
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	var t: Array = index()["arrays"]["index"]
	var tri := PackedInt32Array()
	tri.resize(int(t[1]))
	for i in tri.size():
		tri[i] = _bytes.decode_u16(int(t[0]) + i * 2)
	arrays[Mesh.ARRAY_INDEX] = tri
	var importer := ImporterMesh.new()
	importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, null, "", Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	importer.generate_lods(25.0, 60.0, [])
	_mesh = importer.get_mesh()
	_mesh.custom_aabb = AABB(Vector3(-0.6, -0.1, -1.7), Vector3(1.2, 2.3, 2.9))
	return _mesh


## The locks of [param name] ("mane", "forelock" or "tail"), on the joints
## the skin under them is on.
static func locks(name: String) -> ArrayMesh:
	if _locks.has(name):
		return _locks[name]
	var line := _points(name)
	var rows: int = index()["rows"][name]
	var b := int((index()["arrays"][name + "_bones"] as Array)[0])
	var w := int((index()["arrays"][name + "_weights"] as Array)[0])
	var gather := Locks.new()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var wide: float = {"mane": 0.06, "forelock": 0.036, "tail": 0.07}[name]
	var many := line.size() / rows
	for i in many:
		if Game.lite and i % 3 == 2:
			continue
		var own := line.slice(i * rows, i * rows + rows)
		# Out: away from the middle of what it hangs on.
		var out := Vector3(own[rows / 2].x, 0.0, 0.0) + Vector3(0.0, 0.03, 0.0)
		if name == "forelock":
			out = Vector3(0.0, 0.5, -0.85)
		elif name == "tail":
			out = (own[rows / 2] - Vector3(0.0, own[rows / 2].y, 0.84)) + Vector3(0.0, 0.0, 0.004)
		gather.lock(own, wide * (0.8 + 0.5 * Sculpt.noise(i, 3.0)) * (1.25 if Game.lite else 1.0), out.normalized(), i % STRIPS, Sculpt.noise(i, 8.0),
			0.5 + 0.5 * Sculpt.noise(i, 5.0))
		for r in rows * 2:
			for k in 4:
				bones.append(_bytes[b + i * 4 + k])
				weights.append(_bytes[w + i * 4 + k] / 255.0)
	_locks[name] = gather.mesh(bones, weights)
	return _locks[name]


## The points of the bridle's strap [param name] on the horse at rest, and
## which way is out from the skin at each.
static func strap(name: String) -> Array[PackedVector3Array]:
	return [_points("strap_" + name), _points("strap_" + name + "_out")]


static func hide(coat: String) -> ShaderMaterial:
	if not _hides.has(coat):
		var look: Dictionary = COATS[coat]
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/coat.gdshader")
		for key: String in ["coat", "points", "skin"]:
			m.set_shader_parameter(key, look[key])
		m.set_shader_parameter("dapple", look["dapple"])
		_hides[coat] = m
	return _hides[coat]


static func hair(coat: String) -> ShaderMaterial:
	if not _hairs.has(coat):
		var c: Color = COATS[coat]["mane"]
		var m := ShaderMaterial.new()
		m.shader = Mats.shader("hair.gdshader")
		m.set_shader_parameter("strands", load("res://assets/bodies/hair/strands.png"))
		m.set_shader_parameter("hair_tint", Vector3(c.r, c.g, c.b))
		m.set_shader_parameter("detail_scale", 0.0 if Game.lite else 1.0)
		_hairs[coat] = m
	return _hairs[coat]


## Forgets them (for the harness).
static func reset() -> void:
	_mesh = null
	_locks.clear()
	_hides.clear()
	_hairs.clear()


## Locks of hair gathered into one mesh.
class Locks:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedFloat32Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()
	var index := PackedInt32Array()

	## A lock along [param line], [param wide] metres at its root, its face to
	## [param out]; [param seen] of the sky reaches it.
	func lock(line: PackedVector3Array, wide: float, out: Vector3, strip: int, tone: float, seen: float) -> void:
		var from := v.size()
		var rows := line.size()
		for r in rows:
			var k := float(r) / (rows - 1)
			var way := (line[mini(r + 1, rows - 1)] - line[maxi(r - 1, 0)]).normalized()
			var side := way.cross(out).normalized()
			var face := side.cross(way).normalized()
			var half := wide * 0.5 * (1.0 - 0.35 * k)
			for s in 2:
				# Rounded: its edges turn away.
				v.append(line[r] + side * half * (s * 2.0 - 1.0) - face * half * 0.25)
				n.append((face + side * (s * 2.0 - 1.0) * 0.45).normalized())
				t.append_array([way.x, way.y, way.z, 1.0])
				uv.append(Vector2((strip + 0.06 + 0.88 * s) / STRIPS, k))
				c.append(Color(seen * lerpf(0.55, 1.0, minf(k * 3.0, 1.0)), tone, k, 0.0))
		for r in rows - 1:
			var a := from + r * 2
			index.append_array([a, a + 2, a + 1, a + 1, a + 2, a + 3])

	func mesh(bones: PackedInt32Array, weights: PackedFloat32Array) -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = v
		arrays[Mesh.ARRAY_NORMAL] = n
		arrays[Mesh.ARRAY_TANGENT] = t
		arrays[Mesh.ARRAY_TEX_UV] = uv
		arrays[Mesh.ARRAY_COLOR] = c
		arrays[Mesh.ARRAY_BONES] = bones
		arrays[Mesh.ARRAY_WEIGHTS] = weights
		arrays[Mesh.ARRAY_INDEX] = index
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		m.custom_aabb = AABB(Vector3(-0.6, -0.1, -1.7), Vector3(1.2, 2.3, 2.9))
		return m
