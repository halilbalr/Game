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
			if not file.ends_with(".ogg"):
				continue
			var key := file.get_basename()
			# Act / Assert: a track at least a second long, all digits.
			var track := str(tracks.get(key, ""))
			if track.length() < 30 or not track.is_valid_int():
				missing.append(group + "/" + key)
	check(missing.is_empty(), "lines without a lip track: %s" % ", ".join(missing))
