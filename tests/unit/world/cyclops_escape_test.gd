extends TestCase
## The Cyclops' two new rules: the stick turns the stake in the eye, and a
## hand groping in from one side catches only a rider who stays on its side.

const Cyclops := preload("res://src/missions/mission_cyclops.gd")


func test_twist_side_reads_the_stick_past_the_dead_zone() -> void:
	# Arrange / Act / Assert
	check(Cyclops.twist_side(-1.0) == -1, "full left reads as a turn left")
	check(Cyclops.twist_side(1.0) == 1, "full right reads as a turn right")
	check(Cyclops.twist_side(0.2) == 0, "a small push is not a turn")
	check(Cyclops.twist_side(-0.2) == 0, "a small push left is not a turn")


func test_grope_catches_a_rider_in_the_middle_from_either_side() -> void:
	# Arrange: the rider hangs at the centre of his lane.
	# Act / Assert
	check(Cyclops.grope_hits(0.0, -1), "a hand from the left catches him in the middle")
	check(Cyclops.grope_hits(0.0, 1), "a hand from the right catches him in the middle")


func test_grope_misses_a_rider_slid_to_the_far_side_of_the_hand() -> void:
	# Arrange: the hand comes from the left; he has slid right.
	# Act / Assert
	check(not Cyclops.grope_hits(1.0, -1), "a rider on the right is clear of a hand from the left")
	check(not Cyclops.grope_hits(-1.0, 1), "a rider on the left is clear of a hand from the right")


func test_grope_catches_a_rider_who_has_only_just_begun_to_slide() -> void:
	# Arrange: the hand from the left, and he is still on its own side.
	# Act / Assert
	check(Cyclops.grope_hits(-0.3, -1), "a small slide to the near side is still caught")


func test_the_groping_hands_come_from_both_sides_before_and_after_his_speech() -> void:
	# Arrange / Act
	var before := Cyclops.RAM_GROPES.filter(func(g: Array) -> bool: return float(g[0]) > 0.0)
	var after := Cyclops.RAM_GROPES.filter(func(g: Array) -> bool: return float(g[0]) < 0.0)
	# Assert: the ram halts at 0, his knees.
	for part: Array in [before, after]:
		check(part.any(func(g: Array) -> bool: return int(g[1]) == -1), "one hand from the left")
		check(part.any(func(g: Array) -> bool: return int(g[1]) == 1), "and one from the right")
	for i in range(1, Cyclops.RAM_GROPES.size()):
		var apart := float(Cyclops.RAM_GROPES[i - 1][0]) - float(Cyclops.RAM_GROPES[i][0])
		check(apart > 0.65 * Cyclops.RAM_SWEEP, "the ram has time to walk between two sweeps (%.2f m)" % apart)


func test_a_man_hangs_between_the_belly_and_the_ground() -> void:
	# Arrange: the great ram, and a man under it as the mission hangs him.
	var ram := Sheep.new()
	ram.raise(Sheep.Kind.RAM)
	tree.root.add_child(ram)
	ram.scale = Vector3.ONE * 1.3
	ram.live(0.05)
	var man := Humanoid.new()
	tree.root.add_child(man)
	man.setup("oarsman", Data.characters["outfits"]["oarsman"], 0, "")
	man.stance = &"cling"
	man.position = Vector3(0.0, 0.0, Cyclops.HUNG)
	man.rotation.y = PI
	man.reach_l = ram.flank(1.0, 0.0, 0.64)
	man.reach_r = ram.flank(-1.0, 0.0, 0.64)
	# Act
	await frames(40)
	# Assert
	var head := man.head_position()
	check(head.y > 0.25 and head.y < 0.75, "his head is off the ground and under the ram (%.2f m)" % head.y)
	check(head.z < 0.1, "at its breast and not its tail (%.2f m)" % head.z)
	var hands := man.grip_points()
	var wool: Array[Vector3] = [man.reach_l, man.reach_r]
	for i in 2:
		check(hands[i].distance_to(wool[i]) < 0.12, "hand %d is in the wool (%.2f m from it)" % [i, hands[i].distance_to(wool[i])])
	man.free()
	ram.free()
