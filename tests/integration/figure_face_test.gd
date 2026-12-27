extends TestCase
## Faces that live: a speaker's face takes on the mood of his line, his
## brows flash on a stress and he blinks at a pause; a listener answers the
## mood more faintly; a man struck shows pain; the eyes dart; and a face too
## far away to read keeps its shared materials.


func _figure(outfit: String, at: Vector3) -> Humanoid:
	var h := Humanoid.new()
	tree.root.add_child(h)
	h.setup(outfit, Data.characters.get("outfits", {}).get(outfit, {}), 1, "")
	h.global_position = at
	return h


func _face(h: Humanoid, index: int) -> float:
	return (h.get("_face") as PackedFloat32Array)[index]


## What the head is drawn with shows of [param param]: the speaking
## materials' setting, or on a MakeHuman face (see MHBody) its blend shape.
func _shown(h: Humanoid, param: String) -> float:
	if str(h.get("_mh")) != "":
		var shape: int = {"brow_inner": MHBody.S_BROWS_INNER, "brow_raise": MHBody.S_BROWS_UP, "smile": MHBody.S_SMILE,
			"jaw_open": MHBody.S_JAW}[param]
		return (h.get("_head_mesh") as MeshInstance3D).get_blend_shape_value(shape)
	for m: Variant in h.get("_jaw_mats") as Array:
		if m != null:
			return float((m as ShaderMaterial).get_shader_parameter(param))
	return INF


func _done(nodes: Array) -> void:
	Humanoid.speaker = null
	Humanoid.watched = null
	# Gone at once, so the next test's speaker is not found among these.
	for n: Node in nodes:
		n.free()


func test_a_sad_line_draws_up_the_inner_brows_and_turns_down_the_mouth() -> void:
	# Arrange
	var andromache := _figure("andromache", Vector3(0, 0, -3))
	# Act: she speaks a line of grief.
	Humanoid.speak_as("Andromache", 3.0, false, &"sad")
	await frames(45)
	# Assert: on her face, and in what her head is drawn with.
	check(_face(andromache, FaceExpression.BROW_INNER) > 0.5, "the inner ends of her brows rise")
	check(_face(andromache, FaceExpression.SMILE) < -0.3, "the corners of her mouth turn down")
	check(_shown(andromache, "brow_inner") > 0.5, "her head's materials carry it (%.2f)" % _shown(andromache, "brow_inner"))
	_done([andromache])


func test_an_angry_line_lowers_and_knits_the_brows() -> void:
	# Arrange
	var man := _figure("townsman", Vector3(0, 0, -3))
	man.look["id"] = "deiphobus"
	# Act
	Humanoid.speak_as("Deiphobus", 3.0, false, &"angry")
	await frames(45)
	# Assert
	check(_face(man, FaceExpression.BROW_INNER) < -0.6, "the inner ends come down")
	check(_face(man, FaceExpression.BROW_KNIT) > 0.6, "the brows draw together")
	_done([man])


func test_a_listener_answers_the_speakers_mood_more_faintly() -> void:
	# Arrange: a townsman beside Andromache.
	var andromache := _figure("andromache", Vector3(0, 0, -3))
	var listener := _figure("townsman", Vector3(1.5, 0, -3))
	# Act
	Humanoid.speak_as("Andromache", 3.0, false, &"sad")
	await frames(45)
	# Assert
	var his := _face(listener, FaceExpression.BROW_INNER)
	check(his > 0.15 and his < _face(andromache, FaceExpression.BROW_INNER), "his brows follow hers a little (%.2f)" % his)
	_done([andromache, listener])


func test_a_stressed_syllable_flashes_the_brows_up() -> void:
	# Arrange: a speaker held still, fed the voice by hand.
	var man := _figure("townsman", Vector3(0, 0, -3))
	man.set_process(false)
	man.mood = &"neutral"
	for i in 20:
		man.call("_feel", 1.0 / 60.0, true, 0.1)
	var before := _face(man, FaceExpression.BROW_RAISE)
	# Act: the voice jumps up on a stress.
	for i in 6:
		man.call("_feel", 1.0 / 60.0, true, 0.85)
	# Assert
	check(_face(man, FaceExpression.BROW_RAISE) > before + 0.15, "the brows lift on the stress (%.2f to %.2f)" % [before, _face(man, FaceExpression.BROW_RAISE)])
	_done([man])


