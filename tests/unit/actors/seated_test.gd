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


## He leans to what he does with his hands, but sits on his seat still.
func test_he_keeps_his_seat_while_his_hands_work() -> void:
	# Arrange
	var man := Humanoid.new()
	tree.root.add_child(man)
	man.setup("odysseus_beggar", (Data.characters["outfits"]["odysseus_beggar"] as Dictionary).duplicate(), 0, "")
	man.seat_top = 0.46
	man.stance = &"seated"
	man.settle()
	for i in 30:
		man._process(1.0 / 30.0)
	var before := man._thigh_l.global_position.y
	var mouth := Node3D.new()
	tree.root.add_child(mouth)
	mouth.global_position = man.global_transform * Vector3(0.0, 0.95, -0.66)
	# Act
	man.perform(&"hush", mouth)
	man.deed_waits = true
	man.deed_t = Handwork.contact(&"hush")
	for i in 45:
		man._process(1.0 / 30.0)
	# Assert
	near(man._thigh_l.global_position.y, before, 0.03, "his hips are where they were")
	man.queue_free()
	mouth.queue_free()


## The foot he holds out to be washed is up before him, over the basin.
func test_a_foot_is_held_out_to_be_washed() -> void:
	var man := Humanoid.new()
	tree.root.add_child(man)
	man.setup("odysseus_beggar", (Data.characters["outfits"]["odysseus_beggar"] as Dictionary).duplicate(), 0, "")
	man.stance = &"seated"
	var ankle := man.handhold(&"foot")
	man.settle()
	man._process(0.1)
	var on_floor := man.to_local(ankle.global_position)
	man.foot_out = 1.0
	for i in 60:
		man._process(1.0 / 30.0)
	var out := man.to_local(ankle.global_position)
	check(out.z < on_floor.z - 0.2, "it is before him: %.2f m, on the floor %.2f" % [-out.z, -on_floor.z])
	check(out.y > 0.2 and out.y < 0.5, "over the rim of a basin (%.2f m up)" % out.y)
	man.queue_free()
