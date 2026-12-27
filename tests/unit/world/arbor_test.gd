extends TestCase
## Trees and bushes (src/world/arbor.gd).


func before_each() -> void:
	Arbor.reset()


func after_each() -> void:
	Arbor.reset()


func _leaves(mesh: ArrayMesh) -> Array:
	return mesh.surface_get_arrays(mesh.get_surface_count() - 1)


func test_every_kind_grows_with_bark_below_and_its_leaves_last() -> void:
	for kind: String in Arbor.KINDS:
		# Act
		var mesh := Arbor.tree(kind, 5)
		# Assert
		eq(mesh.get_surface_count(), 2, kind)
		eq(mesh.surface_get_material(0), Arbor.bark_material(), "%s: bark" % kind)
		eq(mesh.surface_get_material(1), Arbor.leaf_material(), "%s: leaves" % kind)
		var box := mesh.get_aabb()
		check(box.position.y < -0.2, "%s: its foot goes into the ground" % kind)
		check(box.size.y > 2.0 and box.size.y < 14.0, "%s: %.1f m high" % [kind, box.size.y])
		for v: Vector3 in _leaves(mesh)[Mesh.ARRAY_VERTEX]:
			if v.y < -0.35 or not v.is_finite():
				check(false, "%s: a leaf in the earth at %s" % [kind, v])
				break


func test_the_same_seed_grows_the_same_tree_and_another_another() -> void:
	# Act
	var one: PackedVector3Array = _leaves(Arbor.tree("olive", 3))[Mesh.ARRAY_VERTEX]
	var other: PackedVector3Array = _leaves(Arbor.tree("olive", 4))[Mesh.ARRAY_VERTEX]
	Arbor.reset()
	var again: PackedVector3Array = _leaves(Arbor.tree("olive", 3))[Mesh.ARRAY_VERTEX]
	# Assert
	eq(one, again)
	check(one != other, "no two alike")


func test_every_leaf_hangs_on_wood() -> void:
	# Arrange: the oak before the gate, the largest there is.
	var mesh := Arbor.tree("oak", 9)
	var wood: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var leaves := _leaves(mesh)
	var v: PackedVector3Array = leaves[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = leaves[Mesh.ARRAY_INDEX]
	var worst := 0.0
	# Act: the foot of every fortieth sprig drawn in full, and the bark nearest it.
	for i in range(0, index.size(), 40 * 12):
		var foot := (v[index[i]] + v[index[i + 2]]) * 0.5
		var near := INF
		for w in wood:
			near = minf(near, w.distance_squared_to(foot))
		worst = maxf(worst, sqrt(near))
	# Assert
	check(worst < 0.5, "no sprig floats in the air (%.2f m from a bough)" % worst)


func test_far_off_it_is_drawn_with_less() -> void:
	for mesh: ArrayMesh in [Arbor.tree("oak", 1), Arbor.tree("pine", 1), Arbor.bush("lentisk", 1)]:
		# Act: the sizes of the coarser drawings the renderer is given.
		var last := mesh.get_surface_count() - 1
		var data := RenderingServer.mesh_get_surface(mesh.get_rid(), last)
		var lods: Array = data.get("lods", [])
		# Assert
		eq(lods.size(), Arbor.COARSER.size())
		var before: int = data["index_count"]
		for l: Dictionary in lods:
			var count: int = (l["index_data"] as PackedByteArray).size() / (4 if int(data["vertex_count"]) > 65535 else 2)
			check(count < before * 0.75, "%d after %d" % [count, before])
			before = count


func test_a_phone_draws_fewer_leaves() -> void:
	# Arrange
	var full: int = (_leaves(Arbor.tree("oak", 2))[Mesh.ARRAY_INDEX] as PackedInt32Array).size()
	var was := Game.lite
	# Act
	Game.lite = true
	var phone: int = (_leaves(Arbor.tree("oak", 2))[Mesh.ARRAY_INDEX] as PackedInt32Array).size()
	Game.lite = was
	# Assert
	check(phone * 3 < full, "%d of %d" % [phone, full])


func test_the_picture_of_the_leaves_has_every_tile() -> void:
	# Arrange: as the shader reads it (alpha: is there a leaf; red: how light).
	var picture := (load(Arbor.LEAVES) as Texture2D).get_image()
	picture.decompress()
	var side := picture.get_width() / 4
	for tile in 8:
		var there := 0
		var asked := 0
		for y in range(2, side, 6):
			for x in range(2, side, 6):
				asked += 1
				if picture.get_pixel((tile % 4) * side + x, (tile / 4) * side + y).a > 0.5:
					there += 1
		# Act
		var share := float(there) / asked
		# Assert
		check(share > 0.1 and share < 0.55, "tile %d is leaves and gaps (%.2f)" % [tile, share])


func test_bushes_stand_on_the_ground_a_metre_across() -> void:
	for kind: String in Arbor.BUSHES:
		var box := Arbor.bush(kind, 4).get_aabb()
		check(box.position.y > -0.35 and box.position.y < 0.1, "%s: from %.2f" % [kind, box.position.y])
		check(box.size.x > 0.7 and box.size.x < 1.7, "%s: %.2f m wide" % [kind, box.size.x])
