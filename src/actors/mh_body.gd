class_name MHBody
extends RefCounted
## Human bodies made from MakeHuman: a whole body of real anatomy (face,
## neck, arms and hands with fingers, legs and feet), skinned to a skeleton
## that the figure's own joints drive, so every pose, blow, fall and cut
## that [Humanoid] plays moves it. Baked offline by
## tools/makehuman/bake_bodies.py into assets/bodies/ (see NOTICE.md there);
## the clothes, armour, hair and helmets are still sculpted in code, cut to
## each body's measurements (see [FigureMesh]).
##
## Each body is two meshes: the skin, skinned (the neck and the limbs; the
## trunk is under the clothes and not drawn), and the head, rigid on the
## head's joint, with blend shapes for the face (see [constant SHAPES]).
## Meshes are shared by every figure with that body; the skin itself is a
## picture made from photographs for his sex and age (tools/makehuman/
## bake_skins.py), tinted by the material (see [method material]).

const DIR := "res://assets/bodies/"
## What each vertex of a head is (the bake's TAG_* values).
const TAG_SKIN := 0
const TAG_EYE := 1
const TAG_TEETH := 2
const TAG_TONGUE := 3
const TAG_LASH := 4
const TAG_GUM := 5
const SKINS := DIR + "skins/"
## Which brows each body has (brows.png's four: full, a woman's fine ones, a
## heavy man's, and shaped ones).
const BROWS := {"infant": 1, "man_a": 2, "man_b": 0, "man_c": 3, "man_d": 0, "old_man": 0, "woman_a": 1, "woman_b": 3, "old_woman": 1}

## How far the inner ends of the brows are lifted from where they are drawn, on
## a face at rest (mm): a woman's fine ones and the shaped ones are drawn so
## steep that a quiet face, and a grieving one, looked angry.
const BROW_REST := {"infant": 2.0, "man_a": 0.8, "man_c": 1.6, "woman_a": 2.4, "woman_b": 3.2, "old_woman": 2.6}
## How far a feeling draws them up beyond that, or down, over the bone (mm).
const BROW_UP := 2.6
const BROW_DOWN := 1.4

## The small child's body: given only to an outfit that names it.
const INFANT := "infant"

static var _manifest: Dictionary = {}
static var _ao: Dictionary = {}
static var _bytes: Dictionary = {}
static var _meshes: Dictionary = {}
static var _skins: Dictionary = {}
static var _mats: Dictionary = {}
## Off: every figure is sculpted as before (see [method use]).
static var enabled: bool = true


## The baked manifest (bones, shapes and every body), or empty if the
## bodies were not shipped.
static func manifest() -> Dictionary:
	if _manifest.is_empty() and FileAccess.file_exists(DIR + "bodies.json"):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + "bodies.json"))
		if parsed is Dictionary:
			_manifest = parsed
	return _manifest


## The baked occlusion's index (see tools/blender/bake_ao.py), or empty if
## it was not shipped.
static func ao_manifest() -> Dictionary:
	if _ao.is_empty() and FileAccess.file_exists(DIR + "ao.json"):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + "ao.json"))
		if parsed is Dictionary:
			_ao = parsed
	return _ao


## How shut in each vertex of [param body]'s [param part] ("body_ao" for
## the skin, "head_ao" for the head) is, 0 open to the sky to 1 in the
## mouth, as Blender baked it; empty when there is no bake for it or the
## bake no longer fits the mesh ([param count] vertices).
static func occlusion(body: String, part: String, count: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var b: Dictionary = ao_manifest().get("bodies", {}).get(body, {})
	if not b.has(part) or int((b[part] as Array)[1]) != count:
		return out
	var bytes := _slice(str(_ao["file"]), b, part, 1)
	out.resize(count)
	for i in count:
		out[i] = bytes[i] / 255.0
	return out


## True when MakeHuman bodies are to be drawn.
static func use() -> bool:
	return enabled and not manifest().is_empty()


## The names of the face's blend shapes, in order.
static func shapes() -> Array:
	return manifest().get("shapes", [])


## The baked entry of one body: joints, measurements, the head's fit.
static func info(body: String) -> Dictionary:
	return manifest().get("bodies", {}).get(body, {})


## Which body a look is drawn with: [code]look["body"][/code] if the outfit
## names one, else one of the pool for its sex and age, by variant.
static func pick(look: Dictionary) -> String:
	var bodies: Dictionary = manifest().get("bodies", {})
	var named := str(look.get("body", ""))
	if named != "" and bodies.has(named):
		return named
	var pool: Array = []
	var female: bool = look.get("female", false)
	var old: bool = look.get("old", false)
	for name: String in bodies:
		var b: Dictionary = bodies[name]
		if name == INFANT or bool(b.get("female", false)) != female:
			continue
		if (float(b.get("age", 0.5)) > 0.8) != old:
			continue
		pool.append(name)
	if pool.is_empty():
		return ""
	pool.sort()
	return pool[posmod(int(look.get("variant", 0)) + str(look.get("id", "")).hash(), pool.size())]


## A joint's place (metres, figure space, standing at rest).
static func joint(body: String, name: String) -> Vector3:
	var a: Array = info(body).get("joints", {}).get(name, [0.0, 0.0, 0.0])
	return Vector3(a[0], a[1], a[2])


static func _data(file: String) -> PackedByteArray:
	if not _bytes.has(file):
		_bytes[file] = FileAccess.get_file_as_bytes(DIR + file)
	return _bytes[file]


static func _slice(file: String, arrays: Dictionary, name: String, width: int) -> PackedByteArray:
	var at: Array = arrays[name]
	return _data(file).slice(int(at[0]), int(at[0]) + int(at[1]) * width)


static func _topo(name: String, width: int) -> PackedByteArray:
	var t: Dictionary = manifest()["topology"]
	return _slice(t["file"], t["arrays"], name, width)


static func _own(body: String, name: String, width: int) -> PackedByteArray:
	var b := info(body)
	return _slice(b["file"], b["arrays"], name, width)


# --- skeleton ------------------------------------------------------------------------

## Each bone's rest, in the skeleton's space (the figure standing, every
## joint unturned).
static func _rest(body: String, bone: String) -> Vector3:
	return joint(body, bone)


## The bones' parents: the figure's joints' own (see Humanoid.setup), and
## each finger from its knuckle and the knuckles from the hand.
const PARENTS := {"spine": "hips", "head": "spine", "arm_l": "spine", "fore_l": "arm_l", "hand_l": "fore_l",
	"arm_r": "spine", "fore_r": "arm_r", "hand_r": "fore_r", "thigh_l": "hips", "shin_l": "thigh_l",
	"thigh_r": "hips", "shin_r": "thigh_r"}


static func _parent(bone: String) -> String:
	if not bone.begins_with("finger"):
		return PARENTS.get(bone, "")
	# "finger3-2_r": finger 3, its second joint, the right hand.
	var side := bone.right(1)
	var k := int(bone.substr(6, 1))
	var seg := int(bone.substr(8, 1))
	if seg == 1:
		return "hand_" + side
	return "finger%d-%d_%s" % [k, seg - 1, side]


## A skeleton for [param body], at rest: its bones in the same tree as the
## figure's joints and where they are, so each joint's own transform is its
## bone's pose (see Humanoid._sync_bones).
static func skeleton(body: String) -> Skeleton3D:
	var sk := Skeleton3D.new()
	sk.name = "Body"
	var bones: Array = manifest()["bones"]
	for b: String in bones:
		sk.add_bone(b)
	for i in bones.size():
		var b: String = bones[i]
		var parent := _parent(b)
		var at := _rest(body, b)
		if parent != "":
			var pi := sk.find_bone(parent)
			sk.set_bone_parent(i, pi)
			at -= _rest(body, parent)
		sk.set_bone_rest(i, Transform3D(Basis.IDENTITY, at))
	sk.reset_bone_poses()
	return sk


## The binding of the skin to the skeleton: each bone's rest undone.
static func skin(body: String) -> Skin:
	if not _skins.has(body):
		var s := Skin.new()
		var bones: Array = manifest()["bones"]
		for i in bones.size():
			s.add_bind(i, Transform3D(Basis.IDENTITY, -_rest(body, bones[i])))
		_skins[body] = s
	return _skins[body]


# --- meshes --------------------------------------------------------------------------

static func _with_lods(arrays: Array, blend_shapes: Array = [], names: Array = []) -> ArrayMesh:
	var importer := ImporterMesh.new()
	importer.set_blend_shape_mode(Mesh.BLEND_SHAPE_MODE_RELATIVE)
	if names.is_empty() and not blend_shapes.is_empty():
		names = shapes()
	for s: String in names:
		importer.add_blend_shape(s)
	importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, blend_shapes)
	importer.generate_lods(25.0, 60.0, [])
	return importer.get_mesh()


