class_name Felling
extends Node3D
## A tree under the axe: a wedge that opens in its trunk, deeper at every
## stroke, with the pale wood bare inside it; then the trunk comes off its
## stump, each with its own half of the cut. All of it is made from the tree's
## own mesh (see [Arbor]), so trunk and stump keep their bark.

## How far past the trunk's middle the wedge goes in the end, in parts of the
## way out to the bark, and half its height at the mouth (m), first and last.
const PAST := 0.2
const GAPE := Vector2(0.05, 0.115)
## Rows of faces from the bottom of the wedge to its mouth, and across.
const ROWS := 14
const ACROSS := 10
## How far (m) above and below the cut the trunk is asked for its shape.
const ROUND_ABOUT := 0.4

static var _wood: ShaderMaterial

## The way out of the wedge, across the trunk, in the tree mesh's own space.
var way := Vector2(0.0, 1.0)
## How far out from the trunk's middle the wedge's bottom lies (m), and half
## its height for each metre outward.
var deep: float = 0.0
var opens: float = 0.0

var _tree: MeshInstance3D
var _bark: ShaderMaterial
var _surface: int = -1
## The trunk's triangles round about the cut, three points each.
var _shell := PackedVector3Array()
var _middle := Vector3.ZERO
var _upper: MeshInstance3D
var _lower: MeshInstance3D


## The axe will go into [param tree] at [param height] (m, its mesh's own).
func _init(tree: MeshInstance3D, height: float) -> void:
	_tree = tree
	name = "Felling"
	tree.add_child(self)
	for i in tree.mesh.get_surface_count():
		if tree.mesh.surface_get_material(i) == Arbor.bark_material():
			_surface = i
	_bark = Arbor.bark_material().duplicate() as ShaderMaterial
	_bark.shader = load("res://assets/shaders/bark_cut.gdshader")
	tree.set_surface_override_material(_surface, _bark)
	var arrays := tree.mesh.surface_get_arrays(_surface)
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i in range(0, index.size(), 3):
		var a := at[index[i]]
		var b := at[index[i + 1]]
		var c := at[index[i + 2]]
		if maxf(a.y, maxf(b.y, c.y)) > height - ROUND_ABOUT and minf(a.y, minf(b.y, c.y)) < height + ROUND_ABOUT and Vector2(a.x, a.z).length() < 0.9:
			_shell.append_array([a, b, c])
	var ring := _section(height)
	for p in ring:
		_middle += Vector3(p.x, 0.0, p.y) / maxi(ring.size(), 1)
	_middle.y = height
	_upper = _face_node()
	_lower = _face_node()


func _face_node() -> MeshInstance3D:
	var one := MeshInstance3D.new()
	add_child(one)
	return one


static func _wood_material() -> ShaderMaterial:
	if _wood == null:
		_wood = ShaderMaterial.new()
		_wood.shader = load("res://assets/shaders/cut_wood.gdshader")
	return _wood


## The outline of the trunk at the height [param y]: pairs of points (x, z).
func _section(y: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, _shell.size(), 3):
		var met := PackedVector2Array()
		for k in 3:
			var a := _shell[i + k]
			var b := _shell[i + (k + 1) % 3]
			if (a.y < y) != (b.y < y):
				var p := a.lerp(b, (y - a.y) / (b.y - a.y))
				met.append(Vector2(p.x, p.z))
		if met.size() == 2:
			out.append_array(met)
	return out


## The outline seen from the trunk's middle: x across the wedge, y out of it.
func _outline(y: float) -> PackedVector2Array:
	var side := Vector2(way.y, -way.x)
	var out := PackedVector2Array()
	for p in _section(y):
		var o := p - Vector2(_middle.x, _middle.z)
		out.append(Vector2(o.dot(side), o.dot(way)))
	return out


