class_name Swimmer
extends Node3D
## Odysseus in the sea, with nothing under him: he swims where the player
## looks, rides the swell, and is thrown on the rocks if he goes in where the
## surf breaks (Odyssey 5.313-453). His whole body is seen, from a camera
## behind and above him in the water.
##
## [codeblock]
## var swimmer := Swimmer.new()
## swimmer.sea = sea_world.sea
## swimmer.ground = sea_world.ground_height
## add_child(swimmer)
## swimmer.enter(player, "odysseus_spent", at, yaw)
## swimmer.controlled = true
## [/codeblock]

## The surf has thrown him on rock (0..1).
signal dashed(strength: float)
## One stroke begun: for its sound.
signal stroke_made(hard: float)

const BOOM := Vector3(0.35, 1.25, 3.5)
const FOLLOW := 5.0
## How soon he goes up and down with the water he lies in (1/s).
const RIDE := 22.0
## Rock steeper than this throws him back; a gentler shore he can walk up.
const TOO_STEEP := 0.55

var sea: Sea
## Callable(x, z) -> float: the height of the ground there.
var ground: Callable
## When true the movement controls swim him.
var controlled: bool = false
## When set (and not controlled) he makes for this point by himself.
var autopilot_to: Variant = null
## What carries him: the drift of the sea, the backwash (m/s).
var current := Vector3.ZERO
var velocity := Vector3.ZERO
var easy: float = 2.3
var hard: float = 3.9
var turn: float = 2.4
## 1 fresh, 0 spent: hard swimming costs it, an easy stroke wins it back.
var breath: float = 1.0
var figure: Humanoid
## Where he is held to a thing, in its own space (see [method hold_to]).
var held_at := Vector3.ZERO
var _held: Node3D
var _held_yaw: float = 0.0
## The eye hangs from this (see Player.riding).
var seat: Node3D
var camera: Camera3D
var _player: Player
var _yaw: float = 0.0
var _cam_at := Vector3.INF
var _throttle: float = 0.0
var _struck_cool: float = 0.0
var _wake: CPUParticles3D


func _init() -> void:
	name = "Swimmer"
	process_physics_priority = 10
	process_priority = 20


func _ready() -> void:
	# (Nobody yet: he gets his body when he first goes in.)
	figure = _nobody()
	seat = Node3D.new()
	add_child(seat)
	seat.position = Vector3(0, -1.35, 0.1)
	camera = Camera3D.new()
	camera.name = "SwimCamera"
	camera.far = 9000.0
	camera.fov = float(Game.settings.get("fov", 75.0))
	add_child(camera)
	camera.top_level = true
	_wake = CPUParticles3D.new()
	_wake.amount = 24 if Game.lite else 70
	_wake.lifetime = 0.7
	_wake.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_wake.emission_sphere_radius = 0.35
	_wake.direction = Vector3(0, 1, 0.3)
	_wake.spread = 60.0
	_wake.initial_velocity_min = 0.5
	_wake.initial_velocity_max = 1.6
	_wake.gravity = Vector3(0, -7, 0)
	_wake.scale_amount_min = 0.3
	_wake.scale_amount_max = 1.0
	var drop := SphereMesh.new()
	drop.radius = 0.011
	drop.height = 0.024
	drop.radial_segments = 5
	drop.rings = 3
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.86, 0.93, 0.95)
	m.roughness = 0.2
	drop.material = m
	_wake.mesh = drop
	_wake.emitting = false
	add_child(_wake)
	visible = false
	set_process(false)
	set_physics_process(false)


func _nobody() -> Humanoid:
	var f := Humanoid.new()
	f.watching = false
	f.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(f)
	return f


