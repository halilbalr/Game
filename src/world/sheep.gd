class_name Sheep
extends Node3D
## A sheep: thick-fleeced ewes, heavy rams with curled horns, and lambs
## (Odyssey 9.425-436, 11.35). One skin over fifteen bones, so that the neck
## goes down to the grass and the wool goes with it. It walks or trots by
## itself when it is moved, as fast as it is moved ([Gait]); left standing it
## looks about, chews, flicks its ears and grazes. It stands on local y 0
## with its head toward local -Z.
##
## [codeblock]
## var ewe := Sheep.place(self, at, yaw)
## ewe.grazes = true
## ewe.bleat(-6.0)
## [/codeblock]

enum Kind { EWE, RAM, LAMB }
## STAND: on its feet, doing as it likes. REST: lying, the legs folded under
## it. LIMP: dead.
enum Mood { STAND, REST, LIMP }

const SHADER := "fleece.gdshader"
const SIZE := {Kind.EWE: 1.0, Kind.RAM: 1.22, Kind.LAMB: 0.6}
## The wool of one black all over, as the dead are given (Odyssey 10.527).
const BLACK := Color(0.33, 0.3, 0.3)

const WOOL := Color(0.86, 0.81, 0.7)
const RAM_WOOL := Color(0.7, 0.62, 0.5)
const DIRT := Color(0.46, 0.38, 0.28)
const FACE := Color(0.25, 0.2, 0.17)
const SKIN := Color(0.42, 0.3, 0.27)
const HOOF := Color(0.13, 0.11, 0.1)
const HORN := Color(0.66, 0.57, 0.43)

enum { BODY, NECK, HEAD, JAW, EAR_L, EAR_R, TAIL, LEG }
const BONES := ["body", "neck", "head", "jaw", "ear_l", "ear_r", "tail"]
## Where each bone's joint is as it stands (a ewe, m), for those of [constant BONES].
const JOINTS := [Vector3(0.0, 0.76, 0.0), Vector3(0.0, 0.84, -0.4), Vector3(0.0, 1.1, -0.72), Vector3(0.0, 1.055, -0.755),
	Vector3(-0.066, 1.125, -0.735), Vector3(0.066, 1.125, -0.735), Vector3(0.0, 0.9, 0.6)]
const PARENTS := [-1, BODY, NECK, HEAD, HEAD, HEAD, BODY]
## Hind left, hind right, fore left, fore right: where the leg hangs from,
## the height of its middle joint, and how far behind that joint stands.
const HIPS := [Vector3(-0.135, 0.6, 0.35), Vector3(0.135, 0.6, 0.35), Vector3(-0.125, 0.56, -0.35), Vector3(0.125, 0.56, -0.35)]
const HOCK := 0.31
const KNEE := 0.3
const HOCK_BACK := 0.07

## Metres round the body for one turn of the wool's pattern, over TAU; keep in
## step with LOCKS and LOCK in the shader.
const GIRTH := 0.3
## Tufts of the fleece in the mesh itself: how many round it, and how deep (m).
const TUFTS := 21
const TUFT := 0.02

## Rings of the trunk and neck, from the rump forward: [height, z, slope up of
## the way forward (rad), half width, over, under].
const TRUNK := [[0.80, 0.645, 0.0, 0.0, 0.0, 0.0], [0.80, 0.605, 0.0, 0.13, 0.13, 0.17], [0.79, 0.48, 0.0, 0.225, 0.205, 0.26],
	[0.77, 0.28, 0.0, 0.275, 0.235, 0.305], [0.76, 0.03, 0.0, 0.295, 0.23, 0.335], [0.77, -0.2, 0.08, 0.272, 0.235, 0.325],
	[0.815, -0.4, 0.36, 0.215, 0.215, 0.29], [0.905, -0.535, 0.7, 0.158, 0.17, 0.215], [1.01, -0.635, 0.83, 0.12, 0.13, 0.145],
	[1.09, -0.705, 0.83, 0.094, 0.095, 0.105], [1.125, -0.735, 0.83, 0.0, 0.0, 0.0]]
## Rings of the head, from the poll to the muzzle: [along, half width, over, under].
const SKULL := [[-0.055, 0.0, 0.0, 0.0], [-0.035, 0.05, 0.045, 0.05], [0.02, 0.07, 0.062, 0.064], [0.085, 0.069, 0.06, 0.064],
	[0.145, 0.052, 0.056, 0.05], [0.195, 0.039, 0.047, 0.036], [0.236, 0.035, 0.038, 0.029], [0.262, 0.028, 0.027, 0.022], [0.275, 0.0, 0.0, 0.0]]
const CHIN := [[0.02, 0.0, 0.0, 0.0], [0.035, 0.048, 0.02, 0.046], [0.09, 0.047, 0.02, 0.054], [0.15, 0.031, 0.02, 0.034],
	[0.21, 0.025, 0.018, 0.023], [0.243, 0.02, 0.014, 0.017], [0.254, 0.0, 0.0, 0.0]]
