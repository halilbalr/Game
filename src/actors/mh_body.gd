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
## Meshes are shared by every figure with that body; the colour of skin
## and hair comes from the material (see [method material]).

const DIR := "res://assets/bodies/"
## What each vertex of a head is (the bake's TAG_* values).
const TAG_SKIN := 0
const TAG_EYE := 1
const TAG_TEETH := 2
const TAG_TONGUE := 3
const TAG_LASH := 4
const TAG_CAVITY := 5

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
		if bool(b.get("female", false)) != female:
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

static func _paint(bytes: PackedByteArray) -> PackedColorArray:
	var n := bytes.size() / 3
	var out := PackedColorArray()
	out.resize(n)
	for i in n:
		# Paint is the skin's own light and dark (lips, the skin round the
		# eyes, a flush): 0.5 is the figure's skin tone, as the material says.
		out[i] = Color(bytes[i * 3] / 255.0, bytes[i * 3 + 1] / 255.0, bytes[i * 3 + 2] / 255.0, 0.95)
	return out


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
		arrays[Mesh.ARRAY_COLOR] = _paint(_own(body, "body_paint", 1))
		# The occlusion rides in UV2.y, as on the head (where UV2.x is the brows).
		var occ := occlusion(body, "body_ao", (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
		if not occ.is_empty():
			var uv2 := PackedVector2Array()
			uv2.resize(occ.size())
			for i in occ.size():
				uv2[i] = Vector2(0.0, occ[i])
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
	var drop := {}
	for k in idx.size():
		drop[idx[k]] = off[k]
	# The lower part of the face's skin, moved by the jaw or not.
	var low: Array[int] = []
	for i in pos.size():
		if int(tags[i]) == TAG_SKIN and pos[i].y < 0.12:
			low.append(i)
	for v in verts.size():
		var p := verts[v] - at
		if absf(p.x) > 0.1 or p.y > 0.1 or p.y < -0.09:
			continue
		var sum := Vector3.ZERO
		var share := 0.0
		var near := THROAT
		for i in low:
			var d := p.distance_to(pos[i])
			if d < THROAT:
				near = minf(near, d)
				var w := 1.0 / (d * d + 1e-7)
				sum += (drop.get(i, Vector3.ZERO) as Vector3) * w
				share += w
		if share > 0.0:
			out[v] = sum / share * (1.0 - smoothstep(0.0, THROAT, near))
	_throats[body] = out
	return out.duplicate()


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
	var spine := joint(body, "spine")
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var cols: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var shaded := arrays[Mesh.ARRAY_TEX_UV2] != null
	var uv2 := arrays[Mesh.ARRAY_TEX_UV2] as PackedVector2Array if shaded else PackedVector2Array()
	# The colour of the neck at the collar.
	var tone := Color(0, 0, 0, 0)
	var seen := 0.0
	for i in verts.size():
		var p := verts[i] - spine
		if absf(p.y - float(top[0])) < 0.02 and Vector2(p.x, p.z).length() < 0.1:
			tone += cols[i]
			seen += 1.0
	tone = tone / maxf(seen, 1.0) if seen > 0.0 else Color(0.5, 0.5, 0.5, 0.95)
	var chest := (manifest()["bones"] as Array).find("spine")
	var base := verts.size()
	var at := PackedVector3Array()
	for r in BREAST.x:
		for c in BREAST.y:
			var p := Sculpt.loft_point(rings, float(c) / BREAST.y, float(r) / (BREAST.x - 1))
			# It goes down under the cloth before it comes to the shoulder,
			# which moves with the arm.
			var past := maxf(absf(p.x) - BARE, 0.0)
			var skin := Garment.under(worn, Vector3(signf(p.x) * minf(absf(p.x), BARE), p.y - past, p.z),
				lerpf(UNDER, UNDER_SIDE, smoothstep(TO_SIDE.x, TO_SIDE.y, absf(p.x))))
			at.append(skin)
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
			if not near:
				at[r * BREAST.y + c] = Garment.under(worn, at[r * BREAST.y + c], HIDDEN)
	for r in BREAST.x:
		for c in BREAST.y:
			var along := at[r * BREAST.y + (c + 1) % BREAST.y] - at[r * BREAST.y + posmod(c - 1, BREAST.y)]
			var up := at[mini(r + 1, BREAST.x - 1) * BREAST.y + c] - at[maxi(r - 1, 0) * BREAST.y + c]
			var n := up.cross(along).normalized()
			var p := at[r * BREAST.y + c]
			if n.dot(p - Vector3(0.0, 0.3, 0.0)) < 0.0:
				n = -n
			verts.append(p + spine)
			norms.append(n)
			cols.append(tone)
			uv2.append(Vector2.ZERO)
			for k in 4:
				bones.append(chest if k == 0 else 0)
				weights.append(1.0 if k == 0 else 0.0)
	for r in BREAST.x - 1:
		for c in BREAST.y:
			var a := base + r * BREAST.y + c
			var b := base + r * BREAST.y + (c + 1) % BREAST.y
			for t: Array in [[a, b, a + BREAST.y], [b, b + BREAST.y, a + BREAST.y]]:
				# (Nor is there any skin at all where none of it can be seen.)
				if not t.any(func(i: int) -> bool: return shown[i - base]):
					continue
				# (Front faces are wound clockwise.)
				var out := (verts[t[1]] - verts[t[0]]).cross(verts[t[2]] - verts[t[0]]).dot(norms[t[0]])
				index.append(t[0])
				index.append(t[2] if out > 0.0 else t[1])
				index.append(t[1] if out > 0.0 else t[2])
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	arrays[Mesh.ARRAY_INDEX] = index
	if shaded:
		arrays[Mesh.ARRAY_TEX_UV2] = uv2


## How much of its girth a limb keeps where cloth hides it.
const HIDDEN_GIRTH := 0.76


## Draws the thighs (under a robe the shins too) and the upper arms in toward
## their bones where garment [param worn] covers them, and lets them out again
## to their full girth before its hem and cuffs.
static func _draw_in(body: String, verts: PackedVector3Array, bones: PackedInt32Array, weights: PackedFloat32Array, worn: Dictionary) -> void:
	var names: Array = manifest()["bones"]
	var hem := joint(body, "hips").y + float(worn.get("hem", -0.36))
	var robe := str(worn.get("kind", "tunic")) == "robe"
	# Each limb's two ends, where its cloth ends, and how far up from there it
	# is drawn in all the way: a sleeve is short.
	var lines := {}
	for side: String in ["l", "r"]:
		lines[names.find("thigh_" + side)] = [joint(body, "thigh_" + side), joint(body, "shin_" + side), hem, 0.15]
		lines[names.find("shin_" + side)] = [joint(body, "shin_" + side), joint(body, "ankle_" + side), hem, 0.15]
		var shoulder := joint(body, "arm_" + side)
		lines[names.find("arm_" + side)] = [shoulder, joint(body, "fore_" + side), shoulder.y - (0.19 if robe else 0.12), 0.075]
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
		var hidden := smoothstep(float(line[2]) + 0.03, float(line[2]) + float(line[3]), p.y)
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
	var cells := {}
	for p in _own(body, "head_pos", 4).to_vector3_array():
		var here := p + at
		var cell := Vector3i((here / CELL).floor())
		if not cells.has(cell):
			cells[cell] = []
		(cells[cell] as Array).append(here)
	for i in verts.size():
		var p := verts[i]
		if absf(p.x - at.x) > 0.12 or p.y < at.y - 0.12 or p.y > at.y + 0.12:
			continue
		var limb := false
		for k in 4:
			var b := bones[i * 4 + k]
			if weights[i * 4 + k] > 0.05 and b != head and b != chest:
				limb = true
		if limb:
			continue
		var near := WELD
		var cell := Vector3i((p / CELL).floor())
		for x in range(-2, 3):
			for y in range(-2, 3):
				for z in range(-2, 3):
					var there: Variant = cells.get(cell + Vector3i(x, y, z))
					if there != null:
						for q: Vector3 in there:
							near = minf(near, p.distance_to(q))
		var goes := (1.0 - smoothstep(0.002, WELD, near)) * smoothstep(0.004, 0.025, p.y - collar)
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
	var from := joint(body, "hips").y + float(worn.get("hem", -0.36)) + 0.17
	if str(worn.get("kind", "tunic")) == "robe":
		from = joint(body, "shin_l").y + 0.06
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
		elif arm > 0.02 and verts[i].y > shoulder.y - 0.06:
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
	for i in verts.size():
		var p := verts[i] - spine
		var over := p.y - float(ring[0])
		if over > TUCK or p.y < 0.0:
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
		var free := smoothstep(0.005, TUCK, over)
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
static func head_mesh(body: String) -> ArrayMesh:
	var key := "head:" + body
	if not _meshes.has(key):
		var t0 := Time.get_ticks_msec()
		var b := info(body)
		var pos := _own(body, "head_pos", 4).to_vector3_array()
		var nrm := _own(body, "head_nrm", 4).to_vector3_array()
		var col := _paint(_own(body, "head_paint", 1))
		var tags := _topo("head_tag", 1)
		var eyes: Dictionary = b.get("eyes", {})
		for i in tags.size():
			match int(tags[i]):
				TAG_EYE:
					col[i] = _eye_colour(pos[i], eyes)
				TAG_TEETH:
					col[i] = Color(0.86, 0.82, 0.7, 0.35)
				TAG_TONGUE:
					col[i] = Color(0.55, 0.26, 0.26, 0.15)
				TAG_LASH:
					# (Half is the hair's own colour; lashes are a good deal darker.)
					col[i] = Color(0.2, 0.19, 0.18, 0.85)
		var brow := _topo("head_brow", 1)
		var occ := occlusion(body, "head_ao", brow.size())
		var uv2 := PackedVector2Array()
		uv2.resize(brow.size())
		for i in brow.size():
			uv2[i] = Vector2(brow[i] / 255.0, occ[i] if not occ.is_empty() else 0.0)
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = pos
		arrays[Mesh.ARRAY_NORMAL] = nrm
		arrays[Mesh.ARRAY_COLOR] = col
		arrays[Mesh.ARRAY_TEX_UV2] = uv2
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
		_meshes[key] = _with_lods(arrays, blend)
		Humanoid.build_ms += Time.get_ticks_msec() - t0
	return _meshes[key]


## An eyeball's paint by where on it [param p] is: white, a dark brown iris
## ringed darker, the pupil black; alpha 0.45 marks it an eye for the
## shader (which turns it with the gaze).
static func _eye_colour(p: Vector3, eyes: Dictionary) -> Color:
	var e: Dictionary = eyes.get("l" if p.x < 0.0 else "r", {})
	var c: Array = e.get("centre", [0.0, 0.0, 0.0])
	var d := (p - Vector3(c[0], c[1], c[2])).normalized()
	var ang := acos(clampf(-d.z, -1.0, 1.0))
	if ang < 0.2:
		return Color(0.02, 0.015, 0.012, 0.45)
	if ang < 0.48:
		return Color(0.22, 0.13, 0.07, 0.45).darkened(0.4 * smoothstep(0.38, 0.48, ang))
	return Color(0.9, 0.87, 0.82, 0.45)


## The material for a figure's skin and head: the sculpted figures' own
## skin, tinted to [param skin] (and its brows and lashes to [param hair]).
## [param iris] is the colour of his eyes. One per body and colouring, shared.
static func material(body: String, skin_col: Color, hair: Color, iris := Color(0.34, 0.2, 0.1)) -> ShaderMaterial:
	var key := "%s:%s:%s:%s" % [body, skin_col.to_html(false), hair.to_html(false), iris.to_html(false)]
	if not _mats.has(key):
		var m := (Mats.get_mat(&"skin") as ShaderMaterial).duplicate() as ShaderMaterial
		m.set_shader_parameter("mh", true)
		m.set_shader_parameter("ao_strength", float(Data.tune("bodies.ao_strength", 0.85)))
		m.set_shader_parameter("ao_light", float(Data.tune("bodies.ao_light", 0.35)))
		m.set_shader_parameter("skin_tint", Vector3(skin_col.r, skin_col.g, skin_col.b))
		m.set_shader_parameter("hair_tint", Vector3(hair.r, hair.g, hair.b))
		m.set_shader_parameter("iris_tint", Vector3(iris.r, iris.g, iris.b))
		var e: Dictionary = info(body).get("eyes", {}).get("r", {})
		var c: Array = e.get("centre", [0.0285, 0.1386, -0.0854])
		m.set_shader_parameter("eye_at", Vector3(c[0], c[1], c[2]))
		m.set_shader_parameter("mouth_at", lip_line(body))
		# What the years have cut into the face stays there at rest.
		var years := smoothstep(0.4, 1.0, float(info(body).get("age", 0.0)))
		m.set_shader_parameter("worn", Vector4(0.45, 0.35, 0.6, 0.0) * years)
		_mats[key] = m
	return _mats[key]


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
## and [method FigureMesh._beard]). In the head joint's space. A beard
## carries the face's blend shapes, so that it goes with the jaw and mouth
## (see [constant BEARD_MOVES]); its edge thins out into the skin.
static func hair_mesh(body: String, look: Dictionary) -> ArrayMesh:
	var hair: Color = look.get("hair", Color(0.1, 0.07, 0.05))
	var helmet: String = look.get("helmet", "none")
	var covered := helmet in ["boar_tusk", "bronze_crest", "bronze_crest_tall", "bronze_gold", "anatolian", "leather"]
	# Under a veil it lies flat everywhere, and never shows through.
	var veiled := helmet == "veil"
	var long_hair: bool = look.get("long_hair", true)
	var beard: bool = look.get("beard", false)
	var skin_col: Color = look.get("skin", Color(0.7, 0.5, 0.36))
	var key := "hair:%s:%s:%s:%s:%s:%s" % [body, hair.to_html(false), long_hair, covered, veiled, skin_col.to_html(false)]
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
	# Which point of the face each point of the beard grows on, or -1.
	var root := PackedInt32Array()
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
					root.append(v if layer == 1 else -1)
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
		mesh = _with_lods(arrays, _beard_shapes(body, root, out_p.size(), out_n) if beard else [])
		mesh.surface_set_material(0, Mats.get_mat(&"scalp"))
	_meshes[key] = mesh
	Humanoid.build_ms += Time.get_ticks_msec() - t0
	return mesh


## Directions round the head at which [method bound] gives its reach.
const BOUND_STEPS := 48
static var _bounds: Dictionary = {}


## How far out a cord tied round the head of [param body] lies at height
## [param y] of the sculpted head's space (see [method to_sculpt]), drawn
## tight about brow and hair as [param look] wears it: one reach for each of
## [constant BOUND_STEPS] directions, from the brow round by +X.
static func bound(body: String, look: Dictionary, y: float) -> PackedFloat32Array:
	var key := "%s:%s:%.3f" % [body, look.get("long_hair", true), y]
	if _bounds.has(key):
		return _bounds[key]
	var cut := PackedVector2Array()
	var hair := hair_mesh(body, look)
	if hair.get_surface_count() > 0:
		var arrays := hair.surface_get_arrays(0)
		_cut(body, arrays[Mesh.ARRAY_VERTEX], arrays[Mesh.ARRAY_INDEX], y, cut)
	_cut(body, _own(body, "head_pos", 4).to_vector3_array(), _topo("head_index", 4).to_int32_array(), y, cut)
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
	_bounds[key] = out
	return out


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


## The face's blend shapes as they carry a beard whose points grow on the
## points [param root] of the head; a point of the scalp's hair (-1) stays.
static func _beard_shapes(body: String, root: PackedInt32Array, count: int, nrm: PackedVector3Array) -> Array:
	var blend := []
	for s: String in shapes():
		var moved := PackedVector3Array()
		moved.resize(count)
		if s in BEARD_MOVES:
			var idx := _own(body, "shape_%s_index" % s, 4).to_int32_array()
			var off := _own(body, "shape_%s_pos" % s, 4).to_vector3_array()
			var by := {}
			for k in idx.size():
				by[idx[k]] = off[k]
			for i in count:
				if root[i] >= 0 and by.has(root[i]):
					moved[i] = by[root[i]]
		var shape := []
		shape.resize(Mesh.ARRAY_MAX)
		shape[Mesh.ARRAY_VERTEX] = moved
		shape[Mesh.ARRAY_NORMAL] = nrm
		blend.append(shape)
	return blend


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
