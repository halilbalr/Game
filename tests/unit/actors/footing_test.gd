extends TestCase
## What a wall takes from a man's pace (see [Footing]).


func test_only_the_pace_into_the_wall_is_taken() -> void:
	# Arrange: a wall to the south, he goes south-west.
	var walls: Array[Vector3] = [Vector3(0, 0, -1)]
	# Act and assert
	check(Footing.along(Vector3(-3, -1, 3), walls).is_equal_approx(Vector3(-3, -1, 0)), "along it, and falling as before")
	check(Footing.along(Vector3(-3, 0, -3), walls).is_equal_approx(Vector3(-3, 0, -3)), "away from it all of it is kept")


func test_at_a_seam_he_goes_along_the_wall_that_turns_in() -> void:
	# Arrange: two flats that meet at 10 degrees, turning in on his way west.
	var second := Vector3(0, 0, -1).rotated(Vector3.UP, deg_to_rad(-10.0))
	var walls: Array[Vector3] = [Vector3(0, 0, -1), second]
	# Act
	var on := Footing.along(Vector3(-3, 0, 3), walls)
	# Assert
	check(on.length() > 2.0, "he keeps most of his pace: %s" % on)
	check(on.dot(walls[0]) > -0.01 and on.dot(walls[1]) > -0.01, "into neither of them")


func test_a_corner_stops_him() -> void:
	var walls: Array[Vector3] = [Vector3(0, 0, -1), Vector3(1, 0, 0.6).normalized()]
	eq(Footing.along(Vector3(-3, -2, 3), walls), Vector3(0, -2, 0))
