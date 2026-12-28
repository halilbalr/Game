extends TestCase
## Fire that takes hold of a thing (src/world/fire.gd).


func test_a_tree_on_fire_burns_in_its_crown_and_its_leaves_go_black() -> void:
	# Arrange
	var tall := MeshInstance3D.new()
	tall.mesh = Props.tree_mesh("oak", 40)
	tree.root.add_child(tall)
	tall.global_position = Vector3(20.0, 1.0, 5.0)
	var fire := Fire.new(0.95, true)
	tree.root.add_child(fire)
	# Act
	fire.take_tree(tall, 0.0, 0.1)
	var box := tall.mesh.get_aabb()
	# Assert
	check(fire.global_position.y > tall.global_position.y + box.size.y * 0.35, "it burns up in the leaves")
	var flames := fire._flames.process_material as ParticleProcessMaterial
	var gone := flames.initial_velocity_max * fire._flames.lifetime + 0.5 * flames.gravity.y * pow(fire._flames.lifetime, 2.0)
	check(gone < flames.scale_max, "no flame leaves what it burns by more than its own height (%.1f m)" % gone)
	var leaves := tall.get_surface_override_material(tall.mesh.get_surface_count() - 1) as ShaderMaterial
	check(leaves != null and leaves != Props.leaf_material(), "its leaves are its own: no other tree goes black with it")
	await frames(40)
	check(float(leaves.get_shader_parameter("scorch")) > 0.9, "and they are burnt")
	fire.queue_free()
	tall.queue_free()


func test_a_carried_flame_stays_on_its_brand_and_leans_back_as_it_is_run_with() -> void:
	# Arrange: a brand held level, in the hand of one who runs.
	var hand := Node3D.new()
	tree.root.add_child(hand)
	hand.global_position = Vector3(8.0, 1.0, 0.0)
	hand.rotation = Vector3(1.4, 0.6, 0.0)
	var fire := Fire.new(0.1)
	hand.add_child(fire)
	fire.position = Vector3(0.0, 0.0, -0.6)
	fire.carry()
	fire._process(0.1)
	var pull := fire._flames.process_material as ParticleProcessMaterial
	# Act / Assert
	check(fire._flames.local_coords, "its tongues go where it goes")
	near(fire.global_basis.y.dot(Vector3.UP), 1.0, 0.001, "it stands up, however the brand is held")
	near(pull.gravity.x, 0.0, 0.001, "and straight, while he stands")
	for i in 12:
		hand.global_position.x += 0.5
		fire._process(0.1)
	check(pull.gravity.x < -1.0, "it is laid back as he runs (%.1f)" % pull.gravity.x)
	check(pull.gravity.y > 0.8, "and still goes up")
	hand.queue_free()
