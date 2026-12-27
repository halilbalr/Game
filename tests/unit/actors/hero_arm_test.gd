extends TestCase
## The hero's own arms (see HeroArm): his body's skin and fingers, closed
## round what he holds, on the right side of the hand.


func _look(id: String) -> Dictionary:
	return Humanoid.resolve_look(id, Data.characters.get("outfits", {}).get(id, {}), 0)


func _arm(id: String, left: bool) -> HeroArm:
	var arm := HeroArm.make(_look(id), left, Viewmodel.materials())
	tree.root.add_child(arm)
	return arm


## Where the skin of [param arm] is drawn, in the arm's own space, and which
## bone each point goes with most.
func _drawn(arm: HeroArm) -> Array:
	var sk := arm.get("_skel") as Skeleton3D
	var mi := arm.skin_mesh()
	var a := mi.mesh.surface_get_arrays(0)
	var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var at := PackedVector3Array()
	var most := PackedStringArray()
	for i in pos.size():
		var p := Vector3.ZERO
		var best := 0
		for k in 4:
			var b := bones[i * 4 + k]
			p += sk.get_bone_global_pose(b) * (mi.skin.get_bind_pose(b) * pos[i]) * weights[i * 4 + k]
			if weights[i * 4 + k] > weights[i * 4 + best]:
				best = k
		at.append(sk.transform * p)
		most.append(sk.get_bone_name(bones[i * 4 + best]))
	return [at, most]


func test_every_heros_arm_is_the_same_length_to_what_he_holds() -> void:
	for id: String in ["odysseus", "diomedes", "achilles"]:
		for left: bool in [false, true]:
			var arm := _arm(id, left)
			near(arm.held.length(), HeroArm.LOWER, 0.001, "%s reaches as far as any" % id)
			check(arm.wrist.length() < arm.held.length(), "%s: the wrist lies this side of the hand" % id)
			arm.free()


func test_a_left_arm_is_the_mirror_of_the_right() -> void:
	var right := _arm("odysseus", false)
	var left := _arm("odysseus", true)
	near((right.held * Vector3(-1, 1, 1)).distance_to(left.held), 0.0, 0.002, "the hands hold at the same place")
	right.close(1.0)
	left.close(1.0)
	var a: PackedVector3Array = _drawn(right)[0]
	var b: PackedVector3Array = _drawn(left)[0]
	var box_a := AABB(a[0], Vector3.ZERO)
	for p in a:
		box_a = box_a.expand(p)
	var box_b := AABB(b[0] * Vector3(-1, 1, 1), Vector3.ZERO)
	for p in b:
		box_b = box_b.expand(p * Vector3(-1, 1, 1))
	near(box_a.position.distance_to(box_b.position), 0.0, 0.004, "closed alike, from the one corner")
	near(box_a.end.distance_to(box_b.end), 0.0, 0.004, "to the other")
	right.free()
	left.free()


func test_a_closed_fist_goes_round_the_shaft_and_not_through_it() -> void:
	for id: String in ["odysseus", "diomedes", "achilles"]:
		var arm := _arm(id, false)
		arm.close(1.0)
		var drawn := _drawn(arm)
		var deepest := 1.0
		var pressed := 1.0
		var which := ""
		var around := {}
		var thumb := Vector3.ZERO
		var n := 0
		for i in (drawn[0] as PackedVector3Array).size():
			var p: Vector3 = drawn[0][i] - arm.held
			# (The root of the little finger is the heel of the palm.)
			var bone: String = drawn[1][i]
			if absf(p.z) > 0.05:
				continue
			var off := Vector2(p.x, p.y)
			if bone.begins_with("finger") and not bone.contains("5-1"):
				if bone.begins_with("finger1"):
					# (Its soft root is pressed against the shaft.)
					pressed = minf(pressed, off.length())
				elif off.length() < deepest:
					deepest = off.length()
					which = "%s at %.0f mm along" % [bone, p.z * 1000.0]
				if off.length() < 0.045:
					around[int(floorf((off.angle() + PI) / (TAU / 8.0))) % 8] = true
			if bone == "finger1-3_r":
				thumb += p
				n += 1
		# (The shaft of a spear is 1.55 cm from its middle to its skin.)
		check(deepest > 0.012, "%s: no finger runs through the shaft (nearest %.1f mm from its middle, %s)" % [id, deepest * 1000.0, which])
		check(pressed > 0.009, "%s: nor the thumb (nearest %.1f mm)" % [id, pressed * 1000.0])
		check(around.size() >= 6, "%s: the fingers and thumb go round it (%d of 8 sides)" % [id, around.size()])
		thumb /= maxf(n, 1.0)
		check(thumb.x < -0.01 and thumb.y < 0.03, "%s: the thumb lies over the shaft, not up in the air (%s)" % [id, thumb])
		arm.free()


func test_an_open_hand_lies_flat() -> void:
	var arm := _arm("odysseus", false)
	arm.close(Viewmodel.LYING)
	var drawn := _drawn(arm)
	var inmost := 1.0
	for i in (drawn[0] as PackedVector3Array).size():
		var bone: String = drawn[1][i]
		if bone.begins_with("finger") and not bone.begins_with("finger1"):
			inmost = minf(inmost, (drawn[0][i] as Vector3).x - arm.laid.x)
	check(inmost > -0.075, "the fingers lie nearly straight (the furthest %.0f mm to the palm's side)" % (inmost * -1000.0))
	arm.free()


func test_the_upper_arm_follows_the_shoulder_and_the_hand_its_grip() -> void:
	var arm := _arm("odysseus", false)
	arm.transform = Transform3D(Basis.from_euler(Vector3(0.9, 0.3, -0.2)), Vector3(0.2, -0.3, -0.2))
	var shoulder := Vector3(0.27, -0.44, 0.06)
	arm.aim_upper(shoulder)
	var turned := Basis.from_euler(Vector3(0.4, 0.1, 0.2))
	arm.hold(turned)
	var sk := arm.get("_skel") as Skeleton3D
	var upper := (arm.transform * sk.transform * sk.get_bone_global_pose(0)).basis.y.normalized()
	check(upper.dot((shoulder - arm.position).normalized()) > 0.999, "the upper arm points at the shoulder")
	var hand := (arm.transform * sk.transform * sk.get_bone_global_pose(sk.find_bone("hand_r"))).basis.orthonormalized()
	check(hand.x.dot(turned.x) > 0.999 and hand.y.dot(turned.y) > 0.999, "the hand is turned as its grip is")
	arm.free()