## The skinned skin of [param body]: the neck, both arms with the hands and
## both legs with the feet. Shared by every figure with this body. Under
## garment [param under] (see [Garment]) the skin of the breast is added, for
## the opening of its neck, and the limbs are drawn in a little, so
## that no thigh comes through the cloth that lies on it.
static func skin_mesh(body: String, under: String = "") -> ArrayMesh:
	var key := "skin:" + body + (":" + under if under != "" else "")
	if not _meshes.has(key):
		var t0 := Time.get_ticks_msec()
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		var verts := _own(body, "body_pos", 4).to_vector3_array()
		var bones := _topo("body_bones", 4).to_int32_array()
		var weights := _topo("body_weights", 4).to_float32_array()
		_tuck_neck(body, verts, bones, weights)
		_weld_neck(body, verts, bones, weights)
		if under != "":
			_draw_in(body, verts, bones, weights, Garment.info(under))
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = _own(body, "body_nrm", 4).to_vector3_array()
		arrays[Mesh.ARRAY_TEX_UV] = _topo("body_uv", 4).to_vector2_array()
		# The occlusion rides in the red, as on the head; none of this is a face.
		var occ := occlusion(body, "body_ao", verts.size())
		var col := PackedColorArray()
		col.resize(verts.size())
		var uv2 := PackedVector2Array()
		uv2.resize(verts.size())
		uv2.fill(NO_FACE)
		for i in verts.size():
			col[i] = Color(occ[i] if not occ.is_empty() else 0.0, 0.0, 0.0, 0.0)
		arrays[Mesh.ARRAY_COLOR] = col
		arrays[Mesh.ARRAY_TEX_UV2] = uv2
		arrays[Mesh.ARRAY_BONES] = bones
		arrays[Mesh.ARRAY_WEIGHTS] = weights
		var index := _topo("body_index", 4).to_int32_array()
		if under != "":
			index = _uncovered(body, verts, bones, weights, index, Garment.info(under))
		arrays[Mesh.ARRAY_INDEX] = index
		if under != "":
			_add_breast(body, under, arrays)
		var jaw := []
		jaw.resize(Mesh.ARRAY_MAX)
		jaw[Mesh.ARRAY_VERTEX] = _throat_shape(body, arrays[Mesh.ARRAY_VERTEX])
		jaw[Mesh.ARRAY_NORMAL] = arrays[Mesh.ARRAY_NORMAL]
		_meshes[key] = _with_lods(arrays, [jaw], ["jaw"])
		Humanoid.build_ms += Time.get_ticks_msec() - t0
	return _meshes[key]


## How far from the head's edge the skin of the throat goes with the jaw (m).
const THROAT := 0.045


## How [param body] measures against a grown one: 1 but for the small child.
## Lengths given in metres for the grown are taken times this.
static func size_of(body: String) -> float:
	return joint(body, "hips").y / 0.93 if body == INFANT else 1.0


static var _throats: Dictionary = {}


## How far each point of the neck, [param verts], goes when the jaw of
## [param body] drops: with the chin where the two skins meet under it, and
## less and less down the throat. Without it a slit opens behind the chin of
## everyone who speaks.
static func _throat_shape(body: String, verts: PackedVector3Array) -> PackedVector3Array:
	if _throats.has(body):
		var known: PackedVector3Array = (_throats[body] as PackedVector3Array).duplicate()
		known.resize(verts.size())
		return known
	var out := PackedVector3Array()
	out.resize(verts.size())
	var pos := _own(body, "head_pos", 4).to_vector3_array()
	var tags := _topo("head_tag", 1)
	var idx := _own(body, "shape_jaw_index", 4).to_int32_array()
	var off := _own(body, "shape_jaw_pos", 4).to_vector3_array()
	var at := joint(body, "head")
	var size := size_of(body)
	var reach := THROAT * size
	var drop := {}
	for k in idx.size():
		drop[idx[k]] = off[k]
	# The lower part of the face's skin, moved by the jaw or not.
	var low: Array[int] = []
	for i in pos.size():
		if int(tags[i]) == TAG_SKIN and pos[i].y < 0.12 * size:
			low.append(i)
	for v in verts.size():
		var p := verts[v] - at
		if absf(p.x) > 0.1 or p.y > 0.1 * size or p.y < -0.09 * size:
			continue
		var sum := Vector3.ZERO
		var share := 0.0
		var near := reach
		for i in low:
			var d := p.distance_to(pos[i])
			if d < reach:
				near = minf(near, d)
				var w := 1.0 / (d * d + 1e-7)
				sum += (drop.get(i, Vector3.ZERO) as Vector3) * w
				share += w
		if share > 0.0:
			out[v] = sum / share * (1.0 - smoothstep(0.0, reach, near))
	_throats[body] = out
	return out.duplicate()


## Where on the plane of the face (UV2) lies what is no part of one.
const NO_FACE := Vector2(0.0, -1.0)
## The skin of the breast in the skin's picture: the hollow of the neck, and
## how much of the picture a metre across and a metre down is.
const BREAST_AT := Vector2(0.8424, 0.61)
const BREAST_SIZE := Vector2(0.26, 0.29)
## Rows and columns of the skin of the breast.
const BREAST := Vector2i(16, 48)
## How far out from the middle it is drawn (m).
const BARE := 0.11
## How far inside the cloth it lies at the opening (m), and how far where no
## opening shows it: the cloth over the collarbones goes with the arms, and
## comes in on the breast of one who lies with his arms crossed.
const UNDER := 0.013
## The same out by the shoulders, where the opening ends (m), and how far out
## from the middle the one passes into the other (m).
const UNDER_SIDE := 0.03
const TO_SIDE := Vector2(0.05, 0.085)
const HIDDEN := 0.055
## From where an open neck may be looked into: these ways out of it, each for
## the side it is on (no one looks in over the far shoulder).
const SEEN_FROM: Array[Vector3] = [Vector3(0, 1, 0), Vector3(0, 1, -1), Vector3(0, 1, 1), Vector3(1, 1, 0), Vector3(-1, 1, 0), Vector3(0, 0.3, -1)]


