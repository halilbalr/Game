extends TestCase
## The ground of an island: what is read back from it once it is built is what
## its shape gives, and reading it is quick enough to sow grass by.


func _isle() -> Island:
	var isle := Island.new(Vector2(30.0, -20.0), Vector2(60.0, 48.0), 18.0, 5)
	isle.walked = true
	isle.cliffs = 0.4
	isle.flats.append([Vector2(36.0, 4.0), 12.0, 2.6])
	isle.flats.append([Vector2(20.0, -30.0), 9.0, 7.0, Vector2(0.0, 1.0)])
	return isle


func test_ground_read_back_is_the_ground_that_was_laid() -> void:
	# Arrange: one built, and the same one only thought of.
	var built := _isle()
	var root := Node3D.new()
	tree.root.add_child(root)
	built.build(root)
	var thought := _isle()
	var worst := 0.0
	# Act
	for i in 400:
		var p := built.center + Vector2(sin(i * 1.7) * 76.0, cos(i * 2.9) * 60.0)
		worst = maxf(worst, absf(built.drawn_height(p.x, p.y) - thought.drawn_height(p.x, p.y)))
	# Assert
	check(worst < 0.002, "the same height everywhere: %.4f m apart at the most" % worst)
	root.queue_free()


func test_an_island_is_sown_without_working_its_shape_out_again() -> void:
	# Arrange
	var isle := _isle()
	var root := Node3D.new()
	tree.root.add_child(root)
	var t0 := Time.get_ticks_usec()
	isle.build(root)
	var laid := Time.get_ticks_usec() - t0
	# Act: as many places looked at as a meadow has tufts.
	t0 = Time.get_ticks_usec()
	for i in 20000:
		isle.drawn_height(10.0 + (i % 200) * 0.2, -40.0 + (i / 200) * 0.3)
	var read := Time.get_ticks_usec() - t0
	# Assert: measured against the building itself, so on any machine.
	check(read < laid, "20 000 places read in %d ms, the island built in %d ms" % [read / 1000, laid / 1000])
	root.queue_free()


func test_the_sea_closes_over_the_place_of_a_ship_that_is_gone() -> void:
	# Arrange: room made in the water for a hull.
	var sea := Sea.new()
	tree.root.add_child(sea)
	var hull := Node3D.new()
	tree.root.add_child(hull)
	sea.hull = hull
	sea._process(0.05)
	check((sea._mat.get_shader_parameter("hull_size") as Vector2).x > 0.0, "the water is kept off her")
	# Act: she is broken up.
	sea.hull = null
	sea._process(0.05)
	# Assert: no hole is left behind.
	for m: ShaderMaterial in [sea._mat, sea._calm]:
		eq(m.get_shader_parameter("hull_size"), Vector2.ZERO, "the sea is whole again")
	hull.free()
	sea.free()


func test_a_hole_in_a_cliff_goes_into_it_and_is_walled_all_round() -> void:
	# Arrange: a sheer rock with a cave halfway up its western side.
	var isle := Island.new(Vector2(500.0, 500.0), Vector2(50.0, 60.0), 90.0, 33)
	isle.cliffs = 1.0
	isle.ridges = 1.0
	var x := 420.0
	while isle.height(x, 500.0) < 40.0:
		x += 0.5
	var mouth := Vector3(x, 40.0, 500.0)
	isle.holes.append([mouth, 6.0, 5.0])
	var holder := Node3D.new()
	tree.root.add_child(holder)
	isle.build(holder)
	for i in 3:
		await tree.physics_frame
	var space := tree.root.world_3d.direct_space_state
	var into := func(from: Vector3, to: Vector3) -> Dictionary:
		return space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to))
	# Act and assert: straight in, one sees far into the rock.
	var ahead: Dictionary = into.call(mouth + Vector3(-60.0, 0.0, 0.0), mouth + Vector3(60.0, 0.0, 0.0))
	check(not ahead.is_empty() and (ahead["position"] as Vector3).x > mouth.x + 15.0, "it goes in, not a dark patch on the face: %s" % [ahead.get("position")])
	# Within (past its brow, where the cliff leans back) there is rock on every
	# side, and nothing is open past its rim.
	var open := 0
	for i in 48:
		var a := i * TAU / 48.0
		var side := Vector3(0.0, sin(a), cos(a))
		for deep: float in [6.0, 9.0, 13.0]:
			open += int((into.call(mouth + Vector3(deep, 0.0, 0.0), mouth + Vector3(deep, 0.0, 0.0) + side * 14.0) as Dictionary).is_empty())
		# (Looked at from the sea, over the lip and onto the cliff about it.)
		for r: float in [1.0, 1.15, 1.3, 1.45]:
			var at := mouth + Vector3(0.0, sin(a) * 5.0 * r, cos(a) * 6.0 * r)
			var hit: Dictionary = into.call(at + Vector3(-40.0, 0.0, 0.0), at + Vector3(30.0, 0.0, 0.0))
			open += int(hit.is_empty() or (hit["position"] as Vector3).x > mouth.x + 16.0)
	eq(open, 0, "ways to look out through the rock")
	holder.free()