func test_a_pause_in_the_voice_brings_a_blink() -> void:
	# Arrange: speaking, with no blink due for a while.
	var man := _figure("townsman", Vector3(0, 0, -3))
	man.set_process(false)
	man.set("_blink_in", 3.0)
	for i in 10:
		man.call("_feel", 1.0 / 60.0, true, 0.5)
	# Act: a quarter of a second of quiet between phrases.
	for i in 15:
		man.call("_feel", 1.0 / 60.0, true, 0.0)
	# Assert
	check(float(man.get("_blink_in")) <= 0.0, "a blink comes at the pause")
	_done([man])


func test_the_eyes_dart_from_place_to_place() -> void:
	# Arrange
	var man := _figure("townsman", Vector3(0, 0, -3))
	man.set_process(false)
	var targets := {}
	var widest := 0.0
	# Act: three seconds of talk.
	for i in 180:
		man.call("_feel", 1.0 / 60.0, true, 0.4)
		targets[man.get("_gaze_to")] = true
		widest = maxf(widest, (man.get("_gaze") as Vector2).length())
	# Assert: several places in that time, none past what eyes turn.
	check(targets.size() >= 3, "the eyes went to %d places" % targets.size())
	check(widest < 0.4, "and never further round than an eye goes (%.2f)" % widest)
	_done([man])


func test_a_man_struck_shows_pain() -> void:
	# Arrange
	var man := _figure("trojan", Vector3(0, 0, -3))
	# Act
	man.flinch(1.0)
	await frames(10)
	# Assert
	check(_face(man, FaceExpression.LID) < -0.3, "his eyes screw up")
	check(_face(man, FaceExpression.BROW_KNIT) > 0.4, "his brows knit")
	_done([man])


func test_a_face_too_far_to_read_keeps_its_shared_materials() -> void:
	# Arrange: the hero's eye far off, then near.
	var eye := Node3D.new()
	tree.root.add_child(eye)
	Humanoid.watched = eye
	var andromache := _figure("andromache", Vector3(0, 0, -3))
	eye.global_position = Vector3(0, 1.6, 40.0)
	# Act
	Humanoid.speak_as("Andromache", 3.0, false, &"sad")
	await frames(20)
	var far := (andromache.get("_jaw_mats") as Array).size()
	eye.global_position = Vector3(0, 1.6, -1.0)
	await frames(5)
	# Assert
	eq(far, 0, "far off, her head keeps the shared materials")
	check((andromache.get("_jaw_mats") as Array).size() > 0, "near, it wears its own")
	_done([andromache, eye])


func test_a_lines_mood_comes_from_the_mission_before_its_words() -> void:
	# Arrange: a mission that gives one line a mood and not another.
	var m := Mission.new()
	m.data = {"moods": {"given": "warm"}}
	# Act
	var given := m.mood_of("given", "You are a fool, stranger.")
	var guessed := m.mood_of("other", "You are a fool, stranger.")
	# Assert
	eq(given, &"warm", "the mission's mood wins")
	eq(guessed, &"angry", "without one, the words tell it")
	m.free()


func test_a_line_changes_the_face_from_phrase_to_phrase() -> void:
	# Arrange: a stern line with grief in the middle of it.
	var man := _figure("townsman", Vector3(0, 0, -3))
	man.look["id"] = "priam"
	man.set_process(false)
	Humanoid.speak_as("Priam", 9.0, false, &"stern", man, "Hear me, all of you here. We weep for the dead of this war. Go back to the gate now.")
	var brows: Array[float] = []
	# Act: look at him in the middle of each phrase.
	for phrase: Dictionary in man.get("_line") as Array:
		man.set("_line_from", Game.clock - (float(phrase["from"]) + float(phrase["to"])) * 0.5)
		for i in 60:
			man.call("_feel", 1.0 / 60.0, true, 0.4)
		brows.append(_face(man, FaceExpression.BROW_INNER))
	# Assert
	eq(brows.size(), 3, "three phrases")
	check(brows[0] < -0.2 and brows[2] < -0.2, "stern before and after (%.2f, %.2f)" % [brows[0], brows[2]])
	check(brows[1] > 0.2, "and grief where he says it (%.2f)" % brows[1])
	_done([man])


