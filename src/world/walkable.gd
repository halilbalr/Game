class_name Walkable
extends RefCounted
## Tidies a baked navigation mesh. A house is a hollow shell to the baker,
## and the floor within it walkable ground that no way leads to; a man
## fighting close up against the wall outside was at times nearest to that
## floor, looked for his way from there, and stood where he was for good.

## A patch no higher over the land than this (m) is a floor or the top of a
## platform, near enough to be taken for the ground beside it; a roof or the
## walk along a wall is higher.
const LOW := 2.2


## Takes out of [param mesh] every low patch that is not joined to the
## largest; [param height] gives the land, `func(x, z) -> float`.
static func drop_sealed(mesh: NavigationMesh, height: Callable) -> void:
	var points := mesh.vertices
	var polygons: Array[PackedInt32Array] = []
	for i in mesh.get_polygon_count():
		polygons.append(mesh.get_polygon(i))
	var patch := _patches(polygons)
	var area := {}
	var above := {}
	for i in polygons.size():
		var p := polygons[i]
		var a := 0.0
		var middle := points[p[0]] / p.size()
		for k in range(1, p.size()):
			middle += points[p[k]] / p.size()
			if k > 1:
				a += (points[p[k - 1]] - points[p[0]]).cross(points[p[k]] - points[p[0]]).length() * 0.5
		area[patch[i]] = float(area.get(patch[i], 0.0)) + a
		above[patch[i]] = float(above.get(patch[i], 0.0)) + a * (middle.y - float(height.call(middle.x, middle.z)))
	var widest := -1
	for id: int in area:
		if widest < 0 or area[id] > area[widest]:
			widest = id
	mesh.clear_polygons()
	for i in polygons.size():
		var id := patch[i]
		if id == widest or absf(float(above[id]) / maxf(area[id], 0.001)) > LOW:
			mesh.add_polygon(polygons[i])


## For each polygon the number of the patch it belongs to: those that share a
## side are of one patch.
static func _patches(polygons: Array[PackedInt32Array]) -> PackedInt32Array:
	var root := PackedInt32Array(range(polygons.size()))
	var sides := {}
	for i in polygons.size():
		var p := polygons[i]
		for k in p.size():
			var a := p[k]
			var b := p[(k + 1) % p.size()]
			var side := Vector2i(mini(a, b), maxi(a, b))
			if sides.has(side):
				root[_root_of(root, i)] = _root_of(root, sides[side])
			else:
				sides[side] = i
	for i in polygons.size():
		root[i] = _root_of(root, i)
	return root


static func _root_of(root: PackedInt32Array, i: int) -> int:
	while root[i] != i:
		i = root[i]
	return i
