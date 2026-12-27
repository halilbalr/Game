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
