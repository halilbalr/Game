extends TestCase
## Boulders (Boulder), the grass and flowers of a walked shore (Island.turf)
## and the yard before the Cyclops' cave (Cave.yard).


func test_every_boulder_is_shut_all_round_and_fits_its_cube() -> void:
	for i in Boulder.SHAPES:
		# Act
		var arrays := Boulder.mesh(i).surface_get_arrays(0)
		var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normal: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var box := AABB(at[0], Vector3.ZERO)
		var inward := 0
		for k in at.size():
			box = box.expand(at[k])
			if normal[k].dot(at[k]) <= 0.0:
				inward += 1
		# Assert
		near(box.size.x, 1.0, 0.01, "%d is a metre wide" % i)
		near(box.size.y, 1.0, 0.01, "%d is a metre tall" % i)
		eq(inward, 0, "%d: no face looks into the stone" % i)
		# Volume by the divergence of its faces: positive for a shut skin wound
		# as the engine winds its faces.
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var volume := 0.0
		for k in range(0, index.size(), 3):
			volume -= at[index[k]].dot(at[index[k + 1]].cross(at[index[k + 2]])) / 6.0
		check(volume > 0.35 and volume < 0.95, "%d has a stone's body (%.2f of its cube)" % [i, volume])


func test_a_worn_way_has_no_grass_on_it() -> void:
	# Arrange
	var isle := Island.new(Vector2.ZERO, Vector2(80.0, 80.0), 8.0, 4)
	isle.walked = true
	isle.flats.append([Vector2(0.0, 0.0), 16.0, 6.0])
	isle.track.assign([Vector2(-14.0, 0.0), Vector2(14.0, 0.0)])
	isle.bare.append([Vector2(0.0, 9.0), 4.0])
	var land := Node3D.new()
	tree.root.add_child(land)
	# Act
	isle.turf(land, 1.0)
	# Assert
	var tufts := 0
	for c in land.get_children():
		if not String(c.name).begins_with("Turf_"):
			continue
		for xf: Transform3D in c.get_meta(&"stands"):
			tufts += 1
			check(isle.off_track(xf.origin.x, xf.origin.z) > Island.TRACK_WIDTH * 0.5, "none on the way: %s" % xf.origin)
			check(Vector2(xf.origin.x, xf.origin.z).distance_to(Vector2(0.0, 9.0)) >= 4.0, "none on ground kept bare: %s" % xf.origin)
	check(tufts > 200, "but thick beside it (%d)" % tufts)
	near(isle.off_track(3.0, 2.5), 2.5, 0.001)
	land.free()


## Level ground with a yard dug into the hill behind it, the cave and its face.
func _mountain(land: Node3D) -> Island:
	var isle := Island.new(Vector2.ZERO, Vector2(120.0, 120.0), 34.0, 4)
	isle.walked = true
	isle.flats.append([Vector2(0.0, Cave.FACE_Z - 0.9), 18.5, 14.0, Vector2(0.0, 1.0)])
	isle.build(land)
	var cave := Cave.new()
	land.add_child(cave)
	cave.position.y = 14.0
	cave.build(isle.material)
	cave.set_door(false, 0.0)
	Cave.face(land, isle, Vector2.ZERO, 14.0)
	Cave.yard(land, isle, Vector2.ZERO, 14.0)
	return isle


