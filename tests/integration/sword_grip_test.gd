extends TestCase
## A hand that holds a weapon holds it: the fist drawn on the hilt turns with
## the blade, so the grip always runs through the fingers, for the figures
## and for the hero's own arm; and the hero's forearm stays on its wrist.

## The most the fist's grip may stray from the weapon's line (radians).
const STRAY := 0.05


func _figure(weapon: String) -> Humanoid:
	var h := Humanoid.new()
	tree.root.add_child(h)
	h.setup("achaean", Data.characters.get("outfits", {}).get("achaean", {}), 1, weapon)
	return h


## The right fist as drawn: a fist piece of its own on the hilt, or (before
## there was one) the fist on the end of the forearm. Its grip runs along Z.
func _drawn_fist(owner: Node, names: Array) -> Node3D:
	for n: String in names:
		var m: Variant = owner.get(n)
		if m is Node3D and (m as Node3D).is_visible_in_tree():
			return m
	return null


## The right hand's axes as drawn: on a MakeHuman body (see MHBody) its
## skin's hand bone, closed round the grip; else the fist piece.
func _fist_basis(h: Humanoid) -> Basis:
	if str(h.get("_mh")) != "":
		var sk := h.get("_skel") as Skeleton3D
		return (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("hand_r"))).basis
	return _drawn_fist(h, ["_grip_fist", "_fist_r"]).global_basis


func _angle(a: Vector3, b: Vector3) -> float:
	return acos(clampf(absf(a.normalized().dot(b.normalized())), 0.0, 1.0))


func test_a_figures_fist_turns_with_his_sword_through_a_blow() -> void:
	# Arrange: an armed man on guard, about to strike.
	var h := _figure("sword")
	await frames(3)
	var weapon := h.get("_weapon") as Node3D
	# Act: a slash, from wind-up to recovery, measured every frame.
	h.attack(&"slash", 0.3, 0.15, 0.4)
	var worst := 0.0
	for i in 60:
		await frames(1)
		worst = maxf(worst, _angle(_fist_basis(h).z, weapon.global_basis.z))
	# Assert
	check(worst < STRAY, "the grip stays in his fist all through the blow (worst %.0f degrees off)" % rad_to_deg(worst))
	h.queue_free()


func test_a_figure_with_nothing_in_his_hand_keeps_a_straight_wrist() -> void:
	# Arrange: an unarmed man.
	var h := _figure("")
	# Act
	await frames(5)
	# Assert: the empty hand hangs on the forearm, not set at a weapon's angle.
	near((h.get("_wrist_r") as Node3D).rotation.length(), 0.0, 0.001, "the wrist is straight")
	if str(h.get("_mh")) != "":
		var sk := h.get("_skel") as Skeleton3D
		var curl := sk.get_bone_pose_rotation(sk.find_bone("finger3-2_r")).get_angle()
		check(curl < 0.6, "the hand is not closed on a hilt that is not there (%.2f rad)" % curl)
	else:
		check(not (h.get("_grip_fist") as Node3D).visible, "no fist is drawn on a hilt that is not there")
	h.queue_free()


func _viewmodel() -> Viewmodel:
	var cam := Camera3D.new()
	tree.root.add_child(cam)
	var vm := Viewmodel.new()
	cam.add_child(vm)
	vm.setup(Humanoid.resolve_look("odysseus", Data.characters.get("outfits", {}).get("odysseus", {}), 0))
	vm.set_weapon("sword")
	return vm


## The hero's right hand as it is drawn, in the world: the bone its skin hangs on.
func _hand(vm: Viewmodel) -> Transform3D:
	var arm := vm.get("_arm_r") as HeroArm
	var sk := arm.get("_skel") as Skeleton3D
	return sk.global_transform * sk.get_bone_global_pose(sk.find_bone("hand_r"))


func test_the_heros_fist_holds_his_sword_at_rest_and_in_every_blow() -> void:
	# Arrange
	var vm := _viewmodel()
	var weapon := vm.get("_weapon") as Node3D
	var worst := 0.0
	# Act: at rest, then a slash, a thrust and a stab, frame by frame.
	for kind: StringName in [&"", &"slash", &"thrust", &"stab"]:
		if kind != &"":
			vm.attack(kind, 0.3, 0.15, 0.4)
		for i in 60:
			vm.update(1.0 / 60.0, 0.0, Vector2.ZERO, false)
			worst = maxf(worst, _angle(_hand(vm).basis.z, weapon.global_basis.z))
	# Assert
	check(worst < STRAY, "the grip lies in the hero's fist (worst %.0f degrees off)" % rad_to_deg(worst))
	vm.get_parent().queue_free()


func test_the_heros_forearm_stays_on_his_wrist_and_his_arm_within_its_length() -> void:
	# Arrange
	var vm := _viewmodel()
	var right := vm.get("_right") as Node3D
	var arm := vm.get("_arm_r") as HeroArm
	var gap := 0.0
	var bend := 0.0
	var reach := 0.0
	# Act: every frame of every kind of blow.
	for kind: StringName in [&"slash", &"thrust", &"stab"]:
		vm.attack(kind, 0.3, 0.15, 0.4)
		for i in 60:
			vm.update(1.0 / 60.0, 0.0, Vector2.ZERO, false)
			gap = maxf(gap, (right.global_transform * (arm.transform * arm.wrist)).distance_to(_hand(vm).origin))
			bend = maxf(bend, vm.wrist_bend())
			reach = maxf(reach, right.position.distance_to(Viewmodel.WEAPON_SHOULDER))
	# Assert: the forearm ends at the wrist, the wrist bends as a wrist can,
	# and the hand never leaves the arm behind.
	near(gap, 0.0, 0.001, "the forearm meets the wrist of the fist")
	check(bend <= Viewmodel.WRIST_BEND + 0.01, "the wrist bends no more than a wrist can (%.0f degrees)" % rad_to_deg(bend))
	check(reach <= Viewmodel.UPPER + Viewmodel.LOWER + 0.02, "the hand stays within the arm's length (%.2f m)" % reach)
	vm.get_parent().queue_free()
