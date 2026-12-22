class_name TeamHorse
extends Node3D
## One of the white horses of Rhesus's team, "whiter than snow, and swift as
## the winds" (Iliad 10.437): a small, thickset horse of the Bronze Age, with
## a standing neck, a mane down one side of it, a bridle, and legs that walk
## and trot under him. He stands with his head toward local -Z. Freed, he
## goes after whoever leads him ([method follow]; see mission_rhesus.gd).

## The height of the horse's body above the ground, at the centre of the barrel.
const BODY_HEIGHT := 1.12

const COAT := Color(0.85, 0.84, 0.8)
const SHADE := Color(0.62, 0.58, 0.56)
const MUZZLE := Color(0.42, 0.36, 0.35)
const MANE := Color(0.78, 0.75, 0.68)
const HOOF := Color(0.2, 0.17, 0.15)
const STRAP := Color(0.42, 0.1, 0.08)

## Where each leg hangs from the body, and the height of its middle joint
## (knee or hock) over the ground. Hind first, left then right.
const HIPS := [Vector3(-0.145, 1.0, 0.52), Vector3(0.145, 1.0, 0.52), Vector3(-0.13, 0.93, -0.46), Vector3(0.13, 0.93, -0.46)]
const HOCK := 0.52
const KNEE := 0.47
## How far behind its hip a hind leg's hock stands.
const HOCK_BACK := 0.12
## When in the stride each leg leaves the ground, walking (each in its own
## beat) and trotting (one fore with the other hind).
const WALK_BEAT := [0.0, 0.5, 0.25, 0.75]
const TROT_BEAT := [0.0, 0.5, 0.5, 1.0]

## The barrel, neck and head as rings for [method Sculpt.loft], each strung
## along its own length: [along, half width, depth below, depth above, 0, height, squareness].
const BARREL := [
	[-0.80, 0.0, 0.0, 0.0, 0.0, 1.12, 2.0], [-0.75, 0.13, 0.2, 0.13, 0.0, 1.13, 2.1],
	[-0.60, 0.225, 0.29, 0.21, 0.0, 1.13, 2.2], [-0.36, 0.25, 0.27, 0.235, 0.0, 1.12, 2.2],
	[-0.08, 0.255, 0.3, 0.215, 0.0, 1.1, 2.1], [0.2, 0.25, 0.32, 0.235, 0.0, 1.1, 2.1],
	[0.42, 0.215, 0.31, 0.3, 0.0, 1.09, 2.0], [0.58, 0.18, 0.26, 0.25, 0.0, 1.09, 2.0],
	[0.69, 0.12, 0.17, 0.17, 0.0, 1.08, 2.0], [0.735, 0.0, 0.0, 0.0, 0.0, 1.08, 2.0]]
const NECK := [
	[-0.24, 0.14, 0.2, 0.2, 0.0, 0.0, 2.0], [-0.02, 0.135, 0.215, 0.19, 0.0, 0.0, 2.0],
	[0.2, 0.1, 0.165, 0.15, 0.0, 0.015, 2.0], [0.42, 0.078, 0.125, 0.125, 0.0, 0.03, 2.0],
	[0.6, 0.068, 0.105, 0.105, 0.0, 0.025, 2.0], [0.7, 0.055, 0.075, 0.07, 0.0, 0.01, 2.0],
	[0.74, 0.0, 0.0, 0.0, 0.0, 0.0, 2.0]]
const HEAD := [
	[-0.085, 0.0, 0.0, 0.0, 0.0, 0.0, 2.0], [-0.055, 0.056, 0.055, 0.045, 0.0, 0.0, 2.2],
	[0.03, 0.08, 0.108, 0.058, 0.0, 0.0, 2.4], [0.13, 0.083, 0.128, 0.058, 0.0, 0.0, 2.5],
	[0.24, 0.063, 0.086, 0.052, 0.0, 0.0, 2.5], [0.36, 0.047, 0.055, 0.045, 0.0, 0.0, 2.4],
	[0.45, 0.053, 0.056, 0.046, 0.0, -0.002, 2.4], [0.505, 0.043, 0.046, 0.034, 0.0, -0.006, 2.2],
	[0.525, 0.0, 0.0, 0.0, 0.0, -0.008, 2.0]]
const NECK_AT := Vector3(0.0, 1.17, -0.5)
const NECK_LENGTH := 0.66

var _hips: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _trunk: Node3D
var _neck: Node3D
var _head: Node3D
var _tail: Node3D
## How far through the stride he is, 0 to 1, and how fast he is going.
var _stride := 0.0
var _pace := 0.0
var _t := 0.0


