extends TestCase
## Whose face it is: every named man and woman has his own, the same in
## whatever he wears, and the crowd has a handful to share (see the "traits"
## and "faces" of characters.json, baked by tools/makehuman/bake_bodies.py).


func _outfits() -> Dictionary:
	return Data.characters["outfits"]


func test_every_trait_asked_for_was_baked() -> void:
	# Arrange
	var known := MHBody.trait_names()
	var asked := []
	for id: String in _outfits():
		asked.append_array((_outfits()[id].get("traits", {}) as Dictionary).keys())
	for kind: String in Data.characters["faces"]:
		for face: Dictionary in Data.characters["faces"][kind]:
			asked.append_array(face.keys())
	# Assert
	check(known.size() > 20, "there are %d traits" % known.size())
	check(asked.size() > 100, "%d are asked for" % asked.size())
	for name: String in asked:
		check(name in known, "%s is a trait" % name)


func test_a_trait_moves_the_face_and_not_what_joins_it_to_the_rest() -> void:
	for body: String in ["man_a", "woman_b", "old_man"]:
		var plain := MHBody.head_points(body)
		# The seam: the points of the head that are points of the neck too.
		var up := MHBody.joint(body, "head")
		var neck := {}
		for p: Vector3 in MHBody.skin_mesh(body).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			neck[Vector3i(((p - up) * 2000.0).round())] = true
		var joined: Array[int] = []
		for i in plain.size():
			if neck.has(Vector3i((plain[i] * 2000.0).round())):
				joined.append(i)
		check(joined.size() > 20, "%s: %d points are the neck's too" % [body, joined.size()])
		for name: String in MHBody.trait_names():
			# Act
			var made := MHBody.head_points(body, {name: 1.0})
			# Assert
			var most := 0.0
			var seam := 0.0
			for i in plain.size():
				most = maxf(most, made[i].distance_to(plain[i]))
			for i in joined:
				seam = maxf(seam, made[i].distance_to(plain[i]))
			check(most > 0.0006 and most < 0.03, "%s on %s moves the face %.1f mm" % [name, body, most * 1000.0])
			near(seam, 0.0, 0.0001, "%s on %s leaves the seam with the neck alone" % [name, body])


func test_nobody_has_another_mans_face() -> void:
	# Arrange: people, not outfits: a man may appear in several.
	var same := {"odysseus_bare": "odysseus", "odysseus_beggar": "", "paris_armed": "paris", "hector_last": "hector", "hector_dead": "hector",
		"achilles_hut": "achilles", "achilles_shade": "achilles", "ajax_ships": "ajax", "odysseus_raft": "odysseus",
		"eumaeus_home": "eumaeus", "philoetius_home": "philoetius", "telemachus_home": "telemachus"}
	var seen := {}
	for id: String in _outfits():
		var outfit: Dictionary = _outfits()[id]
		if not outfit.has("traits"):
			continue
		var face := "%s:%s" % [outfit.get("body", ""), MHBody.face_key(outfit["traits"])]
		var who := str(same.get(id, id))
		if who == "":
			continue
		# Assert
		if same.has(id):
			eq(face, "%s:%s" % [_outfits()[who].get("body", ""), MHBody.face_key(_outfits()[who]["traits"])], "%s has the face of %s" % [id, who])
		else:
			check(not seen.has(face), "%s has a face of his own, not that of %s" % [id, seen.get(face, "")])
			seen[face] = id
	check(seen.size() >= 18, "%d people have faces of their own" % seen.size())


func test_the_crowd_draws_from_a_pool() -> void:
	# Arrange
	var outfit: Dictionary = _outfits()["achaean"]
	# Act
	var faces := {}
	for variant in 24:
		faces[MHBody.face_key(Humanoid.traits_of(outfit, variant))] = true
	# Assert
	eq(faces.size(), int(Data.tune("bodies.faces", 0)), "as many as tuning.json says")
	eq(Humanoid.traits_of(outfit, 7), Humanoid.traits_of(outfit, 7), "and the same man always has the same")
