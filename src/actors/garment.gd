class_name Garment
extends RefCounted
## Tunics and robes of real cloth: cut from straight pieces, sewn, let fall
## over each MakeHuman body and girt, by the small cloth simulation in
## tools/makehuman/bake_clothes.py (and, over a robe, a woman's veil), which writes assets/bodies/clothes.json
## and .bin. A garment is one skinned mesh on the figure's own skeleton, whose
## skirts have bones of their own (see [Skirts]). Meshes are shared by every
## figure of that body; the dye comes from the material.

const DIR := "res://assets/bodies/"
const SHADER := "garment.gdshader"

static var _manifest: Dictionary = {}
static var _raw: PackedByteArray = PackedByteArray()
static var _meshes: Dictionary = {}
static var _skins: Dictionary = {}
static var _mats: Dictionary = {}
## Off: the clothes are sculpted in code as before (see [FigureMesh]).
static var enabled: bool = true


## What was baked, or empty if it was not shipped.
static func manifest() -> Dictionary:
	if _manifest.is_empty() and FileAccess.file_exists(DIR + "clothes.json"):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + "clothes.json"))
		if parsed is Dictionary:
			_manifest = parsed
	return _manifest


## The garment [param look] is dressed in on [param body], as its key in the
## manifest ("man_a:tunic"), with [constant Corslet.WORN] after it when a
## corslet presses on it; or "" when his clothes are not of this kind: he
## wears plate, or nothing was baked for him.
static func of(body: String, look: Dictionary) -> String:
	var armor := str(look.get("armor", "none"))
	if not enabled or (armor != "none" and armor not in Corslet.KINDS):
		return ""
	var key := "%s:%s" % [body, "smock" if body == MHBody.INFANT else ("robe" if look.get("robe", false) else "tunic")]
	if not (manifest().get("garments", {}) as Dictionary).has(key):
		return ""
	return key if armor == "none" else key + Corslet.WORN


## The veil for [param look] on [param body], or "" when she wears none or none
## was baked for her.
static func veil_of(body: String, look: Dictionary) -> String:
	if str(look.get("helmet", "none")) != "veil" or of(body, look) == "" or not look.get("robe", false):
		return ""
	var key := body + ":veil"
	return key if (manifest().get("garments", {}) as Dictionary).has(key) else ""


## The veil's cloth in the dye of [param look]: its crest's colour, edged in
## its kilt's.
static func veil_material(look: Dictionary) -> ShaderMaterial:
	return material({"tunic": look["crest"], "kilt": look["kilt"], "border": 0})


## What the bake says of garment [param key].
static func info(key: String) -> Dictionary:
	return (manifest().get("garments", {}) as Dictionary).get(key.trim_suffix(Corslet.WORN), {})


static func _slice(key: String, name: String, width: int) -> PackedByteArray:
	if _raw.is_empty():
		_raw = FileAccess.get_file_as_bytes(DIR + str(manifest()["file"]))
	var at: Array = info(key)["arrays"][name]
	return _raw.slice(int(at[0]), int(at[0]) + int(at[1]) * width)


## Where each of the skirts' bones turns, from the hips' joint: those round
## the hips on the line between the hip joints, those of a robe's hem at the
## knees. Bone k stands k / 8 of the way round from the front to his left.
static func pivots(body: String) -> Array[Vector3]:
	var hips := MHBody.joint(body, "hips")
	var thigh := MHBody.joint(body, "thigh_l") - hips
	var knee := MHBody.joint(body, "shin_l") - hips
	var out: Array[Vector3] = []
	var around := int(manifest().get("around", 8))
	for low in 2:
		for k in around:
			var at := thigh if low == 0 else knee
			out.append(Vector3(clampf(-sin(TAU * k / around) * 0.16, thigh.x, -thigh.x), at.y, at.z))
	return out


