extends TestCase
## The draped tunics and robes (see Garment) on every body that wears them.


func _keys() -> Array:
	return (Garment.manifest().get("garments", {}) as Dictionary).keys()


func test_every_body_has_the_clothes_its_people_wear() -> void:
	check(_keys().size() >= 9, "%d garments baked" % _keys().size())
	var outfits: Dictionary = Data.characters["outfits"]
	for id: String in outfits:
		for variant in 12:
			var look := Humanoid.resolve_look(id, outfits[id], variant)
			if look["armor"] != "none" or look["cyclops"]:
				continue
			var body := MHBody.pick(look)
			check(Garment.of(body, look) != "", "%s (%s) has nothing to wear on %s" % [id, "robe" if look["robe"] else "tunic", body])


func test_a_man_in_armour_is_not_draped() -> void:
	check(Garment.of("man_a", {"armor": "bronze", "robe": false}) == "", "bronze is worn over a tunic of its own")


func test_each_point_hangs_on_bones_that_are_there() -> void:
	for key: String in _keys():
		var body := str(Garment.info(key)["body"])
		var sk := MHBody.skeleton(body)
		var first := sk.get_bone_count()
		Garment.add_bones(sk, body)
		check(sk.get_bone_count() == first + 2 * Skirts.AROUND + Garment.SLEEVES.size(), "%s: the skirts and the sleeves have their bones" % key)
		check(Garment.skin(body).get_bind_count() == sk.get_bone_count() - Garment.SLEEVES.size(), "%s: and each is bound" % key)
		var arrays := Garment.mesh(key).surface_get_arrays(0)
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var worst := 1.0
		var most := 0
		for i in range(0, weights.size(), 4):
			worst = minf(worst, weights[i] + weights[i + 1] + weights[i + 2] + weights[i + 3])
			most = maxi(most, maxi(maxi(bones[i], bones[i + 1]), maxi(bones[i + 2], bones[i + 3])))
		check(worst > 0.97, "%s: a point held by only %.2f" % [key, worst])
		check(most < sk.get_bone_count(), "%s: a point on bone %d" % [key, most])
		sk.free()


## The bones' rest is the pose the cloth was baked in: unbent, it lies as baked.
func test_at_rest_no_bone_moves_the_cloth() -> void:
	for key: String in _keys():
		var body := str(Garment.info(key)["body"])
		var sk := MHBody.skeleton(body)
		Garment.add_bones(sk, body)
		var skin := Garment.skin(body)
		var after := sk.get_bone_count() - Garment.SLEEVES.size()
		for i in range(after - 2 * Skirts.AROUND, after):
			var moved := sk.get_bone_global_rest(i) * skin.get_bind_pose(i)
			check(moved.is_equal_approx(Transform3D.IDENTITY), "%s: %s is off by %s" % [key, sk.get_bone_name(i), moved.origin])
		sk.free()


func test_an_arm_cut_off_takes_its_sleeve() -> void:
	var key := "man_a:tunic"
	var whole := Garment.mesh(key).surface_get_arrays(0)
	var left: Array[StringName] = [&"arm_l"]
	var cut := Garment.mesh(key, left).surface_get_arrays(0)
	var gone := (whole[Mesh.ARRAY_INDEX] as PackedInt32Array).size() - (cut[Mesh.ARRAY_INDEX] as PackedInt32Array).size()
	check(gone > 900, "%d triangles of sleeve went" % (gone / 3))
	var arm := (MHBody.manifest()["bones"] as Array).find("arm_l")
	check(arm not in (cut[Mesh.ARRAY_BONES] as PackedInt32Array), "and nothing is left hanging on the arm")


func test_what_is_worn_over_it_lies_outside_it() -> void:
	var key := "old_man:robe"
	var inside := Vector3(0.05, 0.25, 0.06)
	var out := Garment.over(key, inside, 0.012)
	check(out.z > inside.z + 0.03, "a point in his back comes out behind him (%s)" % out)
	var clear := Vector3(0.0, 0.2, 0.6)
	check(Garment.over(key, clear, 0.012) == clear, "and one that is clear stays")


## Nothing of the skin that a garment hides is drawn, and what shows is.
func test_the_skin_under_it_is_left_out() -> void:
	for key: String in ["man_a:tunic", "woman_a:robe"]:
		var body := str(Garment.info(key)["body"])
		var bare: PackedInt32Array = MHBody.skin_mesh(body).surface_get_arrays(0)[Mesh.ARRAY_INDEX]
		var arrays := MHBody.skin_mesh(body, key).surface_get_arrays(0)
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		check(index.size() < bare.size(), "%s: less skin is drawn (%d of %d)" % [key, index.size() / 3, bare.size() / 3])
		var hem := MHBody.joint(body, "hips").y + float(Garment.info(key)["hem"])
		var feet := 0
		for i in index:
			feet += 1 if verts[i].y < hem else 0
		check(feet > 300, "%s: his feet are still there" % key)


