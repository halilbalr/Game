class_name StakeCrew
extends Node3D
## The stake in the Cyclops's eye: Odysseus over the butt of it and four men
## with their hands on the shaft, who turn it "as a man bores a ship's timber
## with a drill" (Odyssey 9.380-388). Its origin is the eye, and the shaft
## comes down to it along -Z.
## [codeblock]
## var crew := StakeCrew.new()
## add_child(crew)
## crew.setup(eye, Vector3.RIGHT, _stake_mesh(), odysseus, four_men)
## crew.driven = 0.5   # 0 held over the eye, 1 as deep as it goes
## crew.turned = 1.0   # -1 to 1: which way they have it turned
## [/codeblock]

## How steeply it comes down on him (radians from the level): he lies with
## his neck bent aside, and his face is half turned to them (9.372).
const SLOPE := 0.24
## The stake: how long and how thick it is beside the mesh, a trunk's length.
const LONG := 1.22
const THICK := 0.62
## Its point stands off this far (m) before it goes in, and goes in this deep.
const OFF := 0.62
const DEEP := 0.26
## Where the men stand along it from the point (m), and to which side.
const PLACES: Array[Vector2] = [Vector2(1.02, -1.0), Vector2(1.22, 1.0), Vector2(1.62, -1.0), Vector2(1.80, 1.0)]
## From the middle of the shaft to a man's feet (m), and to his who has the butt.
const BESIDE := 0.50
const BEHIND := 0.36
## How far a turn takes the shaft round (radians) and how fast they follow (1/s).
const TURN := 0.85
const FOLLOW := 7.0

## Where they are to have it (see above); the shaft and the men go after.
var driven: float = 0.0
var turned: float = 0.0
## Odysseus, and all five of them, he first.
var hero: Humanoid
var crew: Array[Humanoid] = []
## What the player sees it through while he turns it.
var camera: Camera3D
## The glow of the point.
var glow: OmniLight3D

var _shaft := Node3D.new()
var _holds: Array[Node3D] = []
var _in: float = 0.0
var _round: float = 0.0
var _floor: float = 0.0


## Sets them round it. [param out] is the way (level) from the eye to where he
## who leans on the butt stands; [param floor_y] the height of the ground.
func setup(eye: Vector3, out: Vector3, stake: Node3D, odysseus: Humanoid, four: Array[Humanoid], floor_y: float) -> void:
	var level := Vector3(out.x, 0.0, out.z).normalized()
	var up_it := level * cos(SLOPE) + Vector3.UP * sin(SLOPE)
	global_transform = Transform3D(Basis.looking_at(-up_it, Vector3.UP), eye)
	_floor = floor_y
	add_child(_shaft)
	if stake.get_parent() != null:
		stake.get_parent().remove_child(stake)
	_shaft.add_child(stake)
	# (Its point is at -X of its own mesh, 1.05 from the middle.)
	stake.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5) * Basis.from_scale(Vector3(LONG, THICK, THICK)), Vector3(0.0, 0.0, 1.05 * LONG))
	stake.visible = true
	glow = OmniLight3D.new()
	glow.light_color = Color(1.0, 0.45, 0.14)
	glow.light_energy = 1.0
	glow.light_specular = 0.25
	glow.omni_range = 3.2
	glow.position = Vector3(0.0, 0.12, 0.05)
	_shaft.add_child(glow)
	hero = odysseus
	crew = [odysseus]
	crew.append_array(four)
	for i in crew.size():
		var hold := Node3D.new()
		add_child(hold)
		_holds.append(hold)
		var man := crew[i]
		# (They have laid their shields down.)
		man.stance = &"idle"
		man.look_point = eye
		man.at_ease = false
		_stand(i)
		man.perform(&"bore_butt" if i == 0 else (&"bore_left" if PLACES[i - 1].y < 0.0 else &"bore_right"), hold)
	camera = Camera3D.new()
	camera.fov = 46.0
	add_child(camera)
	_place()


## Sets what the player sees it from.
func look_from(from: Vector3, at: Vector3) -> void:
	camera.look_at_from_position(from, at, Vector3.UP)


## They let go of it and stand back.
func let_go() -> void:
	for man in crew:
		if is_instance_valid(man):
			man.end_deed()
			man.look_point = null


func _process(delta: float) -> void:
	var k := 1.0 - exp(-FOLLOW * delta)
	_in = lerpf(_in, driven, k)
	_round = lerpf(_round, turned, k)
	_place()
	for i in crew.size():
		if is_instance_valid(crew[i]) and crew[i].deed != &"":
			_stand(i)


## How far down the shaft the point is from the eye: off it, or in it.
func _slid() -> float:
	return lerpf(OFF, -DEEP, clampf(_in, 0.0, 1.0))


func _place() -> void:
	_shaft.position = Vector3(0.0, 0.0, _slid())
	_shaft.rotation = Vector3(0.0, 0.0, _round * TURN)
	for i in _holds.size():
		_holds[i].position = Vector3(0.0, 0.0, _slid() + _along(i))


func _along(i: int) -> float:
	return 2.05 * LONG + 0.02 if i == 0 else PLACES[i - 1].x


## Each keeps his feet where he took hold, near enough, and goes with the turn.
func _stand(i: int) -> void:
	var man := crew[i]
	var on := global_transform * Vector3(0.0, 0.0, lerpf(_slid(), 0.0, 0.35) + _along(i))
	var side := 0.0 if i == 0 else PLACES[i - 1].y
	var at := on + (global_basis.z * BEHIND if i == 0 else global_basis.x * side * BESIDE)
	at += global_basis.x * _round * (0.05 if i == 0 else 0.03) * (1.0 if side == 0.0 else -side)
	at.y = _floor
	man.global_position = at
	var to := on - at
	man.rotation.y = atan2(-to.x, -to.z) + _round * 0.10