## Hangs the surface [param arrays], made about the hips' joint, on the bones
## round the hips of [param body] (and at its knees, when it is [param long]),
## as the bake does with cloth: from the thighs' joints down it goes over from
## the hips to the two bones it hangs between.
static func hang(arrays: Array, body: String, long: bool) -> void:
	var hips := MHBody.joint(body, "hips")
	var thigh := MHBody.joint(body, "thigh_l").y - hips.y
	var knee := MHBody.joint(body, "shin_l").y - hips.y
	var size := MHBody.size_of(body)
	var first := (MHBody.manifest()["bones"] as Array).size()
	var on := (MHBody.manifest()["bones"] as Array).find("hips")
	var around := int(manifest().get("around", 8))
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	bones.resize(at.size() * 4)
	weights.resize(at.size() * 4)
	for i in at.size():
		var p := at[i]
		var t := smoothstep(0.0, 1.0, (thigh + 0.03 * size - p.y) / (0.2 * size))
		var low := smoothstep(0.0, 1.0, (knee + 0.09 * size - p.y) / (0.18 * size)) if long else 0.0
		var f := fposmod(atan2(-p.x, -p.z), TAU) / TAU * around
		var k := int(f) % around
		var s := smoothstep(0.0, 1.0, f - floorf(f))
		# (Four bones to a point: past the knee the hips have no share left.)
		var held := t * low
		bones[i * 4] = on if held < 0.5 else first + around + (k + 1) % around
		weights[i * 4] = 1.0 - t if held < 0.5 else t * low * s
		bones[i * 4 + 1] = first + k
		weights[i * 4 + 1] = t * (1.0 - s) * (1.0 - low)
		bones[i * 4 + 2] = first + (k + 1) % around
		weights[i * 4 + 2] = t * s * (1.0 - low)
		bones[i * 4 + 3] = first + around + k
		weights[i * 4 + 3] = t * low * (1.0 if held < 0.5 else 1.0 - s)
		at[i] = p + Vector3(0.0, hips.y, hips.z)
	arrays[Mesh.ARRAY_VERTEX] = at
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights


## The sleeves have a bone each: a loose sleeve goes where the arm goes, but does
## not turn with it when it is twisted, or its opening would swing round the arm
## and let it out through the cloth.
const SLEEVES: Array[String] = ["sleeve_l", "sleeve_r"]
const ARMS: Array[String] = ["arm_l", "arm_r"]


## Adds the skirts' bones to a skeleton made by [method MHBody.skeleton], and
## the sleeves' after them.
static func add_bones(sk: Skeleton3D, body: String) -> void:
	var hips := sk.find_bone("hips")
	var at := pivots(body)
	var around := at.size() / 2
	for i in at.size():
		var low := i >= around
		sk.add_bone(("hem%d" if low else "skirt%d") % (i % around))
		var bone := sk.get_bone_count() - 1
		var parent := bone - around if low else hips
		sk.set_bone_parent(bone, parent)
		var rest := Transform3D(Basis.IDENTITY, at[i] - at[i - around] if low else at[i])
		sk.set_bone_rest(bone, rest)
		sk.set_bone_pose(bone, rest)
	for i in SLEEVES.size():
		var arm := sk.find_bone(ARMS[i])
		sk.add_bone(SLEEVES[i])
		var bone := sk.get_bone_count() - 1
		sk.set_bone_parent(bone, sk.get_bone_parent(arm))
		sk.set_bone_rest(bone, sk.get_bone_rest(arm))
		sk.set_bone_pose(bone, sk.get_bone_rest(arm))


## How a sleeve is turned when its arm is turned by [param arm]: down along it
## the shortest way. (An arm straight up can be come to from any side: there it
## goes with the arm altogether.)
static func sleeve_turn(arm: Basis) -> Quaternion:
	var turn := arm.get_rotation_quaternion()
	var way := turn * Vector3.DOWN
	return Quaternion(Vector3.DOWN, way).slerp(turn, smoothstep(0.55, 0.95, way.y))


## Gives the sleeves of [param sk] their pose, once its arms have theirs.
static func pose_sleeves(sk: Skeleton3D, first: int) -> void:
	for i in SLEEVES.size():
		var arm := sk.find_bone(ARMS[i])
		sk.set_bone_pose_position(first + i, sk.get_bone_pose_position(arm))
		sk.set_bone_pose_rotation(first + i, sleeve_turn(Basis(sk.get_bone_pose_rotation(arm))))


