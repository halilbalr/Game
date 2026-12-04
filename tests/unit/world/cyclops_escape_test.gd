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
