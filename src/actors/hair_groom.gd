class_name HairGroom
extends Object
## Hair and beards made of locks: the styles baked by
## tools/makehuman/bake_hair.py into assets/bodies/hair/, fitted to a body's
## head and drawn strand by strand (assets/shaders/hair.gdshader).
##
## A style is grown once, on the mean of the heads that wear it. Here each of
## its points is moved with the point of the head nearest to it (a beard's
## with the point it is rooted in), so that it lies on every one of them; and
## the points that move when a mouth speaks carry the beard with them.
##
## The locks are for eyes that are close: from [method reach] metres on the
## old shell ([method MHBody.hair_mesh]) is drawn in their place.

const DIR := "res://assets/bodies/hair/"
## Styles whose hair falls on the shoulders: it goes with them, not with the
## head alone, so these are skinned to the figure's skeleton.
const FALLING := ["long", "nape", "old", "bald", "loose"]
const HELMETS := ["boar_tusk", "bronze_crest", "bronze_crest_tall", "bronze_gold", "anatolian", "leather"]

static var _manifest: Dictionary = {}
static var _file: PackedByteArray
static var _meshes: Dictionary = {}
static var _mats: Dictionary = {}


## The styles on disk (hair.json), or empty when they are not there.
static func manifest() -> Dictionary:
	if _manifest.is_empty() and FileAccess.file_exists(DIR + "hair.json"):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + "hair.json"))
		if parsed is Dictionary:
			_manifest = parsed
	return _manifest


## The style of the hair on the head of someone who looks like [param look],
## or "" for none that shows (short hair under a helmet). An outfit may name
## its own ("hair_style").
static func style_of(look: Dictionary) -> String:
	var helmet: String = look.get("helmet", "none")
	var old: bool = look.get("old", false)
	var own: String = look.get("hair_style", "")
	if look.get("female", false):
		if helmet == "veil":
			return "old_veiled" if old else "veiled"
		return own if own != "" else ("old_knot" if old else "knot")
	if helmet in HELMETS:
		return "nape" if look.get("long_hair", true) else ""
	if own != "":
		return own
	if old:
		return "old"
	return "long" if look.get("long_hair", true) else "curls"


## Where a bald man's head is bare (1) round [param p] of the head joint's
## space: brow, temples and crown (bake_hair.py and skin.gdshader have the
## same bounds).
static func bare_crown(p: Vector3) -> float:
	var crown := smoothstep(0.075, 0.045, p.z) * smoothstep(0.150, 0.170, p.y)
	var temple := smoothstep(-0.040, -0.062, p.z) * smoothstep(0.112, 0.130, p.y)
	return maxf(crown, temple)


## The style of the beard of someone who looks like [param look], or "".
static func beard_of(look: Dictionary) -> String:
	if not look.get("beard", false) or look.get("female", false):
		return ""
	var own: String = look.get("beard_style", "")
	if own != "":
		return own
	if look.get("old", false):
		return "beard_old"
	return "beard_full" if str(look.get("body", "")) in ["man_b", "man_d"] else "beard_short"


## How near one must be to see the locks (m); farther off the shell is drawn.
static func reach() -> float:
	return float(Data.tune("hair.reach_phone" if Game.lite else "hair.reach", 6.0 if Game.lite else 16.0))


static func _array(style: String, name: String, width: int) -> PackedByteArray:
	if _file.is_empty():
		_file = FileAccess.get_file_as_bytes(DIR + str(manifest().get("file", "hair.bin")))
	var at: Array = manifest()["styles"][style]["arrays"][name]
	return _file.slice(int(at[0]), int(at[0]) + int(at[1]) * width)


## The locks of [param style] on the head of [param body], in the space of
## the head's joint; [param traits] is what that face has of its own (a beard
## goes with it). A beard has the face's blend shapes. Shared.
static func mesh(style: String, body: String, traits: Dictionary = {}) -> ArrayMesh:
	var key := style + ":" + body + ":" + MHBody.face_key(traits)
	if _meshes.has(key):
		return _meshes[key]
	var made: ArrayMesh = null
	if (manifest().get("styles", {}) as Dictionary).has(style):
		var t0 := Time.get_ticks_msec()
		var pos := _array(style, "pos", 4).to_float32_array().to_byte_array().to_vector3_array()
		var from := _array(style, "from", 4).to_vector3_array()
		var bind := _array(style, "bind", 4).to_int32_array()
		var head := MHBody.head_points(body, traits)
		for i in pos.size():
			pos[i] += head[bind[i]] - from[i]
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = pos
		arrays[Mesh.ARRAY_NORMAL] = _directions(_array(style, "nrm", 1))
		arrays[Mesh.ARRAY_TANGENT] = _tangents(_array(style, "tan", 1))
		arrays[Mesh.ARRAY_TEX_UV] = _array(style, "uv", 4).to_vector2_array()
		arrays[Mesh.ARRAY_COLOR] = _colours(_array(style, "col", 1))
		arrays[Mesh.ARRAY_INDEX] = _array(style, "index", 4).to_int32_array()
		if style in FALLING:
			_hang(body, arrays)
		if style.begins_with("beard"):
			made = _speaking(body, arrays, bind)
		else:
			made = MHBody._with_lods(arrays)
		Humanoid.build_ms += Time.get_ticks_msec() - t0
	_meshes[key] = made
	return made


