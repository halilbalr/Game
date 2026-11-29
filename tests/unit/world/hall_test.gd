extends TestCase
## The hall of Odysseus on Ithaca and the twelve axes set up in it.

const EYE := Vector3(-3.6, 1.62, 8.6)


func test_the_rings_of_the_twelve_axes_lie_on_one_line_from_the_archers_eye() -> void:
	# Arrange / Act
	var rings := Hall.ring_centres(EYE)
	# Assert
	eq(rings.size(), 12, "twelve axes")
	var along := (rings[11] - EYE).normalized()
	for i in rings.size():
		var off := (rings[i] - EYE).normalized().angle_to(along)
		check(off < 0.001, "ring %d on the line (%.4f rad off)" % [i + 1, off])
	check(rings[0].z > rings[11].z, "nearest first, away down the hall")
	check(absf(rings[0].distance_to(rings[1]) - rings[10].distance_to(rings[11])) < 0.01, "evenly spaced")


func test_an_arrow_aimed_down_the_line_passes_and_one_aimed_off_it_does_not() -> void:
	# Arrange
	var rings := Hall.ring_centres(EYE)
	var along := (rings[11] - EYE).normalized()
	var aside := along.cross(Vector3.UP).normalized()
	# Act / Assert
	check(Hall.through_rings(EYE, along, rings, 2.5), "true down the line")
	check(Hall.through_rings(EYE, along.rotated(Vector3.UP, deg_to_rad(2.0)), rings, 2.5), "two degrees off still passes")
	check(not Hall.through_rings(EYE, along.rotated(Vector3.UP, deg_to_rad(4.0)), rings, 2.5), "four degrees off does not")
	check(not Hall.through_rings(EYE, (along + Vector3(0, 0.12, 0)).normalized(), rings, 2.5), "over the top does not")
	check(not Hall.through_rings(EYE + aside, along, rings, 2.5), "standing a metre off the line, no aim passes")


func test_the_hall_is_built_with_its_places_and_nothing_stands_in_the_line_of_the_axes() -> void:
	# Arrange
	var hall := Hall.new()
	tree.root.add_child(hall)
	# Act
	hall.build()
	await frames(3)
	# Assert
	for key: String in ["stool", "eye", "rings", "threshold", "hearth", "side_door", "penelope", "stair_top", "seats", "braziers", "krater"]:
		check(hall.markers.has(key), "marker '%s'" % key)
	eq((hall.markers["seats"] as Array).size(), 14, "seats for fourteen suitors")
	var eye: Vector3 = hall.markers["eye"]
	var rings: Array = hall.markers["rings"]
	var q := PhysicsRayQueryParameters3D.create(eye, (rings[11] as Vector3) + ((rings[11] as Vector3) - eye).normalized() * 0.3, 1)
	var hit := hall.get_world_3d().direct_space_state.intersect_ray(q)
	check(hit.is_empty(), "the line from the stool to the last axe is clear (hit %s)" % str(hit.get("position", "")))
	var down := PhysicsRayQueryParameters3D.create(Vector3(0, 3, 6), Vector3(0, -1, 6), 1)
	check(not hall.get_world_3d().direct_space_state.intersect_ray(down).is_empty(), "a floor to stand on")
	hall.free()
