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
	check(h._speech.get_line_count() > Hud.SCENE_LINES, "the line is long enough to need it")
	# Act and assert
	h._turn_speech(true)
	check(LONG.begins_with(h._speech.text), "it opens with the first words")
	check(h._speech.get_line_count() <= Hud.SCENE_LINES, "two lines at a time")
	h._speech_left = 0.2
	h._turn_speech(true)
	check(LONG.ends_with(h._speech.text), "and ends with the last ones")
	check(h._speech.get_line_count() <= Hud.SCENE_LINES, "two lines at a time to the end")
	h.queue_free()
	await frames(1)


func test_no_page_of_a_speech_is_left_with_a_word_or_two() -> void:
	# Act
	var short := "I will let you go now, and with a good heart. Come: cut long beams with the bronze, and fit them into a broad raft, and I will send a wind behind you."
	for n: int in [2, 3]:
		var pages := Hud.pages_of(short, n)
		# Assert
		eq(pages.size(), n)
		eq(" ".join(pages), short, "every word is there")
		for page in pages:
			check(page.length() > short.length() / float(n) * 0.5, "a page of \"%s\"" % page)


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
	eq(h._speech.text, LONG)
	h.queue_free()
	await frames(1)


func test_a_hint_is_read_against_a_shade_of_its_own() -> void:
	# (Gold on white rock could not be read.)
	var h := _hud()
	await tree.process_frame
	# Act
	h.toast("Keep under Scylla's cliff. If the whirlpool takes hold, row hard away from it.", 5.0)
	await tree.process_frame
	# Assert
	check(h._toast.visible and h._toast_shade.visible, "the hint is up, and the shade behind it")
	var words := Rect2(h._toast.position, Vector2(h._toast.size.x, h._toast.get_line_height()))
	var shade := Rect2(h._toast_shade.position, h._toast_shade.size)
	near(shade.get_center().x, words.get_center().x, 1.0)
	check(shade.position.y < words.position.y and shade.end.y > words.end.y, "it reaches above the words and below them")
	h.toast("", 0.0)
	await tree.process_frame
	check(not h._toast_shade.visible, "and it goes with them")
	h.queue_free()
	await frames(1)


func test_the_title_of_an_episode_is_read_against_a_shade() -> void:
	# (Gold letters over a sunlit hull could not be read.)
	var h := _hud()
	await tree.process_frame
	for low: bool in [false, true]:
		# Act
		h.show_card("The House of the Dead", LONG, "The Odyssey - Book 11", low)
		await tree.create_timer(1.9).timeout
		# Assert
		near(h._card_shade.modulate.a, 1.0, 0.01, "the shade is up with the words")
		var shade := Rect2(h._card_shade.position, h._card_shade.size)
		check(shade.position.y < h._book.position.y, "it reaches above the first line")
		check(shade.end.y > h._subtitle.position.y + h._subtitle.get_line_height() * h._subtitle.get_line_count(), "and below the last")
	await h.hide_card(0.1)
	near(h._card_shade.modulate.a, 0.0, 0.01, "and it goes with them")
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


func test_a_hint_goes_with_the_task_it_was_for() -> void:
	# Arrange
	var h := _hud()
	await tree.process_frame
	# Act: given with its task, and the task is done while it is still up.
	h.toast("Run him down.", 8.0)
	h.set_objective("Catch Hector")
	h._process(0.1)
	check(h._toast.visible, "it stands while the task does")
	h._process(2.0)
	h.set_objective("")
	h._process(0.1)
	# Assert
	check(not h._toast.visible, "it goes when the next begins")
	h.toast("He gave you his sword.", 6.0)
	h.set_objective("Go to the ships")
	h._process(0.1)
	check(h._toast.visible, "what nobody has had time to read stays")
	h.queue_free()
	await frames(1)