## The arms before him, for which the cloth was let fall a second time (see
## REACH in the bake): how far up from hanging (radians). Drawn there by the
## bones alone it goes in under the skin at the front of the shoulder, and the
## sleeve gapes; each side of it has a shape that puts it right.
const REACH := 1.3
const REACHES: Array[String] = ["reach_l", "reach_r"]


## How much of that shape an arm turned by [param arm] asks for, 0 to 1.
static func reach(arm: Quaternion) -> float:
	var way := arm * Vector3.DOWN
	var out := Vector2(way.x, way.z)
	var before := maxf(-out.normalized().y, 0.0) if out.length() > 1e-4 else 0.0
	return clampf(acos(clampf(-way.y, -1.0, 1.0)) / REACH, 0.0, 1.0) * before


## Gives [param cloth] its shape for the arms of [param sk].
static func pose_reach(cloth: MeshInstance3D, sk: Skeleton3D) -> void:
	if cloth.get_blend_shape_count() == 0:
		return
	for i in REACHES.size():
		var k := reach(sk.get_bone_pose_rotation(sk.find_bone(ARMS[i])))
		var was := cloth.get_blend_shape_value(i)
		if absf(k - was) > 0.01 or (k == 0.0 and was != 0.0):
			cloth.set_blend_shape_value(i, k)


## The binding of the cloth to that skeleton.
static func skin(body: String) -> Skin:
	if not _skins.has(body):
		var s := Skin.new()
		var bones: Array = MHBody.manifest()["bones"]
		var hips := MHBody.joint(body, "hips")
		var at := pivots(body)
		for i in bones.size():
			# (What the bake gives the arms is the sleeves'.)
			var sleeve := ARMS.find(str(bones[i]))
			s.add_bind(i if sleeve < 0 else bones.size() + at.size() + sleeve, Transform3D(Basis.IDENTITY, -MHBody.joint(body, bones[i])))
		for i in at.size():
			s.add_bind(bones.size() + i, Transform3D(Basis.IDENTITY, -(hips + at[i])))
		_skins[body] = s
	return _skins[body]


