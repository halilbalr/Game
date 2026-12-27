class_name Cord
extends MeshInstance3D
## A rope from one place to another, hanging in a bow by its slack: a horse's
## lead, a mooring line. Its ends are given in the world ([method span]) and
## may move every frame.

const SIDES := 6

var _pieces: int = 10
var _girth: float = 0.011
var _made: ArrayMesh = ArrayMesh.new()
var _from := Vector3.INF
var _to := Vector3.INF


## [param girth] is its radius (m), [param pieces] how many it is made of.
func _init(girth: float = 0.011, pieces: int = 10, color: Color = Color(0.46, 0.38, 0.26)) -> void:
	_girth = girth
	_pieces = pieces
	mesh = _made
	top_level = true
	var hemp := StandardMaterial3D.new()
	hemp.albedo_color = color
	hemp.roughness = 0.95
	material_override = hemp


## Hangs it from [param a] to [param b], [param slack] longer than the way
## between them (as a share of it).
func span(a: Vector3, b: Vector3, slack: float = 0.06) -> void:
	if a.distance_squared_to(_from) < 1e-6 and b.distance_squared_to(_to) < 1e-6:
		return
	_from = a
	_to = b
	global_transform = Transform3D(Basis.IDENTITY, a)
	var pts := PackedVector3Array()
	for i in _pieces + 1:
		pts.append(sag(b - a, float(i) / _pieces, slack))
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var index := PackedInt32Array()
	var run := 0.0
	for i in pts.size():
		var way := (pts[mini(i + 1, _pieces)] - pts[maxi(i - 1, 0)]).normalized()
		var side := way.cross(Vector3.UP if absf(way.y) < 0.95 else Vector3.RIGHT).normalized()
		var over := side.cross(way)
		if i > 0:
			run += pts[i].distance_to(pts[i - 1])
		for k in SIDES + 1:
			var ang := TAU * k / SIDES
			var n := side * cos(ang) + over * sin(ang)
			verts.append(pts[i] + n * _girth)
			norms.append(n)
			uvs.append(Vector2(float(k) / SIDES, run / (_girth * 9.0)))
			if i < _pieces and k < SIDES:
				var at := i * (SIDES + 1) + k
				index.append_array([at, at + 1, at + SIDES + 1, at + 1, at + SIDES + 2, at + SIDES + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = index
	_made.clear_surfaces()
	_made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


## Where a rope that goes [param way] lies at [param u] (0 to 1) of it, from
## its first end, when it has [param slack] to spare.
static func sag(way: Vector3, u: float, slack: float) -> Vector3:
	# (A shallow bow of depth d is longer than its chord c by 8 d² / 3 c².)
	var depth := way.length() * sqrt(maxf(slack, 0.0) * 3.0 / 8.0)
	return way * u - Vector3(0.0, 4.0 * depth * u * (1.0 - u), 0.0)
