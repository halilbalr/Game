extends TestCase
## Who can be taken silently, and the shape of the act.

const FWD := Vector3(0, 0, -1)  # the watchman faces north (-Z)


func test_a_watchman_is_taken_from_behind_while_unaware() -> void:
	# Arrange: the hero 1.2 m behind him (south), looking at him.
	var hero := Vector3(0, 0, 1.2)
	# Act / Assert
	check(Takedown.can_take(hero, Vector3(0, 0, -1), Vector3.ZERO, FWD, false, false), "from behind, unseen")


func test_not_from_in_front_of_him() -> void:
	# Arrange: the hero 1.2 m in front, face to face.
	var hero := Vector3(0, 0, -1.2)
	# Act / Assert
	check(not Takedown.can_take(hero, Vector3(0, 0, 1), Vector3.ZERO, FWD, false, false), "he would see the hand coming")


func test_not_once_he_is_aware() -> void:
	var hero := Vector3(0, 0, 1.2)
	check(not Takedown.can_take(hero, Vector3(0, 0, -1), Vector3.ZERO, FWD, true, false), "an aware man has to be fought")


func test_not_out_of_reach_or_looking_away() -> void:
	check(not Takedown.can_take(Vector3(0, 0, 2.6), Vector3(0, 0, -1), Vector3.ZERO, FWD, false, false), "too far")
	check(not Takedown.can_take(Vector3(0, 0, 1.2), Vector3(1, 0, 0), Vector3.ZERO, FWD, false, false), "looking aside")


func test_a_sleeper_is_taken_from_any_side() -> void:
	# Arrange: in front of him, which would not do were he awake.
	var hero := Vector3(0, 0, -1.4)
	# Act / Assert
	check(Takedown.can_take(hero, Vector3(0, 0, 1), Vector3.ZERO, FWD, false, true), "asleep")
	check(Takedown.can_take(hero, Vector3(0, 0, 1), Vector3.ZERO, FWD, true, true), "a sleeper counts as unseeing")


func test_the_act_runs_seize_stab_struggle_still_in_order() -> void:
	for kind: StringName in [&"stand", &"sleep"]:
		# Arrange
		var seize := Takedown.at(kind, &"seize")
		var stab := Takedown.at(kind, &"stab")
		var still := Takedown.at(kind, &"still")
		var down := Takedown.at(kind, &"down")
		# Assert: in order, and all within the act.
		check(0.0 < seize and seize < stab and stab < still and still < down and down < Takedown.seconds(kind),
			"%s moments in order" % kind)
		# The struggle: none before the seize, strongest round the stab, none once still.
		near(Takedown.struggle(kind, seize - 0.05), 0.0, 1e-4, "%s: calm before" % kind)
		check(Takedown.struggle(kind, stab + 0.1) > 0.9, "%s: fighting the blade" % kind)
		near(Takedown.struggle(kind, still + 0.05), 0.0, 1e-4, "%s: still after" % kind)
