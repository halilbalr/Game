extends TestCase
## Hair and beards made of locks (see HairGroom): they lie on the head that
## wears them, a beard goes with the jaw and with the man's own chin, and hair
## goes with a head that is struck off.


func _man(id: String, variant: int = 0) -> Humanoid:
	var h := Humanoid.new()
	tree.root.add_child(h)
	h.setup(id, Data.characters["outfits"][id], variant, "")
	return h


func test_every_style_a_look_can_ask_for_is_there() -> void:
	# Arrange
	var styles: Dictionary = HairGroom.manifest()["styles"]
	var bald := 0
	for id: String in Data.characters["outfits"]:
		for variant in 6:
			var look := Humanoid.resolve_look(id, Data.characters["outfits"][id], variant)
			look["body"] = MHBody.pick(look)
			for style: String in [HairGroom.style_of(look), HairGroom.beard_of(look)]:
				if style == "":
					bald += 1
				else:
					check(styles.has(style), "%s: %s is baked" % [id, style])
	check(bald > 0, "a helmet hides short hair, a woman has no beard")


func test_locks_lie_on_the_head_and_not_in_it() -> void:
	for pair: Array in [["curls", "man_a"], ["long", "man_c"], ["knot", "woman_a"], ["beard_full", "man_b"], ["beard_old", "old_man"]]:
		# Arrange
		var head := MHBody.head_mesh(pair[1])
		var tags := MHBody._topo("head_tag", 1)
		var skin := head.surface_get_arrays(0)
		var pos: PackedVector3Array = skin[Mesh.ARRAY_VERTEX]
		var nrm: PackedVector3Array = skin[Mesh.ARRAY_NORMAL]
		var mesh := HairGroom.mesh(pair[0], pair[1])
		check(mesh != null, "%s is made" % pair[0])
		var locks: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var off := Vector3.ZERO if pair[0] not in HairGroom.FALLING else MHBody.joint(pair[1], "head")
		# Act: how deep in the skin the points of the locks lie.
		var deep := 0
		var asked := 0
		for i in range(0, locks.size(), 41):
			var p := locks[i] - off
			var best := -1
			for k in range(0, pos.size(), 3):
				if int(tags[k]) == MHBody.TAG_SKIN and (best < 0 or pos[k].distance_squared_to(p) < pos[best].distance_squared_to(p)):
					best = k
			if pos[best].distance_to(p) > 0.03:
				continue
			asked += 1
			if (p - pos[best]).dot(nrm[best]) < -0.006:
				deep += 1
		# Assert
		check(asked > 40, "%s on %s: %d points near the skin" % [pair[0], pair[1], asked])
		check(deep < asked * 0.06, "%s on %s: %d of %d lie more than 6 mm inside it" % [pair[0], pair[1], deep, asked])


func test_a_beard_goes_with_the_jaw() -> void:
	# Arrange
	var mesh := HairGroom.mesh("beard_full", "man_b")
	# Assert
	eq(mesh.get_blend_shape_count(), MHBody.BEARD_MOVES.size(), "it has the moves of the jaw and the lips")
	var arrays := mesh.surface_get_blend_shape_arrays(0)
	var pos: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var opened: PackedVector3Array = arrays[MHBody.BEARD_MOVES.find("jaw")][Mesh.ARRAY_VERTEX]
	# (A blend shape may be stored as a place or as a way moved.)
	var far := 0.0
	for i in range(0, pos.size(), 7):
		var d := opened[i] if opened[i].length() < 0.03 else opened[i] - pos[i]
		far = maxf(far, d.length())
	check(far > 0.006, "the chin's hair drops with the chin (%.1f mm)" % (far * 1000.0))


func test_a_beard_lies_on_the_mans_own_chin() -> void:
	# Arrange
	var traits := {"chin_long": 1.0}
	# Act
	var plain: PackedVector3Array = HairGroom.mesh("beard_short", "man_a").surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var long: PackedVector3Array = HairGroom.mesh("beard_short", "man_a", traits).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	# Assert
	var most := 0.0
	for i in plain.size():
		most = maxf(most, plain[i].distance_to(long[i]))
	check(most > 0.001, "a long chin carries it %.1f mm" % (most * 1000.0))


func test_long_hair_goes_with_a_head_that_is_struck_off() -> void:
	# Arrange
	var ground := Node3D.new()
	tree.root.add_child(ground)
	var stand := Node3D.new()
	ground.add_child(stand)
	var h := Humanoid.new()
	stand.add_child(h)
	h.setup("odysseus", Data.characters["outfits"]["odysseus"], 0, "")
	h.remove_helmet()
	check(h._locks != null and h._locks.skin != null, "his hair falls on his shoulders, and goes with them")
	var was := h._locks.global_transform * Vector3(MHBody.joint(h._mh, "head"))
	# Act
	h.sever(&"head", Vector3(0.0, 0.0, 2.0))
	# Assert
	check(h._locks.skin == null, "it is drawn from the skeleton no more")
	check(h._head.is_ancestor_of(h._locks), "it is on the head")
	near(((h._locks.global_transform * Vector3(MHBody.joint(h._mh, "head"))) - was).length(), 0.0, 0.03, "where it was")
	ground.free()


func test_the_hair_of_the_dead_is_smoke_too() -> void:
	# Arrange
	var made := Shade.cloth(HairGroom.material(Color(0.2, 0.1, 0.05))) as ShaderMaterial
	# Assert
	check(made.shader.code.contains("shade_alpha("), "it has the look of the dead")
	check(made.shader.code.contains("v_own"), "and is hair still")
	for stop: String in ["alpha_to_coverage", "ALPHA_SCISSOR", "ALPHA_ANTIALIASING"]:
		check(not made.shader.code.contains(stop), "%s would make him solid" % stop)


func test_a_bald_man_keeps_only_the_wreath_and_an_old_one_all_of_it() -> void:
	# Arrange: how many points of the locks lie over the crown of each.
	var over := {}
	for style: String in ["old", "bald"]:
		var arrays := HairGroom.mesh(style, "old_man").surface_get_arrays(0)
		var locks: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var off := MHBody.joint("old_man", "head") if style in HairGroom.FALLING else Vector3.ZERO
		var many := 0
		for p in locks:
			var q := p - off
			if q.y > 0.185 and q.z < 0.02:
				many += 1
		over[style] = many
	# Assert
	check(over["old"] > 1000, "combed back over the crown: %d points" % over["old"])
	eq(over["bald"], 0, "nothing but skin there")
	near(HairGroom.bare_crown(Vector3(0.0, 0.21, 0.0)), 1.0, 0.001, "and it is painted so")
	near(HairGroom.bare_crown(Vector3(0.07, 0.10, 0.03)), 0.0, 0.001, "above the ear it still grows")


func test_no_hair_grows_inside_the_mouth() -> void:
	for style: String in ["curls", "long", "nape", "old", "bald", "loose", "knot"]:
		var info: Dictionary = HairGroom.manifest()["styles"][style]
		var body: String = info["bodies"][0]
		var m: Array = MHBody.info(body)["head"]["mouth"]
		var inside := AABB(Vector3(-0.028, float(m[1]) - 0.03, float(m[2]) + 0.015), Vector3(0.056, 0.05, 0.085))
		var n := 0
		for p in HairGroom._array(style, "pos", 4).to_vector3_array():
			if inside.has_point(p):
				n += 1
		eq(n, 0, "%s: points of hair in the mouth" % style)