## The mesh of garment [param key]. [param without] names arms cut off
## ("arm_l", "arm_r"): their sleeves are gone with them, and what is left holds
## to the breast.
static func mesh(key: String, without: Array[StringName] = []) -> ArrayMesh:
	var id := key + "".join(without)
	if _meshes.has(id):
		return _meshes[id]
	var t0 := Time.get_ticks_msec()
	var body := str(info(key)["body"])
	var pos := _slice(key, "pos", 2)
	var nrm := _slice(key, "nrm", 1)
	var uv := _slice(key, "uv", 2)
	var edge := _slice(key, "edge", 1)
	var fold := _slice(key, "fold", 1)
	var bone := _slice(key, "bones", 1)
	var weight := _slice(key, "weights", 1)
	var pressed := key.ends_with(Corslet.WORN)
	var trunk := Corslet.rings(body, Corslet.PRESSED) if pressed else []
	var arms: Array[int] = [(MHBody.manifest()["bones"] as Array).find("arm_l"), (MHBody.manifest()["bones"] as Array).find("arm_r")]
	var n := fold.size()
	var spine := MHBody.joint(body, "spine")
	var names: Array = MHBody.manifest()["bones"]
	var chest := names.find("spine")
	var gone: Array[int] = []
	for w in without:
		gone.append(names.find(str(w)))
	var sleeve := PackedFloat32Array()
	sleeve.resize(n)
	var p := PackedVector3Array()
	p.resize(n)
	var m := PackedVector3Array()
	m.resize(n)
	var at := PackedVector2Array()
	at.resize(n)
	var rim := PackedVector2Array()
	rim.resize(n)
	# How fast a corslet holds it (see [method Corslet.hold]).
	var grip := PackedFloat32Array()
	grip.resize(n)
	var own := PackedFloat32Array()
	own.resize(n * 4)
	var bones := PackedInt32Array()
	bones.resize(n * 4)
	var weights := PackedFloat32Array()
	weights.resize(n * 4)
	for i in n:
		p[i] = Vector3(pos.decode_s16(i * 6), pos.decode_s16(i * 6 + 2), pos.decode_s16(i * 6 + 4)) * 0.0001
		m[i] = Vector3(nrm.decode_s8(i * 3), nrm.decode_s8(i * 3 + 1), nrm.decode_s8(i * 3 + 2)).normalized()
		at[i] = Vector2(uv.decode_s16(i * 4), uv.decode_s16(i * 4 + 2)) * 0.001
		rim[i] = Vector2(edge[i * 3], minf(edge[i * 3 + 1], edge[i * 3 + 2])) * 0.001
		# Where it is on the body, whatever the pose: for blood, and the grain.
		var here := p[i] - spine
		own[i * 4] = here.x
		own[i * 4 + 1] = here.y
		own[i * 4 + 2] = here.z
		own[i * 4 + 3] = fold[i] / 127.5 - 1.0
		for k in 4:
			var b := int(bone[i * 4 + k])
			var w := weight[i * 4 + k] / 255.0
			if b in gone:
				sleeve[i] += w
				b = chest
			bones[i * 4 + k] = b
			weights[i * 4 + k] = w
		if pressed:
			var arm := 0.0
			for k in 4:
				arm += weights[i * 4 + k] if bones[i * 4 + k] in arms else 0.0
			var tucked := Corslet.tuck(body, trunk, here) if arm > 0.15 else here
			var held := Corslet.hold(body, here, arm) if tucked == here else 1.0
			here = tucked
			grip[i] = held
			p[i] = spine + Corslet.press(trunk, here, held)
			# (What it holds stays with the breast when an arm is raised.)
			if held > 0.5:
				for k in 4:
					if bones[i * 4 + k] in arms:
						bones[i * 4 + k] = chest
	var shapes := _reaches(key, m, at, grip, without)
	var raw := _slice(key, "index", 2)
	var index := PackedInt32Array()
	for t in range(0, raw.size() / 2, 3):
		var a := raw.decode_u16(t * 2)
		var b := raw.decode_u16(t * 2 + 2)
		var c := raw.decode_u16(t * 2 + 4)
		if gone.is_empty() or sleeve[a] + sleeve[b] + sleeve[c] < 1.6:
			index.append(a)
			index.append(b)
			index.append(c)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = p
	arrays[Mesh.ARRAY_NORMAL] = m
	arrays[Mesh.ARRAY_TEX_UV] = at
	arrays[Mesh.ARRAY_TEX_UV2] = rim
	arrays[Mesh.ARRAY_CUSTOM0] = own
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	arrays[Mesh.ARRAY_INDEX] = index
	var importer := ImporterMesh.new()
	if not shapes.is_empty():
		importer.set_blend_shape_mode(Mesh.BLEND_SHAPE_MODE_RELATIVE)
		for s in REACHES:
			importer.add_blend_shape(s)
	importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, shapes, {}, null, "", Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	importer.generate_lods(35.0, 60.0, [])
	_meshes[id] = importer.get_mesh()
	Humanoid.build_ms += Time.get_ticks_msec() - t0
	return _meshes[id]


