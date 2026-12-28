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


## A way laid well over the ground he walks on, as the walking mesh lies on a
## slope: he passes its points by all the same, one after another.
func test_a_way_that_lies_above_the_ground_is_followed() -> void:
	var way := PackedVector3Array([Vector3(0, 0.95, 0), Vector3(0, 0.95, 0.4), Vector3(0, 0.95, 6), Vector3(5, 0.95, 6)])
	var at := 0
	var pos := Vector3.ZERO
	for i in 400:
		at = Footing.next_on(way, at, pos, 0.8)
		pos += (Vector3(way[at].x, 0, way[at].z) - pos).normalized() * 0.05
	check(at == 3, "he comes to the last of it (point %d)" % at)
	check(pos.distance_to(Vector3(5, 0, 6)) < 0.1, "and stands there (%s)" % pos)


func test_a_point_run_past_is_not_gone_back_to() -> void:
	var way := PackedVector3Array([Vector3(0, 0, 0), Vector3(0, 0, 3), Vector3(0, 0, 9)])
	check(Footing.next_on(way, 0, Vector3(0.9, 0, 4.0), 0.8) == 2, "he has gone by both")
	check(Footing.next_on(way, 0, Vector3(0.9, 0, -4.0), 0.8) == 0, "but not one he has still to come to")


## Round the end of a wall: before he has come to the corner he is level with
## what lies behind it, but has not passed it.
func test_a_corner_is_not_passed_before_he_comes_to_it() -> void:
	# Arrange
	var way := PackedVector3Array([Vector3(0.0, 0.0, -1.4), Vector3(2.5, 0.0, -1.4), Vector3(2.5, 0.0, -0.1), Vector3(0.4, 0.0, 0.4)])
	# Act / Assert
	eq(Footing.next_on(way, 1, Vector3(0.9, 0.0, -1.25), 0.8), 1, "a wall's length off it, he still makes for it")
	eq(Footing.next_on(way, 1, Vector3(1.9, 0.0, -1.4), 0.8), 2, "near it he turns")
	eq(Footing.next_on(way, 1, Vector3(3.6, 0.0, -0.6), 0.8), 2, "and carried wide of it, he does not go back")


## A plank up to a ship's deck, come to from beside it: he goes round to its
## foot before he goes up, or he walks against its side for ever. (The way as
## it was found by the ships at Troy, a point of it given twice.)
func test_a_plank_is_gone_up_from_its_foot() -> void:
	# Arrange
	var way := PackedVector3Array([Vector3(-10.3, 1.2, 106.8), Vector3(-12.8, 1.2, 106.8), Vector3(-13.2, 1.2, 106.0), Vector3(-13.2, 1.2, 106.0),
		Vector3(-8.7, 3.1, 105.3), Vector3(-7.2, 3.7, 105.0), Vector3(-6.8, 3.7, 105.0)])
	var beside := 106.3
	var foot := -12.3
	for pace: float in [1.0, 3.0, 4.6]:
		var pos := Vector3(-10.3, 0.9, 106.5)
		var at := 0
		# Act
		for i in 900:
			at = Footing.next_on(way, at, pos, maxf(0.8, pace * 0.14))
			var step := (way[at] - pos) * Vector3(1, 0, 1)
			var to := pos + step.limit_length(pace / 60.0)
			if pos.z >= beside and to.z < beside and to.x > foot:
				to.z = pos.z
			pos = to
		# Assert
		check(pos.distance_to(Vector3(-6.8, 0.9, 105.0)) < 0.3, "at %.1f m/s he comes up on to the deck (%s, for point %d)" % [pace, pos, at])
