class_name HeroLeg
extends Node3D
## The hero's own right leg, as he sees it when he kicks or slides: the leg of
## his MakeHuman body ([MHBody]), with the sandal and greave he wears. Drawn
## at one size whoever he is: [constant THIGH] from hip to knee,
## [constant SHIN] from knee to ankle.

const THIGH := 0.415
const SHIN := 0.475

var _skel: Skeleton3D
var _shin: Node3D
var _size: float = 1.0


## The leg of someone who looks like [param look]; [param mats] is the
## material set of the first-person view (see [method Viewmodel.materials]).
static func make(look: Dictionary, mats: Dictionary) -> HeroLeg:
	var leg := HeroLeg.new()
	var body := str(look.get("body", ""))
	if MHBody.info(body).is_empty():
		body = "man_b"
	var hip := MHBody.joint(body, "thigh_r")
	var knee := MHBody.joint(body, "shin_r")
	var fit: Dictionary = MHBody.info(body)["fit"]
	leg._size = (THIGH + SHIN) / (hip.y - float((fit["sole_l"] as Dictionary)["ankle_y"]) - knee.y)
	leg._skel = Skeleton3D.new()
	leg.add_child(leg._skel)
	var bind := Skin.new()
	var names := PackedStringArray(["thigh_r", "shin_r"])
	for i in 2:
		leg._skel.add_bone(names[i])
		bind.add_bind(i, Transform3D(Basis.IDENTITY, hip - [hip, knee][i]))
	var skin := MeshInstance3D.new()
	skin.mesh = MHBody.limb_mesh(body, names, hip)
	skin.set_surface_override_material(0, HeroArm.skin_material(body, look, mats))
	skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	skin.skin = bind
	leg._skel.add_child(skin)
	skin.skeleton = NodePath("..")
	leg._shin = Node3D.new()
	leg.add_child(leg._shin)
	HeroArm.worn(leg._shin, FigureMesh.leg_fit, look, fit, mats)
	return leg


## Puts the thigh and the shin where they are in the space of this leg's
## parent, each from its joint down -Y with its front to -Z.
func lay(thigh: Transform3D, shin: Transform3D) -> void:
	var by := Basis.from_scale(Vector3.ONE * _size)
	_skel.set_bone_pose(0, Transform3D(thigh.basis * by, thigh.origin))
	_skel.set_bone_pose(1, Transform3D(shin.basis * by, shin.origin))
	_shin.transform = Transform3D(shin.basis * by, shin.origin)
