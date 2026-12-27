extends TestCase
## The skins' pictures (see tools/makehuman/bake_skins.py): one for each kind
## of person, and every part of the skin finds its own place on them.


func test_everyone_has_a_skin() -> void:
	for body: String in MHBody.manifest()["bodies"]:
		# Act
		var skin := MHBody.skin_of(body)
		var mat := MHBody.material(body, Color(0.7, 0.5, 0.4), Color(0.1, 0.08, 0.05))
		# Assert
		check(skin != "", "%s has one" % body)
		check(ResourceLoader.exists("res://assets/bodies/skins/%s.webp" % skin), "%s: %s is there" % [body, skin])
		eq(mat.shader, Mats.shader("skin.gdshader"), "%s is drawn with it" % body)


func test_no_skin_is_torn_across_the_picture() -> void:
	# (Islands of the picture that shared a box were mixed up, and red lines
	# from a mouth ran down men's arms: triangles stretched over half of it.)
	for mesh: ArrayMesh in [MHBody.head_mesh("man_a"), MHBody.skin_mesh("man_a"), MHBody.skin_mesh("woman_a")]:
		# Arrange
		var arrays := mesh.surface_get_arrays(0)
		var pos: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		# Act
		var worst := 0.0
		var seen := 0
		for i in range(0, index.size(), 3):
			if maxf(uv[index[i]].x, maxf(uv[index[i + 1]].x, uv[index[i + 2]].x)) > 1.0:
				continue
			for k in 3:
				var a := index[i + k]
				var b := index[i + (k + 1) % 3]
				var long := pos[a].distance_to(pos[b])
				if long > 0.004:
					worst = maxf(worst, uv[a].distance_to(uv[b]) / long)
					seen += 1
		# Assert: a head 25 cm high fills most of the picture's height.
		check(seen > 1000, "%d edges looked at" % seen)
		check(worst < 9.0, "no edge crosses the picture (%.1f of it a metre)" % worst)
