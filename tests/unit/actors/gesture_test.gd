extends TestCase
## The gestures of a speaker (src/actors/gesture.gd).


func test_every_mood_of_a_face_has_gestures_and_every_gesture_is_made() -> void:
	for mood: StringName in FaceExpression.MOODS:
		check(Gesture.OF.has(mood), "%s speaks with his hands" % mood)
		for g: StringName in Gesture.OF.get(mood, []):
			check(Gesture.MADE.has(g), "%s is made" % g)


func test_no_gesture_is_made_twice_running_and_each_flows_from_the_last() -> void:
	for mood: StringName in Gesture.OF:
		for seed: float in [0.3, 2.7, 9.1]:
			var last := Gesture.at(mood, seed, 0.0)
			eq(last["was"], &"still", "he begins at rest")
			var t := 0.0
			var arm := _arm(last)
			while t < 14.0:
				t += 1.0 / 60.0
				var g := Gesture.at(mood, seed, t)
				var next := _arm(g)
				check(next.distance_to(arm) < 0.16, "%s: the hand never jumps (%.2f)" % [mood, next.distance_to(arm)])
				arm = next
				if (Gesture.OF[mood] as Array).size() > 1 and g["k"] >= 1.0:
					check(g["was"] != g["now"] or g["was"] in [&"plead", &"fist", &"still"], "%s: not %s twice" % [mood, g["now"]])


func _arm(g: Dictionary) -> Vector3:
	return (Gesture.MADE[g["was"]][0] as Vector3).lerp(Gesture.MADE[g["now"]][0], g["k"])


func test_a_listener_nods_a_little_now_and_then() -> void:
	var nodding := 0
	for i in 1200:
		var n := Gesture.nod(1.7, i / 60.0)
		check(n >= 0.0 and n <= 0.091, "a small nod")
		if n > 0.0:
			nodding += 1
	check(nodding > 60 and nodding < 400, "now and then, not all the time (%d of 1200)" % nodding)
