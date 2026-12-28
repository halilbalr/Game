class_name HeroArm
extends Node3D
## One of the hero's own arms, as he sees it: the arm of his MakeHuman body
## ([MHBody]), its skin and its fingers, cut off at the shoulder, on a small
## skeleton of its own, with what he wears on it.
##
## The node is the forearm: its origin the elbow, the hand down -Y, the back
## of a right hand to +X and its thumb to -Z (a left arm is the mirror
## image). [method aim_upper] points the upper arm at the shoulder,
## [method hold] turns the hand at the wrist, [method close] closes the
## fingers. Every body's arm is drawn at one size: [constant LOWER] from the
## elbow to what the hand holds, whoever the hero is.
## [codeblock]
## var arm := HeroArm.make(look, false, Viewmodel.materials())
## arm.position = elbow
## arm.aim_upper(shoulder)
## arm.close(1.0)
## [/codeblock]

## From the shoulder to the elbow, and from there to the middle of the hand (m).
const UPPER := 0.24
const LOWER := 0.35
## From the knuckles' middle to what is called the middle of an open right
## hand: its palm lies 3 cm from there.
const LAID := Vector3(0.014, 0.013, 0.0)

## Which arm it is.
var left: bool = false
## From the elbow, in the arm's own space: the wrist, the middle of what a
## closed hand holds, and the middle of an open hand.
var wrist: Vector3
var held: Vector3
var laid: Vector3

var _skel: Skeleton3D
var _skin: MeshInstance3D
var _sleeve: Node3D
var _hand: int = -1
var _fingers: Array[PackedInt32Array] = []
var _closed: float = -1.0
var _size: float = 1.0
var _upper_len: float = UPPER


## The arm of someone who looks like [param look]; [param mats] is the
## material set of the first-person view it is drawn with (see
## [method Viewmodel.materials]).
static func make(look: Dictionary, on_left: bool, mats: Dictionary) -> HeroArm:
	var arm := HeroArm.new()
	arm._build(look, on_left, mats)
	return arm


func _build(look: Dictionary, on_left: bool, mats: Dictionary) -> void:
	left = on_left
	var body := str(look.get("body", ""))
	if MHBody.info(body).is_empty():
		body = "man_b"
	var s := "_l" if left else "_r"
	var elbow := MHBody.joint(body, "fore" + s)
	var knuckles := (MHBody.joint(body, "finger2-1" + s) + MHBody.joint(body, "finger5-1" + s)) * 0.5 - elbow
	var side := Vector3(-1.0, 1.0, 1.0) if left else Vector3.ONE
	_size = LOWER / (knuckles + Humanoid.IN_HAND * side).length()
	wrist = (MHBody.joint(body, "hand" + s) - elbow) * _size
	held = (knuckles + Humanoid.IN_HAND * side) * _size
	laid = (knuckles + LAID * side) * _size
	_upper_len = (MHBody.joint(body, "arm" + s) - elbow).length()
	_skel = Skeleton3D.new()
	_skel.scale = Vector3.ONE * _size
	add_child(_skel)
	var bind := Skin.new()
	var names := bones_of(left)
	for i in names.size():
		var bone: String = names[i]
		_skel.add_bone(bone)
		var at := MHBody.joint(body, bone) if not bone.begins_with("arm") else elbow
		bind.add_bind(i, Transform3D(Basis.IDENTITY, -(at - elbow)))
		var parent := -1
		if bone.begins_with("finger"):
			parent = _hand if bone.contains("-1_") else i - 1
			if parent == _hand:
				_fingers.append(PackedInt32Array())
			_fingers[-1].append(i)
		elif bone.begins_with("hand"):
			_hand = i
		_skel.set_bone_parent(i, parent)
		var from := elbow if parent < 0 else MHBody.joint(body, names[parent])
		_skel.set_bone_rest(i, Transform3D(Basis.IDENTITY, at - from))
		_skel.set_bone_pose_position(i, at - from)
	_skin = MeshInstance3D.new()
	_skin.mesh = MHBody.limb_mesh(body, names, elbow)
	_skin.set_surface_override_material(0, skin_material(body, look, mats))
	_skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_skin.skin = bind
	_skel.add_child(_skin)
	_skin.skeleton = NodePath("..")
	# What he wears on it. (Both arms are measured alike.)
	var fit: Dictionary = MHBody.info(body)["fit"]
	worn(_skel, FigureMesh.bracer_fit, look, fit, mats)
	_sleeve = Node3D.new()
	_skel.add_child(_sleeve)
	# (Without the guard over the shoulder: so near his eyes it would hide all
	# he reaches for.)
	var bare := look.duplicate()
	bare["armor"] = "none"
	worn(_sleeve, FigureMesh.sleeve_fit, bare, fit, mats).position.y = _upper_len
	close(0.0)
	aim_upper(transform * Vector3(0.0, UPPER, 0.0))