## The way its face points as it stands (rad under level).
const FACE_DOWN := 0.66

static var _meshes: Dictionary = {}
static var _mats: Dictionary = {}

var kind: Kind = Kind.EWE
var mood: Mood = Mood.STAND
## Whether it puts its head down to the grass when it is left alone.
var grazes: bool = false
## 0 at peace; 1 afraid: head up, ears back, quick looks.
var fear: float = 0.0
## How fast it is going (m/s), measured from how it is moved.
var pace: float = 0.0
var _bones: Skeleton3D
var _rng := RandomNumberGenerator.new()
var _t: float = 0.0
var _stride: float = 0.0
var _was := Vector3.INF
var _lying: float = 0.0
# What it is about: a glance to one side, the head down, the cud; and for how long.
var _look := Vector2.ZERO
var _graze: float = 0.0
var _chew: float = 0.0
var _next: float = 0.0
var _neck := Vector3.ZERO
var _nod := Vector3.ZERO
var _mouth: float = 0.0
var _cry: float = 0.0


## Puts one at [param at] in [param parent], facing [param yaw].
static func place(parent: Node3D, at: Vector3, yaw: float, of_kind: Kind = Kind.EWE, black: bool = false) -> Sheep:
	var s := Sheep.new()
	s.name = "Sheep"
	s.raise(of_kind, black)
	parent.add_child(s)
	s.global_position = at
	s.rotation.y = yaw
	return s


## Builds it. Two of a kind share their mesh.
func raise(of_kind: Kind, black: bool = false) -> void:
	kind = of_kind
	var size: float = SIZE[kind]
	_bones = Skeleton3D.new()
	for i in BONES.size():
		_bones.add_bone(BONES[i])
		var from: Vector3 = JOINTS[PARENTS[i]] if PARENTS[i] >= 0 else Vector3.ZERO
		if PARENTS[i] >= 0:
			_bones.set_bone_parent(i, PARENTS[i])
		_bones.set_bone_rest(i, Transform3D(Basis.IDENTITY, (JOINTS[i] as Vector3 - from) * size))
	for i in 4:
		var hip: Vector3 = HIPS[i]
		var up := _bones.get_bone_count()
		_bones.add_bone("leg_%d" % i)
		_bones.set_bone_rest(up, Transform3D(Basis.IDENTITY, hip * size))
		_bones.add_bone("shin_%d" % i)
		_bones.set_bone_parent(up + 1, up)
		_bones.set_bone_rest(up + 1, Transform3D(Basis.IDENTITY, (_joint(i) - hip) * size))
	_bones.reset_bone_poses()
	add_child(_bones)
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh(kind)
	mi.material_override = _material(black)
	mi.custom_aabb = AABB(Vector3(-0.5, -0.2, -1.2) * size, Vector3(1.0, 1.6, 2.1) * size)
	_bones.add_child(mi)
	mi.skeleton = NodePath("..")


## Its cry, and the mouth that makes it. [param db] is how loud.
func bleat(db: float = -6.0) -> void:
	_cry = 0.9
	Sfx.play_at(&"bleat", muzzle(), db)


## Where a rope goes round its neck.
func collar() -> Vector3:
	return _at(NECK, Vector3(0.0, 0.99, -0.63))


## Its nose.
func muzzle() -> Vector3:
	return _at(HEAD, _face_point(0.265, 0.0))


## The wool on its flank, [param side] (-1 its left, 1 its right), [param along]
## behind the middle of it and [param up] over the ground, by a ewe's measure.
func flank(side: float, along: float, up: float) -> Vector3:
	return _at(BODY, Vector3(side * 0.29, up, along))


## The sole of leg [param i] (hind left, hind right, fore left, fore right).
func sole(i: int) -> Vector3:
	var at := _joint(i)
	return _at(LEG + i * 2 + 1, Vector3(at.x, 0.0, at.z))


## A point of the standing ewe, [param p], where bone [param bone] has it now.
func _at(bone: int, p: Vector3) -> Vector3:
	var size: float = SIZE[kind]
	return _bones.global_transform * (_bones.get_bone_global_pose(bone) * _bones.get_bone_global_rest(bone).affine_inverse() * (p * size))


func _ready() -> void:
	_rng.seed = hash(global_position.snapped(Vector3.ONE * 0.01))
	_t = _rng.randf() * 20.0
	_next = _rng.randf() * 3.0
	_pose()


func _process(delta: float) -> void:
	live(delta)


## Moves it on by [param delta] s.
func live(delta: float) -> void:
	if delta <= 0.0:
		return
	_t += delta
	var gone := 0.0
	if _was != Vector3.INF:
		var step := (global_position - _was) / delta
		step.y = 0.0
		# (Set down somewhere else, it did not run there. A bigger one takes
		# longer steps.)
		gone = step.length() / global_basis.get_scale().z if step.length() < 8.0 else 0.0
	_was = global_position
	pace = lerpf(pace, gone, 1.0 - exp(-9.0 * delta))
	_stride = fposmod(_stride + gone * delta / _stride_length(), 1.0)
	_lying = move_toward(_lying, 1.0 if mood == Mood.REST else 0.0, delta / 1.4)
	_cry = maxf(_cry - delta, 0.0)
	_mind(delta)
	if is_visible_in_tree():
		_pose()


