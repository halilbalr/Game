extends TestCase
## What men drop and throw: a shield that falls comes to lie, and a spear
## stuck in the ground does not stand across the film's picture.


func test_a_dropped_shield_topples_and_lies() -> void:
	# Arrange: a man with a round shield on a floor.
	var root := Node3D.new()
	tree.root.add_child(root)
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(80, 1, 80)
	shape.shape = box
	shape.position.y = -0.5
	ground.add_child(shape)
	root.add_child(ground)
	var upright := 0
	var dropped := 0
	for i in 12:
		var holder := Node3D.new()
		root.add_child(holder)
		holder.position = Vector3(i * 3.0 - 16.5, 0.0, 0.0)
		var man := Humanoid.new()
		holder.add_child(man)
		man.setup("hector", (Data.characters["outfits"]["hector"] as Dictionary).duplicate(), i, "spear")
	await frames(3)
	# Act
	seed(7)
	for holder in root.get_children():
		if holder.get_child(0) is Humanoid:
			(holder.get_child(0) as Humanoid).drop_shield(Vector3(1.0, 0.0, 0.3))
	for i in 60 * 5:
		await tree.physics_frame
	# Assert: its face, or its back, is to the sky.
	for body in root.find_children("*", "RigidBody3D", true, false):
		dropped += 1
		if absf((body as RigidBody3D).global_basis.z.normalized().y) < 0.7:
			upright += 1
	eq(dropped, 12, "twelve shields were dropped")
	eq(upright, 0, "none of them stands on its edge")
	root.queue_free()
	await frames(1)


func test_a_spear_stuck_beside_the_lens_is_left_out_of_the_picture() -> void:
	# Arrange: one spear close before the lens, and one by the man it films.
	var root := Node3D.new()
	tree.root.add_child(root)
	var cinema := Cinema.new()
	root.add_child(cinema)
	var eye := Camera3D.new()
	root.add_child(eye)
	eye.make_current()
	var spears: Array[Node3D] = []
	for z: float in [-0.7, -4.0]:
		var spear := SpearProjectile.new()
		root.add_child(spear)
		spear.set_physics_process(false)
		spear.global_position = Vector3(0.2, 1.0, z)
		spear.rotation.x = 1.2
		spears.append(spear)
	# Act
	cinema.shot(Vector3(0, 1.2, 0), Vector3(0, 1.2, -4), Vector3(0, 1.2, -0.2), Vector3(0, 1.2, -4), 2.0)
	await frames(2)
	# Assert
	check(not spears[0].visible, "the one before the lens is left out")
	check(spears[1].visible, "the one by the man stays")
	cinema.cut()
	await frames(2)
	check(spears[0].visible, "and when the film is over it stands there again")
	root.queue_free()
	await frames(1)


func test_so_is_one_of_many_drawn_at_once() -> void:
	# Arrange: the broken spears of the plain are drawn as one batch.
	var root := Node3D.new()
	tree.root.add_child(root)
	var cinema := Cinema.new()
	root.add_child(cinema)
	var eye := Camera3D.new()
	root.add_child(eye)
	eye.make_current()
	var stand: Array[Transform3D] = [Transform3D(Basis.IDENTITY, Vector3(0.2, 0.0, -0.7)), Transform3D(Basis.IDENTITY, Vector3(0.2, 0.0, -4.0))]
	var batch := Clutter._scatter(root, Clutter.spent_arms_mesh(), stand, "Spent", 70.0, false, 0.0)[0]
	batch.add_to_group(&"shaft_batches")
	eq(cinema.left_out_of(batch), [], "both stand there")
	# Act
	cinema.shot(Vector3(0, 1.2, 0), Vector3(0, 1.2, -4), Vector3(0, 1.2, -0.2), Vector3(0, 1.2, -4), 2.0)
	await frames(2)
	# Assert
	eq(cinema.left_out_of(batch), [0], "the one before the lens is left out, and only that")
	cinema.cut()
	await frames(2)
	eq(cinema.left_out_of(batch), [], "and afterwards it stands there again")
	root.queue_free()
	await frames(1)
