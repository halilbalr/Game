class_name TeamHorse
extends Node3D
## A horse of the Bronze Age, small and thickset, with a standing neck, a mane
## down one side of it, a bridle, and legs that walk and trot under him: those
## of Rhesus's team, "whiter than snow, and swift as the winds" (Iliad
## 10.437), and the teams of the chariots. One skin over all his joints
## ([HorseHide]). He stands with his head toward local -Z. Freed, he goes
## after whoever leads him ([method follow]; see mission_rhesus.gd).

const STRAP := Color(0.36, 0.09, 0.07)

## Where each leg hangs from the body, and the height of its middle joint
## (knee or hock) over the ground. Hind first, left then right.
const HIPS := [Vector3(-0.138, 1.0, 0.52), Vector3(0.138, 1.0, 0.52), Vector3(-0.129, 0.93, -0.46), Vector3(0.129, 0.93, -0.46)]
const HOCK := 0.52
const KNEE := 0.47
## How far behind its hip a hind leg's hock stands.
const HOCK_BACK := 0.12
## The height of the fetlock, which lets the hoof stand flat whatever way the
## leg leans over it, and hang when it is lifted.
const FETLOCK := 0.135

const NECK_AT := Vector3(0.0, 1.17, -0.5)
const POLL := Vector3(0.0, 1.70, -0.885)
const EAR := Vector3(0.042, 1.733, -0.853)
const TAIL := Vector3(0.0, 1.235, 0.72)
## The eye in the head's own space: along the head, and out of the forehead.
const EYE := Vector3(0.0528, 0.152, 0.02)

## Which coat he wears ([constant HorseHide.COATS]); set before [method build].
var coat: String = "white"

var _hips: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _hooves: Array[Node3D] = []
var _ears: Array[Node3D] = []
var _trunk: Node3D
var _neck: Node3D
var _head: Node3D
var _tail: Node3D
var _bones: Skeleton3D
## The joints in the order of the skin's weights (horse.json).
var _joints: Array[Node3D] = []
## How far through the stride he is, 0 to 1, and how fast he is going.
var _stride := 0.0
var _pace := 0.0
var _t := 0.0
var _startled := 0.0


func _init() -> void:
	name = "TeamHorse"


## Builds the horse on the ground beneath its origin.
func build() -> void:
	_t = float(get_index()) * 1.7
	_trunk = _joint(self, Vector3.ZERO)
	_neck = _joint(_trunk, NECK_AT)
	_neck.basis = _leaning(Vector3(0.0, 0.82, -0.57))
	_neck_rest = _neck.rotation
	_head = _joint(_neck, _neck.transform.affine_inverse() * POLL)
	_head.basis = _neck.basis.inverse() * _leaning(Vector3(0.0, -0.74, -0.673))
	_head_rest = _head.rotation
	for side: float in [-1.0, 1.0]:
		_ears.append(_joint(_head, (_neck.transform * _head.transform).affine_inverse() * (EAR * Vector3(side, 1, 1))))
	_tail = _joint(_trunk, TAIL)
	for i in 4:
		var hind := i < 2
		_hips.append(_joint(self, HIPS[i]))
		_knees.append(_joint(_hips[i], Vector3(0.0, (HOCK if hind else KNEE) - (HIPS[i] as Vector3).y, HOCK_BACK if hind else 0.0)))
		_hooves.append(_joint(_knees[i], Vector3(0.0, FETLOCK - (HOCK if hind else KNEE), 0.0)))
	_joints = [_trunk, _neck, _head, _ears[0], _ears[1], _tail]
	for i in 4:
		_joints.append_array([_hips[i], _knees[i], _hooves[i]])
	_put_on_skin()
	_bridle()
	_pose(0.0)


