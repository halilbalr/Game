extends TestCase
## The photoscanned stones: the Poly Haven models on disk
## (assets/polyhaven/models/, built by tools/polyhaven/models.py) and how
## Scans scatters them over the plain and the islands.

const INDEX := "res://assets/polyhaven/models.json"
## The most triangles a stone of each role may have (its finest level).
const BUDGET := {"field": 1000, "boulder": 3000, "crag": 3500}


func _index() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(INDEX))


func _xforms(n: int) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for i in n:
		out.append(Transform3D(Basis.IDENTITY, Vector3(i * 3.7, 0.0, (i % 5) * 4.1)))
	return out


func test_every_stone_is_on_disk_within_its_triangle_budget() -> void:
	var index := _index()
	check(index.size() >= 8, "the eight stones listed (%d)" % index.size())
	for name: String in index:
		var m: Dictionary = index[name]
		for f in ["mesh.glb", "albedo.jpg", "normal.jpg", "arm.jpg"]:
			check(ResourceLoader.exists("res://assets/polyhaven/models/%s/%s" % [name, f]), "%s has its %s" % [name, f])
		var role: String = m["role"]
		check(BUDGET.has(role), "%s has a known role (%s)" % [name, role])
		check(int(m["triangles"]) <= int(BUDGET.get(role, 0)), "%s is within budget (%s)" % [name, m["triangles"]])
		check(int(m["triangles"]) * 5 < int(m["scan_triangles"]), "%s is reduced to a fifth of its scan or less" % name)
		check((m["mean_albedo"] as Array).size() == 3, "%s has a mean colour" % name)
		check(str(m["url"]).begins_with("https://polyhaven.com/a/"), "%s names where it came from" % name)


func test_a_stone_lies_as_the_old_one_did_its_widest_side_across_the_ground_0_6_m() -> void:
	for name: String in _index():
		var mesh := Scans.mesh(name)
		check(mesh != null and mesh.get_surface_count() >= 1, "%s loads as a mesh" % name)
		if mesh == null:
			continue
		var box := mesh.get_aabb()
		near(maxf(box.size.x, box.size.z), 0.6, 0.02, "%s is 0.6 m across" % name)
		check(box.position.y <= -0.19 * box.size.y and box.position.y >= -0.46 * box.size.y,
			"%s is set a fifth to under half its height in the ground (%.2f)" % [name, -box.position.y / box.size.y])
		near(box.get_center().x, 0.0, 0.02, "%s is centred across" % name)


func test_no_stone_shows_an_undercut_where_it_meets_the_ground() -> void:
	# A rounded stone set in only a little shows its dark underside curving
	# in under it, and looks to float. Each is set down to where it is
	# nearly as broad as at its broadest (or as deep as it may go).
	for name: String in _index():
		var mesh := Scans.mesh(name)
		if mesh == null:
			continue
		var at := mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array
		var box := mesh.get_aabb()
		var band := box.size.y / 24.0
		var broadest := 0.0
		for k in 24:
			broadest = maxf(broadest, _slice_area(at, box.position.y + (k + 0.5) * band, band))
		var ground := _slice_area(at, 0.0, band)
		var deepest := box.position.y <= -0.44 * box.size.y
		check(ground >= 0.8 * broadest or deepest,
			"%s is broad where it meets the ground (%.0f%% of its broadest)" % [name, 100.0 * ground / maxf(broadest, 1e-9)])


func _slice_area(at: PackedVector3Array, y: float, band: float) -> float:
	var pts := PackedVector2Array()
	for v in at:
		if absf(v.y - y) <= band:
			pts.append(Vector2(v.x, v.z))
	if pts.size() < 3:
		return 0.0
	var hull := Geometry2D.convex_hull(pts)
	var area := 0.0
	for i in hull.size() - 1:
		area += hull[i].x * hull[i + 1].y - hull[i + 1].x * hull[i].y
	return absf(area) * 0.5


func test_a_face_of_rock_looks_along_plus_z() -> void:
	var crags := Scans.sets("crag")
	check(crags.size() >= 2, "two faces of rock (%d)" % crags.size())
	for name in crags:
		var arrays := Scans.mesh(name).surface_get_arrays(0)
		var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var lean := Vector3.ZERO
		for i in range(0, idx.size(), 3):
			lean += (v[idx[i + 1]] - v[idx[i]]).cross(v[idx[i + 2]] - v[idx[i]])
		lean.y = 0.0
		# Godot winds front faces clockwise: the cross product points inward.
		var facing := -lean.normalized()
		check(facing.z > 0.9, "%s faces +Z (%s)" % [name, facing])


