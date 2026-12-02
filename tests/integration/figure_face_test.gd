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