## Adds to the skin's [param arrays] the breast and shoulders of [param body]
## as the neck of garment [param worn] leaves them bare, just inside its cloth.
## (The bake keeps no trunk: it is always clothed.)
static func _add_breast(body: String, worn: String, arrays: Array) -> void:
	var trunk: Array = (info(body).get("fit", {}) as Dictionary).get("trunk", [])
	if trunk.size() < 5:
		return
	var rings := trunk.slice(trunk.size() - 5)
	# It begins inside the skin of the neck.
	var top: Array = (rings[-1] as Array).duplicate()
	for m in [1, 2, 3]:
		top[m] = float(top[m]) * 0.86
	rings[-1] = top
	var size := size_of(body)
	var spine := joint(body, "spine")
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var cols: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var uv2: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var chest := (manifest()["bones"] as Array).find("spine")
	var base := verts.size()
	var at := PackedVector3Array()
	for r in BREAST.x:
		for c in BREAST.y:
			var p := Sculpt.loft_point(rings, float(c) / BREAST.y, float(r) / (BREAST.x - 1))
			# It goes down under the cloth before it comes to the shoulder,
			# which moves with the arm.
			var past := maxf(absf(p.x) - BARE * size, 0.0)
			var skin := Garment.under(worn, Vector3(signf(p.x) * minf(absf(p.x), BARE * size), p.y - past, p.z),
				lerpf(UNDER, UNDER_SIDE, smoothstep(TO_SIDE.x * size, TO_SIDE.y * size, absf(p.x))) * size)
			at.append(skin)
	# Its last row is the lower edge of the neck's own skin, all the way round.
	# (Cloth that lies close about the neck pushes the rest in and down: with
	# nothing to hold on to it left a gap there, and the cloth's inside showed.)
	var edge := _neck_edge(body, verts, norms, uv)
	if not edge.is_empty():
		for i in range((BREAST.x - 1) * BREAST.y, at.size()):
			# (A little way up behind it: the two do not share their points.)
			var on: Array = edge[_at_angle(edge, at[i] + spine)]
			at[i] = (on[0] as Vector3) - spine - (on[1] as Vector3) * 0.002 + Vector3(0.0, 0.006, 0.0)
	# Deeper in, wherever neither it nor what is next to it can be seen past
	# the cloth and the neck.
	var faces := Garment.mesh(worn).get_faces()
	for i in index:
		faces.append(verts[i])
	var cloth := TriangleMesh.new()
	cloth.create_from_faces(faces)
	var seen_at := []
	var shown := []
	for p in at:
		var side := Vector3(p.x, 0.0, p.z - float(top[5]))
		seen_at.append(SEEN_FROM.any(func(way: Vector3) -> bool:
			return way.dot(side) > -0.02 and cloth.intersect_ray(p + spine, way.normalized()).is_empty()))
	for r in BREAST.x:
		for c in BREAST.y:
			var near := false
			for dr in range(maxi(r - 1, 0), mini(r + 2, BREAST.x)):
				for dc in range(-1, 2):
					near = near or seen_at[dr * BREAST.y + posmod(c + dc, BREAST.y)]
			shown.append(near)
			if not near and r < BREAST.x - 1:
				at[r * BREAST.y + c] = Garment.under(worn, at[r * BREAST.y + c], HIDDEN * size)
	# It goes round one way, so it faces out one way: which, is asked of all
	# of it at once. (Asked of each point it came out wrong where the skin is
	# drawn in, and a dark patch showed at the collar.)
	var facing := 0.0
	for r in BREAST.x:
		for c in BREAST.y:
			var along := at[r * BREAST.y + (c + 1) % BREAST.y] - at[r * BREAST.y + posmod(c - 1, BREAST.y)]
			var up := at[mini(r + 1, BREAST.x - 1) * BREAST.y + c] - at[maxi(r - 1, 0) * BREAST.y + c]
			var n := up.cross(along).normalized()
			var p := at[r * BREAST.y + c]
			facing += n.dot(Vector3(p.x, 0.04, p.z - 0.02))
			verts.append(p + spine)
			norms.append(n)
			cols.append(Color(0.0, 0.0, 0.0, 0.0))
			uv.append(BREAST_AT + Vector2(p.x, float(top[0]) - p.y) * BREAST_SIZE)
			uv2.append(NO_FACE)
			for k in 4:
				bones.append(chest if k == 0 else 0)
				weights.append(1.0 if k == 0 else 0.0)
	if facing < 0.0:
		for i in range(base, norms.size()):
			norms[i] = -norms[i]
	if not edge.is_empty():
		for i in range(base + (BREAST.x - 1) * BREAST.y, verts.size()):
			var on: Array = edge[_at_angle(edge, verts[i])]
			norms[i] = on[1]
			uv[i] = on[2]
	for r in BREAST.x - 1:
		for c in BREAST.y:
			var a := base + r * BREAST.y + c
			var b := base + r * BREAST.y + (c + 1) % BREAST.y
			for t: Array in [[a, b, a + BREAST.y], [b, b + BREAST.y, a + BREAST.y]]:
				# (Nor is there any skin at all where none of it can be seen.)
				if not t.any(func(i: int) -> bool: return shown[i - base]):
					continue
				# (Front faces are wound clockwise.)
				index.append(t[0])
				index.append(t[1] if facing > 0.0 else t[2])
				index.append(t[2] if facing > 0.0 else t[1])
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	arrays[Mesh.ARRAY_INDEX] = index
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2


## The lower edge of the neck's skin in [param verts]: each point of it as
## [position, normal, place in the picture, middle of the neck there].
static func _neck_edge(body: String, verts: PackedVector3Array, norms: PackedVector3Array, uv: PackedVector2Array) -> Array:
	var y := joint(body, "spine").y + float((info(body)["fit"] as Dictionary).get("neckline", 0.0))
	var edge := []
	var middle := Vector3.ZERO
	for i in verts.size():
		if absf(verts[i].y - y) < 0.0015 and absf(verts[i].x) < 0.1:
			edge.append([verts[i], norms[i], uv[i], 0.0])
			middle += verts[i]
	if edge.size() < 8:
		return []
	middle /= edge.size()
	for e: Array in edge:
		e[3] = middle
	return edge


## Which of [param edge] (see [method _neck_edge]) lies the same way as [param p].
static func _at_angle(edge: Array, p: Vector3) -> int:
	var middle: Vector3 = edge[0][3]
	var way := Vector2(p.x - middle.x, p.z - middle.z).normalized()
	var best := 0
	var most := -2.0
	for i in edge.size():
		var at: Vector3 = edge[i][0]
		var same := way.dot(Vector2(at.x - middle.x, at.z - middle.z).normalized())
		if same > most:
			most = same
			best = i
	return best


## How much of its girth a limb keeps where cloth hides it.
const HIDDEN_GIRTH := 0.76


