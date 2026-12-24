extends TestCase
## Holding the dead off the blood (src/combat/blood_watch.gd): who the sword
## holds, how a dead man's nerve goes and comes back, how the blood sinks,
## and that the pressure rises by degrees and from every side.

const STEP := 1.0 / 60.0


func _watch() -> Dictionary:
	return Data.mission("hades")["tuning"]["watch"]


func _waves(called: String) -> Array:
	return _watch()["waves"][called]


func test_the_sword_holds_one_before_it_and_none_behind() -> void:
	# Arrange
	var man := Vector3(2.0, 0.0, 1.0)
	var aim := Vector3(0.0, -0.4, -1.0)
	# Act, Assert
	check(BloodWatch.held_by(man, aim, man + Vector3(0.0, 0.0, -3.0), 4.6, 0.6), "one straight before him is held")
	check(BloodWatch.held_by(man, aim, man + Vector3(1.4, 0.0, -3.0), 4.6, 0.6), "and one a little to the side")
	check(not BloodWatch.held_by(man, aim, man + Vector3(0.0, 0.0, 3.0), 4.6, 0.6), "one behind him is not")
	check(not BloodWatch.held_by(man, aim, man + Vector3(3.0, 0.0, -0.5), 4.6, 0.6), "nor one at his side")
	check(not BloodWatch.held_by(man, aim, man + Vector3(0.0, 0.0, -5.0), 4.6, 0.6), "nor one out of reach")


func test_looking_up_or_down_does_not_change_whom_he_faces() -> void:
	var shade := Vector3(0.5, 0.0, -3.0)
	for pitch: float in [-1.2, -0.5, 0.0, 0.5, 1.2]:
		var aim := Vector3(0.0, sin(pitch), -cos(pitch))
		check(BloodWatch.held_by(Vector3.ZERO, aim, shade, 4.6, 0.6), "held at a pitch of %.1f" % pitch)


func test_nerve_runs_out_when_faced_and_comes_back_when_not() -> void:
	# Arrange
	var nerve := 1.0
	var t := 0.0
	# Act: faced at arm's length.
	while nerve > 0.0 and t < 10.0:
		nerve = BloodWatch.nerve_after(nerve, STEP, true, 0.0, 4.6, 1.5, 4.0)
		t += STEP
	# Assert
	near(t, 1.5, 0.05, "he breaks in the time the tuning says")
	var far := BloodWatch.nerve_after(1.0, 0.5, true, 4.6, 4.6, 1.5, 4.0)
	var close := BloodWatch.nerve_after(1.0, 0.5, true, 0.5, 4.6, 1.5, 4.0)
	check(close < far, "the nearer the point, the sooner")
	near(BloodWatch.nerve_after(0.5, 1.0, false, 1.0, 4.6, 1.5, 4.0), 0.75, 0.001, "left alone he takes heart again")
	near(BloodWatch.nerve_after(0.9, 9.0, false, 1.0, 4.6, 1.5, 4.0), 1.0, 0.0, "but never more than whole")


func test_blood_sinks_by_how_many_drink() -> void:
	near(BloodWatch.blood_after(1.0, 0, 5.0, 0.03), 1.0, 0.0, "nobody drinks, nothing is lost")
	near(BloodWatch.blood_after(1.0, 2, 5.0, 0.03), 0.7, 0.0001, "two drink twice as fast as one")
	near(BloodWatch.blood_after(0.1, 5, 60.0, 0.03), 0.0, 0.0, "and it cannot go below the bottom")


func test_the_waves_follow_each_other_and_end() -> void:
	for called: String in ["first", "second"]:
		var list := _waves(called)
		var whole := BloodWatch.length_of(list)
		check(BloodWatch.wave_at(list, 0.0) == list[0], "%s starts with its first" % called)
		check(BloodWatch.wave_at(list, whole - 0.1) == list[-1], "%s ends with its last" % called)
		check(BloodWatch.wave_at(list, whole + 0.1).is_empty(), "%s ends" % called)


func test_the_pressure_only_rises() -> void:
	var before := 0.0
	for called: String in ["first", "second"]:
		for w: Dictionary in _waves(called):
			var pressure := float(w["coming"]) * float(w["speed"])
			check(pressure >= before, "%s: %.1f comes after %.1f" % [called, pressure, before])
			before = pressure


func test_a_lapse_does_not_lose_the_blood_at_once() -> void:
	# Arrange: the worst of the second watch, all of them drinking.
	var worst: Dictionary = _waves("second")[-1]
	var sip := float(_watch()["sip"])
	# Act
	var left := BloodWatch.blood_after(1.0, int(worst["coming"]), 3.0, sip)
	# Assert
	check(left > 0.5, "three seconds of all of them at it leave half (%.2f)" % left)


func test_there_is_time_to_turn_to_the_next() -> void:
	# From the ring to the blood he walks longer than the sword needs for
	# as many as come at once.
	for called: String in ["first", "second"]:
		for w: Dictionary in _waves(called):
			var walk := (float(_watch()["ring"]) - 1.0) / (float(w["speed"]) * 1.15)
			# A stroke scatters one; between two there is a turn and a step.
			check(walk > float(w["coming"]) * 1.2, "%s: %.1f s to come, %d at once" % [called, walk, int(w["coming"])])


func test_the_next_comes_where_he_is_not_looking() -> void:
	# Arrange: eight round him, he looks along bearing 0, one is on the way
	# from bearing PI.
	var bearings := PackedFloat32Array()
	for i in 8:
		bearings.append(wrapf(TAU * i / 8.0, -PI, PI))
	var aside := 0
	var seen := {}
	# Act
	for n in 200:
		var i := BloodWatch.fresh_angle(bearings, PackedFloat32Array([PI]), 0.0, n / 200.0)
		seen[i] = true
		if absf(bearings[i]) > 0.8:
			aside += 1
	# Assert
	check(aside > 150, "most come from outside his view (%d of 200)" % aside)
	check(seen.size() >= 3, "and not always from the same side (%d)" % seen.size())
	check(BloodWatch.fresh_angle(PackedFloat32Array(), PackedFloat32Array(), 0.0, 0.5) == -1, "nobody left, nobody comes")