## His skin and hair over the joints as they stand now.
func _put_on_skin() -> void:
	_bones = Skeleton3D.new()
	add_child(_bones)
	var skin := Skin.new()
	for i in _joints.size():
		_bones.add_bone("j%d" % i)
		skin.add_bind(i, _in_me(_joints[i]).affine_inverse())
	var parts := {HorseHide.mesh(): HorseHide.hide(coat)}
	for hair: String in ["mane", "forelock", "tail"]:
		parts[HorseHide.locks(hair)] = HorseHide.hair(coat)
	for mesh: ArrayMesh in parts:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.skin = skin
		mi.material_override = parts[mesh]
		_bones.add_child(mi)
		mi.skeleton = NodePath("..")


## Where joint [param j] is, in his own space.
func _in_me(j: Node3D) -> Transform3D:
	var out := j.transform
	var on := j.get_parent() as Node3D
	while on != self:
		out = on.transform * out
		on = on.get_parent() as Node3D
	return out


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


## Someone strange at his head: he throws it up.
func toss() -> void:
	_startled = 1.0


## Where the ring of his halter is, under the jaw, for the rope tied to it.
func halter() -> Vector3:
	return _head.to_global(Vector3(0.0, 0.33, -0.085))


func _stride_length() -> float:
	return lerpf(1.35, 2.35, smoothstep(1.0, 4.5, _pace))


func _pose(_delta: float) -> void:
	var going := smoothstep(0.05, 0.6, _pace)
	var trot := smoothstep(2.0, 3.2, _pace)
	# The share of the stride a foot stands, and how far it then sweeps back.
	var stands := lerpf(0.62, 0.36, trot)
	var sweep := _stride_length() * stands * going
	for i in 4:
		var at := Gait.foot(i, _stride, trot, stands, sweep, lerpf(0.13, 0.24, trot) * going)
		_step(i, at.x, at.y)
	var breath := sin(_t * 1.5) * 0.006
	_trunk.position.y = breath * 0.3 - lerpf(0.015, 0.05, trot) * going + sin(_stride * TAU * 2.0) * 0.022 * going * (0.4 + trot)
	_trunk.rotation.z = sin(_stride * TAU) * 0.018 * going
	# Standing he lowers his head, lifts it again and looks about; going, he nods.
	var idle := 1.0 - going
	var low := smoothstep(-0.1, 0.8, sin(_t * 0.23)) * 0.34 * idle
	_neck.rotation = _neck_rest + Vector3(-low + sin(_stride * TAU * 2.0 + 0.8) * 0.045 * going - 0.12 * trot,
		sin(_t * 0.31) * 0.16 * idle, 0.0)
	if _startled > 0.0:
		_startled = maxf(_startled - _delta * 0.8, 0.0)
		_neck.rotation.x += sin(_startled * TAU * 1.6) * 0.3 * _startled + 0.16 * _startled
		_neck.rotation.y += sin(_startled * 9.0) * 0.12 * _startled
	_head.rotation = _head_rest + Vector3(low * 0.4 + sin(_t * 0.9) * 0.02, 0.0, sin(_t * 0.31) * 0.06 * idle)
	# (At a trot he carries it; at rest it hangs, and drives off the flies.)
	_tail.rotation = Vector3(-0.38 * trot - 0.08 * going + sin(_stride * TAU * 2.0) * 0.05 * going, 0.0, sin(_t * 1.1) * 0.07 + maxf(sin(_t * 0.7), 0.0) ** 6.0 * sin(_t * 7.0) * 0.35)
	# His ears go their own ways after what he hears, and back when he is afraid.
	for i in 2:
		var side := i * 2.0 - 1.0
		var listens := smoothstep(0.35, 0.9, sin(_t * (0.53 + 0.17 * i) + i * 2.6)) * idle
		_ears[i].rotation = Vector3(0.75 * _startled + 0.18 * trot, -side * 1.1 * listens, side * 0.12 * listens)
	_wear()


## Bends the skin to the joints; his sides go out and in as he breathes.
func _wear() -> void:
	for i in _joints.size():
		var at := _in_me(_joints[i])
		if i == 0:
			at.basis = at.basis.scaled_local(Vector3(1.0 + (0.012 + 0.008 * smoothstep(1.0, 4.0, _pace)) * sin(_t * (1.5 + _pace * 0.5)), 1.0, 1.0))
		_bones.set_bone_pose(i, at)


