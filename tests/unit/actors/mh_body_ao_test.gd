extends TestCase
## The bodies' ambient occlusion, baked by Blender (tools/blender/bake_ao.py
## into assets/bodies/ao.bin): every vertex of every body has it, it was
## baked from the bodies the game ships, the mouth and the eye sockets are
## darker than the open face, and the meshes carry it to the shader.


func _tags() -> PackedByteArray:
	var t: Dictionary = MHBody.manifest()["topology"]
	return FileAccess.get_file_as_bytes(MHBody.DIR + str(t["file"])).slice(
		int(t["arrays"]["head_tag"][0]), int(t["arrays"]["head_tag"][0]) + int(t["arrays"]["head_tag"][1]))


func _mean(values: PackedFloat32Array, tags: PackedByteArray, tag: int) -> float:
	var sum := 0.0
	var n := 0
	for i in values.size():
		if tags[i] == tag:
			sum += values[i]
			n += 1
	return sum / maxf(n, 1.0)


func test_every_vertex_of_every_body_has_its_occlusion() -> void:
	# Arrange
	var t: Dictionary = MHBody.manifest()["topology"]
	var bodies: Dictionary = MHBody.manifest()["bodies"]
	# Act / Assert
	for body: String in bodies:
		var skin := MHBody.occlusion(body, "body_ao", int(t["body_vertices"]))
		var head := MHBody.occlusion(body, "head_ao", int(t["head_vertices"]))
		eq(skin.size(), int(t["body_vertices"]), "%s: one value a vertex of the skin" % body)
		eq(head.size(), int(t["head_vertices"]), "%s: one value a vertex of the head" % body)
		var lo := 1.0
		var hi := 0.0
		for v in head:
			lo = minf(lo, v)
			hi = maxf(hi, v)
		check(lo >= 0.0 and hi <= 1.0 and hi > lo, "%s: from open to shut in (%.2f to %.2f)" % [body, lo, hi])


func test_the_bake_was_made_from_the_bodies_the_game_ships() -> void:
	# Arrange
	var ao := MHBody.ao_manifest()
	var bodies: Dictionary = MHBody.manifest()["bodies"]
	check(not ao.is_empty(), "the bake is shipped")
	# Act / Assert: rebake (tools/blender/bake_ao.py) after rebaking the bodies.
	for body: String in bodies:
		var file: String = MHBody.DIR + str(bodies[body]["file"])
		eq(str(ao.get("bodies", {}).get(body, {}).get("source_md5", "")), FileAccess.get_md5(file),
			"%s: baked from this body file" % body)


func test_the_mouth_and_eyes_are_darker_than_the_open_face() -> void:
	# Arrange
	var tags := _tags()
	# Act
	var head := MHBody.occlusion("man_a", "head_ao", tags.size())
	# Assert
	var skin := _mean(head, tags, MHBody.TAG_SKIN)
	check(_mean(head, tags, MHBody.TAG_TEETH) > 0.8, "the teeth are in the dark of the mouth")
	check(_mean(head, tags, MHBody.TAG_TONGUE) > 0.8, "and the tongue")
	check(_mean(head, tags, MHBody.TAG_EYE) > skin, "the eyes sit in their sockets, under the lids")
	check(skin < 0.5, "most of the face is open to the sky (%.2f)" % skin)
	near(_mean(head, tags, MHBody.TAG_LASH), 0.0, 0.0001, "the lashes are not baked")


func test_a_bake_that_no_longer_fits_the_mesh_is_not_used() -> void:
	# Arrange
	var n := int(MHBody.manifest()["topology"]["head_vertices"])
	# Act
	var occ := MHBody.occlusion("man_a", "head_ao", n + 1)
	# Assert
	check(occ.is_empty(), "a mesh of another size gets none")


func test_the_meshes_carry_it_to_the_shader() -> void:
	# Arrange
	var t: Dictionary = MHBody.manifest()["topology"]
	var want_head := MHBody.occlusion("man_a", "head_ao", int(t["head_vertices"]))
	var want_skin := MHBody.occlusion("man_a", "body_ao", int(t["body_vertices"]))
	# Act
	var head_col: PackedColorArray = MHBody.head_mesh("man_a").surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var skin_col: PackedColorArray = MHBody.skin_mesh("man_a").surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var mat := MHBody.material("man_a", Color(0.7, 0.5, 0.4), Color(0.1, 0.08, 0.05))
	# Assert
	eq(head_col.size(), want_head.size(), "the head: in the colour, a value a vertex")
	eq(skin_col.size(), want_skin.size(), "the skin too")
	var worst := 0.0
	for i in range(0, want_head.size(), 97):
		worst = maxf(worst, absf(head_col[i].r - want_head[i]))
	for i in range(0, want_skin.size(), 97):
		worst = maxf(worst, absf(skin_col[i].r - want_skin[i]))
	near(worst, 0.0, 0.004, "in its red, as baked")
	near(float(mat.get_shader_parameter("ao_strength")), float(Data.tune("bodies.ao_strength", 0.85)), 0.0001,
		"its strength from tuning.json")