func _init() -> void:
	name = "TeamHorse"


## Builds the horse on the ground beneath its origin.
func build() -> void:
	_t = float(get_index()) * 1.7
	_trunk = _joint(self, Vector3.ZERO)
	var gb := _begin()
	# Laid along the horse: up the loft is forward, its back is his back.
	var along := Basis(Vector3.RIGHT, -PI * 0.5)
	Sculpt.loft(gb, &"hide", Transform3D(along, Vector3.ZERO), BARREL, 22, func(u: float, v: float) -> Color:
		return COAT.lerp(SHADE, 0.45 * smoothstep(0.35, 1.0, -sin(u * TAU)) * (1.0 - absf(v - 0.5))))
	_end(gb, _trunk)
	_neck = _joint(_trunk, NECK_AT)
	_neck.basis = _leaning(Vector3(0.0, 0.82, -0.57))
	gb = _begin()
	Sculpt.loft(gb, &"hide", Transform3D.IDENTITY, NECK, 16, COAT)
	_mane(gb)
	_end(gb, _neck)
	_head = _joint(_neck, Vector3(0.0, NECK_LENGTH, 0.03))
	_head.basis = _neck.basis.inverse() * _leaning(Vector3(0.0, -0.66, -0.75))
	gb = _begin()
	_face(gb)
	_end(gb, _head)
	_tail = _joint(_trunk, Vector3(0.0, 1.24, 0.74))
	gb = _begin()
	Sculpt.loft(gb, &"hair", Transform3D.IDENTITY, [[0.03, 0.03, 0.03, 0.03, 0.0, -0.04, 2.0],
		[-0.06, 0.045, 0.045, 0.045, 0.0, 0.05, 2.0], [-0.3, 0.075, 0.06, 0.06, 0.0, 0.1, 2.0],
		[-0.62, 0.07, 0.055, 0.055, 0.0, 0.09, 2.0], [-0.86, 0.035, 0.03, 0.03, 0.0, 0.07, 2.0],
		[-0.96, 0.004, 0.004, 0.004, 0.0, 0.06, 2.0]], 12, func(_u: float, v: float) -> Color: return MANE.lerp(SHADE, v * 0.4))
	_end(gb, _tail)
	for i in 4:
		_leg(i)
	_pose(0.0)


## Leads [param team] after [param leader] over the ground, abreast, at no
## more than [param speed], to a stand [param gap] metres short of him.
static func lead(team: Array[TeamHorse], leader: Vector3, speed: float, gap: float, delta: float) -> void:
	var middle := Vector3.ZERO
	for h in team:
		middle += h.global_position / team.size()
	var to := leader - middle
	to.y = 0.0
	var way := to.normalized() if to.length() > 0.05 else -team[0].global_basis.z
	for i in team.size():
		# Beside his fellow, not inside him: each keeps his own side of the way.
		var out := (float(i) - (team.size() - 1) * 0.5) * ABREAST
		team[i]._go_to(leader - way * maxf(gap, 0.1) + Vector3(-way.z, 0.0, way.x) * out, way,
			speed if to.length() > gap + 0.05 else 0.0, delta)


func _go_to(mark: Vector3, way: Vector3, speed: float, delta: float) -> void:
	var step := mark - global_position
	step.y = 0.0
	# Easing to a stand as he comes up.
	var went := minf(step.length(), minf(speed, step.length() * 2.5) * delta)
	if went > 0.0:
		global_position += step.normalized() * went
	var face := step if step.length() > 1.0 and speed > 0.0 else way
	rotation.y = rotate_toward(rotation.y, atan2(-face.x, -face.z), 2.6 * delta)
	go(went / maxf(delta, 0.0001), delta)


## The room between the middles of two horses led abreast.
const ABREAST := 1.15


## Moves his legs, neck and tail for going at [param speed] metres a second.
func go(speed: float, delta: float) -> void:
	_t += delta
	_pace = lerpf(_pace, speed, 1.0 - exp(-8.0 * delta))
	_stride = fposmod(_stride + _pace * delta / _stride_length(), 1.0)
	_pose(delta)


func _stride_length() -> float:
	return lerpf(1.35, 2.35, smoothstep(1.0, 4.5, _pace))