## From where to where the trunk goes across at [param out] in [param ring].
static func _width(ring: PackedVector2Array, out: float) -> Vector2:
	var lo := INF
	var hi := -INF
	for i in range(0, ring.size(), 2):
		var a := ring[i]
		var b := ring[i + 1]
		if (a.y < out) != (b.y < out):
			var s := lerpf(a.x, b.x, (out - a.y) / (b.y - a.y))
			lo = minf(lo, s)
			hi = maxf(hi, s)
	return Vector2(lo, hi) if lo <= hi else Vector2.INF


## How far the trunk reaches out of the wedge (y) and behind it (x) from its
## middle (m).
func reach() -> Vector2:
	var out := Vector2(INF, -INF)
	for p in _outline(_middle.y):
		out = Vector2(minf(out.x, p.y), maxf(out.y, p.y))
	return out


## A stroke from [param from] (the world's way from the trunk to the man): the
## wedge is now [param done] of what it will be (0 to 1).
func bite(from: Vector3, done: float) -> void:
	var local := _tree.global_basis.inverse() * from
	var now := Vector2(local.x, local.z).normalized()
	# (He may go round a little as he works: it stays the same cut.)
	if deep == 0.0 or now.dot(way) < 0.6:
		way = now
	var front := reach().y
	deep = lerpf(front, -PAST * front, done)
	opens = lerpf(GAPE.x, GAPE.y, done) / maxf(front - deep, 0.01)
	_say(_bark, 0.0)
	_upper.mesh = _face(1.0, false)
	_lower.mesh = _face(-1.0, false)


func _say(m: ShaderMaterial, part_: float) -> void:
	m.set_shader_parameter(&"cut_at", _middle)
	m.set_shader_parameter(&"cut_way", way)
	m.set_shader_parameter(&"cut_deep", deep)
	m.set_shader_parameter(&"cut_open", opens)
	m.set_shader_parameter(&"cut_part", part_)