func test_the_material_tones_the_scan_to_the_place() -> void:
	var name: String = Scans.sets("boulder")[0]
	var mat := Scans.material(name, Scans.ISLAND)
	check(mat.shader.resource_path.ends_with("scan.gdshader"), "drawn with the scan shader")
	check(mat.get_shader_parameter("scan_albedo") is Texture2D, "its colour map")
	check(mat.get_shader_parameter("scan_normal") is Texture2D, "its normal map")
	check(mat.get_shader_parameter("scan_arm") is Texture2D, "its occlusion and roughness map")
	var mean: Array = _index()[name]["mean_albedo"]
	near((mat.get_shader_parameter("scan_mean") as Vector3).y, float(mean[1]), 1e-4, "divided by its own mean")
	var tone: Color = mat.get_shader_parameter("tone")
	check(tone.is_equal_approx(Scans.ISLAND["tone"]), "toned to the islands' rock")
	check(Scans.material(name, Scans.ISLAND) == mat, "one material per stone and place")
	check(Scans.material(name, Scans.PLAIN) != mat, "another for the plain")


func test_scatter_lays_every_stone_once_shared_among_the_scans_of_its_role() -> void:
	var parent := Node3D.new()
	var xfs := _xforms(60)
	check(Scans.scatter(parent, "field", xfs, "Stones", 160.0, false, 0.0, Scans.PLAIN), "scattered")
	var total := 0
	var meshes := {}
	for c in parent.get_children():
		var mmi := c as MultiMeshInstance3D
		check(mmi != null, "%s is a multimesh" % c.name)
		total += mmi.multimesh.instance_count
		meshes[mmi.multimesh.mesh] = true
		var mat := mmi.material_override as ShaderMaterial
		check(mat != null and mat.shader.resource_path.ends_with("scan.gdshader"), "%s is drawn as a scan" % c.name)
		near(mmi.visibility_range_end, 160.0, 1e-3, "%s is drawn as far as asked" % c.name)
	check(total == xfs.size(), "every stone laid once (%d of %d)" % [total, xfs.size()])
	check(meshes.size() == Scans.sets("field").size(), "all %d field stones used (%d)" % [Scans.sets("field").size(), meshes.size()])
	parent.free()


func test_no_scans_of_a_role_leaves_the_caller_its_own_stone() -> void:
	var parent := Node3D.new()
	check(not Scans.scatter(parent, "no_such_role", _xforms(5), "Stones", 160.0, false, 0.0, Scans.PLAIN), "nothing to scatter")
	check(parent.get_child_count() == 0, "nothing added")
	parent.free()


func test_a_crag_is_turned_to_face_downhill() -> void:
	for d: Vector2 in [Vector2(1, 0), Vector2(0, -1), Vector2(-0.6, 0.8)]:
		var b := Island.crag_basis(d, 2.0, 0.0)
		var front := (b * Vector3(0, 0, 1)).normalized()
		near(front.x, d.normalized().x, 1e-3, "faces downhill along x for %s" % d)
		near(front.z, d.normalized().y, 1e-3, "faces downhill along z for %s" % d)
		near((b * Vector3.RIGHT).length(), 2.0 * Island.CRAG_SCALE, 1e-3, "scaled up as a face of rock is")