## Settles what it is about.
func _mind(delta: float) -> void:
	_next -= delta
	if _next <= 0.0:
		_next = _rng.randf_range(2.0, 6.0) * lerpf(1.0, 0.35, fear)
		_look = Vector2(_rng.randf_range(-0.75, 0.75), _rng.randf_range(-0.12, 0.2)) if _rng.randf() < 0.6 + 0.4 * fear else Vector2.ZERO
		_graze = 1.0 if grazes and mood == Mood.STAND and _rng.randf() < 0.65 else 0.0
		_chew = 1.0 if _graze > 0.0 or _rng.randf() < 0.55 * (1.0 - fear) else 0.0
		if _graze > 0.0:
			_look = Vector2(_rng.randf_range(-0.3, 0.3), 0.0)
			_next = _rng.randf_range(5.0, 12.0)
	var still := 1.0 - smoothstep(0.1, 0.5, pace)
	var down := _graze * still
	var calm := 1.0 - fear
	# The neck goes down and the face stays short of upright to the grass.
	var neck := Vector3(lerpf(0.12 * fear + _look.y - 0.14 * _lying * calm, -1.84, down), _look.x * 0.55 * still, 0.0)
	var nod := Vector3(lerpf(0.0, 1.08, down), _look.x * 0.6 * still, 0.0)
	if _cry > 0.0:
		neck.x += 0.16
		nod.x += 0.2
	if mood == Mood.LIMP:
		neck = Vector3(-0.25, 0.2, 0.0)
		nod = Vector3(-0.3, 0.1, 0.0)
	var ease := 1.0 - exp(-lerpf(2.6, 7.0, fear) * delta)
	_neck = _neck.lerp(neck, ease)
	_nod = _nod.lerp(nod, ease)
	var chewing := maxf(sin(_t * 8.5), 0.0) * 0.11 * _chew
	_mouth = lerpf(_mouth, 0.13 + 0.03 * sin(_t * 60.0) if _cry > 0.15 else chewing, 1.0 - exp(-22.0 * delta))


func _stride_length() -> float:
	return lerpf(0.72, 1.3, smoothstep(0.9, 2.8, pace)) * SIZE[kind]


func _pose() -> void:
	var size: float = SIZE[kind]
	if mood == Mood.LIMP:
		_limp()
		return
	var going := smoothstep(0.03, 0.4, pace)
	var trot := smoothstep(1.5, 2.4, pace)
	var stands := lerpf(0.64, 0.42, trot)
	var sweep := _stride_length() / size * stands * going
	var low := smoothstep(0.0, 1.0, _lying)
	for i in 4:
		var hind := i < 2
		var hip: Vector3 = HIPS[i]
		var mid := HOCK if hind else KNEE
		var back := HOCK_BACK if hind else 0.0
		var step := Gait.foot(i, _stride, trot, stands, sweep, lerpf(0.07, 0.13, trot) * going)
		var bent := Gait.bend(hip.y - low * 0.06, Vector2(hip.y - mid, back).length(), mid, step.x - back, step.y, -1.0 if hind else 1.0)
		var upper := bent.y + atan2(back, hip.y - mid)
		var lower := bent.z - upper
		# Lying, the fore legs fold back under the breast, the hind ones forward.
		upper = lerpf(upper, -0.55 if hind else 1.25, low)
		lower = lerpf(lower, 2.05 if hind else -2.75, low)
		_turn(LEG + i * 2, Vector3(hip.x, lerpf(bent.x, 0.235 if hind else 0.2, low), hip.z) * size, Vector3(upper, 0.0, 0.0))
		_bones.set_bone_pose_rotation(LEG + i * 2 + 1, Quaternion(Vector3.RIGHT, lower))
	var breath := sin(_t * lerpf(1.7, 4.2, fear))
	var down := smoothstep(0.4, 1.5, -_neck.x) * (1.0 - low)
	var body: Vector3 = JOINTS[BODY]
	body.y += breath * 0.003 - 0.012 * going + sin(_stride * TAU * 2.0) * 0.012 * going * (0.5 + trot) - 0.325 * low - 0.03 * down
	_turn(BODY, body * size, Vector3(-0.07 * down, 0.0, sin(_stride * TAU) * 0.03 * going))
	_bones.set_bone_pose_rotation(NECK, Quaternion.from_euler(_neck + Vector3(sin(_stride * TAU * 2.0 + 0.8) * 0.05 * going + breath * 0.008, 0.0, 0.0)))
	var nibble := sin(_t * 5.0) * 0.05 * _graze * smoothstep(1.2, 1.7, -_neck.x)
	_bones.set_bone_pose_rotation(HEAD, Quaternion.from_euler(_nod + Vector3(nibble, 0.0, _nod.y * 0.25)))
	# The cud goes round, not up and down.
	_bones.set_bone_pose_rotation(JAW, Quaternion.from_euler(Vector3(-_mouth, cos(_t * 8.5) * 0.09 * _chew, 0.0)))
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var flick := maxf(sin(_t * 0.9 + i * 2.1), 0.0) ** 14.0 * sin(_t * 26.0) * 0.4
		_bones.set_bone_pose_rotation(EAR_L + i, Quaternion.from_euler(Vector3(0.0, -side * (0.6 * fear + flick), side * (0.25 * fear - 0.12 + flick * 0.5))))
	_bones.set_bone_pose_rotation(TAIL, Quaternion.from_euler(Vector3(0.1 * going, 0.0, maxf(sin(_t * 0.6), 0.0) ** 8.0 * sin(_t * 15.0) * 0.5)))