func _pose(_delta: float) -> void:
	var going := smoothstep(0.05, 0.6, _pace)
	var trot := smoothstep(2.0, 3.2, _pace)
	# The share of the stride a foot stands, and how far it then sweeps back.
	var stands := lerpf(0.62, 0.36, trot)
	var sweep := _stride_length() * stands * going
	for i in 4:
		var beat := fposmod(_stride + lerpf(WALK_BEAT[i], TROT_BEAT[i], trot), 1.0)
		if beat < stands:
			# Set down before him, and left behind as he passes over it.
			_step(i, lerpf(0.5, -0.5, beat / stands) * sweep, 0.0)
		else:
			# Off the ground still going back with it, forward, and down again so.
			var k := (beat - stands) / (1.0 - stands)
			var back := -sweep / stands * (1.0 - stands)
			_step(i, _hermite(-0.5 * sweep, 0.5 * sweep, back, back, k),
				pow(sin(k * PI), 0.75) * lerpf(0.13, 0.24, trot) * going)
	var breath := sin(_t * 1.5) * 0.006
	_trunk.position.y = breath * 0.3 - lerpf(0.015, 0.05, trot) * going + sin(_stride * TAU * 2.0) * 0.022 * going * (0.4 + trot)
	_trunk.rotation.z = sin(_stride * TAU) * 0.018 * going
	# Standing he lowers his head, lifts it again and looks about; going, he nods.
	var idle := 1.0 - going
	var low := smoothstep(-0.1, 0.8, sin(_t * 0.23)) * 0.34 * idle
	_neck.rotation = _neck_rest + Vector3(-low + sin(_stride * TAU * 2.0 + 0.8) * 0.045 * going - 0.12 * trot,
		sin(_t * 0.31) * 0.16 * idle, 0.0)
	_head.rotation = _head_rest + Vector3(low * 0.4 + sin(_t * 0.9) * 0.02, 0.0, sin(_t * 0.31) * 0.06 * idle)
	_tail.rotation = Vector3(-0.1 - 0.4 * trot - 0.1 * going, 0.0, sin(_t * 1.1) * 0.14 + maxf(sin(_t * 0.7), 0.0) ** 6.0 * sin(_t * 7.0) * 0.35)


## The curve from [param a] to [param b] that leaves at [param va] and comes in at [param vb].
func _hermite(a: float, b: float, va: float, vb: float, k: float) -> float:
	var k2 := k * k
	var k3 := k2 * k
	return a * (2.0 * k3 - 3.0 * k2 + 1.0) + va * (k3 - 2.0 * k2 + k) + b * (3.0 * k2 - 2.0 * k3) + vb * (k3 - k2)


## Puts the hoof of leg [param i] [param ahead] metres before where it stands
## at rest and [param lift] over the ground, and bends the leg to reach it:
## the knee forward, the hock back.
func _step(i: int, ahead: float, lift: float) -> void:
	var hind := i < 2
	var hip: Vector3 = HIPS[i]
	var low := HOCK if hind else KNEE
	var back := HOCK_BACK if hind else 0.0
	var high := Vector2(hip.y - low, back).length()
	var f := ahead - back
	# Stretched out it would not reach: the shoulder slides down, inside the body.
	var reach := (high + low) * 0.9995
	var y := minf(hip.y, lift + sqrt(maxf(reach * reach - f * f, 0.01)))
	var d := maxf(Vector2(f, y - lift).length(), absf(high - low) + 0.01)
	var to := atan2(f, y - lift)
	var a := acos(clampf((high * high + d * d - low * low) / (2.0 * high * d), -1.0, 1.0))
	var fold := PI - acos(clampf((high * high + low * low - d * d) / (2.0 * high * low), -1.0, 1.0))
	var way := -1.0 if hind else 1.0
	var upper := to + way * a
	_hips[i].position = Vector3(hip.x, y, hip.z)
	_hips[i].rotation.x = upper + atan2(back, hip.y - low)
	_knees[i].rotation.x = upper - way * fold - _hips[i].rotation.x


var _neck_rest: Vector3
var _head_rest: Vector3


## A basis whose up runs along [param up] in the horse's own plane, its -Z on
## the underside.
func _leaning(up: Vector3) -> Basis:
	var y := up.normalized()
	return Basis(Vector3.RIGHT, y, Vector3.RIGHT.cross(y))


func _joint(on: Node3D, at: Vector3) -> Node3D:
	var j := Node3D.new()
	j.position = at
	on.add_child(j)
	return j


func _begin() -> GeoBuilder:
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	return gb


func _end(gb: GeoBuilder, on: Node3D) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = gb.build_mesh(Mats.all())
	on.add_child(mi)
	_neck_rest = _neck.rotation if _neck != null else Vector3.ZERO
	_head_rest = _head.rotation if _head != null else Vector3.ZERO


