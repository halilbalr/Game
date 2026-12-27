extends TestCase
## The raft: what its script says is there to be said, and the two shores are
## such as a man can work on, land on and sleep on.

const SCRIPT := "res://src/missions/mission_raft.gd"
const MissionRaft := preload(SCRIPT)


func _found(pattern: String) -> Array[String]:
	var out: Array[String] = []
	var r := RegEx.new()
	r.compile(pattern)
	for m in r.search_all(FileAccess.get_file_as_string(SCRIPT)):
		out.append(m.get_string(1))
	return out


func test_every_line_the_script_speaks_is_there_and_recorded() -> void:
	var data := Data.mission("raft")
	var spoken := _found("(?:speak|speak_over|_speak_flag)\\(\"([a-z_0-9]+)\"")
	for i in ((data["tuning"] as Dictionary)["waves"] as Array).size() - 1:
		spoken.append("wave_%d" % (i + 1))
	for key in spoken:
		check((data["lines"] as Dictionary).has(key), "line %s" % key)
		check(ResourceLoader.exists("res://assets/audio/voice/raft/%s.wav" % key), "voice of %s" % key)
	for key: String in data["lines"]:
		check(key in spoken or key.begins_with("text_"), "%s is spoken somewhere" % key)
	check(spoken.size() >= 25, "the script speaks (%d lines)" % spoken.size())


func test_every_word_and_objective_the_script_shows_is_there() -> void:
	var data := Data.mission("raft")
	for key in _found("[^_]text\\(\"([a-z_]+)\""):
		check((data["text"] as Dictionary).has(key), "text %s" % key)
	for key in _found("[^_.]objective\\(\"([a-z_0-9]+)\"") + _found("objectives\"\\] as Dictionary\\)\\[\"([a-z_]+)\""):
		check((data["objectives"] as Dictionary).has(key), "objective %s" % key)
	for key in _found("_num\\(\"([a-z_]+)\""):
		check((data["tuning"] as Dictionary).has(key), "tuning %s" % key)


func test_the_river_runs_down_to_the_sea_between_its_banks() -> void:
	var line := MissionRaft.course()
	var isle := MissionRaft.scheria()
	for i in line.size() - 1:
		check(line[i + 1].y < line[i].y, "falling at point %d" % i)
		if i < line.size() - 3:
			check(isle.height(line[i].x, line[i].z) < line[i].y - 0.6, "deep in the middle at point %d" % i)
			for side: float in [-1.0, 1.0]:
				var high := -INF
				for off: float in [9.0, 11.0, 13.0]:
					high = maxf(high, isle.height(line[i].x, line[i].z + side * off))
				check(high > line[i].y, "a bank at point %d, side %.0f: %.1f m over water at %.1f" % [i, side, high, line[i].y])


func test_where_people_stand_is_dry_and_level() -> void:
	var home := MissionRaft.ogygia()
	var far := MissionRaft.scheria()
	for one: Array in [[home, MissionRaft.SEAT], [home, MissionRaft.STOCKS], [far, MissionRaft.BANK], [far, MissionRaft.PLAY], [far, MissionRaft.OLIVES]]:
		var isle: Island = one[0]
		var at: Vector2 = one[1]
		var h := isle.height(at.x, at.y)
		check(h > 0.5, "dry at %s: %.1f m" % [str(at), h])
		check(absf(isle.height(at.x + 2.0, at.y) - h) < 0.9 and absf(isle.height(at.x, at.y + 2.0) - h) < 0.9, "level at %s" % str(at))
	for one: Array in MissionRaft.MARKED:
		var at: Vector2 = one[0]
		check(home.height(at.x, at.y) > 2.0, "a tree stands on dry ground at %s" % str(at))


func test_the_cliff_stands_up_out_of_deep_water_and_the_mouth_does_not() -> void:
	var isle := MissionRaft.scheria()
	var face := MissionRaft._face_of(isle, MissionRaft.ROCK_Z, 1.0)
	check(isle.height(face.x - 9.0, face.z) < -2.5, "no footing before the rock: %.1f" % isle.height(face.x - 9.0, face.z))
	check(isle.height(face.x + 14.0, face.z) > 12.0, "sheer behind it: %.1f" % isle.height(face.x + 14.0, face.z))
	check(isle.height(MissionRaft.MOUTH.x - 14.0, MissionRaft.MOUTH.y) < -1.0, "water in the river's mouth")


func test_the_bear_is_on_the_left_hand_of_one_who_sails_east() -> void:
	near(MissionRaft.off_course(Vector3(1, 0, 0)), 0.0, 0.001, "due east")
	near(MissionRaft.off_course(Vector3(0, 0, -1)), PI * 0.5, 0.001, "toward the Bear herself")
	near(MissionRaft.off_course(Vector3(-1, 0, 0)), PI, 0.001, "homeward to Calypso")


func test_lightning_is_a_flicker_and_then_dark() -> void:
	near(Rain.glare(-0.1), 0.0, 0.0001, "not before it strikes")
	check(Rain.glare(0.0) > 0.9, "full at the stroke")
	check(Rain.glare(0.16) > Rain.glare(0.09), "it flickers")
	near(Rain.glare(0.71), 0.0, 0.0001, "and is gone")
