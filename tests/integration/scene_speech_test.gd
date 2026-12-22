extends TestCase
## What is said in a scene, as the HUD writes it: two lines at a time.

const LONG := "Hear me, Poseidon, dark-haired shaker of the earth. If I am truly your son, grant that Odysseus, son of Laertes, never reaches his home. Or if he must, let him come late and in misery, with all his men lost, in another man's ship, and find trouble in his house."


func _hud() -> Hud:
	var h := Hud.new()
	tree.root.add_child(h)
	return h


func test_a_long_speech_in_a_scene_turns_its_page_with_the_voice() -> void:
	# Arrange
	var h := _hud()
	await tree.process_frame
	h.say("Polyphemus", LONG, 10.0)
	var lines := h._speech.get_line_count()
	check(lines > Hud.SCENE_LINES, "the line is long enough to need it: %d lines" % lines)
	# Act and assert
	h._turn_speech(true)
	eq(h._speech.lines_skipped, 0, "it opens with the first words")
	eq(h._speech.max_lines_visible, Hud.SCENE_LINES, "two lines at a time")
	h._speech_left = 0.2
	h._turn_speech(true)
	check(h._speech.lines_skipped >= lines - Hud.SCENE_LINES, "and ends with the last ones")
	check(h._speech.lines_skipped < lines, "which are there to be read")
	h.queue_free()
	await frames(1)


func test_out_of_a_scene_the_whole_speech_is_shown() -> void:
	# Arrange
	var h := _hud()
	await tree.process_frame
	h.say("Polyphemus", LONG, 10.0)
	h._speech_left = 0.2
	h._turn_speech(true)
	# Act
	h._turn_speech(false)
	# Assert
	eq(h._speech.lines_skipped, 0)
	eq(h._speech.max_lines_visible, -1)
	h.queue_free()
	await frames(1)


func test_a_scene_at_sea_is_not_seen_through_wet_eyes() -> void:
	# Arrange
	var lens := LensWater.new()
	tree.root.add_child(lens)
	lens.splash(1.0)
	# Act
	lens.dry()
	# Assert
	check(lens._drops.is_empty() and lens._sheet == 0.0, "wiped dry")
	lens.queue_free()
	await frames(1)


func test_no_weapon_is_named_over_a_picture() -> void:
	# Arrange: the film's bars are up, though no scene is there to be skipped.
	var h := _hud()
	var m := Mission.new()
	m.set_process(false)
	m.cinema = Cinema.new()
	tree.root.add_child(m.cinema)
	await tree.process_frame
	h.mission = m
	# Act and assert
	m.cinema._bars = 0.0
	h._process(0.0)
	check(h._weapon.visible, "it is read while he plays")
	m.cinema._bars = 1.0
	m.cinema._bottom.size = Vector2(1280, 90)
	h._process(0.0)
	check(not h._weapon.visible, "and not in the film")
	h.queue_free()
	m.cinema.queue_free()
	m.free()
	await frames(1)