## The shapes of garment [param key] for arms stretched before him, left and
## right (see [constant REACH]).
static func _reaches(key: String, nrm: PackedVector3Array, at: PackedVector2Array, held: PackedFloat32Array, without: Array[StringName]) -> Array:
	if not (info(key)["arrays"] as Dictionary).has("reach"):
		return []
	var off := _slice(key, "reach", 2)
	var turned := _slice(key, "reach_nrm", 1)
	var made := []
	for s in ARMS.size():
		var p := PackedVector3Array()
		p.resize(nrm.size())
		var m := nrm.duplicate()
		if StringName(ARMS[s]) not in without:
			for i in nrm.size():
				# (The two meet at the middle of the breast.)
				var k := smoothstep(-0.05, 0.05, at[i].x * (-1.0 if s == 0 else 1.0)) * (1.0 - held[i])
				if k > 0.0:
					p[i] = Vector3(off.decode_s16(i * 6), off.decode_s16(i * 6 + 2), off.decode_s16(i * 6 + 4)) * 0.0001 * k
					m[i] = nrm[i].lerp(Vector3(turned.decode_s8(i * 3), turned.decode_s8(i * 3 + 1), turned.decode_s8(i * 3 + 2)).normalized(), k).normalized()
		var shape := []
		shape.resize(Mesh.ARRAY_MAX)
		shape[Mesh.ARRAY_VERTEX] = p
		shape[Mesh.ARRAY_NORMAL] = m
		made.append(shape)
	return made


## Points of each garment's cloth by the cell of so many metres they lie in,
## for [method over].
const CELL := 0.04
static var _cells: Dictionary = {}


## [param p] (from the spine's joint), moved off garment [param key] so that it
## lies at least [param off] metres outside the cloth: for what is worn over it.
static func over(key: String, p: Vector3, off: float = 0.012) -> Vector3:
	return _clear_of(key, p, off, 1.0)


## Puts what is worn over garment [param key] under the name [param outer]:
## its corners [param at], three to a face (from the spine's joint). A cloak
## laid over it lies beyond both (see [method beyond]).
static func layer(outer: String, key: String, at: PackedVector3Array, middle: Vector3) -> void:
	if _reach.has(outer):
		return
	var reach := PackedFloat32Array()
	reach.resize(ROUND * DOWN)
	var put := func(p: Vector3) -> void:
		var bin := _bin(p - middle)
		var i := posmod(roundi(bin.x), ROUND) + clampi(roundi(bin.y), 0, DOWN - 1) * ROUND
		reach[i] = maxf(reach[i], (p - middle).length())
	for i in range(0, at.size() - 2, 3):
		var mid := (at[i] + at[i + 1] + at[i + 2]) / 3.0
		for k in 3:
			put.call(at[i + k])
			put.call((at[i + k] + at[i + (k + 1) % 3]) * 0.5)
		put.call(mid)
	over(key, Vector3.ZERO)
	for patch: Array in (_cells[key] as Dictionary).values():
		put.call(patch[0])
	# As far as the furthest beside it, then evened: cloth spans what is hollow.
	for wide in 2:
		var was := reach.duplicate()
		for y in DOWN:
			for x in ROUND:
				var most := 0.0
				var sum := 0.0
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						var there := was[posmod(x + dx, ROUND) + clampi(y + dy, 0, DOWN - 1) * ROUND]
						most = maxf(most, there)
						sum += there / 9.0
				reach[x + y * ROUND] = most if wide == 0 else maxf(sum, was[x + y * ROUND])
	_reach[outer] = [middle, reach]


## How finely the way out from a man's middle is told apart, round him and
## from above him down, and how far it is to the outside of all he wears.
const ROUND := 60
const DOWN := 30
static var _reach: Dictionary = {}


static func _bin(way: Vector3) -> Vector2:
	return Vector2(atan2(way.x, way.z) / TAU * ROUND, acos(clampf(way.y / maxf(way.length(), 1e-4), -1.0, 1.0)) / PI * (DOWN - 1))


## [param p], moved out from his middle till it lies [param off] metres beyond
## all that is worn by the name [param outer] (see [method layer]).
static func beyond(outer: String, p: Vector3, off: float) -> Vector3:
	var middle: Vector3 = _reach[outer][0]
	var reach: PackedFloat32Array = _reach[outer][1]
	var bin := _bin(p - middle)
	var x := floori(bin.x)
	var y := mini(floori(bin.y), DOWN - 2)
	var row := func(at: int) -> float:
		return lerpf(reach[posmod(x, ROUND) + at * ROUND], reach[posmod(x + 1, ROUND) + at * ROUND], bin.x - x)
	var far := lerpf(row.call(y), row.call(y + 1), bin.y - y) + off
	var way := p - middle
	return p if way.length() >= far else middle + way.normalized() * far