## Draws the thighs (under a robe the shins too) and the upper arms in toward
## their bones where garment [param worn] covers them, and lets them out again
## to their full girth before its hem and cuffs.
static func _draw_in(body: String, verts: PackedVector3Array, bones: PackedInt32Array, weights: PackedFloat32Array, worn: Dictionary) -> void:
	var names: Array = manifest()["bones"]
	var hem := joint(body, "hips").y + float(worn.get("hem", -0.36))
	var robe := str(worn.get("kind", "tunic")) != "tunic"
	var size := size_of(body)
	# Each limb's two ends, where its cloth ends, and how far up from there it
	# is drawn in all the way: a sleeve is short.
	var lines := {}
	for side: String in ["l", "r"]:
		lines[names.find("thigh_" + side)] = [joint(body, "thigh_" + side), joint(body, "shin_" + side), hem, 0.15 * size]
		lines[names.find("shin_" + side)] = [joint(body, "shin_" + side), joint(body, "ankle_" + side), hem, 0.15 * size]
		var shoulder := joint(body, "arm_" + side)
		lines[names.find("arm_" + side)] = [shoulder, joint(body, "fore_" + side), shoulder.y - (0.19 if robe else 0.12) * size, 0.075 * size]
	for i in verts.size():
		var most := 0.0
		var bone := -1
		for k in 4:
			if weights[i * 4 + k] > most:
				most = weights[i * 4 + k]
				bone = bones[i * 4 + k]
		if not lines.has(bone):
			continue
		var line: Array = lines[bone]
		var p := verts[i]
		var hidden := smoothstep(float(line[2]) + 0.03 * size, float(line[2]) + float(line[3]), p.y)
		if hidden <= 0.0:
			continue
		var on := Geometry3D.get_closest_point_to_segment_uncapped(p, line[0], line[1])
		verts[i] = on + (p - on) * lerpf(1.0, HIDDEN_GIRTH, hidden)


## How far down from the head's own edge the neck still goes with it (m).
const WELD := 0.055


## Joins the neck to the head: where the two meet, the skin goes with the head
## altogether, and less and less below, so that no gap opens under the chin
## however far he throws his head back.
static func _weld_neck(body: String, verts: PackedVector3Array, bones: PackedInt32Array, weights: PackedFloat32Array) -> void:
	var names: Array = manifest()["bones"]
	var head := names.find("head")
	var chest := names.find("spine")
	var at := joint(body, "head")
	var trunk: Array = (info(body).get("fit", {}) as Dictionary).get("trunk", [])
	# (Inside the collar it stays with the chest: see _tuck_neck.)
	var collar := joint(body, "spine").y + float((trunk[-1] as Array)[0]) if not trunk.is_empty() else -INF
	# The head's points near its lower edge, by the 3 cm cell they lie in.
	const CELL := 0.03
	var size := size_of(body)
	var reach := WELD * size
	var cells := {}
	for p in _own(body, "head_pos", 4).to_vector3_array():
		var here := p + at
		var cell := Vector3i((here / CELL).floor())
		if not cells.has(cell):
			cells[cell] = []
		(cells[cell] as Array).append(here)
	for i in verts.size():
		var p := verts[i]
		if absf(p.x - at.x) > 0.12 or p.y < at.y - 0.12 * size or p.y > at.y + 0.12 * size:
			continue
		var limb := false
		for k in 4:
			var b := bones[i * 4 + k]
			if weights[i * 4 + k] > 0.05 and b != head and b != chest:
				limb = true
		if limb:
			continue
		var near := reach
		var cell := Vector3i((p / CELL).floor())
		for x in range(-2, 3):
			for y in range(-2, 3):
				for z in range(-2, 3):
					var there: Variant = cells.get(cell + Vector3i(x, y, z))
					if there != null:
						for q: Vector3 in there:
							near = minf(near, p.distance_to(q))
		var goes := (1.0 - smoothstep(0.002, reach, near)) * smoothstep(0.004 * size, 0.025 * size, p.y - collar)
		var had := 0.0
		for k in 4:
			if bones[i * 4 + k] == head:
				had += weights[i * 4 + k]
		if goes <= had:
			continue
		for k in 4:
			bones[i * 4 + k] = head if k == 0 else chest
			weights[i * 4 + k] = goes if k == 0 else (1.0 - goes if k == 1 else 0.0)


## The triangles of [param index] less those of the hips and thighs that
## garment [param worn] always hides, however he stands, sits or kneels.
static func _uncovered(body: String, verts: PackedVector3Array, bones: PackedInt32Array, weights: PackedFloat32Array,
		index: PackedInt32Array, worn: Dictionary) -> PackedInt32Array:
	var names: Array = manifest()["bones"]
	var legs: Array[int] = [names.find("hips"), names.find("thigh_l"), names.find("thigh_r")]
	var size := size_of(body)
	var from := joint(body, "hips").y + float(worn.get("hem", -0.36)) + 0.17 * size
	if str(worn.get("kind", "tunic")) != "tunic":
		from = joint(body, "shin_l").y + 0.06 * size
	var arms: Array[int] = [names.find("arm_l"), names.find("arm_r")]
	var shoulder := joint(body, "arm_l")
	var hidden := PackedByteArray()
	hidden.resize(verts.size())
	for i in verts.size():
		var leg := 0.0
		var arm := 0.0
		for k in 4:
			if bones[i * 4 + k] in legs:
				leg += weights[i * 4 + k]
			elif bones[i * 4 + k] in arms:
				arm += weights[i * 4 + k]
		if leg > 0.5:
			hidden[i] = 1 if verts[i].y > from else 0
		elif arm > 0.02 and verts[i].y > shoulder.y - 0.06 * size:
			# The shoulder, inside the sleeve.
			hidden[i] = 1
	var out := PackedInt32Array()
	for t in range(0, index.size(), 3):
		if hidden[index[t]] + hidden[index[t + 1]] + hidden[index[t + 2]] < 3:
			out.append(index[t])
			out.append(index[t + 1])
			out.append(index[t + 2])
	return out


## How far over the collar the skin of the neck is drawn in toward it (m).
const TUCK := 0.07


## Draws the skin of the neck in where it goes down through the collar of
## [param body]'s clothes, and holds it to the chest there. As it was baked
## it runs out over the shoulders, and its edge would lie on the cloth in
## two flaps, the more so when the head bows.
static func _tuck_neck(body: String, verts: PackedVector3Array, bones: PackedInt32Array, weights: PackedFloat32Array) -> void:
	var trunk: Array = (info(body).get("fit", {}) as Dictionary).get("trunk", [])
	if trunk.is_empty():
		return
	var ring: Array = trunk[-1]
	var spine := joint(body, "spine")
	var names: Array = manifest()["bones"]
	var chest := names.find("spine")
	var head := names.find("head")
	var size := size_of(body)
	for i in verts.size():
		var p := verts[i] - spine
		var over := p.y - float(ring[0])
		if over > TUCK * size or p.y < 0.0:
			continue
		var bows := -1
		var held := -1
		var limb := 0.0
		for k in 4:
			var b := bones[i * 4 + k]
			if weights[i * 4 + k] <= 0.0:
				held = k if held < 0 else held
			elif b == head:
				bows = k
			elif b == chest:
				held = k
			elif b > head:
				limb += weights[i * 4 + k]
		if limb > 0.5:
			continue
		var free := smoothstep(0.005 * size, TUCK * size, over)
		var at := Vector2(p.x / float(ring[1]), (p.z - float(ring[5])) / float(ring[3]))
		var room := lerpf(0.95, maxf(at.length(), 0.95), free * free * free)
		if at.length() > room:
			at = at.normalized() * room
			verts[i] = spine + Vector3(at.x * float(ring[1]), p.y, float(ring[5]) + at.y * float(ring[3]))
		if bows >= 0 and held >= 0:
			var gives := weights[i * 4 + bows] * (1.0 - free)
			weights[i * 4 + bows] -= gives
			weights[i * 4 + held] += gives
			bones[i * 4 + held] = chest