static func _directions(raw: PackedByteArray) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(raw.size() / 3)
	for i in out.size():
		out[i] = Vector3(raw.decode_s8(i * 3), raw.decode_s8(i * 3 + 1), raw.decode_s8(i * 3 + 2)).normalized()
	return out


static func _tangents(raw: PackedByteArray) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(raw.size() / 3 * 4)
	for i in raw.size() / 3:
		var t := Vector3(raw.decode_s8(i * 3), raw.decode_s8(i * 3 + 1), raw.decode_s8(i * 3 + 2)).normalized()
		out[i * 4] = t.x
		out[i * 4 + 1] = t.y
		out[i * 4 + 2] = t.z
		out[i * 4 + 3] = 1.0
	return out


static func _colours(raw: PackedByteArray) -> PackedColorArray:
	var out := PackedColorArray()
	out.resize(raw.size() / 4)
	for i in out.size():
		out[i] = Color8(raw[i * 4], raw[i * 4 + 1], raw[i * 4 + 2], raw[i * 4 + 3])
	return out


## Binds hair that falls to the shoulders to the skeleton of [param body]: what
## lies on the head to the head, what hangs free to the back. (In the
## skeleton's space from here on.)
static func _hang(body: String, arrays: Array) -> void:
	var names: Array = MHBody.manifest()["bones"]
	var head := names.find("head")
	var back := names.find("spine")
	var at := MHBody.joint(body, "head")
	var pos: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var col: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	bones.resize(pos.size() * 4)
	weights.resize(pos.size() * 4)
	for i in pos.size():
		pos[i] += at
		bones[i * 4] = head
		bones[i * 4 + 1] = back
		weights[i * 4] = 1.0 - col[i].a
		weights[i * 4 + 1] = col[i].a
	arrays[Mesh.ARRAY_VERTEX] = pos
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights


## A beard that goes with the jaw and the mouth: each lock moves as the point
## [param bind] of the face it grows from does.
static func _speaking(body: String, arrays: Array, bind: PackedInt32Array) -> ArrayMesh:
	var blend := []
	for s: String in MHBody.BEARD_MOVES:
		var by := MHBody.moved_points(body, s)
		var moved := PackedVector3Array()
		moved.resize(bind.size())
		for i in bind.size():
			if by.has(bind[i]):
				moved[i] = by[bind[i]]
		var shape := []
		shape.resize(Mesh.ARRAY_MAX)
		shape[Mesh.ARRAY_VERTEX] = moved
		var still := PackedVector3Array()
		still.resize(bind.size())
		shape[Mesh.ARRAY_NORMAL] = still
		var run := PackedFloat32Array()
		run.resize(bind.size() * 4)
		shape[Mesh.ARRAY_TANGENT] = run
		blend.append(shape)
	return MHBody._with_lods(arrays, blend, MHBody.BEARD_MOVES)


## The material for hair of colour [param hair]. Shared.
static func material(hair: Color) -> ShaderMaterial:
	var key := hair.to_html(false)
	if not _mats.has(key):
		var m := (Mats.get_mat(&"mh_hair") as ShaderMaterial).duplicate() as ShaderMaterial
		m.set_shader_parameter("strands", load(DIR + "strands.png"))
		m.set_shader_parameter("hair_tint", Vector3(hair.r, hair.g, hair.b))
		_mats[key] = m
	return _mats[key]


## Gives all hair the detail of the graphics setting (see [method Mats.set_detail]).
static func set_detail(scale: float) -> void:
	for key: String in _mats:
		(_mats[key] as ShaderMaterial).set_shader_parameter("detail_scale", scale)


## Drops what is cached so a new session starts clean.
static func reset() -> void:
	_meshes.clear()
	_mats.clear()