func test_a_boulder_settles_into_the_slope_without_floating() -> void:
	# Flat ground: upright, at its own scale, bedded a little.
	var flat := Island.bed(3.0, 10.0, -4.0, Vector2.ZERO, 0.0, 2.0, 1.0)
	near((flat.basis * Vector3.UP).normalized().y, 1.0, 1e-4, "upright on flat ground")
	near((flat.basis * Vector3.UP).length(), 2.0, 1e-4, "at its own height")
	near(flat.origin.y, 10.0 - Island.BED_SINK * 2.0, 1e-4, "bedded just below the ground")
	# A slope rising along +x and -z: the stone leans back into it.
	for grad: Vector2 in [Vector2(0.9, 0.0), Vector2(0.0, -0.6), Vector2(0.5, 0.5)]:
		var xf := Island.bed(0.0, 5.0, 0.0, grad, 1.3, 1.5, 0.8)
		var up := (xf.basis * Vector3.UP).normalized()
		var ground := Vector3(-grad.x, 1.0, -grad.y).normalized()
		check(Vector2(up.x, up.z).dot(Vector2(ground.x, ground.z)) > 0.0, "leans toward the slope's normal for %s" % grad)
		near(up.angle_to(Vector3.UP), atan(grad.length() * Island.BED_TILT), 1e-3, "most of the way for %s" % grad)
		near((xf.basis * Vector3.UP).length(), 1.5 * 0.8, 1e-4, "keeps its height for %s" % grad)
		# Its downhill edge, a footprint's half-width (0.3 of its scale) from
		# the middle of its base, sits no higher than the ground there.
		var down := -grad.normalized()
		var across := Vector3(down.x, 0.0, down.y)
		across = (across - up * across.dot(up)).normalized()
		var edge := xf * Vector3(0.0, -0.04, 0.0) + across * 0.3 * 1.5
		var under := 5.0 + grad.dot(Vector2(edge.x, edge.z))
		check(edge.y <= under + 0.02, "no gap under its downhill edge for %s (%.2f over %.2f)" % [grad, edge.y, under])


func test_stones_are_set_on_the_ground_as_it_is_drawn() -> void:
	# Between the drawn grid's corners the ground is flat triangles, not the
	# rolling height: a stone set on the height can float a hand above them.
	var isle := Island.new(Vector2.ZERO, Vector2(250.0, 195.0), 58.0, 11)
	isle.ridges = 0.7
	var step := isle._grid_step()
	var o := isle.center - isle._grid_half()
	var off := 0.0
	for k in 12:
		var i := 40 + k * 7
		var j := 30 + k * 5
		var x0 := o.x + i * step
		var z0 := o.y + j * step
		near(isle.drawn_height(x0, z0), isle.height(x0, z0), 1e-3, "on the corner (%d, %d)" % [i, j])
		var a := isle.height(x0, z0)
		var b := isle.height(x0 + step, z0)
		var c := isle.height(x0 + step, z0 + step)
		var d := isle.height(x0, z0 + step)
		var x := x0 + 0.7 * step
		var z := z0 + 0.2 * step
		near(isle.drawn_height(x, z), a + (b - a) * 0.7 + (c - b) * 0.2, 1e-3, "in the triangle a-c-b of (%d, %d)" % [i, j])
		near(isle.drawn_height(x0 + 0.2 * step, z0 + 0.7 * step), a + (c - d) * 0.2 + (d - a) * 0.7, 1e-3,
			"in the triangle a-d-c of (%d, %d)" % [i, j])
		off = maxf(off, absf(isle.drawn_height(x, z) - isle.height(x, z)))
	check(off > 0.01, "the drawn ground differs from the height somewhere (%.2f m)" % off)


func test_a_share_of_the_maquis_on_stony_slopes_is_bare_rock() -> void:
	var rocky := 0
	var n := 2000
	for i in n:
		if Island.rocky(i * 7.31 - 900.0, i * 3.17 - 300.0):
			rocky += 1
	near(float(rocky) / n, Island.ROCKY_SHARE, 0.04, "about the share asked for (%d of %d)" % [rocky, n])
	check(Island.rocky(12.0, 34.0) == Island.rocky(12.0, 34.0), "the same place always the same")


func test_a_stony_island_is_dressed_with_boulders_on_its_slopes() -> void:
	# A ridged island like the Cyclopes': most of its slopes are stony.
	var isle := Island.new(Vector2.ZERO, Vector2(250.0, 195.0), 58.0, 11)
	isle.ridges = 0.7
	isle.cliffs = 0.3
	isle.hills.append([Vector2(-40.0, -70.0), 150.0, 85.0])
	var root := Node3D.new()
	isle.dress(root)
	var boulders := 0
	var maquis := 0
	for c in root.get_children():
		var mmi := c as MultiMeshInstance3D
		if mmi == null:
			continue
		if str(mmi.name).begins_with("Boulders"):
			boulders += mmi.multimesh.instance_count
		elif str(mmi.name).begins_with("Maquis"):
			maquis += mmi.multimesh.instance_count
	check(boulders >= 40, "boulders among the maquis (%d)" % boulders)
	check(maquis > boulders, "but more maquis than rock (%d to %d)" % [maquis, boulders])
	root.free()
