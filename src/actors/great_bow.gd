class_name GreatBow
extends Node3D
## The bow of Eurytus as it is strung (Odyssey 21.405-411): the stave with its
## back almost straight, the cord made fast at the lower horn and its loop in
## the fingers of him who bends it; then the loop on the upper horn, the string
## tried with a finger, and singing. What the hands of the deed &"string_bow"
## hold, before his own eyes and before others'.
##
## [codeblock]
## var bow := GreatBow.new()
## him.figure.perform(&"string_bow", null, bow)
## [/codeblock]

## How much of its curve the stave has with no string on it.
const SLACK := 0.3

var _stave: MeshInstance3D
var _cords: Array[MeshInstance3D] = []


## [param mats] are the materials of what the hero holds before his own eyes
## (see [method Viewmodel.materials]), where it casts no shadow; none for one
## that others see.
func _init(mats: Dictionary = {}) -> void:
	name = "GreatBow"
	var near := not mats.is_empty()
	_stave = MeshInstance3D.new()
	_stave.mesh = Gear.weapon_mesh("bow", mats, "view") if near else Gear.weapon_mesh("bow", Mats.all())
	_stave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if near else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(_stave)
	var one := Archery.cord_mesh()
	for i in 2:
		var c := MeshInstance3D.new()
		c.mesh = one
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(c)
		_cords.append(c)
	worked(0.0, Vector3(0.0, 0.05, 0.03))


## How far it is bent (0 with the string off, 1 strung) [param t] seconds into
## the deed.
static func bent(t: float) -> float:
	return smoothstep(Handwork.number(&"string_bow", "braced"), Handwork.number(&"string_bow", "contact"), t)


## Lays stave and string as they are [param t] seconds into the deed, the right
## hand being at [param hand] (its own space).
func worked(t: float, hand: Vector3) -> void:
	var k := bent(t)
	var curve := lerpf(SLACK, 1.0, k)
	_stave.scale = Vector3(1.0, 1.0 - 0.03 * k, curve)
	var tip_z := (Gear.BOW_TIP_Z * 1.3 - 0.05) * curve
	var half := Gear.BOW_HALF * (1.0 - 0.03 * k)
	var foot := Vector3(0.0, -half, tip_z)
	var top := Vector3(0.0, half, tip_z)
	if t < Handwork.number(&"string_bow", "contact"):
		# The loop is in his fingers, and what is left of the cord hangs from them.
		var spare := maxf(half * 2.0 - foot.distance_to(hand), 0.02)
		_lay(0, foot, hand)
		_lay(1, hand, hand + Vector3(0.02, -minf(spare, 0.3), 0.05))
		return
	var nock := (top + foot) * 0.5
	var from := Handwork.number(&"string_bow", "take")
	var till := Handwork.number(&"string_bow", "let_go")
	if t >= from and t < till:
		nock = nock.lerp(Vector3(nock.x, hand.y, maxf(hand.z, nock.z)), smoothstep(from, from + 0.12, t))
	elif t >= till:
		# (Like the voice of a swallow.)
		nock.z += 0.022 * sin((t - till) * 95.0) * exp(-(t - till) * 3.2)
	_lay(0, foot, nock)
	_lay(1, top, nock)


func _lay(i: int, a: Vector3, b: Vector3) -> void:
	var y := b - a
	var along := y.normalized() if y.length() > 0.0001 else Vector3.UP
	var x := along.cross(Vector3.FORWARD if absf(along.z) < 0.9 else Vector3.RIGHT).normalized()
	_cords[i].transform = Transform3D(Basis(x, y, x.cross(along)), a)
