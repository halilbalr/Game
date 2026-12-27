class_name OneEye
extends RefCounted
## The face of a Cyclops: a man's (see MHBody) with one great round eye in the
## middle of it, over the nose. His right eye, lids and lashes and brow, is
## taken with the skin about it, drawn [constant BIG] times as large and grown
## into the face where the two were; it blinks, narrows and turns as theirs do,
## since the movements of the face are carried over with it.

## How much larger than a man's.
const BIG := 2.0
## The skin taken with the eye (m from its middle, of a man's size): to each
## side, up to over the brow, and down.
const SIDE := 0.0325
const UP := 0.031
const DOWN := 0.0165
## Where, from the place between the eyes: up, and out of the face (m).
const HIGHER := 0.018
const OUT := 0.0045
## The part of that skin which keeps its own shape; the rest lies down into
## the face.
const OWN := 0.5
const GROWN := 0.88
const CELL := 0.0015


## Where the great eye's middle is, on a head whose right eye is at [param eye].
static func place(eye: Vector3) -> Vector3:
	return Vector3(0.0, eye.y + HIGHER, eye.z - OUT + 0.0156 * (BIG - 1.0))


## Rebuilds [param arrays] (the head's) and [param blend] (its movements'
## arrays, as MHBody.head_mesh makes them) with one eye. [param tags] says what
## each point is, [param eye] is the middle of the right eye.
static func make(arrays: Array, blend: Array, tags: PackedByteArray, eye: Vector3) -> void:
	var pos: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var nrm: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var col: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var uv2: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var n := pos.size()
	var at := place(eye)
	var face := _front(pos, nrm, index, tags, eye.z + 0.045)
	# Which points go with the eye, and where they come to lie.
	var new_of := PackedInt32Array()
	new_of.resize(n)
	new_of.fill(-1)
	var share := PackedFloat32Array()
	var from := PackedInt32Array()
	for i in n:
		var tag := int(tags[i])
		if tag != MHBody.TAG_SKIN and tag != MHBody.TAG_EYE and tag != MHBody.TAG_LASH:
			continue
		var d := pos[i] - eye
		if pos[i].x <= -0.009 or d.z > 0.02 and tag == MHBody.TAG_SKIN:
			continue
		var q := _far(Vector2(d.x, d.y))
		if q > 1.0 and tag == MHBody.TAG_SKIN:
			continue
		new_of[i] = n + from.size()
		from.append(i)
		share.append(1.0 if tag != MHBody.TAG_SKIN else 1.0 - smoothstep(OWN, GROWN, q))
	for k in from.size():
		var i := from[k]
		var own := at + (pos[i] - eye) * BIG
		var there := _depth(face, Vector2(own.x, own.y))
		pos.append(Vector3(own.x, own.y, lerpf(there.x + 0.0004, own.z, share[k])))
		nrm.append(nrm[i].lerp(_slope(face, Vector2(own.x, own.y)), 1.0 - share[k]).normalized())
		var c := col[i]
		col.append(Color(c.r, c.g * share[k], c.b, c.a * share[k]))
		uv.append(uv[i])
		uv2.append(uv2[i])
	# What is under it goes, with both his own eyes.
	var kept := PackedInt32Array()
	for t in range(0, index.size(), 3):
		var tri := [index[t], index[t + 1], index[t + 2]]
		var tag := int(tags[tri[0]])
		var mine := true
		var under := true
		for i: int in tri:
			mine = mine and new_of[i] >= 0
			under = under and pos[i].z < eye.z + 0.03 and _far((Vector2(pos[i].x - at.x, pos[i].y - at.y)) / BIG) < GROWN + 0.02
		if mine:
			for i: int in tri:
				kept.append(new_of[i])
		if tag == MHBody.TAG_EYE or tag == MHBody.TAG_LASH or (tag == MHBody.TAG_SKIN and under):
			continue
		for i: int in tri:
			kept.append(i)
	arrays[Mesh.ARRAY_VERTEX] = pos
	arrays[Mesh.ARRAY_NORMAL] = nrm
	arrays[Mesh.ARRAY_COLOR] = col
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_INDEX] = kept
	for shape: Array in blend:
		var sp: PackedVector3Array = shape[Mesh.ARRAY_VERTEX]
		var sn: PackedVector3Array = shape[Mesh.ARRAY_NORMAL]
		for k in from.size():
			var i := from[k]
			sp.append(sp[i] * BIG * share[k])
			sn.append(nrm[n + k].lerp(sn[i], share[k]).normalized())
		shape[Mesh.ARRAY_VERTEX] = sp
		shape[Mesh.ARRAY_NORMAL] = sn


## How far out [param d] is in the skin taken: 0 at the eye, 1 at its edge.
static func _far(d: Vector2) -> float:
	return Vector2(d.x / SIDE, d.y / (UP if d.y > 0.0 else DOWN)).length()


## The face from the front: the depth (z) of its skin in cells, with the hollows
## of the two eyes filled from the skin round them.
static func _front(pos: PackedVector3Array, nrm: PackedVector3Array, index: PackedInt32Array, tags: PackedByteArray, back: float) -> Dictionary:
	var cells := {}
	for t in range(0, index.size(), 3):
		if int(tags[index[t]]) != MHBody.TAG_SKIN:
			continue
		var a := pos[index[t]]
		var b := pos[index[t + 1]]
		var c := pos[index[t + 2]]
		if minf(a.z, minf(b.z, c.z)) > back or (nrm[index[t]].z + nrm[index[t + 1]].z + nrm[index[t + 2]].z) > 0.0:
			continue
		var lo := Vector2(minf(a.x, minf(b.x, c.x)), minf(a.y, minf(b.y, c.y)))
		var hi := Vector2(maxf(a.x, maxf(b.x, c.x)), maxf(a.y, maxf(b.y, c.y)))
		for gx in range(floori(lo.x / CELL), ceili(hi.x / CELL) + 1):
			for gy in range(floori(lo.y / CELL), ceili(hi.y / CELL) + 1):
				var w := Geometry3D.get_triangle_barycentric_coords(Vector3(gx * CELL, gy * CELL, 0.0), Vector3(a.x, a.y, 0.0), Vector3(b.x, b.y, 0.0), Vector3(c.x, c.y, 0.0))
				if w.x < -0.05 or w.y < -0.05 or w.z < -0.05 or not is_finite(w.x):
					continue
				var z := a.z * w.x + b.z * w.y + c.z * w.z
				var cell := Vector2i(gx, gy)
				if not cells.has(cell) or z < float(cells[cell]):
					cells[cell] = z
	return cells


## The depth of the face at [param at] (x), and how sure it is (y).
static func _depth(face: Dictionary, at: Vector2) -> Vector2:
	var sum := 0.0
	var many := 0.0
	var cell := Vector2i(roundi(at.x / CELL), roundi(at.y / CELL))
	for r in [1, 3, 6]:
		for dx in range(-r, r + 1):
			for dy in range(-r, r + 1):
				var z: Variant = face.get(cell + Vector2i(dx, dy))
				if z != null:
					sum += float(z)
					many += 1.0
		if many > 0.0:
			break
	return Vector2(sum / many if many > 0.0 else 0.0, many)


static func _slope(face: Dictionary, at: Vector2) -> Vector3:
	var e := CELL * 2.0
	var dx := (_depth(face, at + Vector2(e, 0)).x - _depth(face, at - Vector2(e, 0)).x) / (e * 2.0)
	var dy := (_depth(face, at + Vector2(0, e)).x - _depth(face, at - Vector2(0, e)).x) / (e * 2.0)
	return Vector3(dx, dy, -1.0).normalized()