## Puts [param player] in the water at [param at], his head toward [param
## yaw], in the clothes of [param outfit].
func enter(player: Player, outfit: String, at: Vector3, yaw: float) -> void:
	_player = player
	if str(figure.look.get("id", "")) != outfit:
		if not figure.look.is_empty():
			# (A figure is dressed once; in other clothes he is another.)
			figure.queue_free()
			figure = _nobody()
		figure.setup(outfit, Data.characters.get("outfits", {}).get(outfit, {}), 0, "")
	figure.process_mode = Node.PROCESS_MODE_INHERIT
	figure.stance = &"swim"
	place(at, yaw)
	player.velocity = Vector3.ZERO
	player.riding = true
	player.move_enabled = false
	player.combat_enabled = false
	player.set_action(&"")
	player.reparent(seat, false)
	player.position = Vector3.ZERO
	player.rotation = Vector3.ZERO
	visible = true
	set_process(true)
	set_physics_process(true)
	_cam_at = Vector3.INF
	_aim_camera(0.0)
	if get_viewport().get_camera_3d() == player.camera or get_viewport().get_camera_3d() == null:
		camera.make_current()


## He is out of it: the player's own eye takes the screen back.
func leave() -> void:
	release()
	controlled = false
	visible = false
	if sea != null:
		sea.stir(Vector3.ZERO, 0.0, -1.0)
	figure.process_mode = Node.PROCESS_MODE_DISABLED
	set_process(false)
	set_physics_process(false)
	if get_viewport().get_camera_3d() == camera:
		_player.camera.make_current()


func place(at: Vector3, yaw: float) -> void:
	_yaw = yaw
	velocity = Vector3.ZERO
	rotation = Vector3(0, yaw, 0)
	global_position = Vector3(at.x, sea.height(at.x, at.z) if sea != null else 0.0, at.z)
	_cam_at = Vector3.INF


## Has him hold on to [param thing] (a rock, the side of a raft, a trunk
## afloat) at [param at] and turned [param yaw], both in its own space, in
## [param stance]; he goes where it goes until [method release].
func hold_to(thing: Node3D, at: Vector3, yaw: float, stance: StringName) -> void:
	_held = thing
	held_at = at
	_held_yaw = yaw
	figure.stance = stance
	velocity = Vector3.ZERO
	_throttle = 0.0


## Lets go, and swims.
func release() -> void:
	_held = null
	figure.reach_l = null
	figure.reach_r = null
	figure.stance = &"swim"


## True while he holds on to something.
func holding() -> bool:
	return is_instance_valid(_held)


## True while he is in the water and his body is seen there.
func swimming() -> bool:
	return visible


func forward() -> Vector3:
	return Vector3(-sin(_yaw), 0.0, -cos(_yaw))


## How deep the water is under him (m).
func depth() -> float:
	return -float(ground.call(global_position.x, global_position.z)) if ground.is_valid() else 30.0


func _physics_process(delta: float) -> void:
	if holding():
		global_transform = _held.global_transform.orthonormalized() * Transform3D(Basis(Vector3.UP, _held_yaw), held_at)
		_yaw = global_rotation.y
		breath = minf(breath + 0.09 * delta, 1.0)
		return
	var want := Vector3.ZERO
	var strong := false
	if controlled:
		var v := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
		if v.length() > 0.1:
			var look := _look_yaw()
			want = Vector3(v.x, 0.0, v.y).rotated(Vector3.UP, look).limit_length(1.0)
			strong = Input.is_action_pressed(&"sprint") and breath > 0.02
	elif autopilot_to is Vector3:
		var to: Vector3 = (autopilot_to as Vector3) - global_position
		to.y = 0.0
		if to.length() > 0.6:
			want = to.normalized()
	breath = clampf(breath + (-0.13 if strong else 0.09) * delta, 0.0, 1.0)
	_throttle = move_toward(_throttle, want.length() * (1.0 if strong else 0.72), delta * 1.6)
	if want.length() > 0.1:
		_yaw = lerp_angle(_yaw, atan2(-want.x, -want.z), 1.0 - exp(-turn * delta))
	# Each stroke drives him on, and he slides between them.
	var was := figure.stroke
	figure.stroke = was + delta * lerpf(0.34, 0.72, _throttle) * (1.0 if _throttle > 0.05 else 0.0)
	if fposmod(was, 1.0) < 0.3 and fposmod(figure.stroke, 1.0) >= 0.3:
		stroke_made.emit(_throttle)
	var surge := 0.8 + 0.45 * maxf(0.0, sin(TAU * (fposmod(figure.stroke, 1.0) - 0.3)))
	var go := forward() * (hard if strong else easy) * clampf(_throttle * 1.3, 0.0, 1.0) * surge
	velocity = velocity.lerp(go + current, 1.0 - exp(-2.2 * delta))
	var next := global_position + velocity * delta
	_struck_cool -= delta
	if ground.is_valid():
		next = _off_the_rock(next, delta)
	next.y = lerpf(global_position.y, sea.height(next.x, next.z), 1.0 - exp(-RIDE * delta)) if sea != null else 0.0
	global_position = next
	# He lies along the face of the wave he is on.
	var f := forward()
	var pitch := atan2(sea.height(next.x + f.x, next.z + f.z) - sea.height(next.x - f.x, next.z - f.z), 2.0) if sea != null else 0.0
	rotation = Vector3(lerp_angle(rotation.x, pitch * 0.8, minf(1.0, delta * 5.0)), _yaw, 0.0)