## The mean point and normal of [param at] and [param out] in each 4 cm cell.
static func _patches(at: PackedVector3Array, out: PackedVector3Array) -> Dictionary:
	var made := {}
	for i in at.size():
		var cell := Vector3i((at[i] / CELL).floor())
		if not made.has(cell):
			made[cell] = [Vector3.ZERO, Vector3.ZERO, 0]
		var sum: Array = made[cell]
		sum[0] += at[i]
		sum[1] += out[i]
		sum[2] += 1
	for cell: Vector3i in made:
		var sum: Array = made[cell]
		made[cell] = [sum[0] / float(sum[2]), (sum[1] as Vector3).normalized()]
	return made


## [param p] (from the spine's joint), moved in under garment [param key] so
## that it lies at least [param off] metres inside the cloth: for the skin.
static func under(key: String, p: Vector3, off: float = 0.012) -> Vector3:
	return _clear_of(key, p, off, -1.0)


## [param p] moved [param off] metres clear of the cloth on one [param side]
## of it: 1 outside, -1 inside.
static func _clear_of(key: String, p: Vector3, off: float, side: float) -> Vector3:
	if not _cells.has(key):
		var at := PackedVector3Array()
		var out := PackedVector3Array()
		var spine := MHBody.joint(str(info(key)["body"]), "spine")
		var arrays := mesh(key).surface_get_arrays(0)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		# (Not the sleeves: what lies on the shoulders does not go down the arms.)
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var names: Array = MHBody.manifest()["bones"]
		var arms := [names.find("arm_l"), names.find("arm_r")]
		for i in verts.size():
			var arm := 0.0
			for k in 4:
				if bones[i * 4 + k] in arms:
					arm += weights[i * 4 + k]
			if arm > 0.45:
				continue
			at.append(verts[i] - spine)
			out.append(norms[i])
		_cells[key] = _patches(at, out)
	var cells: Dictionary = _cells[key]
	for pass_ in 3:
		var at_cell := Vector3i((p / CELL).floor())
		var deepest := 0.0
		var out := Vector3.ZERO
		for x in range(-2, 3):
			for y in range(-2, 3):
				for z in range(-2, 3):
					var here: Variant = cells.get(at_cell + Vector3i(x, y, z))
					if here == null:
						continue
					var n: Vector3 = here[1] * side
					var to := p - (here[0] as Vector3)
					# How far short of clear it is of this patch of cloth, if
					# it lies over or under it and not off to its side.
					var short := off - to.dot(n)
					if (to - n * to.dot(n)).length() < CELL and short > deepest and short < 0.12:
						deepest = short
						out = n * short
		if deepest <= 0.0005:
			break
		p += out
	return p


## The cloth in the dye of [param look]: its tunic's colour, bordered in its
## kilt's. One for each pair of colours, shared.
## A "fleece" it is no cloth but a shaggy hide, the wool outward.
static func material(look: Dictionary) -> ShaderMaterial:
	var cloth: Color = look["tunic"]
	if look.get("fleece", false):
		return Fur.material(cloth, 0.03, 0.02, false, look["kilt"])
	var trim: Color = look["kilt"]
	var border := int(look.get("border", 1))
	var key := "%s:%s:%d" % [cloth.to_html(false), trim.to_html(false), border]
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = Mats.shader(SHADER)
		m.set_shader_parameter("cloth_tint", Vector3(cloth.r, cloth.g, cloth.b))
		m.set_shader_parameter("trim_tint", Vector3(trim.r, trim.g, trim.b))
		m.set_shader_parameter("border", border)
		m.set_shader_parameter("detail_scale", 0.0 if Game.lite else 1.0)
		_mats[key] = m
	return _mats[key]


## Forgets every mesh and material (for the harness).
static func reset() -> void:
	_meshes.clear()
	_cells.clear()
	_reach.clear()
	_skins.clear()
	_mats.clear()