## On its side as it was laid, nothing in it held.
func _limp() -> void:
	for i in 4:
		_turn(LEG + i * 2, (HIPS[i] as Vector3) * float(SIZE[kind]), Vector3(-0.35 - 0.1 * i if i < 2 else 0.3 + 0.12 * i, 0.0, 0.0))
		_bones.set_bone_pose_rotation(LEG + i * 2 + 1, Quaternion(Vector3.RIGHT, 0.35 if i < 2 else -0.5))
	_bones.set_bone_pose_rotation(NECK, Quaternion.from_euler(_neck))
	_bones.set_bone_pose_rotation(HEAD, Quaternion.from_euler(_nod))
	_bones.set_bone_pose_rotation(JAW, Quaternion(Vector3.RIGHT, -0.14))


func _turn(bone: int, at: Vector3, angles: Vector3) -> void:
	_bones.set_bone_pose_position(bone, at)
	_bones.set_bone_pose_rotation(bone, Quaternion.from_euler(angles))


## The knee or hock of leg [param i].
static func _joint(i: int) -> Vector3:
	var hip: Vector3 = HIPS[i]
	return Vector3(hip.x, HOCK, hip.z + HOCK_BACK) if i < 2 else Vector3(hip.x, KNEE, hip.z)


# ---- its skin ----

static func _material(black: bool) -> ShaderMaterial:
	if not _mats.has(black):
		var m := ShaderMaterial.new()
		m.shader = Mats.shader(SHADER)
		m.set_shader_parameter("dye", BLACK if black else Color.WHITE)
		m.set_shader_parameter("detail_scale", 0.0 if Game.lite else 1.0)
		_mats[black] = m
	return _mats[black]


## Forgets every mesh and material (for the harness).
static func reset() -> void:
	_meshes.clear()
	_mats.clear()


## The skinned mesh of a [param of_kind], at its size.
static func _mesh(of_kind: Kind) -> ArrayMesh:
	if not _meshes.has(of_kind):
		_meshes[of_kind] = Hide.new(of_kind).finish()
	return _meshes[of_kind]


## A point of the face: [param along] it from the poll, [param over] its middle line.
static func _face_point(along: float, over: float) -> Vector3:
	return JOINTS[HEAD] + Vector3(0.0, -sin(FACE_DOWN), -cos(FACE_DOWN)) * along + Vector3(0.0, cos(FACE_DOWN), -sin(FACE_DOWN)) * over