## Keeps him out of the rock: where the bottom comes up steep before him the
## surf throws him on it and drags him back.
func _off_the_rock(next: Vector3, delta: float) -> Vector3:
	var h := float(ground.call(next.x, next.z))
	if h < -0.75:
		return next
	var gx := float(ground.call(next.x + 1.5, next.z)) - float(ground.call(next.x - 1.5, next.z))
	var gz := float(ground.call(next.x, next.z + 1.5)) - float(ground.call(next.x, next.z - 1.5))
	var away := Vector3(-gx, 0.0, -gz)
	var steep := away.length() / 3.0
	if steep > TOO_STEEP:
		away = away.normalized()
		if _struck_cool <= 0.0:
			_struck_cool = 2.2
			dashed.emit(clampf(steep, 0.4, 1.0))
		velocity = away * 4.2
		return global_position + velocity * delta
	# Too shallow to swim farther: he touches bottom.
	return next if h < -0.55 else global_position


func _look_yaw() -> float:
	return _player.camera.global_rotation.y if is_instance_valid(_player) else _yaw


func _process(delta: float) -> void:
	if not holding():
		figure.drive = lerpf(figure.drive, clampf(_throttle * 1.5, 0.0, 1.0), 1.0 - exp(-3.0 * delta))
	_wake.emitting = _throttle > 0.3
	if sea != null:
		# (Where his head and shoulders come up through it, not where he is hung.)
		sea.stir(figure.head_position(), _yaw, Vector2(velocity.x, velocity.z).length())
	_aim_camera(delta)
	if get_viewport().get_camera_3d() == _player.camera:
		camera.make_current()


func _aim_camera(delta: float) -> void:
	if not is_instance_valid(_player):
		return
	var look := -_player.camera.global_basis.z
	var flat := Vector3(look.x, 0.0, look.z)
	flat = flat.normalized() if flat.length() > 0.05 else forward()
	var right := flat.cross(Vector3.UP).normalized()
	var head := global_position + Vector3(0, 0.25, 0)
	var want := head + right * BOOM.x + Vector3.UP * (BOOM.y - look.y * 1.8) - flat * BOOM.z
	if sea != null:
		# Over the water, whatever wave runs under it.
		want.y = maxf(want.y, sea.height(want.x, want.z) + 0.55)
	_cam_at = want if _cam_at == Vector3.INF or _cam_at.distance_to(want) > 9.0 else _cam_at.lerp(want, 1.0 - exp(-FOLLOW * delta))
	camera.global_position = _cam_at
	camera.look_at(head + flat * 6.0 + Vector3.UP * (look.y * 5.0 + 0.3), Vector3.UP)