## Puts the hoof of leg [param i] [param ahead] metres before where it stands
## at rest and [param lift] over the ground, and bends the leg to reach it:
## the knee forward, the hock back, the hoof flat on the ground and hanging
## from the fetlock as it is lifted.
func _step(i: int, ahead: float, lift: float) -> void:
	var hind := i < 2
	var hip: Vector3 = HIPS[i]
	var low := HOCK if hind else KNEE
	var back := HOCK_BACK if hind else 0.0
	var high := Vector2(hip.y - low, back).length()
	var bent := Gait.bend(hip.y, high, low - FETLOCK, ahead - back, lift + FETLOCK, -1.0 if hind else 1.0)
	_hips[i].position = Vector3(hip.x, bent.x, hip.z)
	_hips[i].rotation.x = bent.y + atan2(back, hip.y - low)
	_knees[i].rotation.x = bent.z - _hips[i].rotation.x
	_hooves[i].rotation.x = -bent.z * (1.0 - smoothstep(0.02, 0.1, lift)) - minf(lift * 5.0, 1.0)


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


## The bridle and his eyes, on the head.
func _bridle() -> void:
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	var home := _in_me(_head).affine_inverse()
	for name_: String in ["nose", "poll", "brow", "cheek_l", "cheek_r"]:
		var made := HorseHide.strap(name_)
		_strap(gb, home, made[0], made[1], 0.019 if name_ == "nose" else 0.016)
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * EYE.x, EYE.y, EYE.z)
		# A dark eye, wide set, with the light on it.
		var ball := PackedVector2Array([Vector2(0.0, -0.0205), Vector2(0.0105, -0.0175), Vector2(0.0178, -0.0102), Vector2(0.0205, 0.0), Vector2(0.0178, 0.0102), Vector2(0.0105, 0.0175), Vector2(0.0, 0.0205)])
		Sculpt.lathe(gb, &"eye", Transform3D(Basis.IDENTITY, at), ball, 16, Color(0.05, 0.028, 0.018))
		var ring := home * (HorseHide.strap("cheek_l" if side < 0.0 else "cheek_r")[0][13])
		var boss := PackedVector2Array([Vector2(0.0, -0.006), Vector2(0.012, -0.005), Vector2(0.015, 0.0), Vector2(0.011, 0.005), Vector2(0.0, 0.007)])
		Sculpt.lathe(gb, &"bronze_dull", Transform3D(Basis(Vector3.BACK, -side * PI * 0.5), ring), boss, 14, Color.WHITE)
	var mi := MeshInstance3D.new()
	mi.mesh = gb.build_mesh(Mats.all())
	_head.add_child(mi)


## A leather strap [param wide] metres across along [param line] on the skin,
## out along [param outs]; [param home] brings both into the space of the mesh.
func _strap(gb: GeoBuilder, home: Transform3D, line: PackedVector3Array, outs: PackedVector3Array, wide: float) -> void:
	var last := line.size() - 1
	var pos := func(u: float, v: float) -> Vector3:
		var f := v * last
		var i := mini(int(f), last - 1)
		var p := line[i].lerp(line[i + 1], f - i)
		var out := outs[i].slerp(outs[i + 1], f - i).normalized()
		var way := (line[mini(i + 2, last)] - line[maxi(i - 1, 0)]).normalized()
		var side := way.cross(out).normalized()
		# Round its edge: over, down the side, and back beneath.
		var a := u * TAU
		return home * (p + side * wide * 0.5 * signf(cos(a)) * pow(absf(cos(a)), 0.35) + out * 0.0035 * sin(a))
	var inside := func(_u: float, v: float) -> Vector3:
		var f := v * last
		var i := mini(int(f), last - 1)
		return home * line[i].lerp(line[i + 1], f - i)
	Sculpt.grid(gb, &"hide", 8, last * 2, pos, STRAP, true, inside)
