extends TestCase
## The hands of one who speaks leave his face to be seen (see
## [method Gesture.under_chin]): it is the face that says it.


## How often in fourteen seconds a hand is before the face of a man speaking
## in [param mood], in [param stance], seen from in front of him.
func _hidden(man: Humanoid, stance: StringName, mood: StringName) -> int:
	man.stance = stance
	man.settle()
	var hidden := 0
	for i in 140:
		man._talk_from = Game.clock - i * 0.1
		man._talk_until = Game.clock + 1.0
		man._talk_k = 1.0
		man._shown = mood
		man._process(0.1)
		for hand: Node3D in [man._wrist_l, man._wrist_r]:
			for reach: float in [0.0, 0.09, 0.17]:
				var at: Vector3 = man._head.to_local(hand.to_global(Vector3(0.0, -reach, 0.0)))
				# (The head's joint is under the skull: mouth 0.05 up, brow 0.16.)
				if at.z < -0.05 and absf(at.x) < 0.1 and at.y > 0.03 and at.y < 0.2:
					hidden += 1
					break
	return hidden


func test_no_hand_is_held_before_the_face_that_speaks() -> void:
	var man := Humanoid.new()
	tree.root.add_child(man)
	man.setup("achilles_hut", (Data.characters["outfits"]["achilles_hut"] as Dictionary).duplicate(), 0, "")
	for stance: StringName in [&"idle", &"sit", &"kneel"]:
		for mood: StringName in Gesture.OF:
			var hidden := _hidden(man, stance, mood)
			check(hidden <= 3, "%s, %s: a hand before his face %d times of 140" % [stance, mood, hidden])
	man.queue_free()


func test_one_in_a_robe_lifts_the_elbow_no_higher_than_the_sleeve_goes() -> void:
	var woman := Humanoid.new()
	tree.root.add_child(woman)
	woman.setup("hecuba", (Data.characters["outfits"]["hecuba"] as Dictionary).duplicate(), 0, "")
	check(woman._cloth != null, "she wears draped cloth")
	woman.stance = &"pray"
	woman.settle()
	check(woman._cur.arm_r.x <= Humanoid.SLEEVE_LIFT + 0.01 and woman._cur.arm_l.x <= Humanoid.SLEEVE_LIFT + 0.01, "the elbows stay down")
	check(woman._wrist_r.global_position.y > woman._arm_r.global_position.y + 0.1, "and the hands are held up")
	woman.queue_free()


func test_a_spear_stood_on_its_butt_does_not_lean_in_before_his_face() -> void:
	var man := Humanoid.new()
	tree.root.add_child(man)
	man.setup("menelaus", (Data.characters["outfits"]["menelaus"] as Dictionary).duplicate(), 0, "spear")
	for stance: StringName in [&"idle", &"guard", &"sentry"]:
		man.stance = stance
		man.at_ease = true
		for mood: StringName in [&"angry", &"stern", &"pleading"]:
			var nearest := INF
			for i in 120:
				man._talk_from = Game.clock - i * 0.1
				man._talk_until = Game.clock + 1.0
				man._talk_k = 1.0
				man._shown = mood
				man._process(0.1)
				if i < 20:
					continue
				var shaft := man.shaft()
				var head := man.head_position()
				# Where it passes his face, to his own right.
				var k := (head.y - shaft[1].y) / (shaft[0].y - shaft[1].y)
				nearest = minf(nearest, shaft[1].lerp(shaft[0], k).x - head.x)
			check(nearest > 0.1, "%s, %s: the spear passes %.2f m to the right of his face" % [stance, mood, nearest])
	man.queue_free()
