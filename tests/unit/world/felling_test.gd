extends TestCase
## A tree under the axe: the wedge in its trunk and the stump that is left.

const HEIGHT := 1.1


func _tree(kind: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Arbor.tree(kind, 80)
	tree.root.add_child(mi)
	return mi


func test_the_wedge_goes_deeper_into_the_trunk_at_every_stroke() -> void:
	for kind: String in ["poplar", "pine"]:
		# Arrange
		var stands := _tree(kind)
		var cut := Felling.new(stands, HEIGHT)
		var last := INF
		var middle: Vector3 = cut.get("_middle")
		# Act / Assert
		for n in 4:
			cut.bite(Vector3(0.4, 0.0, 1.0), (n + 1) / 4.0)
			check(cut.deep < last, "%s, stroke %d: deeper (%.3f)" % [kind, n + 1, cut.deep])
			last = cut.deep
			var ends := cut.reach()
			check(ends.y > 0.12 and ends.y < 0.6, "%s: the bark is %.2f m from the middle" % [kind, ends.y])
			check(cut.deep > ends.x, "wood is left behind the wedge")
			# The bare wood lies within the trunk, never out before its bark.
			for face: MeshInstance3D in [cut.get("_upper"), cut.get("_lower")]:
				var v: PackedVector3Array = face.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
				var most := 0.0
				for p in v:
					most = maxf(most, Vector2(p.x - middle.x, p.z - middle.z).length())
				check(most < maxf(ends.y, -ends.x) * 1.35, "%s: bare wood %.2f m out, bark at %.2f" % [kind, most, ends.y])
		check(last < 0.0, "in the end past the middle of it")
		stands.queue_free()
	await frames(1)


func test_every_face_of_the_cut_is_seen_from_its_open_side() -> void:
	# Arrange
	var stands := _tree("poplar")
	var cut := Felling.new(stands, HEIGHT)
	cut.bite(Vector3(0.0, 0.0, 1.0), 1.0)
	var stump := cut.part()
	# Act / Assert: corners go round with the clock where the normal points to.
	for face: MeshInstance3D in [cut.get("_upper"), cut.get("_lower")]:
		var a := face.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var index: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var wrong := 0
		for i in range(0, index.size(), 3):
			var c := (v[index[i + 1]] - v[index[i]]).cross(v[index[i + 2]] - v[index[i]])
			if c.length() > 1e-7 and c.dot(n[index[i]]) > 0.0:
				wrong += 1
		eq(wrong, 0, "faces turned away")
	stump.free()
	stands.queue_free()
	await frames(1)


func test_the_stump_is_the_foot_of_the_same_tree() -> void:
	# Arrange
	var stands := _tree("pine")
	var cut := Felling.new(stands, HEIGHT)
	cut.bite(Vector3(0.0, 0.0, 1.0), 1.0)
	# Act
	var stump := cut.part()
	# Assert: only what is below the cut, and far fewer triangles than the tree.
	var bark: ShaderMaterial = stump.mesh.surface_get_material(0)
	eq(bark.get_shader_parameter(&"cut_part"), -1.0, "the stump is drawn below the cut")
	var all := 0
	for i in stands.mesh.get_surface_count():
		all += (stands.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX] as PackedInt32Array).size()
	var kept: int = (stump.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size()
	check(kept > 100 and kept < all / 4, "%d corners of %d" % [kept, all])
	# He falls over the far edge of what still holds him.
	check(cut.hinge().z < 0.0, "it goes over away from the axe")
	near(cut.hinge().y, HEIGHT, 0.001, "at the height of the cut")
	stump.free()
	stands.queue_free()
	await frames(1)
