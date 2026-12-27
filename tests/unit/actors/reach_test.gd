extends TestCase
## Where hands reach: a point in the world, or a thing that moves.


func _man() -> Humanoid:
	var man := Humanoid.new()
	tree.root.add_child(man)
	man.setup("achaean", Data.characters["outfits"]["achaean"], 0)
	man.stance = &"idle"
	man.reach_weight = 1.0
	return man


func _posed(man: Humanoid) -> void:
	for i in 20:
		man._process(1.0 / 30.0)


func test_a_hand_goes_to_a_point() -> void:
	var man := _man()
	var at := Vector3(0.25, 1.15, -0.4)
	man.reach_r = at
	_posed(man)
	check(man._hand_r.global_position.distance_to(at) < 0.06, "%.3f m off" % man._hand_r.global_position.distance_to(at))
	man.free()


func test_a_hand_goes_with_the_thing_it_holds() -> void:
	var man := _man()
	var thing := Node3D.new()
	tree.root.add_child(thing)
	man.reach_r = thing
	for at: Vector3 in [Vector3(0.25, 1.15, -0.4), Vector3(0.1, 1.45, -0.42)]:
		thing.global_position = at
		_posed(man)
		check(man._hand_r.global_position.distance_to(at) < 0.06, "%.3f m off at %s" % [man._hand_r.global_position.distance_to(at), at])
	# Gone, it is let go of.
	thing.free()
	_posed(man)
	check(man._hand_r.global_position.distance_to(Vector3(0.1, 1.45, -0.42)) > 0.2, "the hand comes down")
	man.free()