func test_the_cave_goes_into_the_mountain_and_a_man_walks_into_it() -> void:
	# Arrange
	var land := Node3D.new()
	tree.root.add_child(land)
	_mountain(land)
	await frames(3)
	var space := land.get_world_3d().direct_space_state
	var met := func(from: Vector3, to: Vector3) -> Dictionary:
		return space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to))
	# Assert: the hill lies over it.
	for at: Vector2 in [Vector2(0.0, 0.0), Vector2(6.0, 4.0), Vector2(-7.0, 8.0), Vector2(0.0, 9.0), Vector2(0.0, -9.0)]:
		var roof: Dictionary = met.call(Vector3(at.x, 90.0, at.y), Vector3(at.x, 14.5, at.y))
		check(not roof.is_empty() and (roof["position"] as Vector3).y > 14.0 + Cave.DOOR_H, "rock over (%.0f, %.0f)" % [at.x, at.y])
	# From the yard to the hearth nothing stands in the way, as high as a giant.
	for x: float in [-2.8, -1.4, 0.0, 1.4, 2.8]:
		for y: float in [15.0, 17.0, 19.5]:
			var hit: Dictionary = met.call(Vector3(x, y, 24.0), Vector3(x, y, 9.6))
			check(hit.is_empty(), "the way in is open at %.1f, %.1f (met %s)" % [x, y, hit.get("position", "")])
	# And the ground runs on under his feet, with no gap and no step.
	for x: float in [-3.0, 0.0, 3.0]:
		var z := 10.0
		while z < 24.0:
			var under: Dictionary = met.call(Vector3(x, 15.5, z), Vector3(x, 12.0, z))
			check(not under.is_empty() and absf((under["position"] as Vector3).y - 14.0) < 0.15, "floor at (%.1f, %.1f): %s" % [x, z, under.get("position", "none")])
			z += 0.35
	# Beside the mouth there is rock.
	for x: float in [-8.0, -14.0, 14.0]:
		check(not (met.call(Vector3(x, 20.0, 26.0), Vector3(x, 20.0, 10.0)) as Dictionary).is_empty(), "the face at %.0f" % x)
	land.free()


func test_the_yard_is_open_before_the_cave_and_shut_beside_it() -> void:
	# Arrange
	var land := Node3D.new()
	tree.root.add_child(land)
	_mountain(land)
	await frames(3)
	# Assert: a man walks straight in; a step to either side he meets stone.
	var space := land.get_world_3d().direct_space_state
	var clear := func(a: float) -> bool:
		var way := Vector3(sin(a), 0.0, cos(a))
		var eye := Vector3(0.0, 15.2, Cave.FACE_Z)
		return space.intersect_ray(PhysicsRayQueryParameters3D.create(eye + way * (Cave.YARD_R + 1.2), eye + way * (Cave.YARD_R - 4.0))).is_empty()
	check(clear.call(0.0) and clear.call(0.12) and clear.call(-0.12), "open toward the shore")
	for a: float in [0.45, 0.7, 1.0, 1.3, -0.45, -0.7, -1.0, -1.3]:
		check(not clear.call(a), "walled at %.2f" % a)
	land.free()


## The stone is moved and turned at once; it goes where it is sent.
func test_the_door_stone_rolls_aside_and_back() -> void:
	var cave := Cave.new()
	tree.root.add_child(cave)
	cave.build(Mats.get_mat(&"figure"))
	cave.set_door(true, 0.0)
	await frames(3)
	var shut := cave.stone.position
	cave.set_door(false, 0.3)
	for i in 60:
		await frames(1)
		if cave.stone.position.x > shut.x + Cave.DOOR_W:
			break
	check(cave.stone.position.x > shut.x + Cave.DOOR_W, "it is out of the doorway: %s" % cave.stone.position)
	cave.queue_free()
	await frames(1)


## Rock laid through the world, as the mountains' is, swims over a stone that
## is moved: the door stone and the crags he throws carry their own.
func test_a_stone_that_is_moved_takes_its_rock_with_it() -> void:
	var cave := Cave.new()
	tree.root.add_child(cave)
	cave.build(Mats.get_mat(&"figure"))
	var cyclops: Node3D = (load("res://src/missions/mission_cyclops.gd") as GDScript).new()
	var crag: MeshInstance3D = cyclops.call("_crag", Vector3(3.0, 0.0, 4.0))
	var drawn: Array = cave.stone.find_children("*", "MeshInstance3D", true, false)
	check(not drawn.is_empty(), "the door stone is there to be seen")
	for mi: MeshInstance3D in drawn + [crag]:
		var mat := (mi.material_override if mi.material_override != null else mi.mesh.surface_get_material(0)) as ShaderMaterial
		check(mat != null and mat.shader.resource_path.ends_with("loose_rock.gdshader"), "%s is drawn in its own frame" % mi.name)
	cyclops.free()
	cave.queue_free()
	await frames(1)