## The head of [param body], in its joint's space: face and skull, eyes,
## teeth, tongue and lashes, with the face's blend shapes.
## [param traits] is what is his own in it (see [method trait_names]).
## With [param one_eye] it is a Cyclops's (see [OneEye]).
static func head_mesh(body: String, traits: Dictionary = {}, one_eye: bool = false) -> ArrayMesh:
	var key := "head:" + body + ":" + face_key(traits) + (":one" if one_eye else "")
	if not _meshes.has(key):
		var t0 := Time.get_ticks_msec()
		var pos := _own(body, "head_pos", 4).to_vector3_array()
		var nrm := _own(body, "head_nrm", 4).to_vector3_array()
		if not traits.is_empty():
			_give_traits(traits, pos, nrm)
		var tags := _topo("head_tag", 1)
		var uv := _topo("head_uv", 4).to_vector2_array()
		var scalp := _topo("head_scalp", 1)
		var beard := _topo("head_beard", 1)
		var thin := _topo("head_thin", 1)
		var occ := occlusion(body, "head_ao", tags.size())
		var col := PackedColorArray()
		col.resize(tags.size())
		# (What it is, where it is not skin: see skin.gdshader.)
		for i in tags.size():
			match int(tags[i]):
				TAG_EYE:
					uv[i] = Vector2(2.5, 0.0)
				TAG_TEETH:
					uv[i] = Vector2(4.5, 0.0)
				TAG_TONGUE:
					uv[i] = Vector2(6.5, 0.0)
				TAG_LASH:
					# Along the lid from 0 to 1, a lower one's from 2.
					uv[i] = Vector2(8.0 + clampf(uv[i].x, 0.0, 2.999), uv[i].y)
				TAG_GUM:
					uv[i] = Vector2(12.5, 0.0)
			col[i] = Color(occ[i] if not occ.is_empty() else 0.0, scalp[i] / 255.0, thin[i] / 255.0, beard[i] / 255.0)
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = pos
		arrays[Mesh.ARRAY_NORMAL] = nrm
		arrays[Mesh.ARRAY_COLOR] = col
		arrays[Mesh.ARRAY_TEX_UV] = uv
		arrays[Mesh.ARRAY_TEX_UV2] = _topo("head_face", 4).to_vector2_array()
		arrays[Mesh.ARRAY_INDEX] = _topo("head_index", 4).to_int32_array()
		var blend := []
		for s: String in shapes():
			var idx := _own(body, "shape_%s_index" % s, 4).to_int32_array()
			var dp := _own(body, "shape_%s_pos" % s, 4).to_vector3_array()
			var dn := _own(body, "shape_%s_nrm" % s, 4).to_vector3_array()
			# Godot's relative blend shapes take positions as offsets from the
			# base, but whole normals.
			var sp := PackedVector3Array()
			sp.resize(pos.size())
			var sn := nrm.duplicate()
			for k in idx.size():
				sp[idx[k]] = dp[k]
				sn[idx[k]] = (nrm[idx[k]] + dn[k]).normalized()
			var shape := []
			shape.resize(Mesh.ARRAY_MAX)
			shape[Mesh.ARRAY_VERTEX] = sp
			shape[Mesh.ARRAY_NORMAL] = sn
			blend.append(shape)
		if one_eye:
			OneEye.make(arrays, blend, tags, eye_middle(body))
		_meshes[key] = _with_lods(arrays, blend)
		Humanoid.build_ms += Time.get_ticks_msec() - t0
	return _meshes[key]


## The points of the head of [param body], in its joint's space, with
## [param traits] of its own.
static func head_points(body: String, traits: Dictionary = {}) -> PackedVector3Array:
	var pos := _own(body, "head_pos", 4).to_vector3_array()
	if not traits.is_empty():
		_give_traits(traits, pos, PackedVector3Array())
	return pos


# --- one man's face from another's ----------------------------------------------------

## What a face may have more of (up to 1) or less of (down to -1) than its
## body's: "nose_hump", "jaw_wide", "lip_lower" and so on (TRAITS in
## tools/makehuman/bake_bodies.py). They move the face below the hair alone,
## so any head can wear them under any hair and helmet.
static func trait_names() -> Array:
	return (manifest().get("traits", {}) as Dictionary).get("names", [])


## A face's [param traits] as a word that is the same for the same face.
static func face_key(traits: Dictionary) -> String:
	var names := traits.keys()
	names.sort()
	var out := PackedStringArray()
	for n: String in names:
		if absf(float(traits[n])) > 0.004:
			out.append("%s%.2f" % [n, float(traits[n])])
	return ",".join(out)


## Moves the points [param pos] of a head, and the normals [param nrm] if
## there are any, to have [param traits].
static func _give_traits(traits: Dictionary, pos: PackedVector3Array, nrm: PackedVector3Array) -> void:
	var t: Dictionary = manifest().get("traits", {})
	if t.is_empty():
		return
	for n: String in traits:
		var much := clampf(float(traits[n]), -1.5, 1.5)
		var name := n + ("+" if much > 0.0 else "-")
		if absf(much) < 0.004 or not (t["arrays"] as Dictionary).has(name + "_index"):
			continue
		var idx := _slice(t["file"], t["arrays"], name + "_index", 2)
		var dp := _slice(t["file"], t["arrays"], name + "_pos", 2)
		var dn := _slice(t["file"], t["arrays"], name + "_nrm", 2)
		var kp := absf(much) * 1e-5
		var kn := absf(much) * 1e-4
		for k in idx.size() / 2:
			var i := idx.decode_u16(k * 2)
			var at := k * 6
			pos[i] += Vector3(dp.decode_s16(at), dp.decode_s16(at + 2), dp.decode_s16(at + 4)) * kp
			if i < nrm.size():
				nrm[i] += Vector3(dn.decode_s16(at), dn.decode_s16(at + 2), dn.decode_s16(at + 4)) * kn
	for i in nrm.size():
		nrm[i] = nrm[i].normalized()


## How the face's movement [param shape] moves the head of [param body]:
## point -> offset, for those it moves.
static func moved_points(body: String, shape: String) -> Dictionary:
	var idx := _own(body, "shape_%s_index" % shape, 4).to_int32_array()
	var off := _own(body, "shape_%s_pos" % shape, 4).to_vector3_array()
	var by := {}
	for k in idx.size():
		by[idx[k]] = off[k]
	return by


