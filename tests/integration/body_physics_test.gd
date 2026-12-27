extends TestCase
## Bodies with weight: joints that spring and settle, hands that land on
## what they reach for, falls that go where the blow sent them, and arms of
## two bones that keep their length.


func _figure(at: Vector3 = Vector3.ZERO) -> Humanoid:
	var h := Humanoid.new()
	tree.root.add_child(h)
	h.setup("trojan", Data.characters.get("outfits", {}).get("trojan", {}), 1, "spear")
	h.global_position = at
	return h


func test_a_joint_springs_a_little_past_and_settles() -> void:
	# Arrange: an arm swinging from rest to 1 rad.
	var cur := Humanoid.Pose.new()
	var vel := Humanoid.Pose.new()
	vel.zero()
	var target := Humanoid.Pose.new()
	target.arm_r = Vector3(1.0, 0.0, 0.0)
	cur.arm_r = Vector3.ZERO
	var peak := 0.0
	# Act: two seconds at 60 steps a second.
	for i in 120:
		cur.spring(target, vel, 15.0, 0.72, 1.0 / 60.0)
		peak = maxf(peak, cur.arm_r.x)
	# Assert
	check(peak > 1.0 and peak < 1.06, "a little past the mark (%.3f), not a glide and not a wobble" % peak)
	near(cur.arm_r.x, 1.0, 0.005, "settled on it")


func test_a_hand_lands_on_what_it_reaches_for() -> void:
	# Arrange: a point in front of his chest, within an arm's length.
	var h := _figure()
	await frames(2)
	var target := h.body_point(Vector3(0.12, 0.3, -0.35))
	h.reach_r = target
	# Act: held there, as whatever he grabs at holds it each frame.
	for i in 6:
		h.reach_weight = 1.0
		await frames(1)
	# Assert: his right hand is on it.
	var hand := (h.get("_hand_r") as Node3D).global_position
	near(hand.distance_to(target), 0.0, 0.03, "right hand on the point")
	h.queue_free()


func test_a_man_falls_away_from_the_blow_and_lies_still() -> void:
	# Arrange: struck from in front (the blow travelling +Z, toward his back).
	# (The drawn fall: what a phone plays, and any death past the ragdoll cap.)
	Humanoid.ragdolls = false
	var h := _figure(Vector3(0, 0, 0))
	await frames(2)
	# Act
	h.die(false, Vector3(0, 0, 4.5))
	for i in 150:
		await frames(1)
	Humanoid.ragdolls = true
	# Assert: he went over backward (+Z, his back) and lies flat.
	var hips := (h.get("_body") as Node3D).global_position
	check(hips.z > 0.5, "the hips are down behind where he stood (z %.2f)" % hips.z)
	check(hips.y < 0.35, "lying on the ground (hips at %.2f m)" % hips.y)
	check(float(h.get("_tilt")) > 1.3, "tipped all the way over (%.2f rad)" % float(h.get("_tilt")))
	h.queue_free()


func test_a_reaching_arm_keeps_its_bones_their_length() -> void:
	# Arrange
	var cam := Camera3D.new()
	tree.root.add_child(cam)
	var vm := Viewmodel.new()
	cam.add_child(vm)
	vm.setup(Humanoid.resolve_look("odysseus", Data.characters.get("outfits", {}).get("odysseus", {}), 0))
	var fore: HeroArm = vm.get("_touch_l")
	var bones := fore.get("_skel") as Skeleton3D
	# Act: a hand near, and one beyond reach.
	for hand: Vector3 in [Vector3(-0.1, -0.15, -0.45), Vector3(-0.1, -0.1, -1.2)]:
		vm.call("_reach_arm", fore, Viewmodel.SHOULDER_L, hand, -1.0,
			func(f: HeroArm, h: Vector3, e: Vector3) -> void: vm.call("_aim_palm", f, h, e, Vector3.UP))
		# Assert: the forearm runs from the hand to the elbow, its own length.
		near(fore.position.distance_to(hand), Viewmodel.LOWER, 0.004, "forearm length for a hand at %s" % hand)
		# and the upper arm from there toward the shoulder.
		var upper := fore.transform * (bones.transform * bones.get_bone_global_pose(bones.find_bone("arm_l")))
		near(upper.origin.distance_to(fore.position), 0.0, 0.001, "the upper arm starts at the elbow")
		check(upper.basis.y.normalized().dot((Viewmodel.SHOULDER_L - fore.position).normalized()) > 0.99, "and runs to the shoulder")
	cam.queue_free()


func test_a_figure_animated_on_alternate_frames_keeps_time() -> void:
	# Arrange: two figures, one made to skip every other frame as a distant
	# one on a phone does (the skipped time is owed to the next frame).
	var steady := _figure(Vector3(0, 0, 0))
	var skipper := _figure(Vector3(2, 0, 0))
	await frames(2)
	var t0 := float(skipper.get("_stance_t"))
	var s0 := float(steady.get("_stance_t"))
	# Act: the skipper's frames delivered by hand, every other one skipped.
	skipper.set_process(false)
	steady.set_process(false)
	for i in 20:
		steady.call("_animate", 1.0 / 60.0)
		if i % 2 == 0:
			skipper.set("_skipped", float(skipper.get("_skipped")) + 1.0 / 60.0)
		else:
			skipper.call("_animate", 1.0 / 60.0)
	# Assert: both have lived the same time.
	near(float(skipper.get("_stance_t")) - t0, float(steady.get("_stance_t")) - s0, 0.0005, "the same time passed for both")
	steady.queue_free()
	skipper.queue_free()
