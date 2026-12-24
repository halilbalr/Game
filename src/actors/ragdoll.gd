class_name Ragdoll
extends Node3D
## A dead man's body given to the physics engine (Jolt): eleven rigid parts,
## hips, trunk, head, upper arms, forearms, thighs and shins, held together at
## the joints by Generic6DOFJoint3D limits a living body has, and thrown by
## the blow that killed him. It folds over steps, a wall's foot, the slope
## and other dead men, comes to rest, and is then taken out of the
## simulation: the figure keeps the pose it settled in.
##
## The figure ([Humanoid]) builds one in [method Humanoid.die] and follows it
## with [method pose] each frame until [method settled]. Values are in
## assets/data/tuning.json under "ragdoll".
##   var rag := Ragdoll.build(figure, parts, push, carried)

## Bodies still being simulated, in all figures: past the cap a death plays
## the figure's own fall (see [method Humanoid.die]).
static var active: int = 0

## Collision layer of the parts ("corpses"), and what they rest on: the
## world and other dead men, not the living (they would kick them about).
const LAYER := 32
const MASK := 1 | 32

## One part: the figure's joint node it moves, the part it hangs from, its
## share of the body's mass (of [constant MASS]), its shape's radius, and
## the angular limits of its joint against its parent, about the parent's
## own X (forward bend +), Y (turn) and Z (out to the side, mirrored for the
## left) axes: [lower, upper] in radians.
class Part:
	var name: String
	var node: Node3D
	var parent: Part
	var share: float
	var radius: float
	var tip: Vector3
	var limits: Array
	var body: RigidBody3D


var _parts: Array[Part] = []
var _scale: float = 1.0
var _t: float = 0.0
var _still: float = 0.0
var _done: bool = false
var _hit: bool = false
var _wet: bool = false
var _max_seconds: float = 7.0


## The joints of [param figure] as parts, from the hips out. [param skip]
## names nodes left out (a head or arm cut off flies on its own).
static func parts_of(figure: Humanoid, nodes: Dictionary, skip: Array) -> Array[Part]:
	var out: Array[Part] = []
	var by_name := {}
	# A part cut away is no measure of the one it hung from.
	nodes = nodes.duplicate()
	for name: String in skip:
		nodes.erase(name)
	# name: [parent, mass share, radius, limits x, limits y, limits z (right side)]
	var spec := [
		["body", "", 0.16, 0.13, [0, 0], [0, 0], [0, 0]],
		["spine", "body", 0.33, 0.14, [-0.45, 0.9], [-0.55, 0.55], [-0.4, 0.4]],
		["head", "spine", 0.07, 0.11, [-0.6, 0.8], [-1.0, 1.0], [-0.45, 0.45]],
		["arm_l", "spine", 0.035, 0.055, [-1.1, 2.8], [-1.0, 1.0], [-0.3, 2.3]],
		["fore_l", "arm_l", 0.025, 0.045, [0.0, 2.4], [-0.08, 0.08], [-0.08, 0.08]],
		["arm_r", "spine", 0.035, 0.055, [-1.1, 2.8], [-1.0, 1.0], [-0.3, 2.3]],
		["fore_r", "arm_r", 0.025, 0.045, [0.0, 2.4], [-0.08, 0.08], [-0.08, 0.08]],
		["thigh_l", "body", 0.11, 0.075, [-0.5, 1.8], [-0.5, 0.5], [-0.2, 0.8]],
		["shin_l", "thigh_l", 0.055, 0.055, [-2.4, 0.0], [-0.08, 0.08], [-0.08, 0.08]],
		["thigh_r", "body", 0.11, 0.075, [-0.5, 1.8], [-0.5, 0.5], [-0.2, 0.8]],
		["shin_r", "thigh_r", 0.055, 0.055, [-2.4, 0.0], [-0.08, 0.08], [-0.08, 0.08]],
	]
	for row: Array in spec:
		var name: String = row[0]
		if skip.has(name) or not nodes.has(name) or nodes[name] == null:
			continue
		var parent_name: String = row[1]
		if parent_name != "" and not by_name.has(parent_name):
			continue
		var p := Part.new()
		p.name = name
		p.node = nodes[name]
		p.parent = by_name.get(parent_name)
		p.share = row[2]
		p.radius = row[3]
		var lz: Array = row[6]
		if name.ends_with("_l"):
			# The left side's outward is the other way about Z.
			lz = [-float(lz[1]), -float(lz[0])]
		p.limits = [row[4], row[5], lz]
		p.tip = _tip(figure, name, nodes)
		by_name[name] = p
		out.append(p)
	return out


