extends TestCase
## A death played by the physics engine (Jolt): the body is thrown by the
## blow, keeps its limbs on at the joints, lies on the ground (not in it),
## comes to rest and leaves the simulation. Past the cap on bodies falling
## at once, a death plays the figure's own drawn fall.


func _floor() -> StaticBody3D:
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var shape := BoxShape3D.new()
	shape.size = Vector3(40, 1, 40)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = Vector3(0, -0.5, 0)
	floor_body.add_child(cs)
	tree.root.add_child(floor_body)
	return floor_body


func _figure() -> Humanoid:
	# In a soldier's place: what is cut off or dropped goes two levels up.
	var holder := Node3D.new()
	tree.root.add_child(holder)
	var h := Humanoid.new()
	holder.add_child(h)
	h.setup("trojan", Data.characters.get("outfits", {}).get("trojan", {}), 1, "spear")
	h.global_position = Vector3.ZERO
	return h


## The joints' own offsets from their parents, as the figure was built.
func _offsets(h: Humanoid) -> Dictionary:
	var out := {}
	for n: String in ["_spine", "_head", "_arm_l", "_fore_l", "_arm_r", "_fore_r", "_thigh_l", "_shin_l", "_thigh_r", "_shin_r"]:
		out[n] = (h.get(n) as Node3D).position
	return out


## Waits until the body has come to rest, up to [param seconds] of physics.
func _until_rest(h: Humanoid, seconds: float) -> void:
	for i in int(seconds * 60.0):
		await frames(1)
		if not h.is_ragdoll():
			return


func test_a_struck_man_falls_away_from_the_blow_and_comes_to_rest() -> void:
	# Arrange: a man on level ground, struck from in front (the blow travelling +Z).
	var ground := _floor()
	var h := _figure()
	await frames(2)
	var active_before := Ragdoll.active
	# Act
	h.die(false, Vector3(0, 0, 4.5))
	await frames(2)
	var was_ragdoll := h.is_ragdoll()
	await _until_rest(h, 9.0)
	# Assert
	check(was_ragdoll, "the physics engine plays the death")
	check(not h.is_ragdoll(), "the body came to rest within 9 s")
	eq(Ragdoll.active, active_before, "and left the simulation")
	var hips := (h.get("_body") as Node3D).global_position
	var head := (h.get("_head") as Node3D).global_position
	check(hips.z > 0.3, "he went over backward, away from the blow (hips z %.2f)" % hips.z)
	check(hips.y < 0.35, "lying on the ground (hips at %.2f m)" % hips.y)
	check(head.y < 0.5, "the head is down (%.2f m)" % head.y)
	check(head.y > -0.05 and hips.y > -0.05, "nothing sank through the ground (head %.2f, hips %.2f)" % [head.y, hips.y])
	h.get_parent().queue_free()
	ground.queue_free()
	await frames(2)


func test_the_joints_keep_the_limbs_on_through_the_fall() -> void:
	# Arrange
	var ground := _floor()
	var h := _figure()
	await frames(2)
	var built := _offsets(h)
	var worst := 0.0
	var worst_at := ""
	# Act: a hard blow from his left side, watched every frame of the fall.
	h.die(false, Vector3(5.0, 0, 0))
	for i in 240:
		await frames(1)
		var now := _offsets(h)
		for n: String in built:
			var d: float = (now[n] as Vector3).distance_to(built[n])
			if d > worst:
				worst = d
				worst_at = n
	# Assert: each joint stays where it sits on its parent.
	check(worst < 0.05, "a joint came away by %.3f m (%s)" % [worst, worst_at])
	h.get_parent().queue_free()
	ground.queue_free()
	await frames(2)


func test_past_the_cap_a_death_plays_the_drawn_fall() -> void:
	# Arrange: as many bodies falling as the cap allows.
	var ground := _floor()
	var h := _figure()
	await frames(2)
	var saved := Ragdoll.active
	Ragdoll.active = int(Data.tune("ragdoll.max_active", 8))
	# Act
	h.die(true, Vector3.ZERO)
	await frames(2)
	# Assert
	check(not h.is_ragdoll(), "no body for him: the figure's own fall plays")
	check(float(h.get("_tilt")) > 0.0, "and he is toppling")
	Ragdoll.active = saved
	h.get_parent().queue_free()
	ground.queue_free()
	await frames(2)


func test_a_head_cut_off_is_not_part_of_the_body() -> void:
	# Arrange
	var ground := _floor()
	var h := _figure()
	await frames(2)
	# Act: killed by a blow that takes the head, as a finishing blow does.
	h.die(false, Vector3(0, 0, 4.5))
	h.sever(&"head", Vector3(0, 0, 4.0))
	await frames(2)
	# Assert
	var rag := h.get_node_or_null("Ragdoll") as Ragdoll
	check(rag != null, "the body falls in the physics engine")
	if rag != null:
		eq(rag.bodies().size(), 10, "ten parts: the head flies on its own")
	h.get_parent().queue_free()
	ground.queue_free()
	await frames(2)


func test_a_long_frame_does_not_end_the_fall_before_the_physics_has_played_it() -> void:
	# Arrange: a struck man falling in the physics engine.
	var ground := _floor()
	var h := _figure()
	await frames(2)
	h.die(false, Vector3(0, 0, 4.0))
	await frames(2)
	check(h.is_ragdoll(), "he falls in the physics engine")
	# Act: one frame that took eight seconds (a stall while something loads),
	# in which the physics, held to a few steps a frame, hardly moved.
	h._process(8.0)
	# Assert
	check(h.is_ragdoll(), "the fall goes on: a stall is not eight seconds of falling")
	h.get_parent().queue_free()
	ground.queue_free()
	await frames(2)
