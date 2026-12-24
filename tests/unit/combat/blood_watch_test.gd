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


## Sends one in on each of [param n] bearings while the man stands where the
## watch puts him, and says how many were turned before they drank:
## [param turns] true, he faces each as it comes; false, he only ever looks
## at the pit.
func _turned_of(n: int, turns: bool) -> int:
	var cfg := _watch()
	var man := Vector3(0.0, 0.0, 1.9)
	var reach := float(cfg["hold_range"])
	var half := deg_to_rad(float(cfg["hold_deg"]))
	var broken := 0
	for i in n:
		var way := Vector3.BACK.rotated(Vector3.UP, TAU * (i + 0.5) / n)
		var away := 14.0
		var nerve := 1.0
		while away > float(cfg["lip"]) and nerve > 0.0:
			var at := way * away
			var aim := (at - man) if turns else Vector3.FORWARD
			var held := BloodWatch.held_by(man, aim, at, reach, half)
			nerve = BloodWatch.nerve_after(nerve, STEP, held, man.distance_to(at), reach, float(cfg["nerve_seconds"]), float(cfg["nerve_back"]))
			if not held:
				away -= 1.5 * STEP
		if nerve <= 0.0:
			broken += 1
	return broken


func test_he_must_turn_to_hold_every_side() -> void:
	check(_turned_of(24, true) == 24, "faced as they come, all 24 are turned")
	var passive := _turned_of(24, false)
	check(passive <= 16, "looking only at the pit he lets at least a third of 24 by (turned %d)" % passive)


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


func test_nobody_is_let_through_the_living() -> void:
	# Arrange
	var man := Vector3(0.0, 0.0, 2.0)
	# Act, Assert
	near(BloodWatch._clear_of(Vector3(0.2, 0.0, 2.1), man, 0.9).distance_to(man), 0.9, 0.001, "one too close is put aside")
	eq(BloodWatch._clear_of(Vector3(3.0, 0.0, 2.0), man, 0.9), Vector3(3.0, 0.0, 2.0), "one far enough is left where he is")
	near(BloodWatch._clear_of(man, man, 0.9).distance_to(man), 0.9, 0.001, "and one on the very spot goes somewhere")


## A watch over a pit with [param n] of the dead about it, in the tree.
func _set_up(n: int, waves: Array) -> BloodWatch:
	var tree := Engine.get_main_loop() as SceneTree
	var field := Battlefield.new()
	var hero := Player.new()
	hero.side = &"achaean"
	field.player = hero
	tree.root.add_child(field)
	var pit := BloodPit.new()
	field.add_child(pit)
	pit.build(StandardMaterial3D.new())
	var shades: Array[Shade] = []
	for i in n:
		var s := Shade.of("achaean", i)
		field.add_child(s)
		shades.append(s)
	var watch := BloodWatch.new()
	field.add_child(watch)
	var cfg := _watch().duplicate()
	cfg["waves"] = {"test": waves}
	watch.setup(pit, null, field, shades, cfg)
	return watch


func test_nobody_moves_on_the_blood_once_the_watch_is_halted() -> void:
	# Arrange: two on the way, and one at the blood.
	var watch := _set_up(4, [{"seconds": 30.0, "coming": 3, "speed": 1.5, "every": 1.0}])
	watch.begin("test")
	for i in 3:
		watch.comers[i].doing = BloodWatch.Doing.COMING if i < 2 else BloodWatch.Doing.DRINKING
		watch.battle.others.append(watch.comers[i].shade)
	# Act: a scene begins.
	watch.halt()
	# Assert
	check(not watch.on, "they no longer come")
	for i in 3:
		check(watch.comers[i].doing == BloodWatch.Doing.GONE, "number %d goes back" % i)
	check(watch.battle.others.is_empty(), "and none of them can be struck at")
	eq(watch.turned_back, 0, "which is nobody's doing")
	watch.battle.player.free()
	watch.battle.queue_free()


func test_a_stroke_turns_one_back_and_once() -> void:
	# Arrange
	var watch := _set_up(3, [{"seconds": 30.0, "coming": 0, "speed": 1.5, "every": 1.0}])
	watch.begin("test")
	# Act: a stroke goes through him, and again before he is gone.
	var s := watch.comers[0].shade
	watch.comers[0].doing = BloodWatch.Doing.COMING
	watch._on_struck(s)
	watch._on_struck(s)
	# Assert
	eq(watch.turned_back, 1, "one blow, one turned back")
	check(watch.comers[0].doing == BloodWatch.Doing.GONE, "he is mist")
	near(watch.blood, 1.0, 0.0, "and the blood is all there")
	watch.battle.player.free()
	watch.battle.queue_free()


func test_the_watch_lets_go_of_them_once_they_are_sent_away() -> void:
	# Arrange: the watch is over, and all of them are sent out of sight.
	var watch := _set_up(3, [])
	watch.hide_all(true, 0.0)
	# Act: the story stands one of them somewhere else, and time goes on.
	var beach := Vector3(4.0, 1.0, 90.0)
	watch.comers[0].shade.stand(beach, 0.0)
	watch._physics_process(STEP)
	# Assert
	eq(watch.comers[0].shade.global_position, beach, "he stays where the story put him")
	# Act: they are called back about the glade.
	watch.hide_all(false, 0.0)
	watch._physics_process(STEP)
	# Assert
	check(watch.comers[0].shade.global_position.distance_to(watch.pit.global_position) < 40.0, "and then he has his place in the ring again")
	watch.battle.player.free()
	watch.battle.queue_free()