func test_every_veiled_woman_has_a_veil_of_cloth() -> void:
	var outfits: Dictionary = Data.characters["outfits"]
	var found := 0
	for id: String in outfits:
		for variant in 12:
			var look := Humanoid.resolve_look(id, outfits[id], variant)
			if look["helmet"] != "veil":
				continue
			found += 1
			var body := MHBody.pick(look)
			check(Garment.veil_of(body, look) == body + ":veil", "%s has no veil for %s" % [id, body])
	check(found > 0, "somebody is veiled")
	eq(Garment.veil_of("woman_a", {"armor": "none", "robe": true, "helmet": "none"}), "", "a bareheaded one is not")


## Her veil turns with her head where it covers it, lies still on her shoulders
## when only the head moves, and nowhere goes through the robe beneath.
func test_a_veil_goes_with_the_head_and_lies_on_the_robe() -> void:
	for key: String in _keys():
		if not key.ends_with(":veil"):
			continue
		# Arrange
		var body := str(Garment.info(key)["body"])
		var arrays := Garment.mesh(key).surface_get_arrays(0)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var head := (MHBody.manifest()["bones"] as Array).find("head")
		var neck := MHBody.joint(body, "head").y
		var robe := _solid(Garment.mesh(body + ":robe"))
		var middle := MHBody.joint(body, "spine").z
		# Act
		var loose := 1.0
		var held := 0.0
		var through := 0
		var over := 0
		for i in verts.size():
			var w := 0.0
			for k in 4:
				if bones[i * 4 + k] == head:
					w += weights[i * 4 + k]
			if verts[i].y > neck + 0.1:
				loose = minf(loose, w)
			elif verts[i].y < neck - 0.16:
				held = maxf(held, w)
			if verts[i].y < neck - 0.1:
				# Seen from her middle, the robe is within the veil, never without.
				var way := Vector3(verts[i].x, 0.0, verts[i].z - middle).normalized()
				var beyond := robe.intersect_ray(verts[i], way)
				if not beyond.is_empty() and (beyond["position"] as Vector3).distance_to(verts[i]) < 0.03:
					through += 1
				over += 1 if not robe.intersect_ray(verts[i], -way).is_empty() else 0
		# Assert
		check(loose > 0.95, "%s: over the brow it follows her head (%.2f)" % [key, loose])
		check(held < 0.05, "%s: on her back it does not (%.2f)" % [key, held])
		check(through < verts.size() / 50, "%s: %d of %d points are under the robe" % [key, through, verts.size()])
		check(over > verts.size() / 2, "%s: only %d of %d points are over the robe" % [key, over, verts.size()])


func test_a_veil_laid_aside_is_gone() -> void:
	# Arrange
	var her := Humanoid.new()
	her.setup("hecuba", (Data.characters["outfits"]["hecuba"] as Dictionary).duplicate(), 0, "")
	check(her._veil != null and her._veil.mesh != null, "she wears it")
	# Act
	her.remove_helmet()
	# Assert
	check(her._veil == null, "and then does not")
	her.free()


## Through the neck of a tunic one sees his skin, not the inside of the cloth,
## and none of that skin comes out through it.
func test_there_is_skin_inside_the_neck_of_it() -> void:
	for key: String in ["man_a:tunic", "old_man:robe", "woman_a:robe"]:
		# Arrange
		var body := str(Garment.info(key)["body"])
		var spine := MHBody.joint(body, "spine")
		var ring: Array = MHBody.info(body)["fit"]["trunk"][-1]
		var top := Vector3(0.0, spine.y + float(ring[0]) + 0.03, spine.z + float(ring[5]))
		var skin := _solid(MHBody.skin_mesh(body, key))
		var cloth := _solid(Garment.mesh(key))
		# Act: look straight down round the neck, from just above the collar.
		var bare := 0
		var through := 0
		var worst := 0.0
		for a in 24:
			for r: float in [0.075, 0.09, 0.105, 0.12, 0.14]:
				var from := top + Vector3(sin(TAU * a / 24.0) * r, 0.05, cos(TAU * a / 24.0) * r)
				var on := cloth.intersect_ray(from, Vector3.DOWN)
				var under := skin.intersect_ray(from, Vector3.DOWN)
				var inside := on.is_empty() or (on["position"] as Vector3).y < top.y - 0.2
				if inside and absf(sin(TAU * a / 24.0)) > 0.8:
					# At the sides of the neck there is a shoulder below, always.
					through += 1
					bare += 0 if under.is_empty() or (under["position"] as Vector3).y < top.y - 0.2 else 1
				elif not on.is_empty() and not under.is_empty():
					worst = maxf(worst, (under["position"] as Vector3).y - (on["position"] as Vector3).y)
		# Assert
		eq(bare, through, "%s: skin is seen wherever the neck of it is open (%d places)" % [key, through])
		check(worst < 0.004, "%s: skin stands %.1f mm out of the cloth" % [key, worst * 1000.0])