## Where the part's far end lies in its own space, unscaled: the next joint
## down the limb, or a length for the ends (head, forearm, shin).
static func _tip(figure: Humanoid, name: String, nodes: Dictionary) -> Vector3:
	var child := {"body": "spine", "spine": "head", "arm_l": "fore_l", "arm_r": "fore_r",
		"thigh_l": "shin_l", "thigh_r": "shin_r"}
	if child.has(name) and nodes.get(child[name]) != null:
		var at := (nodes[child[name]] as Node3D).position
		if name == "body":
			# The hips are a block about the joint, not a bone to the waist.
			return Vector3(0.0, maxf(at.y, 0.08), 0.0)
		return at
	match name:
		"spine":
			return Vector3(0.0, 0.55, 0.0)
		"head":
			return Vector3(0.0, 0.24, 0.0)
		"fore_l", "fore_r":
			var wrist: Node3D = nodes.get("wrist_" + name.right(1))
			var reach := wrist.position.length() if wrist != null else 0.3
			return Vector3(0.0, -(reach + 0.07), 0.0)
		_:
			var thigh: Node3D = nodes.get("shin_" + name.right(1))
			var length := thigh.position.length() if thigh != null else 0.44
			return Vector3(0.0, -length * 0.98, 0.0)


## Builds the body for [param parts] of a figure scaled by [param s] and adds
## it under [param host] (the figure): rigid parts where its joints are now,
## each moving with [param carried] (m/s, how he was moving) and the upper
## body thrown by [param push] (m/s, the killing blow).
static func build(host: Node3D, parts: Array[Part], s: float, push: Vector3, carried: Vector3) -> Ragdoll:
	var rag := Ragdoll.new()
	rag.name = "Ragdoll"
	rag.top_level = true
	rag._parts = parts
	rag._scale = s
	rag._max_seconds = float(Data.tune("ragdoll.max_seconds", 7.0))
	host.add_child(rag)
	rag.global_transform = Transform3D.IDENTITY
	var mass := float(Data.tune("ragdoll.mass", 72.0))
	var damp := float(Data.tune("ragdoll.angular_damp", 2.5))
	var throw: Array = Data.tune("ragdoll.throw", [0.6, 1.0, 1.1, 0.9, 0.25])
	# The joints take their frames from the parts as they would stand at
	# rest, so a limb's limits are a living body's, whatever pose he died in.
	var at_rest := rag._rest_transforms()
	var now: Array[Transform3D] = []
	for p in parts:
		now.append(Transform3D(p.node.global_basis.orthonormalized(), p.node.global_position))
	for i in parts.size():
		var p := parts[i]
		var rb := RigidBody3D.new()
		rb.name = "Part%d" % i
		rb.collision_layer = LAYER
		rb.collision_mask = MASK
		rb.mass = maxf(mass * p.share, 0.5)
		rb.angular_damp = damp
		rb.linear_damp = 0.1
		rb.continuous_cd = p.share > 0.1
		rb.add_child(_shape(p, s))
		rag.add_child(rb)
		rb.global_transform = at_rest[i]
		p.body = rb
	# A man's own parts do not knock against one another.
	for a in parts.size():
		for b in range(a + 1, parts.size()):
			parts[a].body.add_collision_exception_with(parts[b].body)
	for p in parts:
		if p.parent == null:
			continue
		var j := Generic6DOFJoint3D.new()
		# At the joint, in the parent's frame at rest (the rag sits at the origin).
		j.transform = Transform3D(p.parent.body.global_basis, p.body.global_position)
		var axes := ["x", "y", "z"]
		for k in 3:
			var lim: Array = p.limits[k]
			j.set("angular_limit_%s/enabled" % axes[k], true)
			j.set("angular_limit_%s/lower_angle" % axes[k], float(lim[0]))
			j.set("angular_limit_%s/upper_angle" % axes[k], float(lim[1]))
		j.node_a = NodePath("../" + p.parent.body.name)
		j.node_b = NodePath("../" + p.body.name)
		rag.add_child(j)
	# Now to where he really is, moving as he was and thrown by the blow:
	# the trunk and head most, the legs hardly (they buckle under him).
	for i in parts.size():
		var p := parts[i]
		p.body.global_transform = now[i]
		var f := float(throw[4])
		match p.name:
			"body":
				f = float(throw[0])
			"spine":
				f = float(throw[1])
			"head":
				f = float(throw[2])
			"arm_l", "arm_r", "fore_l", "fore_r":
				f = float(throw[3])
		p.body.linear_velocity = carried + push * f
		p.body.angular_velocity = Vector3(randf_range(-1.5, 1.5), randf_range(-1.0, 1.0), randf_range(-1.5, 1.5))
	# The first time the trunk or hips meet the ground: a thud of dust.
	for p in parts.slice(0, 2):
		p.body.contact_monitor = true
		p.body.max_contacts_reported = 1
		p.body.body_entered.connect(rag._on_land.bind(p.body))
	active += 1
	return rag