## The mane, falling to the right of the crest in uneven locks.
func _mane(gb: GeoBuilder) -> void:
	Sculpt.grid(gb, &"wool_2s", 26, 5, func(u: float, v: float) -> Vector3:
		var crest: Vector3 = Sculpt.loft_point(NECK, 0.25, lerpf(0.24, 0.9, u))
		var fall := v * (0.2 + 0.05 * sin(u * 31.0) + 0.03 * sin(u * 73.0)) * (0.55 + 0.45 * sin(u * PI))
		return crest + Vector3(0.012 + minf(v * 0.16, 0.085) + 0.012 * sin(u * 57.0) * v, -fall * 0.12 + 0.012,
			0.022 * (1.0 - v) - fall * 0.95),
		func(u: float, v: float) -> Color: return MANE.lerp(SHADE, 0.18 + 0.2 * sin(u * 57.0) + 0.2 * v), false)


## The head: his long face, eyes, nostrils and ears, the forelock, and the bridle.
func _face(gb: GeoBuilder) -> void:
	Sculpt.loft(gb, &"hide", Transform3D.IDENTITY, HEAD, 18, func(_u: float, v: float) -> Color:
		return COAT.lerp(MUZZLE, smoothstep(0.7, 0.95, v)))
	for side: float in [-1.0, 1.0]:
		var ball := PackedVector2Array([Vector2(0.0, -0.02), Vector2(0.015, -0.014), Vector2(0.02, 0.0), Vector2(0.015, 0.014), Vector2(0.0, 0.02)])
		Sculpt.lathe(gb, &"eye", Transform3D(Basis.IDENTITY, Vector3(side * 0.068, 0.1, 0.026)), ball, 10, Color(0.05, 0.035, 0.03))
		# The bone over the eye.
		Sculpt.lathe(gb, &"hide", Transform3D(Basis.IDENTITY.scaled(Vector3(0.8, 1.5, 0.7)), Vector3(side * 0.062, 0.085, 0.043)), ball, 10, COAT)
		Sculpt.lathe(gb, &"hide", Transform3D(Basis.IDENTITY.scaled(Vector3(0.5, 0.8, 0.45)), Vector3(side * 0.036, 0.468, 0.022)), ball, 8, Color(0.08, 0.05, 0.05))
		# Ears, pricked forward.
		var ear := Transform3D(Basis(Vector3.BACK, -side * 0.28) * Basis(Vector3.RIGHT, 0.35), Vector3(side * 0.042, -0.03, 0.03))
		Sculpt.loft(gb, &"hide", ear * Transform3D(Basis(Vector3.RIGHT, PI * 0.75), Vector3.ZERO), [[-0.01, 0.016, 0.012, 0.014, 0.0, 0.0, 2.0],
			[0.04, 0.026, 0.012, 0.02, 0.0, 0.0, 2.0], [0.08, 0.017, 0.008, 0.014, 0.0, 0.0, 2.0], [0.115, 0.002, 0.002, 0.002, 0.0, 0.0, 2.0]],
			8, COAT.lerp(SHADE, 0.2))
	Sculpt.loft(gb, &"hair", Transform3D.IDENTITY, [[-0.07, 0.03, 0.02, 0.02, 0.0, 0.045, 2.0], [0.0, 0.035, 0.012, 0.014, 0.0, 0.062, 2.0],
		[0.08, 0.025, 0.01, 0.012, 0.0, 0.066, 2.0], [0.14, 0.003, 0.003, 0.003, 0.0, 0.06, 2.0]], 8, MANE)
	# The bridle: brow, nose and cheek straps, with bronze at the bit.
	for at: float in [0.045, 0.325]:
		_strap(gb, at)
	for side: float in [-1.0, 1.0]:
		var top := Vector3(side * 0.083, 0.045, -0.02)
		var bit := Vector3(side * 0.053, 0.385, -0.02)
		var d := bit - top
		Sculpt.loft(gb, &"hide", Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())), top), [[0.0, 0.004, 0.011, 0.011, 0.0, 0.0, 3.0],
			[d.length() * 0.35, 0.004, 0.011, 0.011, side * 0.008, 0.0, 3.0], [d.length(), 0.004, 0.011, 0.011, 0.0, 0.0, 3.0]], 6, STRAP)
		var boss := PackedVector2Array([Vector2(0.0, -0.006), Vector2(0.02, -0.004), Vector2(0.022, 0.002), Vector2(0.0, 0.01)])
		Sculpt.lathe(gb, &"bronze", Transform3D(Basis(Vector3.BACK, -side * PI * 0.5), bit), boss, 12, Color.WHITE)


