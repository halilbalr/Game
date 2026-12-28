class_name Boulder
extends RefCounted
## Closed boulders and blocks of living rock: a lump split along flat faces,
## its edges worn round by weather. A photoscanned stone (see [Scans]) is open
## beneath and only as large as it was scanned; these stand clear of the
## ground, on one another, or as tall as a house.
##
## Every mesh fits a cube one metre wide with its middle at the origin:
## [codeblock]
## var rock := MeshInstance3D.new()
## rock.mesh = Boulder.mesh(4)
## rock.scale = Vector3(6.0, 7.0, 4.5)
## rock.material_override = isle.material
## [/codeblock]

## How many shapes there are; a seed beyond wraps round.
const SHAPES := 6
## Flat faces a boulder is split along.
const FACES := 13
## How sharp the edges between them are left (higher is sharper).
const EDGE := 22.0

static var _made: Dictionary = {}
## How high the crown of each level one lies (see [method level]).
static var _crowns: Dictionary = {}


## The boulder number [param seed_value].
static func mesh(seed_value: int) -> ArrayMesh:
	var which := posmod(seed_value, SHAPES)
	if not _made.has(which):
		_made[which] = _split(which)
	return _made[which]


## The same, but with a level crown for someone to stand on, whose middle lies
## [method crown] over the middle of the mesh.
static func level(seed_value: int) -> ArrayMesh:
	var which := SHAPES + posmod(seed_value, SHAPES)
	if not _made.has(which):
		_made[which] = _split(which)
	return _made[which]


## How high the crown of [method level] lies, in the mesh's own metre.
static func crown(seed_value: int) -> float:
	level(seed_value)
	return _crowns[SHAPES + posmod(seed_value, SHAPES)]


## Many boulders in one mesh: [param parts] holds a mesh and its transform,
## in turn.
static func joined(parts: Array) -> ArrayMesh:
	var at := PackedVector3Array()
	var normal := PackedVector3Array()
	var index := PackedInt32Array()
	for i in range(0, parts.size(), 2):
		var arrays := (parts[i] as ArrayMesh).surface_get_arrays(0)
		var xf: Transform3D = parts[i + 1]
		var turn := xf.basis.inverse().transposed()
		var from := at.size()
		at.append_array(xf * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array))
		for n: Vector3 in arrays[Mesh.ARRAY_NORMAL]:
			normal.append((turn * n).normalized())
		for k: int in arrays[Mesh.ARRAY_INDEX]:
			index.append(from + k)
	return _finished(at, normal, index)


## Stands boulders where [param xforms] say, every shape in turn, drawn with
## [param material] to [param range_end] m.
static func pile(parent: Node3D, xforms: Array[Transform3D], node_name: String, material: Material, range_end: float, shadow: bool) -> void:
	for i in SHAPES:
		var some: Array[Transform3D] = []
		for j in range(i, xforms.size(), SHAPES):
			some.append(xforms[j])
		if not some.is_empty():
			Clutter._scatter(parent, mesh(i), some, "%s_%d" % [node_name, i], range_end, shadow, 0.0, material)


## Forgets what was made (tests).
static func reset() -> void:
	_made.clear()
	_crowns.clear()


static func _split(which: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 401 + which * 17
	var faces: Array[Vector4] = []
	for i in FACES:
		# Spread evenly, then pushed about: no two faces alike, none missing.
		var up := 1.0 - 2.0 * (i + 0.5) / FACES
		var a := i * 2.39996 + rng.randf_range(-0.5, 0.5)
		var flat := sqrt(1.0 - up * up)
		var n := (Vector3(cos(a) * flat, up, sin(a) * flat) + Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3))).normalized()
		faces.append(Vector4(n.x, n.y, n.z, rng.randf_range(0.31, 0.5)))
	var is_level := which >= SHAPES
	if is_level:
		faces.append(Vector4(0.0, 1.0, 0.0, 0.33))
	var rough := FastNoiseLite.new()
	rough.seed = 77 + which
	rough.frequency = 1.7
	rough.fractal_octaves = 4
	var reach := func(d: Vector3) -> float:
		# The nearest of the faces that way, the corners between them rounded.
		var sum := 0.0
		for f in faces:
			var c := d.x * f.x + d.y * f.y + d.z * f.z
			if c > 0.05:
				sum += pow(c / f.w, EDGE)
		var r := pow(sum, -1.0 / EDGE)
		var worn := 0.11 * (1.0 - 0.8 * smoothstep(0.6, 0.95, d.y)) if is_level else 0.11
		return r * (1.0 + worn * rough.get_noise_3dv(d * 1.3))
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 40 if Game.lite else 72
	ball.rings = 20 if Game.lite else 36
	var arrays := ball.get_mesh_arrays()
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normal := PackedVector3Array()
	normal.resize(at.size())
	var least := Vector3.INF
	var most := -Vector3.INF
	for i in at.size():
		var d := at[i].normalized()
		var side := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
		var over := side.cross(d)
		const STEP := 0.035
		var p := d * (reach.call(d) as float)
		var ds := (d + side * STEP).normalized()
		var do := (d + over * STEP).normalized()
		var across := ds * (reach.call(ds) as float) - p
		var along := do * (reach.call(do) as float) - p
		var n := along.cross(across).normalized()
		normal[i] = n if n.dot(d) > 0.0 else -n
		at[i] = p
		least = least.min(p)
		most = most.max(p)
	var size := most - least
	var middle := (most + least) * 0.5
	for i in at.size():
		at[i] = (at[i] - middle) / size
		normal[i] = (normal[i] * size).normalized()
	if is_level:
		_crowns[which] = ((reach.call(Vector3.UP) as float) - middle.y) / size.y
	return _finished(at, normal, arrays[Mesh.ARRAY_INDEX])


static func _finished(at: PackedVector3Array, normal: PackedVector3Array, index: PackedInt32Array) -> ArrayMesh:
	var tint := PackedColorArray()
	tint.resize(at.size())
	tint.fill(Color.WHITE)
	var made := ImporterMesh.new()
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = at
	out[Mesh.ARRAY_NORMAL] = normal
	out[Mesh.ARRAY_COLOR] = tint
	out[Mesh.ARRAY_INDEX] = index
	made.add_surface(Mesh.PRIMITIVE_TRIANGLES, out)
	made.generate_lods(25.0, 60.0, [])
	return made.get_mesh()