## The skin of one limb of [param body] alone, [param origin] (a place in the
## body) at its own, hung on bones numbered as [param names] lists them: for
## the hero's own arms and legs, as he sees them ([HeroArm], [HeroLeg]). Shared.
static func limb_mesh(body: String, names: PackedStringArray, origin: Vector3) -> ArrayMesh:
	var key := "limb:%s:%s" % [body, names[0]]
	if _meshes.has(key):
		return _meshes[key]
	var from := skin_mesh(body).surface_get_arrays(0)
	var t0 := Time.get_ticks_msec()
	var all: Array = manifest()["bones"]
	var own := {}
	for bone in names:
		own[all.find(bone)] = own.size()
	var bones: PackedInt32Array = from[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = from[Mesh.ARRAY_WEIGHTS]
	var index: PackedInt32Array = from[Mesh.ARRAY_INDEX]
	var at: PackedVector3Array = from[Mesh.ARRAY_VERTEX]
	# The limb's points are those that go mostly with its bones.
	var to := PackedInt32Array()
	to.resize(at.size())
	to.fill(-1)
	var kept := PackedInt32Array()
	var pos := PackedVector3Array()
	var b4 := PackedInt32Array()
	var w4 := PackedFloat32Array()
	for i in at.size():
		var share := 0.0
		for k in 4:
			if own.has(bones[i * 4 + k]):
				share += weights[i * 4 + k]
		if share < 0.5:
			continue
		to[i] = kept.size()
		kept.append(i)
		pos.append(at[i] - origin)
		for k in 4:
			var b := bones[i * 4 + k]
			b4.append(own.get(b, 0))
			w4.append(weights[i * 4 + k] / share if own.has(b) else 0.0)
	var tri := PackedInt32Array()
	for f in range(0, index.size(), 3):
		if to[index[f]] >= 0 and to[index[f + 1]] >= 0 and to[index[f + 2]] >= 0:
			tri.append_array([to[index[f]], to[index[f + 1]], to[index[f + 2]]])
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = pos
	for of: int in [Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_COLOR]:
		var some: Variant = from[of].duplicate()
		some.resize(kept.size())
		for i in kept.size():
			some[i] = from[of][kept[i]]
		out[of] = some
	out[Mesh.ARRAY_BONES] = b4
	out[Mesh.ARRAY_WEIGHTS] = w4
	out[Mesh.ARRAY_INDEX] = tri
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	# It is always near, and its box does not know how the limb is bent.
	mesh.custom_aabb = AABB(Vector3.ONE * -1.2, Vector3.ONE * 2.4)
	_meshes[key] = mesh
	Humanoid.build_ms += Time.get_ticks_msec() - t0
	return mesh


## The picture of [param body]'s skin (see [constant SKINS]), by sex and age.
static func skin_of(body: String) -> String:
	var b := info(body)
	var age := float(b.get("age", 0.5))
	if body == INFANT:
		# (The smoothest there is.)
		return "woman_young"
	return ("woman_" if bool(b.get("female", false)) else "man_") + ("old" if age > 0.8 else ("middle" if age >= 0.6 else "young"))


static func _picture(file: String) -> Texture2D:
	return load(SKINS + file) as Texture2D if ResourceLoader.exists(SKINS + file) else null


## The material for a figure's skin and head: the picture of his skin, tinted
## to [param skin_col], his brows and lashes and the roots of his hair to
## [param hair]. [param iris] is the colour of his eyes, [param beard] how
## much of a beard shows in the skin itself (0 none, a little on a shaven
## man, 1 under a full one). One per body and colouring, shared.
static func material(body: String, skin_col: Color, hair: Color, iris := Color(0.34, 0.2, 0.1), beard: float = 0.0, one_eye: bool = false, bald: bool = false) -> ShaderMaterial:
	var key := "%s:%s:%s:%s:%.2f:%s:%s" % [body, skin_col.to_html(false), hair.to_html(false), iris.to_html(false), beard, one_eye, bald]
	if not _mats.has(key):
		var m := (Mats.get_mat(&"mh_skin") as ShaderMaterial).duplicate() as ShaderMaterial
		var picture := skin_of(body)
		m.set_shader_parameter("skin_map", _picture(picture + ("_small.webp" if Game.phone else ".webp")))
		if not Game.phone:
			m.set_shader_parameter("relief_map", _picture(picture + "_relief.webp"))
			m.set_shader_parameter("pores_map", _picture("pores.png"))
		m.set_shader_parameter("folds_map", _picture("folds.png"))
		m.set_shader_parameter("brows_map", _picture("brows.png"))
		m.set_shader_parameter("eye_map", _picture("eye.webp"))
		var brow := Vector4.ZERO
		brow[int(BROWS.get(body, 0))] = 1.0
		m.set_shader_parameter("brow_pick", brow)
		m.set_shader_parameter("brow_lift", brow_lift(body, 0.0))
		m.set_shader_parameter("ao_strength", float(Data.tune("bodies.ao_strength", 0.85)))
		m.set_shader_parameter("ao_light", float(Data.tune("bodies.ao_light", 0.35)))
		m.set_shader_parameter("scatter", float(Data.tune("bodies.scatter", 1.0)))
		m.set_shader_parameter("relief_depth", float(Data.tune("bodies.relief", 1.0)))
		m.set_shader_parameter("pore_depth", float(Data.tune("bodies.pores", 1.0)))
		# Young skin is taut: it folds less, and smooths out again.
		m.set_shader_parameter("fold_depth", float(Data.tune("bodies.folds", 1.0)) * lerpf(0.55, 1.0, smoothstep(0.5, 0.8, float(info(body).get("age", 0.5)))))
		m.set_shader_parameter("skin_tint", Vector3(skin_col.r, skin_col.g, skin_col.b))
		m.set_shader_parameter("hair_tint", Vector3(hair.r, hair.g, hair.b))
		m.set_shader_parameter("iris_tint", Vector3(iris.r, iris.g, iris.b))
		m.set_shader_parameter("beard_hair", beard)
		m.set_shader_parameter("bald", 1.0 if bald else 0.0)
		var eye := eye_middle(body)
		m.set_shader_parameter("eye_at", eye)
		if one_eye:
			var great := OneEye.place(eye)
			m.set_shader_parameter("one_eye", Vector4(great.x, great.y, great.z, OneEye.BIG))
		m.set_shader_parameter("mouth_at", lip_line(body))
		# What the years have cut into the face stays there at rest.
		var years := smoothstep(0.55, 1.0, float(info(body).get("age", 0.0)))
		m.set_shader_parameter("worn", Vector4(0.3, 0.25, 0.4, 0.0) * years)
		m.set_shader_parameter("worn_low", Vector4(0.45, 0.0, 0.3, 0.4) * years)
		_mats[key] = m
	return _mats[key]


## How far the inner ends of [param body]'s brows are lifted (mm) when he
## feels [param inner] (see [constant FaceExpression.BROW_INNER]).
static func brow_lift(body: String, inner: float) -> float:
	return float(BROW_REST.get(body, 0.0)) + (BROW_UP if inner > 0.0 else BROW_DOWN) * inner


## The middle of the right eye of [param body], in its head's space.
static func eye_middle(body: String) -> Vector3:
	var e: Dictionary = info(body).get("eyes", {}).get("r", {})
	var c: Array = e.get("centre", [0.0285, 0.1386, -0.0854])
	return Vector3(c[0], c[1], c[2])


## Gives every skin the detail of the graphics setting (see [method Mats.set_detail]).
static func set_detail(scale: float) -> void:
	for key: String in _mats:
		(_mats[key] as ShaderMaterial).set_shader_parameter("detail_scale", scale)


## Drives bone [param bone] of [param sk] from [param joint], wherever in
## the scene the joint goes: for a limb cut off and flying (the bone is first
## loosed from its parent).
## Both must be in the scene.
static func drive(sk: Skeleton3D, bone: String, joint_node: Node3D) -> BoneAttachment3D:
	var ba := BoneAttachment3D.new()
	ba.name = "Drive_" + bone
	ba.use_external_skeleton = true
	joint_node.add_child(ba)
	ba.external_skeleton = ba.get_path_to(sk)
	var idx := sk.find_bone(bone)
	sk.set_bone_parent(idx, -1)
	ba.bone_idx = idx
	ba.override_pose = true
	# Set up, it went to where the bone was; it belongs on the joint.
	ba.transform = Transform3D.IDENTITY
	return ba



## Forgets every mesh and material (for the harness).
static func reset() -> void:
	_meshes.clear()
	_mats.clear()
	_skins.clear()
	_throats.clear()
	_bounds.clear()
	HairGroom.reset()


## Carries a point of this body's head (its joint's space) into the
## sculpted head's space ([FigureMesh], before Humanoid's 1.15), where
## hair, beards and helmets are worked out.
static func to_sculpt(body: String, p: Vector3) -> Vector3:
	var h: Dictionary = info(body).get("head", {})
	var s: Array = h.get("scale", [1.0, 1.0, 1.0])
	var o: Array = h.get("offset", [0.0, 0.0, 0.0])
	return Vector3((p.x - o[0]) / s[0], (p.y - o[1]) / s[1], (p.z - o[2]) / s[2])


## The transform that sets something sculpted for the old head (a helmet,
## locks of hair) on this body's head.
static func sculpt_fit(body: String) -> Transform3D:
	var h: Dictionary = info(body).get("head", {})
	var s: Array = h.get("scale", [1.0, 1.0, 1.0])
	var o: Array = h.get("offset", [0.0, 0.0, 0.0])
	return Transform3D(Basis.from_scale(Vector3(s[0], s[1], s[2])), Vector3(o[0], o[1], o[2]))


## The movements of the face a beard goes with: those of the jaw and mouth.
const BEARD_MOVES := ["jaw", "smile", "frown", "wide", "round", "press", "sneer", "chin", "grimace", "part", "smirk_l", "smirk_r", "bite", "pout"]
static var _lip_lines: Dictionary = {}


## Where the lips of [param body] meet, in the middle of the face (its
## head joint's space): between the lowest point of the front of the face
## that stays when the jaw drops and the highest that goes with it.
static func lip_line(body: String) -> Vector3:
	if _lip_lines.has(body):
		return _lip_lines[body]
	var pos := _own(body, "head_pos", 4).to_vector3_array()
	var tags := _topo("head_tag", 1)
	var idx := _own(body, "shape_jaw_index", 4).to_int32_array()
	var off := _own(body, "shape_jaw_pos", 4).to_vector3_array()
	var drop := {}
	for k in idx.size():
		drop[idx[k]] = -off[k].y
	var chin := float(info(body).get("head", {}).get("chin", 0.0))
	var front := 0.0
	for p in pos:
		if absf(p.x) < 0.004 and p.y > chin + 0.02 and p.y < chin + 0.06:
			front = minf(front, p.z)
	var above := Vector3(0.0, INF, 0.0)
	var below := Vector3(0.0, -INF, 0.0)
	for i in pos.size():
		var p := pos[i]
		if int(tags[i]) != TAG_SKIN or absf(p.x) > 0.004 or p.y < chin + 0.02 or p.y > chin + 0.07 or p.z > front + 0.012:
			continue
		var d := float(drop.get(i, 0.0))
		if d < 0.0015 and p.y < above.y:
			above = p
		elif d > 0.02 and p.y > below.y:
			below = p
	_lip_lines[body] = Vector3(0.0, (above.y + below.y) * 0.5, minf(above.z, below.z))
	return _lip_lines[body]


## Where the ears are on the sculpted skull seen from the side (z, y), and how
## far they reach from there: the baked heads are fitted to it.
const EAR_AT := Vector2(0.0055, 0.119)
const EAR_SIZE := Vector2(0.0155, 0.028)


## Hair on the scalp and, for a bearded look, a beard: shells over this
## head's own skin, thick where hair grows and sunk under it where none
## does (the sculpted head's rules for where, see [method FigureMesh._scalp]
## and [method FigureMesh._beard]). In the head joint's space. This is hair
## for those far off, whose mouths nobody sees move; near by it is drawn lock
## by lock (see [HairGroom]).
static func hair_mesh(body: String, look: Dictionary) -> ArrayMesh:
	var hair: Color = look.get("hair", Color(0.1, 0.07, 0.05))
	var helmet: String = look.get("helmet", "none")
	var covered := helmet in ["boar_tusk", "bronze_crest", "bronze_crest_tall", "bronze_gold", "anatolian", "leather"]
	# Under a veil it lies flat everywhere, and never shows through.
	var veiled := helmet == "veil"
	var long_hair: bool = look.get("long_hair", true)
	var beard: bool = look.get("beard", false)
	var skin_col: Color = look.get("skin", Color(0.7, 0.5, 0.36))
	var bald := HairGroom.style_of(look) == "bald"
	var key := "hair:%s:%s:%s:%s:%s:%s:%s" % [body, hair.to_html(false), long_hair, covered, veiled, skin_col.to_html(false), bald]
	if _meshes.has(key):
		return _meshes[key]
	var t0 := Time.get_ticks_msec()
	var pos := _own(body, "head_pos", 4).to_vector3_array()
	var nrm := _own(body, "head_nrm", 4).to_vector3_array()
	var tags := _topo("head_tag", 1)
	var idx := _topo("head_index", 4).to_int32_array()
	var h: Dictionary = info(body).get("head", {})
	var s: Array = h.get("scale", [1.0, 1.0, 1.0])
	var grow := (float(s[0]) + float(s[1]) + float(s[2])) / 3.0 / 1.15
	var mouth := lip_line(body) if beard else Vector3.ZERO
	# Where the lips sit on the sculpted head's beard map, and where they
	# are on this one: the beard is shifted to meet them.
	var mouth_dir := (to_sculpt(body, mouth) - FigureMesh.HEAD_C).normalized()
	var lift := -0.375 - mouth_dir.y
	var n := pos.size()
	var hair_m := PackedFloat32Array()
	hair_m.resize(n)
	var beard_m := PackedFloat32Array()
	beard_m.resize(n)
	var dirs := PackedVector3Array()
	dirs.resize(n)
	for i in n:
		if int(tags[i]) != TAG_SKIN:
			continue
		var on_skull := to_sculpt(body, pos[i])
		var d := (on_skull - FigureMesh.HEAD_C).normalized()
		dirs[i] = d
		# No hair grows on the ears: it lies behind them.
		var ear := smoothstep(1.0, 1.3, ((Vector2(on_skull.z, on_skull.y) - EAR_AT) / EAR_SIZE).length())
		hair_m[i] = FigureMesh._scalp(d, long_hair) * ear
		if bald:
			hair_m[i] *= 1.0 - HairGroom.bare_crown(pos[i])
		if beard:
			var db := Vector3(d.x, d.y + lift, d.z).normalized()
			# The lips stay bare, the lower fuller than the upper; under the
			# nose it is the moustache that grows, whatever the map says.
			var rise := pos[i].y - mouth.y
			var lip := Vector2(pos[i].x / 0.029, (rise + 0.0025) / (0.0105 if rise > -0.0025 else 0.0125)).length()
			var b := FigureMesh._beard(db)
			if pos[i].z < mouth.z + 0.035:
				var moustache := smoothstep(0.034, 0.02, absf(pos[i].x)) * smoothstep(0.022, 0.018, rise) * smoothstep(0.004, 0.008, rise)
				b = maxf(b, moustache) * smoothstep(0.92, 1.12, lip)
			beard_m[i] = b
	var out_p := PackedVector3Array()
	var out_n := PackedVector3Array()
	var out_c := PackedColorArray()
	var out_i := PackedInt32Array()
	for layer in 2:
		if layer == 1 and not beard:
			break
		var amount := hair_m if layer == 0 else beard_m
		var base := out_p.size()
		var map := PackedInt32Array()
		map.resize(n)
		map.fill(-1)
		# Black hair still shows grey and brown where the light runs along it.
		var tone := hair if layer == 0 or hair.get_luminance() >= 0.12 else hair.lerp(Color(0.26, 0.18, 0.13), 0.3)
		for t in range(0, idx.size(), 3):
			var a := idx[t]
			var b := idx[t + 1]
			var c := idx[t + 2]
			if maxf(amount[a], maxf(amount[b], amount[c])) < 0.02:
				continue
			if int(tags[a]) != TAG_SKIN or int(tags[b]) != TAG_SKIN or int(tags[c]) != TAG_SKIN:
				continue
			for v: int in [a, b, c]:
				if map[v] < 0:
					var d := dirs[v]
					var u := atan2(d.x, -d.z) / TAU
					var k := amount[v]
					var thick := 0.0
					if layer == 0:
						thick = 0.011 + 0.006 * (0.5 + 0.5 * sin(u * TAU * 11.0 + d.y * 7.0)) * (0.6 + 0.4 * sin(u * TAU * 3.0 + 1.3))
						thick += 0.006 * smoothstep(0.2, 0.9, d.y)
						if long_hair and d.y < 0.0:
							thick += 0.016 * smoothstep(0.0, -0.6, d.y)
						if veiled or (covered and d.y > -0.2):
							thick = minf(thick, 0.006)
						# Pressed flat where a band or a diadem goes round it.
						thick = minf(thick, lerpf(0.005, 0.03, smoothstep(0.016, 0.03, absf(to_sculpt(body, pos[v]).y - 0.191))))
					else:
						thick = 0.0025 + 0.009 * smoothstep(-0.35, -0.92, d.y) + 0.0018 * sin(u * 70.0) * sin(d.y * 28.0)
						# Curls: never one even depth.
						thick *= 0.65 + 0.7 * Sculpt.noise(floorf(u * 90.0), floorf(d.y * 40.0))
					var q := pos[v] + nrm[v] * lerpf(-0.003, thick * grow, smoothstep(0.0, 0.3, k) if layer == 1 else smoothstep(0.02, 0.7, k))
					if layer == 1:
						# A beard hangs a little below the jaw.
						q.y -= 0.012 * k * smoothstep(-0.55, -0.95, d.y)
					map[v] = out_p.size()
					out_p.append(q)
					out_n.append(nrm[v])
					var col := FigureMesh._streak(tone, u * (60.0 if layer == 0 else 64.0), 2.0 if layer == 0 else d.y * 6.0,
						0.3 if layer == 0 else 0.45)
					# Thinning into the skin at the edge, never a mask's rim.
					col = Color(skin_col, col.a).lerp(col, smoothstep(0.1, 0.75, k) if layer == 1 else smoothstep(0.0, 0.4, k))
					out_c.append(col)
			out_i.append(map[a])
			out_i.append(map[b])
			out_i.append(map[c])
		if out_p.size() == base:
			continue
	var mesh := ArrayMesh.new()
	if not out_i.is_empty():
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = out_p
		arrays[Mesh.ARRAY_NORMAL] = out_n
		arrays[Mesh.ARRAY_COLOR] = out_c
		arrays[Mesh.ARRAY_INDEX] = out_i
		mesh = _with_lods(arrays)
		mesh.surface_set_material(0, Mats.get_mat(&"scalp"))
	_meshes[key] = mesh
	Humanoid.build_ms += Time.get_ticks_msec() - t0
	return mesh


## Directions round the head at which [method bound] gives its reach.
const BOUND_STEPS := 48
static var _bounds: Dictionary = {}


## How thick the hair lies under a band drawn tight (m): bake_hair.py presses
## it to this.
const PRESSED := 0.0062


## How far out a cord tied round the head of [param body] lies at height
## [param y] of the sculpted head's space (see [method to_sculpt]), drawn
## tight about brow and hair: one reach for each of [constant BOUND_STEPS]
## directions, from the brow round by +X.
static func bound(body: String, y: float) -> PackedFloat32Array:
	var key := "%s:%.3f" % [body, y]
	if _bounds.has(key):
		return _bounds[key]
	var cut := PackedVector2Array()
	_cut(body, head_points(body), _topo("head_index", 4).to_int32_array(), y, cut)
	var tight := Geometry2D.convex_hull(cut)
	var out := PackedFloat32Array()
	out.resize(BOUND_STEPS)
	for k in BOUND_STEPS:
		var a := TAU * k / BOUND_STEPS
		var far := Vector2(sin(a), -cos(a))
		out[k] = 0.09
		for i in tight.size() - 1:
			var hit: Variant = Geometry2D.segment_intersects_segment(Vector2.ZERO, far, tight[i], tight[i + 1])
			if hit != null:
				out[k] = (hit as Vector2).length()
				break
		# Bare on the brow, over the hair from the temples back.
		out[k] += lerpf(0.0008, PRESSED, smoothstep(0.35, 0.8, absf(angle_difference(0.0, a)))) if y > 0.19 \
			else lerpf(0.0008, PRESSED, smoothstep(0.7, 1.2, absf(angle_difference(0.0, a))))
	_bounds[key] = out
	return out


## The line round the forearm of [param body] at height [param y] under its
## elbow, drawn tight as a strap lies on it: points (x, z) in the space of the
## arm that hangs down from the elbow.
static func arm_round(body: String, y: float, left: bool) -> PackedVector2Array:
	var key := "arm:%s:%.4f:%s" % [body, y, left]
	if _bounds.has(key):
		return _bounds[key]
	var from := limb_mesh(body, HeroArm.bones_of(left), joint(body, "fore_l" if left else "fore_r")).surface_get_arrays(0)
	var pos: PackedVector3Array = from[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = from[Mesh.ARRAY_INDEX]
	var cut := PackedVector2Array()
	for t in range(0, idx.size(), 3):
		for e in 3:
			var a := pos[idx[t + e]]
			var b := pos[idx[t + (e + 1) % 3]]
			if (a.y < y) != (b.y < y):
				var p := a.lerp(b, (y - a.y) / (b.y - a.y))
				cut.append(Vector2(p.x, p.z))
	var tight := Geometry2D.convex_hull(cut)
	_bounds[key] = tight
	return tight


## Adds to [param cut] the points (x, z) at which the triangles of a head's
## mesh cross the height [param y], all in the sculpted head's space.
static func _cut(body: String, pos: PackedVector3Array, idx: PackedInt32Array, y: float, cut: PackedVector2Array) -> void:
	var h: Dictionary = info(body).get("head", {})
	var level: float = y * float((h.get("scale", [1.0, 1.0, 1.0]) as Array)[1]) + float((h.get("offset", [0.0, 0.0, 0.0]) as Array)[1])
	for t in range(0, idx.size(), 3):
		for e in 3:
			var a := pos[idx[t + e]]
			var b := pos[idx[t + (e + 1) % 3]]
			if (a.y < level) != (b.y < level):
				var p := to_sculpt(body, a.lerp(b, (level - a.y) / (b.y - a.y)))
				cut.append(Vector2(p.x, p.z))


## Indices of the face's blend shapes (the bake's SHAPES, in order).
const S_JAW := 0
const S_SMILE := 1
const S_FROWN := 2
const S_WIDE := 3
const S_ROUND := 4
const S_BROWS_UP := 5
const S_BROWS_INNER := 6
const S_BROWS_DOWN := 7
const S_BLINK := 8
const S_EYES_WIDE := 9
const S_SQUINT := 10
const S_PRESS := 11
const S_SNEER := 12
const S_FLARE := 13
const S_CHIN := 14
const S_GRIMACE := 15
const S_PART := 16
const S_BROW_L := 17
const S_BROW_R := 18
const S_SMIRK_L := 19
const S_SMIRK_R := 20
## The lower lip against the upper teeth (f, v), the tongue's tip behind them
## (l, th), and the lips thrust out (oo, w): made for speech (see [Viseme]).
const S_BITE := 21
const S_TONGUE := 22
const S_POUT := 23