## The making of one mesh: tubes swept along the beast, each point bound to
## one bone or shared between two.
class Hide:
	extends RefCounted

	var kind: Kind
	var size: float
	var fine: float
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var index := PackedInt32Array()


	func _init(of_kind: Kind) -> void:
		kind = of_kind
		size = SIZE[kind]
		fine = 0.6 if Game.lite else 1.0
		_trunk()
		for i in 4:
			_leg(i)
		_head()


	func finish() -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		for i in verts.size():
			verts[i] *= size
		a[Mesh.ARRAY_VERTEX] = verts
		a[Mesh.ARRAY_NORMAL] = normals
		a[Mesh.ARRAY_COLOR] = colours
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_TEX_UV2] = uv2
		a[Mesh.ARRAY_BONES] = bones
		a[Mesh.ARRAY_WEIGHTS] = weights
		a[Mesh.ARRAY_INDEX] = index
		var importer := ImporterMesh.new()
		importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
		importer.generate_lods(25.0, 60.0, [])
		return importer.get_mesh()


	## A closed tube through [param rings], each [middle, side, up, half width,
	## over, under], [param nu] points round and [param nv] along. For every
	## point [param stuff] is asked, as `func(u, v, p, out) -> Array`, for
	## [colour, gloss, bone, other bone, share of the other, how far out it
	## stands, shade], u going round from the underside and v along, both 0 to 1.
	## [param girth] is about how thick it is, for the size of the locks on it.
	func tube(rings: Array, nu: int, nv: int, stuff: Callable, girth: float = GIRTH) -> void:
		nu = maxi(roundi(nu * fine), 5)
		nv = maxi(roundi(nv * fine), rings.size() - 1)
		var base := verts.size()
		var cols := nu + 1
		var last := rings.size() - 1
		var length := 0.0
		var before := Vector3.INF
		for j in nv + 1:
			var f := float(j) / nv * last
			var i := mini(int(f), last - 1)
			var r := _ring(rings, i, f - i)
			var mid: Vector3 = r[0]
			if before != Vector3.INF:
				length += before.distance_to(mid)
			before = mid
			for k in cols:
				var th := TAU * float(k % nu) / nu - PI * 0.5
				var over: float = r[4] if sin(th) > 0.0 else r[5]
				var out: Vector3 = (r[1] as Vector3) * cos(th) * maxf(r[3], 0.0) + (r[2] as Vector3) * sin(th) * maxf(over, 0.0)
				var p := mid + out
				var way := out.normalized()
				var s: Array = stuff.call(float(k) / nu, f / last, p, way)
				verts.append(p + way * float(s[5]))
				colours.append(s[0])
				uv.append(Vector2(TAU * float(k) / nu * girth, length))
				uv2.append(Vector2(s[1], s[6]))
				bones.append_array([int(s[2]), int(s[3]), 0, 0])
				weights.append_array([1.0 - float(s[4]), float(s[4]), 0.0, 0.0])
		_smooth(base, cols, nv)


	## The ring [param k] of the way from ring [param i] to the next.
	func _ring(rings: Array, i: int, k: float) -> Array:
		var a: Array = rings[maxi(i - 1, 0)]
		var b: Array = rings[i]
		var c: Array = rings[i + 1]
		var d: Array = rings[mini(i + 2, rings.size() - 1)]
		var out := []
		for m in 6:
			out.append(b[m].cubic_interpolate(c[m], a[m], d[m], k) if b[m] is Vector3 else cubic_interpolate(b[m], c[m], a[m], d[m], k))
		out[1] = (out[1] as Vector3).normalized()
		out[2] = (out[2] as Vector3).normalized()
		return out


	## The normals of the tube last begun at point [param base], and its triangles.
	func _smooth(base: int, cols: int, nv: int) -> void:
		var nu := cols - 1
		normals.resize(verts.size())
		for j in nv + 1:
			for k in cols:
				var row := base + j * cols
				var du := verts[row + (k + 1) % nu] - verts[row + posmod(k - 1, nu)]
				var dv := verts[base + mini(j + 1, nv) * cols + k] - verts[base + maxi(j - 1, 0) * cols + k]
				var n := du.cross(dv)
				if j == 0 or j == nv:
					# A pole looks straight out along the tube.
					var inner := base + (1 if j == 0 else nv - 1) * cols
					var middle := (verts[inner] + verts[inner + nu / 2]) * 0.5
					n = verts[row + k] - middle
				normals[row + k] = n.normalized()
		# Which way is out is the same all over; the widest ring tells.
		var probe := base + (nv / 2) * cols
		var out := verts[probe] - (verts[probe] + verts[probe + nu / 2]) * 0.5
		var turned := normals[probe].dot(out) < 0.0
		if turned:
			for i in range(base + cols, base + nv * cols):
				normals[i] = -normals[i]
		for j in nv:
			for k in nu:
				var a := base + j * cols + k
				var quad := [a, a + 1, a + cols + 1, a, a + cols + 1, a + cols]
				if not turned:
					quad = [a, a + cols + 1, a + 1, a, a + cols, a + cols + 1]
				index.append_array(quad)


	## How high the fleece stands at [param x] (tufts round) and [param y]
	## (along), 0 between two tufts to 1.
	func _tuft(x: float, y: float) -> float:
		var best := 9.0
		for j in range(floori(y) - 1, floori(y) + 2):
			for i in range(floori(x) - 1, floori(x) + 2):
				var h := Sculpt.noise(posmod(i, TUFTS) * 3.7 + 1.0, j * 5.3 + 2.0)
				var g := Sculpt.noise(posmod(i, TUFTS) * 7.1 + 4.0, j * 2.9 + 9.0)
				best = minf(best, Vector2(i + 0.5 + h * 0.35, j + 0.5 + g * 0.35).distance_squared_to(Vector2(x, y)))
		return 1.0 - minf(best, 1.0)


	func _trunk() -> void:
		var ram := kind == Kind.RAM
		var lamb := kind == Kind.LAMB
		# A lamb is all legs: little wool, a small body, the same frame.
		var thick := 0.78 if lamb else 1.0
		var rings := []
		for r: Array in TRUNK:
			var a: float = r[2]
			var mane := 1.0 + (0.22 * smoothstep(-0.2, -0.45, r[1]) if ram else 0.0)
			rings.append([Vector3(0.0, r[0], r[1]), Vector3.RIGHT, Vector3(0.0, cos(a), sin(a)), float(r[3]) * thick * mane,
				float(r[4]) * thick * mane, float(r[5]) * thick * mane])
		var wool := RAM_WOOL if ram else WOOL
		var deep := TUFT * (0.45 if lamb else (1.3 if ram else 1.0))
		var along := TAU * GIRTH / TUFTS
		tube(rings, 64, 60, func(u: float, v: float, p: Vector3, way: Vector3) -> Array:
			var rise := _tuft(u * TUFTS, v * 1.75 / along)
			var under := smoothstep(0.35, -0.7, way.y)
			var soiled := clampf(under * 0.75 + 0.35 * smoothstep(0.4, 0.62, p.z) + 0.25 * (Sculpt.noise(floorf(u * 13.0), floorf(v * 17.0)) - 0.4), 0.0, 1.0)
			var col := wool.lerp(DIRT, soiled * 0.7) * (0.9 + 0.14 * rise)
			# It parts at the breast, and is short behind the ears.
			var poll := smoothstep(0.88, 0.97, v)
			col.a = 1.0
			var ends := smoothstep(0.0, 0.08, v) * (1.0 - poll)
			var neck := smoothstep(0.5, 0.74, v)
			var head := smoothstep(0.86, 0.98, v)
			var share := neck if head <= 0.0 else head
			return [col, 0.0, BODY if head <= 0.0 else NECK, NECK if head <= 0.0 else HEAD, share, rise * deep * (0.35 + 0.65 * ends),
				(0.55 + 0.45 * rise) * (1.0 - 0.4 * under)])
		# The tail, woolled to its end.
		var at: Vector3 = JOINTS[TAIL]
		tube([[at + Vector3(0, 0.04, -0.05), Vector3.RIGHT, Vector3(0, 0.7, 0.7).normalized(), 0.0, 0.0, 0.0],
			[at + Vector3(0, 0.03, 0.0), Vector3.RIGHT, Vector3(0, 0.7, 0.7).normalized(), 0.045, 0.035, 0.04],
			[at + Vector3(0, -0.06, 0.06), Vector3.RIGHT, Vector3(0, 0.15, 1.0).normalized(), 0.04, 0.034, 0.034],
			[at + Vector3(0, -0.2, 0.065), Vector3.RIGHT, Vector3(0, 0.0, 1.0), 0.036, 0.032, 0.03],
			[at + Vector3(0, -0.31, 0.055), Vector3.RIGHT, Vector3(0, 0.0, 1.0), 0.026, 0.023, 0.022],
			[at + Vector3(0, -0.35, 0.052), Vector3.RIGHT, Vector3(0, 0.0, 1.0), 0.0, 0.0, 0.0]], 12, 20,
			func(u: float, v: float, _p: Vector3, _way: Vector3) -> Array:
				var rise := _tuft(u * 5.0, v * 4.0)
				var col := wool.lerp(DIRT, 0.35 + 0.3 * v)
				col.a = 1.0
				return [col, 0.0, TAIL, TAIL, 0.0, rise * 0.012 * sin(v * PI), 0.6 + 0.4 * rise], 0.045)


	func _leg(i: int) -> void:
		var hind := i < 2
		var hip: Vector3 = HIPS[i]
		var mid := Sheep._joint(i)
		var side := signf(hip.x)
		var ahead := Vector3(0.0, 0.0, -1.0)
		var thin := 0.85 if kind == Kind.LAMB else 1.0
		# From inside the body down: thigh or shoulder in its wool, the joint,
		# the shank, the pastern and the cloven foot.
		var top := hip + Vector3(-side * 0.01, 0.09, 0.0)
		# The haunch is a ham in wool; the foreleg comes out of the breast slim.
		var ham := (1.0 if hind else 0.66) * thin
		var rings := [[top, Vector3.RIGHT, ahead, 0.0, 0.0, 0.0],
			[hip + Vector3(-side * 0.012, 0.02, 0.0), Vector3.RIGHT, ahead, 0.105 * ham, 0.15 * ham, 0.16 * ham],
			[hip.lerp(mid, 0.34) - Vector3(side * 0.006, 0.0, 0.0), Vector3.RIGHT, ahead, 0.08 * ham, 0.105 * ham, 0.108 * ham],
			[hip.lerp(mid, 0.72), Vector3.RIGHT, ahead, 0.044 * maxf(ham, 0.75), 0.052 * maxf(ham, 0.75), 0.056 * maxf(ham, 0.75)],
			[mid + Vector3(0.0, 0.005, 0.0), Vector3.RIGHT, ahead, 0.028 * thin, 0.031 * thin, (0.036 if hind else 0.028) * thin],
			[mid + Vector3(0.0, -0.09, -0.004), Vector3.RIGHT, ahead, 0.019 * thin, 0.022 * thin, 0.022 * thin],
			[mid + Vector3(0.0, -mid.y + 0.09, 0.002), Vector3.RIGHT, ahead, 0.02 * thin, 0.022 * thin, 0.024 * thin],
			[mid + Vector3(0.0, -mid.y + 0.06, -0.006), Vector3.RIGHT, ahead, 0.024 * thin, 0.026 * thin, 0.027 * thin],
			[mid + Vector3(0.0, -mid.y + 0.034, -0.02), Vector3.RIGHT, ahead, 0.024 * thin, 0.028 * thin, 0.024 * thin]]
		var bone := LEG + i * 2
		var wool := RAM_WOOL if kind == Kind.RAM else WOOL
		var last := rings.size() - 1
		# Where the wool ends and the short hair of the leg begins.
		var bare := 0.29 if hind else 0.2
		if kind == Kind.LAMB:
			bare -= 0.05
		tube(rings, 14, 34, func(u: float, v: float, p: Vector3, _way: Vector3) -> Array:
			var hair := smoothstep(bare, bare + 0.15, v + 0.03 * sin(u * TAU * 3.0))
			var rise := _tuft(u * 8.0, v * 13.0) * (1.0 - hair)
			var col := wool.lerp(DIRT, 0.5 + 0.3 * smoothstep(bare - 0.1, bare + 0.1, v)).lerp(FACE, hair)
			col.a = 1.0 - 0.5 * hair
			var share := smoothstep(mid.y + 0.045, mid.y - 0.03, p.y)
			return [col, 0.0, bone, bone + 1, share, rise * 0.014, lerpf(0.4 + 0.35 * rise, 0.9, hair) if v * last > 1.0 else 0.35], 0.085)
		for toe: float in [-1.0, 1.0]:
			var foot := Vector3(mid.x + toe * 0.0135 * thin, 0.0, mid.z - 0.022)
			tube([[foot + Vector3(0.0, 0.05, 0.008), Vector3.RIGHT, ahead, 0.0, 0.0, 0.0],
				[foot + Vector3(0.0, 0.043, 0.006), Vector3.RIGHT, ahead, 0.012 * thin, 0.022 * thin, 0.022 * thin],
				[foot + Vector3(0.0, 0.004, -0.004), Vector3.RIGHT, ahead, 0.0145 * thin, 0.036 * thin, 0.026 * thin],
				[foot, Vector3.RIGHT, ahead, 0.0, 0.0, 0.0]], 9, 6,
				func(_u: float, _v: float, _p: Vector3, _way: Vector3) -> Array:
					return [Color(HOOF, 0.0), 0.35, bone + 1, bone + 1, 0.0, 0.0, 0.9])


	## A ring across the face, [param along] it.
	func _face_ring(along: float, half: float, over: float, under: float, lower: float = 0.0) -> Array:
		return [Sheep._face_point(along, -lower), Vector3.RIGHT, Vector3(0.0, cos(FACE_DOWN), -sin(FACE_DOWN)), half, over, under]


	func _head() -> void:
		var ram := kind == Kind.RAM
		var big := 1.14 if kind == Kind.LAMB else 1.0
		var rings := []
		for r: Array in SKULL:
			# A ram's nose is arched.
			var arch := 1.0 + (0.22 * exp(-pow((float(r[0]) - 0.15) / 0.05, 2.0)) if ram else 0.0)
			rings.append(_face_ring(float(r[0]) * lerpf(1.0, 0.92, big - 1.0), float(r[1]) * big, float(r[2]) * big * arch, float(r[3]) * big))
		var eye_at := 0.082
		var wool := RAM_WOOL if ram else WOOL
		tube(rings, 30, 40, func(_u: float, v: float, p: Vector3, way: Vector3) -> Array:
			var q := p - (JOINTS[HEAD] as Vector3)
			var along := -q.y * sin(FACE_DOWN) - q.z * cos(FACE_DOWN)
			var up := way.dot(Vector3(0.0, cos(FACE_DOWN), -sin(FACE_DOWN)))
			var side := absf(way.x)
			var fleece := 1.0 - smoothstep(0.0, 0.035, along - 0.012 * up)
			var col := FACE.lerp(wool, fleece * 0.9)
			# Round the eye the lids stand out and are dark; a hollow runs down before it.
			var lid := Vector2(along - eye_at, up * 0.06 - 0.024).length()
			var brow := exp(-pow((lid - 0.019) / 0.006, 2.0)) * smoothstep(0.4, 0.8, side)
			var socket := exp(-pow(lid / 0.014, 2.0)) * smoothstep(0.4, 0.8, side)
			var nostril := exp(-pow((along - 0.248) / 0.012, 2.0) - pow((up - 0.25) / 0.22, 2.0)) * smoothstep(0.3, 0.6, side)
			var nose := smoothstep(0.212, 0.245, along)
			col = col.lerp(SKIN, 0.55 * nose).lerp(HOOF, clampf(socket + nostril + 0.55 * brow, 0.0, 1.0))
			# Inside the mouth, where the jaw leaves it.
			col = col.lerp(SKIN * 0.8, smoothstep(-0.7, -0.92, up) * smoothstep(0.12, 0.16, along))
			col.a = lerpf(0.5, 1.0, fleece)
			return [col, 0.25 * nose, HEAD, HEAD, 0.0, brow * 0.005 - socket * 0.007 - nostril * 0.006 + fleece * 0.012 * (0.5 + 0.5 * sin(v * 190.0) * sin(way.x * 9.0)),
				1.0 - 0.6 * clampf(socket + nostril, 0.0, 1.0)])
		rings = []
		for r: Array in CHIN:
			rings.append(_face_ring(float(r[0]), float(r[1]) * big, float(r[2]) * big, float(r[3]) * big, 0.034 * big))
		tube(rings, 18, 22, func(_u: float, _v: float, _p: Vector3, way: Vector3) -> Array:
			var up := way.dot(Vector3(0.0, cos(FACE_DOWN), -sin(FACE_DOWN)))
			var col := FACE.lerp(SKIN, smoothstep(0.6, 0.9, up))
			col.a = 0.5
			return [col, 0.0, JAW, JAW, 0.0, 0.0, 0.8 - 0.3 * smoothstep(0.3, 0.9, up)])
		for side: float in [-1.0, 1.0]:
			_eye(side, eye_at, big)
			_ear(side)
			if ram:
				_horn(side)


	func _eye(side: float, along: float, big: float) -> void:
		var at := Sheep._face_point(along, 0.023) + Vector3(side * 0.0535 * big, 0.0, 0.0)
		var r := 0.0165
		var look := Vector3(side, 0.05, -0.32).normalized()
		var rings := []
		for i in 7:
			var a := PI * i / 6.0
			rings.append([at - Vector3(0.0, 0.0, 1.0) * cos(a) * -r, Vector3.RIGHT, Vector3.UP, sin(a) * r, sin(a) * r, sin(a) * r])
		tube(rings, 18, 18, func(_u: float, _v: float, p: Vector3, _way: Vector3) -> Array:
			var d := (p - at).normalized()
			var off := d - look * d.dot(look)
			# Amber, with a pupil that lies like a bar.
			var bar := absf(off.y) < 0.17 and Vector2(off.x, off.z).length() < 0.42
			var iris := off.length() < 0.62 and d.dot(look) > 0.0
			var col := Color(0.015, 0.012, 0.01) if bar and d.dot(look) > 0.0 else (Color(0.62, 0.42, 0.14) if iris else Color(0.1, 0.075, 0.06))
			col.a = 0.0
			return [col, 1.0, HEAD, HEAD, 0.0, 0.0, 1.0])


	func _ear(side: float) -> void:
		var bone := EAR_L if side < 0.0 else EAR_R
		var at: Vector3 = JOINTS[bone]
		var out := Vector3(side, -0.28, 0.12).normalized()
		var wide := Vector3(0.0, 0.0, -1.0)
		var flat := out.cross(wide).normalized() * side
		var rings := []
		for r: Array in [[-0.012, 0.0, 0.0], [0.0, 0.017, 0.012], [0.035, 0.029, 0.008], [0.075, 0.031, 0.006], [0.115, 0.018, 0.004], [0.135, 0.0, 0.0]]:
			rings.append([at + out * float(r[0]) - Vector3(0.0, 0.12, 0.0) * pow(maxf(r[0], 0.0), 1.6), wide, flat, r[1], r[2], r[2]])
		tube(rings, 12, 14, func(_u: float, v: float, _p: Vector3, way: Vector3) -> Array:
			# Hollow in front, where the skin shows.
			var inner := smoothstep(0.3, 0.9, way.dot(-flat)) * smoothstep(0.1, 0.3, v)
			var col := FACE.lerp(SKIN, inner * 0.8)
			col.a = 0.5
			return [col, 0.0, bone, bone, 0.0, -0.004 * inner, 1.0 - 0.4 * inner])


	## A horn: back from the brow, down behind the ear and round forward beside
	## the cheek, ringed with its years.
	func _horn(side: float) -> void:
		var root := Sheep._face_point(0.012, 0.045) + Vector3(side * 0.036, 0.0, 0.0)
		var rings := []
		var turns := 13
		for i in turns:
			var k := float(i) / (turns - 1)
			var a := k * 5.6
			var r := lerpf(0.105, 0.052, k)
			var mid := root + Vector3(side * (0.012 + 0.115 * k * (0.55 + 0.45 * k)), 0.035 - 0.105 + r * cos(a) * 1.0, 0.0) + Vector3(0.0, 0.0, r * sin(a))
			var out := Vector3(0.0, cos(a), sin(a))
			var thick := 0.034 * pow(1.0 - k, 0.62) if i < turns - 1 else 0.0
			rings.append([mid, Vector3(side, 0.0, 0.0), out, thick * 0.85 if i > 0 else 0.0, thick if i > 0 else 0.0, thick if i > 0 else 0.0])
		tube(rings, 12, 90, func(_u: float, v: float, _p: Vector3, _way: Vector3) -> Array:
			var year := 0.5 + 0.5 * sin(v * 120.0)
			var col := HORN.lerp(HOOF, 0.5 * smoothstep(0.6, 1.0, v) + 0.3 * (1.0 - year))
			col.a = 0.0
			return [col, 0.3, HEAD, HEAD, 0.0, (year - 0.5) * 0.0042 * (1.0 - v), 0.65 + 0.35 * year])