## The collision shape of [param p] for a figure scaled by [param s]: a
## block for the hips, a ball for the head, a capsule along each bone.
static func _shape(p: Part, s: float) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var tip := p.tip * s
	var length := tip.length()
	if p.parent == null:
		var box := BoxShape3D.new()
		box.size = Vector3(0.3, 0.2, 0.2) * s
		cs.shape = box
		cs.position = Vector3(0.0, 0.03 * s, 0.0)
	elif p.name == "head":
		var ball := SphereShape3D.new()
		ball.radius = p.radius * s
		cs.shape = ball
		cs.position = tip * 0.5
	else:
		var cap := CapsuleShape3D.new()
		cap.radius = p.radius * s
		cap.height = maxf(length, cap.radius * 2.0 + 0.01)
		cs.shape = cap
		cs.position = tip * 0.5
		# A capsule runs along its Y: turn it onto the bone.
		var axis := tip.normalized()
		if length > 0.001 and absf(axis.dot(Vector3.UP)) < 0.999:
			cs.basis = Basis(Vector3.UP.cross(axis).normalized(), Vector3.UP.angle_to(axis))
	return cs


## Each part's transform (unscaled) were every joint at its rest angle,
## hung from the hips as they are now.
func _rest_transforms() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var index := {}
	for i in _parts.size():
		var p := _parts[i]
		index[p] = i
		if p.parent == null:
			out.append(Transform3D(p.node.global_basis.orthonormalized(), p.node.global_position))
			continue
		var up: Transform3D = out[index[p.parent]]
		out.append(Transform3D(up.basis, up * (p.node.position * _scale)))
	return out


## Puts the figure's joints where the parts are. Call once a frame.
func pose() -> void:
	var sb := Basis.from_scale(Vector3.ONE * _scale)
	for p in _parts:
		if is_instance_valid(p.body):
			p.node.global_transform = Transform3D(p.body.global_basis * sb, p.body.global_position)


## Steps the body's clock by [param delta]. True once it has come to rest
## (or run its time out): the parts are then taken out of the simulation
## and freed, and the figure keeps the pose they left it in.
func settled(delta: float) -> bool:
	if _done:
		return true
	_t += delta
	var moving := false
	for p in _parts:
		if is_instance_valid(p.body) and not p.body.sleeping \
				and (p.body.linear_velocity.length_squared() > 0.04 or p.body.angular_velocity.length_squared() > 0.25):
			moving = true
			break
	_still = 0.0 if moving else _still + delta
	if (_still > 0.6 and _t > 1.0) or _t > _max_seconds:
		pose()
		finish()
		return true
	return false


## Ends the simulation now: the parts are freed.
func finish() -> void:
	if _done:
		return
	_done = true
	active = maxi(active - 1, 0)
	queue_free()


## In the river the body floats: each part under the water is borne up and
## taken along by the stream (Iliad 21.120, the dead sent down to the sea).
func _physics_process(delta: float) -> void:
	if _done or River.here == null:
		return
	var up := float(Data.tune("ragdoll.float", 1.35)) * 9.8
	var drag := float(Data.tune("ragdoll.water_drag", 2.6))
	for p in _parts:
		if not is_instance_valid(p.body):
			continue
		var at := p.body.global_position
		if River.depth_at(at) <= 0.0:
			continue
		if not _wet:
			_wet = true
			Impact.splash(get_parent(), at, 0.9)
		var under := clampf(River.depth_at(at) / (0.16 * _scale), 0.0, 1.0)
		p.body.apply_central_force(Vector3.UP * p.body.mass * up * under)
		var stream := River.downstream(at.z) * River.here.drift()
		p.body.linear_velocity = p.body.linear_velocity.lerp(stream, 1.0 - exp(-drag * under * delta))
		p.body.angular_velocity *= exp(-drag * under * delta)


## True when the body has come to float in the river.
func afloat() -> bool:
	return _wet


## The parts of the body (for tests and the dust).
func bodies() -> Array[RigidBody3D]:
	var out: Array[RigidBody3D] = []
	for p in _parts:
		out.append(p.body)
	return out


func _exit_tree() -> void:
	if not _done:
		_done = true
		active = maxi(active - 1, 0)


func _on_land(_other: Node, part: RigidBody3D) -> void:
	if _hit or not is_instance_valid(part):
		return
	_hit = true
	var speed := part.linear_velocity.length()
	if speed > 0.6 and is_inside_tree():
		Impact.dust(get_parent(), part.global_position - Vector3(0.0, 0.12 * _scale, 0.0), clampf(speed / 3.0, 0.4, 1.2))