static func worn(on: Node3D, piece: Callable, look: Dictionary, fit: Dictionary, mats: Dictionary) -> MeshInstance3D:
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	# Twice as finely as a figure's: no edge of it is ever farther off than
	# his own arm.
	Sculpt.at_body(Sculpt.hero * 2.0, piece.bind(gb, look, fit))
	var mi := MeshInstance3D.new()
	mi.mesh = gb.build_mesh(mats)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(mi)
	return mi


## Points the upper arm from the elbow at [param shoulder] (in the space of
## this arm's parent). It turns the short way from the forearm, so that the
## skin at the elbow is not wrung, and is drawn out if the shoulder is far.
func aim_upper(shoulder: Vector3) -> void:
	var to := transform.affine_inverse() * shoulder / _size
	var far := to.length()
	if far < 0.01:
		return
	to /= far
	# (Folded flat on itself there is no short way: any will do.)
	var turn := Basis(Quaternion(Vector3.UP, to)) if to.y > -0.98 else Basis(Vector3.RIGHT, PI * 0.95)
	var pose := Transform3D(turn * Basis.from_scale(Vector3(1.0, clampf(far / _upper_len, 0.8, 2.4), 1.0)), Vector3.ZERO)
	_skel.set_bone_pose(0, pose)
	# (The cloth is not drawn out with it: it hangs from the shoulder.)
	_sleeve.transform = Transform3D(turn, turn * Vector3(0.0, far - _upper_len, 0.0))


## Turns the hand at the wrist as [param turned] (in the space of this arm's
## parent); left alone it lies straight along the forearm.
func hold(turned: Basis) -> void:
	_skel.set_bone_pose_rotation(_hand, (transform.basis.inverse() * turned).get_rotation_quaternion())


## Closes the fingers by [param amount]: 0 straight, 1 a fist round a shaft.
func close(amount: float) -> void:
	if is_equal_approx(amount, _closed):
		return
	_closed = amount
	for f in _fingers.size():
		for k in 3:
			_skel.set_bone_pose_rotation(_fingers[f][k], Humanoid.finger_turn(f + 1, k + 1, amount, left))


## How far the fingers are closed (see [method close]).
func closed() -> float:
	return _closed


## What the skin is drawn with (for blood on it: see [method Blood.stain]).
func skin_mesh() -> MeshInstance3D:
	return _skin


## The bones of an arm, by the names they have in a whole body.
static func bones_of(on_left: bool) -> PackedStringArray:
	var s := "_l" if on_left else "_r"
	var out := PackedStringArray(["arm" + s, "fore" + s, "hand" + s])
	for f in range(1, 6):
		for k in range(1, 4):
			out.append("finger%d-%d%s" % [f, k, s])
	return out


## His skin as the first-person view draws it.
static func skin_material(body: String, look: Dictionary, mats: Dictionary) -> ShaderMaterial:
	var skin: Color = look.get("skin", Color(0.7, 0.5, 0.36))
	var own := MHBody.material(body, skin, look.get("hair", Color(0.1, 0.08, 0.05))).duplicate() as ShaderMaterial
	own.shader = (mats[&"mh_skin"] as ShaderMaterial).shader
	return own