func _solid(mesh: ArrayMesh) -> TriangleMesh:
	var arrays := mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var faces := PackedVector3Array()
	for i in arrays[Mesh.ARRAY_INDEX] as PackedInt32Array:
		faces.append(verts[i])
	var out := TriangleMesh.new()
	out.create_from_faces(faces)
	return out


func test_the_skin_no_one_sees_lies_well_inside() -> void:
	# The cloth over the collarbones goes with the arms: on Hector, laid on
	# the wagon with his crossed, it went in through the skin of his breast.
	for key: String in ["man_a:tunic", "old_man:robe"]:
		var body := str(Garment.info(key)["body"])
		var spine := MHBody.joint(body, "spine")
		var ring: Array = MHBody.info(body)["fit"]["trunk"][-1]
		var skin := _solid(MHBody.skin_mesh(body, key))
		var cloth := _solid(Garment.mesh(key))
		for x: float in [-0.085, 0.085]:
			var from := Vector3(x, spine.y + float(ring[0]) - 0.07, spine.z - 0.5)
			var on := cloth.intersect_ray(from, Vector3.BACK)
			var under := skin.intersect_ray(from, Vector3.BACK)
			check(not on.is_empty(), "%s: the breast is covered there" % key)
			if on.is_empty() or under.is_empty():
				continue
			# (None at all there is as good.)
			var depth := (under["position"] as Vector3).z - (on["position"] as Vector3).z
			check(depth > 0.025, "%s: the skin lies %.0f mm inside the cloth" % [key, depth * 1000.0])


## A raised arm draws its sleeve after it, and not the cloth at his hip, which
## only hangs near the hand.
func test_the_cloth_at_the_hip_does_not_go_with_the_hand() -> void:
	for key: String in _keys():
		if key.ends_with(":veil"):
			continue
		# Arrange
		var body := str(Garment.info(key)["body"])
		var arrays := Garment.mesh(key).surface_get_arrays(0)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var names: Array = MHBody.manifest()["bones"]
		var arms := [names.find("arm_l"), names.find("arm_r"), names.find("fore_l"), names.find("fore_r")]
		var belt := MHBody.joint(body, "spine").y + float(Garment.info(key)["belt"][0])
		var cut: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var top := 0.0
		for p in verts:
			top = maxf(top, p.y)
		# Act
		var worst := 0.0
		for i in verts.size():
			# (By its place in the pattern too: a sleeve may hang below a belt, and
			# so does what blouses over it.)
			if verts[i].y > belt or cut[i].y < top - belt:
				continue
			var w := 0.0
			for k in 4:
				w += weights[i * 4 + k] if bones[i * 4 + k] in arms else 0.0
			worst = maxf(worst, w)
		# Assert
		check(worst < 0.03, "%s: below the belt a point goes %.2f with an arm" % [key, worst])


## Every garment hangs from the shoulders, both of them: none has slipped down
## on the body it was draped on.
func test_it_hangs_from_the_shoulders() -> void:
	for key: String in _keys():
		if key.ends_with(":veil"):
			continue
		var body := str(Garment.info(key)["body"])
		var from := MHBody.joint(body, "arm_l")
		var highest := Vector2(-INF, -INF)
		for p: Vector3 in Garment.mesh(key).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if absf(p.x) > absf(from.x) * 0.7:
				if p.x < 0.0:
					highest.x = maxf(highest.x, p.y)
				else:
					highest.y = maxf(highest.y, p.y)
		check(minf(highest.x, highest.y) > from.y, "%s lies over both shoulders (%.3f and %.3f, the joints at %.3f)" % [key, highest.x, highest.y, from.y])


## A veil hangs open down her back, not drawn together into a rope.
func test_a_veil_hangs_open() -> void:
	for key: String in _keys():
		if not key.ends_with(":veil"):
			continue
		var arrays := Garment.mesh(key).surface_get_arrays(0)
		var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var edge: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
		var span := Vector2(INF, -INF)
		for i in at.size():
			if edge[i].x < 0.05:
				span = Vector2(minf(span.x, at[i].x), maxf(span.y, at[i].x))
		check(span.y - span.x > 0.2, "%s: its hem is %.2f m wide" % [key, span.y - span.x])