## A strap round the head, [param at] along it.
func _strap(gb: GeoBuilder, at: float) -> void:
	var span: float = HEAD[-1][0] - HEAD[0][0]
	Sculpt.grid(gb, &"hide", 18, 2, func(u: float, v: float) -> Vector3:
		# The loft is even in its rings, not in its length: find the ring here.
		var want := at + (v - 0.5) * 0.024
		var f := 0.0
		for i in HEAD.size() - 1:
			if want >= HEAD[i][0]:
				f = (i + clampf((want - HEAD[i][0]) / (HEAD[i + 1][0] - HEAD[i][0]), 0.0, 1.0)) / (HEAD.size() - 1.0)
		var p := Sculpt.loft_point(HEAD, u, f)
		return Vector3(p.x, want, p.z) + Vector3(p.x, 0.0, p.z).normalized() * (0.005 if v == 0.5 else 0.003), STRAP, true,
		Vector3(0.0, at, 0.0) if span > 0.0 else null)


func _leg(i: int) -> void:
	var hind := i < 2
	var hip := _joint(self, HIPS[i])
	_hips.append(hip)
	var top: float = (HIPS[i] as Vector3).y
	var gb := _begin()
	var fold := (HOCK if hind else KNEE) - top
	# The blade and the haunch lean in over the ribs.
	var inward := -signf(hip.position.x) * 0.045
	if hind:
		Sculpt.loft(gb, &"hide", Transform3D.IDENTITY, [[0.21, 0.0, 0.0, 0.0, inward, 0.02, 2.0], [0.16, 0.05, 0.09, 0.08, inward, 0.02, 2.0], [0.06, 0.085, 0.18, 0.16, 0.0, 0.03, 2.0],
			[-0.12, 0.088, 0.165, 0.15, 0.0, 0.0, 2.0], [-0.27, 0.062, 0.09, 0.095, 0.0, 0.03, 2.0], [-0.39, 0.043, 0.052, 0.062, 0.0, 0.085, 2.0],
			[fold, 0.042, 0.045, 0.062, 0.0, HOCK_BACK, 2.0], [fold - 0.06, 0.03, 0.03, 0.035, 0.0, HOCK_BACK, 2.0]], 14, COAT)
	else:
		Sculpt.loft(gb, &"hide", Transform3D.IDENTITY, [[0.29, 0.0, 0.0, 0.0, inward, 0.02, 2.0], [0.2, 0.045, 0.08, 0.09, inward, 0.02, 2.0], [0.06, 0.075, 0.12, 0.13, 0.0, 0.0, 2.0],
			[-0.1, 0.066, 0.085, 0.095, 0.0, 0.0, 2.0], [-0.26, 0.047, 0.052, 0.058, 0.0, 0.0, 2.0], [-0.38, 0.037, 0.04, 0.042, 0.0, 0.0, 2.0],
			[fold, 0.044, 0.05, 0.042, 0.0, 0.0, 2.2], [fold - 0.06, 0.03, 0.03, 0.03, 0.0, 0.0, 2.0]], 14, COAT)
	_end(gb, hip)
	var knee := _joint(hip, Vector3(0.0, fold, HOCK_BACK if hind else 0.0))
	_knees.append(knee)
	var h := HOCK if hind else KNEE
	gb = _begin()
	Sculpt.loft(gb, &"hide", Transform3D.IDENTITY, [[0.04, 0.03, 0.03, 0.035, 0.0, 0.0, 2.0], [0.0, 0.041, 0.045, 0.05, 0.0, 0.0, 2.2],
		[-0.08, 0.032, 0.034, 0.04, 0.0, 0.0, 2.0], [-h * 0.55, 0.027, 0.029, 0.034, 0.0, 0.0, 2.0], [0.13 - h, 0.036, 0.036, 0.045, 0.0, 0.004, 2.0],
		[0.085 - h, 0.031, 0.034, 0.034, 0.0, -0.012, 2.0], [0.05 - h, 0.04, 0.045, 0.035, 0.0, -0.025, 2.0]], 12, func(_u: float, v: float) -> Color:
			return COAT.lerp(SHADE, 0.7 * smoothstep(0.55, 1.0, v)))
	Sculpt.loft(gb, &"ivory", Transform3D.IDENTITY, [[0.065 - h, 0.03, 0.03, 0.03, 0.0, -0.022, 2.0], [0.055 - h, 0.043, 0.05, 0.038, 0.0, -0.025, 2.0],
		[0.004 - h, 0.054, 0.066, 0.043, 0.0, -0.034, 2.0], [-h, 0.002, 0.002, 0.002, 0.0, -0.034, 2.0]], 14, HOOF)
	_end(gb, knee)
