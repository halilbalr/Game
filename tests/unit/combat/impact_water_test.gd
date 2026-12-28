extends TestCase
## Water thrown up by what falls into it (src/combat/impact.gd).


func test_a_crag_throws_up_sheets_of_water_not_balls() -> void:
	# Arrange
	var sea := Node3D.new()
	tree.root.add_child(sea)
	# Act
	var column := Impact.plume(sea, Vector3(3.0, -2.0, 4.0), 2.0)
	await frames(2)
	# Assert
	var bursts: Array[Node] = sea.find_children("*", "GPUParticles3D", true, false)
	eq(bursts.size(), 3, "a crown, a column and drops")
	for b: GPUParticles3D in bursts:
		check(b.draw_pass_1 is QuadMesh and (b.draw_pass_1.surface_get_material(0) as BaseMaterial3D).albedo_texture != null, "drawn water")
		check(b.one_shot, "thrown up once")
	near(column.global_position.x, 3.0, 0.001, "over where it fell")
	near(column.global_position.y, Water.surface_at(Vector3(3.0, -2.0, 4.0)), 0.001, "from the top of the water")
	check(sea.find_children("*", "MeshInstance3D", true, false).size() == 3, "rings of foam run out")
	sea.queue_free()


func test_a_greater_crag_throws_it_higher() -> void:
	var sea := Node3D.new()
	tree.root.add_child(sea)
	var low := (Impact.plume(sea, Vector3.ZERO, 1.0).process_material as ParticleProcessMaterial).initial_velocity_max
	var high := (Impact.plume(sea, Vector3.ZERO, 2.0).process_material as ParticleProcessMaterial).initial_velocity_max
	check(high > low * 1.2, "%.1f against %.1f m/s" % [high, low])
	sea.queue_free()


func test_no_water_where_there_is_no_scene() -> void:
	check(Impact.plume(null, Vector3.ZERO) == null, "nothing to throw it up in")


func test_the_dust_of_the_road_hangs_as_one_plume_behind_what_is_dragged() -> void:
	# Arrange
	var car := Node3D.new()
	tree.root.add_child(car)
	# Act
	var dust := Impact.road_dust(car)
	# Assert
	var pm := dust.process_material as ParticleProcessMaterial
	check(not dust.one_shot and dust.emitting, "it rises for as long as he drives")
	check(not dust.local_coords, "and stays where it rose")
	# At a chariot's 7.5 m/s one puff is born before the last one is behind.
	var apart := 7.5 * dust.lifetime / dust.amount
	var wide := (dust.draw_pass_1 as QuadMesh).size.x * pm.scale_min
	check(apart < wide, "puff beside puff: %.2f m apart, %.2f m wide" % [apart, wide])
	car.queue_free()


func test_nothing_of_the_warming_up_is_left_in_front_of_the_eye() -> void:
	# Arrange
	var place := Node3D.new()
	tree.root.add_child(place)
	var eye := Camera3D.new()
	place.add_child(eye)
	# Act: every effect is drawn once under the loading screen.
	Impact.warm_up(place, eye)
	Blood.warm_up(place, eye)
	check(place.find_children("*", "GPUParticles3D", true, false).size() > 5, "they are all there")
	for i in 4:
		await tree.process_frame
	# Assert
	eq(place.get_child_count(), 1, "and gone when the picture comes up: only the eye is left")
	place.queue_free()
