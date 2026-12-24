extends TestCase
## The Scamander (River, after Waterways): its course down the channel, the
## water's edges against the banks, and the flow it carries.


func test_the_scamander_runs_down_toward_the_sea() -> void:
	var points: PackedVector3Array = River.scamander_course()["points"]
	check(points.size() > 100, "a course across the plain (%d points)" % points.size())
	var rises := 0
	for i in range(1, points.size()):
		if points[i].y > points[i - 1].y + 1e-5:
			rises += 1
	check(rises == 0, "never rising downstream (%d rises)" % rises)
	check(points[0].z > points[points.size() - 1].z, "from the south, upstream, to the north")


func test_the_water_stays_in_its_channel() -> void:
	# Arrange
	var course := River.scamander_course()
	var points: PackedVector3Array = course["points"]
	var half_widths: PackedFloat32Array = course["half_widths"]
	var bare := 0
	var spilt := 0
	# Act: the ground at each edge, and on the banks beyond the channel.
	for i in range(0, points.size(), 4):
		var p := points[i]
		for s: float in [-1.0, 1.0]:
			if TroyLayout.height(p.x + s * half_widths[i], p.z) < p.y - 0.05:
				bare += 1
			if TroyLayout.height(p.x + s * (TroyLayout.SCAMANDER_HALF_WIDTH + 6.0), p.z) < p.y:
				spilt += 1
	# Assert
	check(bare == 0, "each edge tucked under the bank, none hanging over open ground (%d)" % bare)
	check(spilt == 0, "the banks beyond the channel stand above the water (%d)" % spilt)


func test_flow_is_fastest_mid_stream_and_foams_at_the_banks() -> void:
	var middle := River.flow_at(0.5, 0.0, 20.0, 0.0)
	var bank := River.flow_at(0.02, 0.0, 20.0, 0.0)
	check(middle.g > bank.g, "faster in the middle (%f) than at the bank (%f)" % [middle.g, bank.g])
	check(middle.g > 0.5 and bank.g >= 0.5, "always downstream")
	near(middle.r, 0.5, 1e-6, "straight down the channel")
	check(bank.b > middle.b, "foam at the bank (%f), less mid-stream (%f)" % [bank.b, middle.b])
	var narrows := River.flow_at(0.5, 0.0, 6.0, 0.0)
	check(narrows.b > middle.b, "more foam where the channel narrows")
	var falls := River.flow_at(0.5, 0.004, 20.0, 0.0)
	check(falls.g >= middle.g, "no slower where the water falls")


func test_the_mesh_has_a_row_of_vertices_at_each_point() -> void:
	# Arrange
	var points := PackedVector3Array([Vector3(0, 1, 0), Vector3(0, 0.9, -10), Vector3(2, 0.8, -20)])
	var half_widths := PackedFloat32Array([5.0, 6.0, 5.0])
	# Act
	var mesh := River.build_mesh(points, half_widths)
	var arrays := mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	# Assert
	check(verts.size() == points.size() * (River.ACROSS + 1), "%d vertices" % verts.size())
	near(verts[0].distance_to(verts[River.ACROSS]), 10.0, 1e-3, "the first row spans both half widths")
	check(uvs[River.ACROSS + 1].y > uvs[0].y, "UV runs on downstream")
	check((arrays[Mesh.ARRAY_COLOR] as PackedColorArray).size() == verts.size(), "flow in every vertex")


func test_the_tangents_run_across_the_river_for_its_normal_map() -> void:
	# Arrange: a course on the diagonal, so no default axis lines up with it.
	var points := PackedVector3Array([Vector3(0, 1, 0), Vector3(10, 0.9, -10), Vector3(20, 0.8, -20)])
	var half_widths := PackedFloat32Array([5.0, 5.0, 5.0])
	# Act
	var arrays := River.build_mesh(points, half_widths).surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var tangents = arrays[Mesh.ARRAY_TANGENT]
	# Assert: the tangent follows u, from one bank to the other.
	var across := (verts[River.ACROSS] - verts[0]).normalized()
	var along_u := 0.0
	if tangents != null and (tangents as PackedFloat32Array).size() >= 4:
		along_u = Vector3(tangents[0], tangents[1], tangents[2]).normalized().dot(across)
	check(along_u > 0.9, "tangent along u (%.2f)" % along_u)


func test_the_flow_phase_drifts_smoothly_down_the_river() -> void:
	# Arrange: a straight course, a point every 3 m as the Scamander's.
	var points := PackedVector3Array()
	var half_widths := PackedFloat32Array()
	for i in 60:
		points.append(Vector3(0.0, 1.0, -3.0 * i))
		half_widths.append(8.0)
	# Act
	var colors: PackedColorArray = River.build_mesh(points, half_widths).surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	# Assert: neighbouring rows nearly in step (a jump shows as a seam across
	# the water), but not one phase all the way down (the pattern would pulse).
	var worst := 0.0
	var lowest := 1.0
	var highest := 0.0
	for i in points.size() - 1:
		var here := colors[i * (River.ACROSS + 1)].a
		worst = maxf(worst, absf(colors[(i + 1) * (River.ACROSS + 1)].a - here))
		lowest = minf(lowest, here)
		highest = maxf(highest, here)
	check(worst < 0.05, "no seam between rows (largest step %.3f)" % worst)
	check(highest - lowest > 0.2, "the phase varies down the river (%.2f to %.2f)" % [lowest, highest])


func test_a_wave_breaks_at_the_top_of_its_crest_and_a_little_before_it() -> void:
	# Arrange
	var course := River.scamander_course()
	var river := River.new()
	tree.root.add_child(river)
	river.build(course["points"], course["half_widths"])
	var z: float = (course["points"] as PackedVector3Array)[60].z
	# Act
	river.rise = 0.3
	river.fury = 1.0
	river.bore = Vector4(z, 1.05, 7.0, 2.4)
	var top := river.crest_at(4.0)
	# Assert
	near(top.x, 4.0, 1e-5, "where along it one asks")
	near(top.y, river.level_at(z) + 1.05, 1e-4, "on top of the wave")
	near(river.wave_at(top.z), 1.05, 0.02, "and the water a man wades in stands as high at that place")
	check(river.wave_at(z) < 1.05, "the crest itself has gone on")
	var before := (top - Vector3(4.0, top.y, z)).dot(River.downstream(z))
	check(before > 0.3 and before < 2.4, "leaning over its foot, downstream (%.2f m)" % before)
	river.free()


func test_the_spray_goes_the_way_the_wave_does() -> void:
	# Act
	var spray := Impact.crest_spray(tree.root, 12.0, Vector3.FORWARD)
	var thrown := spray.process_material as ParticleProcessMaterial
	# Assert
	check(thrown.direction.dot(Vector3.FORWARD) > 0.5 and thrown.direction.y > 0.3, "forward and up (%s)" % thrown.direction)
	near(thrown.emission_box_extents.x, 12.0, 1e-5, "all along the crest")
	near(spray.amount_ratio, 0.0, 1e-5, "none until there is a wave")
	spray.free()