func test_the_eyes_go_to_the_one_he_speaks_to() -> void:
	# Arrange: a man speaking to a woman well to his left.
	var man := _figure("townsman", Vector3(0, 0, 0))
	var woman := _figure("andromache", Vector3(-0.8, 0, -2.0))
	Humanoid.speak_as("Priam", 5.0, false, &"angry", man, "Look at me when I speak to you.")
	man.addressing = woman
	# Act
	await frames(4)
	var gaze: Vector2 = man.get("_gaze")
	await frames(50)
	var head: float = (man.get("_head") as Node3D).rotation.y
	# Assert: the eyes first, then the head.
	check(gaze.x > 0.12, "his eyes are on her at once (%.2f)" % gaze.x)
	check(head > 0.15, "and his head comes round after them (%.2f)" % head)
	_done([man, woman])


func test_grief_that_lasts_brings_tears_and_a_quarrel_does_not() -> void:
	# Arrange
	var weeping := _figure("andromache", Vector3(0, 0, -3))
	var angry := _figure("andromache", Vector3(2, 0, -3))
	for h: Humanoid in [weeping, angry]:
		h.set_process(false)
	weeping.mood = &"sad"
	angry.mood = &"angry"
	# Act: ten seconds of talk.
	for i in 600:
		weeping.call("_feel", 1.0 / 60.0, true, 0.4)
		angry.call("_feel", 1.0 / 60.0, true, 0.4)
	# Assert
	check(weeping.tears > 0.4, "tears on her cheeks (%.2f)" % weeping.tears)
	eq(angry.tears, 0.0, "none in anger")
	_done([weeping, angry])


func test_a_beard_goes_with_the_jaw_it_grows_on() -> void:
	# Arrange
	var man := _figure("hector", Vector3(0, 0, -3))
	man.set_process(false)
	man.set("_jaw", 1.0)
	# Act
	man.call("_shape_mouth")
	# Assert
	var beard: MeshInstance3D = man.get("_whiskers")
	check(beard != null, "he has a beard of locks")
	if beard != null:
		check(beard.get_blend_shape_count() == MHBody.BEARD_MOVES.size(), "his beard has the face's movements")
		var jaw := MHBody.BEARD_MOVES.find(MHBody.shapes()[MHBody.S_JAW])
		near(beard.get_blend_shape_value(jaw), (man.get("_head_mesh") as MeshInstance3D).get_blend_shape_value(MHBody.S_JAW), 0.0001, "and drops with his jaw")
		check(beard.get_blend_shape_value(jaw) > 0.3)
	_done([man])


func test_a_feeling_stays_on_the_face_a_while_after_the_line() -> void:
	# Arrange
	var man := _figure("townsman", Vector3(0, 0, -3))
	man.set_process(false)
	man.mood = &"sad"
	man.set("_shown", &"sad")
	for i in 60:
		man.call("_feel", 1.0 / 60.0, true, 0.4)
	man.set("_talk_until", Game.clock - 0.2)
	# Act: just after, and long after.
	for i in 20:
		man.call("_feel", 1.0 / 60.0, false, 0.0)
	var soon := _face(man, FaceExpression.BROW_INNER)
	man.set("_talk_until", Game.clock - Humanoid.AFTERGLOW - 0.1)
	for i in 120:
		man.call("_feel", 1.0 / 60.0, false, 0.0)
	# Assert
	check(soon > 0.3, "still on him (%.2f)" % soon)
	check(absf(_face(man, FaceExpression.BROW_INNER)) < 0.1, "gone in the end")
	_done([man])
