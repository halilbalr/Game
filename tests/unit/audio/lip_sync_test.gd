extends TestCase
## The mouth follows the voice: the lip tracks written beside the recorded
## lines are read as the line plays.


func test_lip_level_reads_the_track_at_the_playback_time() -> void:
	# Arrange: 30 steps a second; shut, then wide open, then shut.
	var track := "0099900"
	# Act / Assert
	near(Sfx.lip_level(track, 30, 0.0), 0.0, 0.001, "breath and room keep the lips shut")
	near(Sfx.lip_level(track, 30, 3.0 / 30.0), 1.0, 0.001, "the loudest step opens them fully")
	near(Sfx.lip_level(track, 30, 1.5 / 30.0), (4.5 - 2.0) / 7.0, 0.001, "between steps the opening is eased")
	near(Sfx.lip_level(track, 30, 2.0), 0.0, 0.001, "past the end of the line they are shut")
	near(Sfx.lip_level(track, 30, -0.1), 0.0, 0.001, "and before its start")


func test_lip_shape_reads_how_wide_the_lips_are_drawn() -> void:
	# Arrange: rounded, then drawn back.
	var track := "0099"
	# Act / Assert
	near(Sfx.lip_shape(track, 30, 0.0), 0.0, 0.001, "rounded for an oo")
	near(Sfx.lip_shape(track, 30, 2.0 / 30.0), 1.0, 0.001, "drawn back for an ee")
	near(Sfx.lip_shape(track, 30, 5.0), 0.5, 0.001, "at rest when the line is over")


func test_every_recorded_line_has_a_lip_track() -> void:
	# Arrange
	var root := "res://assets/audio/voice/"
	var missing: Array[String] = []
	var groups := DirAccess.get_directories_at(root)
	check(groups.size() > 0, "there are recorded voices")
	for group in groups:
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(root + group + "/lips.json"))
		var tracks: Dictionary = data if data is Dictionary else {}
		for file in DirAccess.get_files_at(root + group):
			if not file.ends_with(".wav"):
				continue
			var key := file.get_basename()
			# Act / Assert: open and wide channels, as long as each other,
			# at least a second (or half of a shout shorter than two: the
			# silence at its end has no track), all digits (the letters after them are
			# viseme_test.gd's; the poet's texts have no mouth and no letters).
			var parts := str(tracks.get(key, "")).split("|")
			var channels := 2 if key.begins_with("text_") else 3
			var sound := load(root + group + "/" + file) as AudioStream
			if parts.size() != channels or parts[0].length() < 30.0 * minf(sound.get_length() * 0.5, 1.0) \
					or parts[0].length() != parts[1].length() \
					or not parts[0].is_valid_int() or not parts[1].is_valid_int():
				missing.append(group + "/" + key)
	check(missing.is_empty(), "lines without a proper lip track: %s" % ", ".join(missing))


func test_every_voice_starts_without_decoding_on_the_main_thread() -> void:
	# Arrange: a browser decodes an Ogg whole when it is first played, which
	# stalls the picture between lines; QOA-compressed WAV does not.
	var root := "res://assets/audio/voice/"
	var bad: Array[String] = []
	for group in DirAccess.get_directories_at(root):
		for file in DirAccess.get_files_at(root + group):
			# Act / Assert
			if file.ends_with(".ogg"):
				bad.append(group + "/" + file)
			elif file.ends_with(".wav.import") and not FileAccess.get_file_as_string(root + group + "/" + file).contains("compress/mode=2"):
				bad.append(group + "/" + file + " (not QOA)")
	check(bad.is_empty(), "voices that would stall a browser: %s" % ", ".join(bad))
