extends TestCase
## One who sits on a chair sits on it: his hips on the seat and both feet on
## the floor, whatever his size (Humanoid's stances &"seated" and &"grieve").


func test_hips_are_on_the_seat_and_feet_on_the_floor() -> void:
	for spec: Array in [["achilles_hut", 1.07], ["priam", 0.98], ["odysseus", 1.0], ["hecuba", 0.95]]:
		# Arrange
		var man := Humanoid.new()
		tree.root.add_child(man)
		man.scale = Vector3.ONE * float(spec[1])
		man.setup(spec[0], (Data.characters["outfits"][spec[0]] as Dictionary).duplicate(), 0, "")
		for top: float in [0.43, 0.5]:
			for stance: StringName in [&"seated", &"grieve"]:
				# Act
				man.seat_top = top
				man.stance = stance
				man.settle()
				for i in 90:
					man._process(1.0 / 30.0)
				# Assert
				var who := "%s, %s on a seat of %.2f m" % [spec[0], stance, top]
				var hip := man._thigh_l.global_position.y - man.global_position.y
				check(hip > top + 0.04 and hip < top + 0.16, "%s: his hip is %.2f m up" % [who, hip])
				var ankle := MHBody.joint(man.look["body"], "ankle_l") - MHBody.joint(man.look["body"], "shin_l")
				for shin: Node3D in [man._shin_l, man._shin_r]:
					var foot := (shin.global_transform * ankle).y - man.global_position.y
					check(foot > 0.03 and foot < 0.18, "%s: his ankle is %.2f m up" % [who, foot])
		man.queue_free()