## One side of the cut, the upper ([param up] 1) or the lower (-1): the slope
## of the wedge and, when it is [param parted], the wood that broke behind it.
func _face(up: float, parted: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(_wood_material())
	var ends := reach()
	var slope := Vector3(way.x * opens, -up, way.y * opens).normalized()
	# (As far out as the bark is at the wedge's mouth, above or below.)
	var mouth := 0.0
	for p in _outline(_middle.y + up * opens * (ends.y - deep)):
		mouth = maxf(mouth, p.y)
	var n := _sheet(st, 0, deep, mouth, up * opens, slope, up)
	if parted:
		n += _sheet(st, n, deep, ends.x, 0.0, Vector3(0.0, -up, 0.0), -up)
		_splinters(st, n, up)
	return st.commit()


## Lays a sheet of wood from [param from] to [param to] metres out, as wide as
## the trunk is there, rising by [param rise] a metre past the wedge's bottom;
## its rows close up toward the bark, where the outline turns fastest.
func _sheet(st: SurfaceTool, first: int, from: float, to: float, rise: float, normal: Vector3, up: float) -> int:
	var side := Vector2(way.y, -way.x)
	var last := Vector2.ZERO
	var level := _outline(_middle.y)
	for r in ROWS + 1:
		var left := 1.0 - float(r) / ROWS
		var out := lerpf(from, to, 1.0 - left * left * 0.995)
		var y := rise * (out - deep)
		var wide := _width(_outline(_middle.y + y) if rise != 0.0 else level, out)
		if not wide.is_finite():
			wide = Vector2.ONE * (last.x + last.y) * 0.5
		last = wide
		# (Into the bark by a hair, so nothing shows between them.)
		wide += Vector2(-0.004, 0.004)
		for c in ACROSS + 1:
			var s := lerpf(wide.x, wide.y, float(c) / ACROSS)
			var p := side * s + way * out
			st.set_normal(normal)
			st.set_uv(Vector2(s, out))
			st.set_uv2(Vector2(minf(s - wide.x, wide.y - s), 0.0))
			st.set_color(Color(lerpf(0.45, 1.0, clampf(absf(y) * 14.0, 0.0, 1.0)) if rise != 0.0 else 1.0, 1.0, 1.0))
			st.add_vertex(_middle + Vector3(p.x, y, p.y))
	for r in ROWS:
		for c in ACROSS:
			var a := first + r * (ACROSS + 1) + c
			var b := a + ACROSS + 1
			var quad := [a, b, a + 1, a + 1, b, b + 1] if up > 0.0 else [a, a + 1, b, a + 1, b + 1, b]
			for i: int in quad:
				st.add_index(i)
	return (ROWS + 1) * (ACROSS + 1)


## Where the last of the wood tore: long fibres standing from it.
func _splinters(st: SurfaceTool, first: int, up: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41 if up > 0.0 else 97
	var side := Vector2(way.y, -way.x)
	var ring := _outline(_middle.y)
	var back := reach().x
	var n := first
	for k in 16:
		var out := lerpf(back * 0.9, deep, rng.randf())
		var wide := _width(ring, out)
		if not wide.is_finite():
			continue
		var s := lerpf(wide.x, wide.y, rng.randf_range(0.08, 0.92))
		var tall := -up * rng.randf_range(0.03, 0.13)
		var half := rng.randf_range(0.006, 0.016)
		var p := side * s + way * out
		var foot := _middle + Vector3(p.x, 0.0, p.y)
		var tip := foot + Vector3(rng.randf_range(-0.012, 0.012), tall, rng.randf_range(-0.012, 0.012))
		for t in 3:
			var a0 := TAU * t / 3.0
			var a1 := TAU * (t + 1) / 3.0
			var p0 := foot + Vector3(cos(a0), 0.0, sin(a0)) * half
			var p1 := foot + Vector3(cos(a1), 0.0, sin(a1)) * half
			var normal := (p1 - p0).cross(tip - p0).normalized()
			if normal.dot((p0 + p1) * 0.5 - foot) < 0.0:
				normal = -normal
			var three := [p0, p1, tip]
			# (Seen from outside its corners go round with the clock.)
			if (p1 - p0).cross(tip - p0).dot(normal) > 0.0:
				three = [p1, p0, tip]
			for q: Vector3 in three:
				st.set_normal(normal)
				st.set_uv(Vector2(s, out))
				st.set_uv2(Vector2(0.05, 0.0))
				st.set_color(Color.WHITE)
				st.add_vertex(q)
				st.add_index(n)
				n += 1


## The trunk comes off: the tree keeps what is above the cut, and what stands
## is given back, to be put into the world where the tree stood.
func part() -> MeshInstance3D:
	_say(_bark, 1.0)
	var arrays := _tree.mesh.surface_get_arrays(_surface)
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var kept := PackedInt32Array()
	var top := _middle.y + 0.2
	for i in range(0, index.size(), 3):
		if minf(at[index[i]].y, minf(at[index[i + 1]].y, at[index[i + 2]].y)) < top:
			kept.append_array([index[i], index[i + 1], index[i + 2]])
	arrays[Mesh.ARRAY_INDEX] = kept
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var below := _bark.duplicate() as ShaderMaterial
	_say(below, -1.0)
	mesh.surface_set_material(0, below)
	var stump := MeshInstance3D.new()
	stump.name = "Stump"
	stump.mesh = mesh
	stump.custom_aabb = AABB(_middle - Vector3(1.5, _middle.y + 1.0, 1.5), Vector3(3.0, _middle.y + 1.5, 3.0))
	_upper.mesh = _face(1.0, true)
	_lower.mesh = _face(-1.0, true)
	remove_child(_lower)
	stump.add_child(_lower)
	return stump


## Where the trunk tips over as it goes, in the world: the far edge of the
## wood that still holds it.
func hinge() -> Vector3:
	var back := reach().x
	return _tree.global_transform * (_middle + Vector3(way.x * back, 0.0, way.y * back))
