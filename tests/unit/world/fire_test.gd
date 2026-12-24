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
