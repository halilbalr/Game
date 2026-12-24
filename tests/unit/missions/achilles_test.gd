extends TestCase
## The numbers of "Achilles and Hector": that each thing the player is asked to
## do can be seen coming, and that the long fight has the shape it should.


func _data() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/missions/achilles.json"))


func _tuning() -> Dictionary:
	return _data()["tuning"]


func test_the_phases_run_down_from_whole_and_grow_harder() -> void:
	var phases: Array = _tuning()["phases"]
	near(float(phases[0]["from"]), 1.0, 1e-6, "the first begins with him whole")
	for i in range(1, phases.size()):
		var was: Dictionary = phases[i - 1]
		var now: Dictionary = phases[i]
		check(float(now["from"]) < float(was["from"]), "phase %d comes later in the fight" % i)
		check(float(now["skill"]) >= float(was["skill"]), "phase %d: he fights no worse" % i)
		check(float(now["swoop"]) < float(was["swoop"]), "phase %d: he rushes oftener" % i)
	check(float(phases[-1]["from"]) > 0.04, "the last is reached before the story holds his life")


func test_each_phase_speaks_lines_that_are_written_and_recorded() -> void:
	var data := _data()
	var said := 0
	for phase: Dictionary in _tuning()["phases"]:
		for key: String in phase["lines"]:
			said += 1
			check((data["lines"] as Dictionary).has(key), "%s is written" % key)
			check(ResourceLoader.exists("res://assets/audio/voice/achilles/%s.wav" % key), "%s is recorded" % key)
	check(said >= 5, "the fight has its words (%d)" % said)


## A rush is told for as long as a boss's blow should be, and goes wide of one
## who steps aside.
func test_a_rush_can_be_seen_coming() -> void:
	var swoop: Dictionary = Data.tuning["swoop"]
	check(float(swoop["gather"]) >= 0.75, "he gathers himself for %.2f s" % swoop["gather"])
	check(float(swoop["track_share"]) <= 0.5, "and holds his line for half the way")
	check(float(swoop["open_seconds"]) >= 1.0, "a miss leaves him open")


## Between the roar of a wave and its breaking there is time to turn and raise
## a shield, and its cost leaves strength for the next.
func test_a_wave_can_be_met() -> void:
	var t := _tuning()
	var flood: Dictionary = t["flood"]
	var coming := float(flood["wave_from"]) / float(flood["wave_speed"])
	check(coming >= 3.0, "a wave is %.1f s on its way" % coming)
	var cost := float(flood["wave_stamina"])
	var hero: Dictionary = Data.characters["roles"]["achilles"]
	check(cost * 2.0 < float(hero.get("stamina", 100.0)), "two waves do not empty him")
	check(float(flood["wave_hurt"]) * int(t["waves"]) < float(hero["health"]), "nor do all of them, unmet, kill him")


func test_hector_runs_no_faster_than_he_can_be_followed() -> void:
	var c: Dictionary = _tuning()["chase"]
	check(float(c["near"]) < float(c["far"]), "he spares himself only when far ahead")
	check(float(c["dash_speed"]) < float(c["speed"]) * float(c["press"]), "making for the gate he can be headed off")
	check(float(c["sprint_cost"]) < float(Data.tune("player.sprint_cost", 9.0)) or float(c["sprint_cost"]) < 3.0, "and the hero does not tire of it")
