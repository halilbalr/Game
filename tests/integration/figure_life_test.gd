extends TestCase
## What keeps a figure alive: the speaker's mouth moves while a line is
## spoken, a friend turns his head to the hero, an enemy and a sleeper do
## not, and a sleeper's eyes stay shut.


func _figure(outfit: String, at: Vector3) -> Humanoid:
	var h := Humanoid.new()
	tree.root.add_child(h)
	h.setup(outfit, Data.characters.get("outfits", {}).get(outfit, {}), 1, "")
	h.global_position = at
	return h


func _settle(count: int) -> void:
	for i in count:
		await tree.process_frame


func test_the_named_speaker_moves_his_mouth_and_no_one_else() -> void:
	# Arrange: two figures, one of them Andromache.
	var andromache := _figure("andromache", Vector3(0, 0, -3))
	var other := _figure("townsman", Vector3(2, 0, -3))
	# Act
	Humanoid.speak_as("Andromache", 2.0)
	var widest := 0.0
	# Over a span of time, not of frames: headless frames can come a
	# thousand a second, and a mouth opens in time.
	var until := Time.get_ticks_msec() + 1200
	while Time.get_ticks_msec() < until:
		await _settle(1)
		widest = maxf(widest, float(andromache.get("_jaw")))
	# Assert: her jaw drops on the syllables, his stays shut.
	check(widest > 0.2, "Andromache's jaw moves while she speaks (%.2f)" % widest)
	near(float(other.get("_jaw")), 0.0, 0.001, "the townsman's does not")
	check((andromache.get("_jaw_mats") as Array).size() > 0, "her head wears the speaking materials")
	andromache.queue_free()
	other.queue_free()


func test_a_friend_turns_his_head_to_the_hero_and_an_enemy_does_not() -> void:
	# Arrange: the hero's eye off to the figures' right.
	var eye := Node3D.new()
	tree.root.add_child(eye)
	eye.global_position = Vector3(3.0, 1.7, -2.0)
	Humanoid.watched = eye
	var friend := _figure("townsman", Vector3(0, 0, 0))
	var enemy := _figure("trojan", Vector3(0.0, 0, 3.0))
	enemy.watching = false
	# Act
	await _settle(40)
	# Assert: looking right (toward +X) turns the head to negative yaw.
	var turned := (friend.get("_look") as Vector2).x
	check(turned < -0.3, "the friend has turned his head toward the hero (%.2f)" % turned)
	near((enemy.get("_look") as Vector2).x, 0.0, 0.01, "the enemy keeps his own counsel")
	Humanoid.watched = null
	friend.queue_free()
	enemy.queue_free()
	eye.queue_free()


func test_a_listener_turns_to_the_one_speaking_before_the_hero() -> void:
	# Arrange: the hero off to the listener's left, Andromache to his right.
	var eye := Node3D.new()
	tree.root.add_child(eye)
	eye.global_position = Vector3(-3.0, 1.7, -2.0)
	Humanoid.watched = eye
	var listener := _figure("townsman", Vector3(0, 0, 0))
	var andromache := _figure("andromache", Vector3(3.0, 0, -2.0))
	# Act
	Humanoid.speak_as("Andromache", 3.0)
	await _settle(40)
	# Assert: toward +X, where she stands, is negative yaw.
	var turned := (listener.get("_look") as Vector2).x
	check(turned < -0.3, "the listener looks at her, not at the hero (%.2f)" % turned)
	Humanoid.speaker = null
	Humanoid.watched = null
	listener.queue_free()
	andromache.queue_free()
	eye.queue_free()


func test_a_sleeper_keeps_his_eyes_shut() -> void:
	var sleeper := _figure("achaean", Vector3(0, 0, 0))
	sleeper.sleeping = true
	await _settle(3)
	if str(sleeper.get("_mh")) != "":
		# A MakeHuman face (see MHBody) shuts its eyes by a blend shape.
		var head := sleeper.get("_head_mesh") as MeshInstance3D
		check(head.get_blend_shape_value(MHBody.S_BLINK) == 1.0, "the lids are down")
	else:
		check((sleeper.get("_lids") as Node3D).visible, "the lids are down")
	sleeper.queue_free()


func test_one_who_kneels_is_on_the_floor_and_not_under_it() -> void:
	for how: StringName in [&"kneel", &"wash"]:
		# Arrange
		var h := Humanoid.new()
		tree.root.add_child(h)
		h.setup("eurycleia", Data.characters["outfits"]["eurycleia"], 0, "")
		# Act
		h.stance = how
		h.settle()
		# Assert
		for joint: Node3D in [h._shin_l, h._shin_r]:
			near(joint.global_position.y, 0.07, 0.07, "%s: her knee is at the floor" % how)
			check(joint.to_global(Vector3(0.0, -0.4, 0.0)).y > -0.02, "%s: her foot is not under it" % how)
		check(h.head_position().y > 0.75, "%s: she is up on her knees (%.2f)" % [how, h.head_position().y])
		h.free()
