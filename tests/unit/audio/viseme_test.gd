extends TestCase
## The mouth's shapes for speech: what the eye must see is made in full,
## one shape runs into the next, and every recorded line has its letters.


func test_viseme_shuts_the_lips_in_full_on_a_short_m_between_open_vowels() -> void:
	# Arrange: an m of two steps (67 ms) between two wide ah's.
	var track := "DDDDDDAADDDDDD"
	# Act
	var on := Viseme.at(track, 30, 7.0 / 30.0, 1.0)
	var before := Viseme.at(track, 30, 3.0 / 30.0, 1.0)
	# Assert
	near(on[Viseme.JAW], 0.0, 0.02, "the jaw is up on the m")
	check(on[Viseme.PRESS] > 0.55, "and the lips are pressed together (%.2f)" % on[Viseme.PRESS])
	check(before[Viseme.JAW] > 0.9, "while the vowel before it is wide open (%.2f)" % before[Viseme.JAW])


func test_viseme_sets_the_lip_to_the_teeth_on_an_f() -> void:
	# Act
	var on := Viseme.at("CCCCGGCCCC", 30, 5.0 / 30.0)
	# Assert
	check(on[Viseme.BITE] > 0.95, "the lower lip is at the teeth (%.2f)" % on[Viseme.BITE])
	check(on[Viseme.JAW] < 0.2, "and the jaw nearly up")


func test_viseme_runs_from_one_shape_into_the_next_without_a_jump() -> void:
	# Arrange
	var track := "XXXBBBCCCDDDEEEFFFGGGHHHAAACCCXXX"
	var last := Viseme.at(track, 30, 0.0)
	var most := 0.0
	# Act: 120 pictures a second through every shape.
	for i in range(1, 132):
		var now := Viseme.at(track, 30, i / 120.0)
		for k in Viseme.SIZE:
			most = maxf(most, absf(now[k] - last[k]))
		last = now
	# Assert
	check(most < 0.25, "no part of the mouth jumps between two pictures (%.2f)" % most)


func test_viseme_opens_further_for_a_loud_voice() -> void:
	check(Viseme.at("DDDDDDDD", 30, 0.12, 1.0)[Viseme.JAW] > Viseme.at("DDDDDDDD", 30, 0.12, 0.1)[Viseme.JAW] * 1.4,
		"a shout opens the jaw further than a murmur")


func test_viseme_is_at_rest_outside_the_line() -> void:
	for t: float in [-0.1, 9.0]:
		var m := Viseme.at("DDDD", 30, t)
		for k in Viseme.SIZE:
			near(m[k], 0.0, 0.001, "at %.1f s part %d is at rest" % [t, k])


func test_babble_moves_and_never_jumps() -> void:
	var lo := 1.0
	var hi := 0.0
	var most := 0.0
	var last := Viseme.babble(0.0, 0.3)
	for i in range(1, 600):
		var now := Viseme.babble(i / 120.0, 0.3)
		lo = minf(lo, now[Viseme.JAW])
		hi = maxf(hi, now[Viseme.JAW])
		most = maxf(most, absf(now[Viseme.JAW] - last[Viseme.JAW]))
		last = now
	check(lo < 0.1 and hi > 0.4, "the jaw goes up and down (%.2f to %.2f)" % [lo, hi])
	check(most < 0.25, "and does not jump (%.2f)" % most)


func test_every_recorded_line_has_its_letters() -> void:
	# Arrange
	var root := "res://assets/audio/voice/"
	var bad: Array[String] = []
	var stops := 0
	for group in DirAccess.get_directories_at(root):
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(root + group + "/lips.json"))
		var lines: Dictionary = {}
		if FileAccess.file_exists("res://assets/data/missions/%s.json" % group):
			lines = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/missions/%s.json" % group)).get("lines", {})
		for key: String in lines:
			if not FileAccess.file_exists(root + group + "/" + key + ".wav.import"):
				continue
			var parts := str((data as Dictionary).get(key, "")).split("|")
			# Act / Assert: letters as long as the other channels, and the lips
			# shut somewhere in a line that has an m, b or p in it.
			var ok := parts.size() == 3 and parts[2].length() == parts[0].length() and parts[2].replace("X", "").length() > 5
			for c in (parts[2] if ok else ""):
				ok = ok and Viseme.SHAPES.has(c)
			var said := str(lines[key][1]).to_lower()
			if ok and (said.contains("m") or said.contains("b") or said.contains("p")):
				ok = parts[2].contains("A")
				stops += 1
			if not ok:
				bad.append(group + "/" + key)
	check(bad.is_empty(), "lines without their letters: %s" % ", ".join(bad))
	check(stops > 100, "over a hundred lines were looked at (%d)" % stops)
