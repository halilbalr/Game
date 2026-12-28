extends TestCase
## Corslets of linen, hide and scales (see Corslet): worn over a draped tunic,
## which stays beneath them; their flaps swing with the skirts.

const WHO := {"odysseus": "leather", "paris": "linen", "deiphobus": "scale"}


func _man(id: String) -> Humanoid:
	var h := Humanoid.new()
	tree.root.add_child(h)
	h.setup(id, Data.characters["outfits"][id], 0, "")
	return h


func test_the_tunic_beneath_is_cloth_and_stays_beneath() -> void:
	for id: String in WHO:
		# Arrange
		var h := _man(id)
		eq(str(h.look["armor"]), str(WHO[id]), "%s wears it" % id)
		check(h._cloth != null, "%s has a draped tunic under it" % id)
		var key := str(h.look["draped"])
		check(key.ends_with(Corslet.WORN), "pressed by the corslet")
		var body := str(h.look["body"])
		var spine := MHBody.joint(body, "spine")
		var shape := Corslet.rings(body, Corslet.OFF)
		var cloth: PackedVector3Array = Garment.mesh(key).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		# Act: cloth that lies outside the tube where the tube covers it.
		var out := 0
		var under := 0
		for p in cloth:
			var at := p - spine
			if at.y < Corslet.FOOT + 0.03 or at.y > 0.2:
				continue
			under += 1
			if Corslet._share(shape, at) > 1.0:
				out += 1
		# Assert
		check(under > 500, "%s: %d points of the cloth lie under it" % [id, under])
		eq(out, 0, "%s: points of the cloth that come through" % id)
		h.free()


func test_the_flaps_hang_outside_the_skirts_and_on_their_bones() -> void:
	for id: String in WHO:
		# Arrange
		var h := _man(id)
		check(h._flaps != null, "%s has flaps" % id)
		var arrays := h._flaps.mesh.surface_get_arrays(0)
		var pos: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var foot := MHBody.joint(str(h.look["body"]), "spine").y + Corslet.FOOT
		# Assert
		var low := INF
		var swung := 0.0
		for i in pos.size():
			low = minf(low, pos[i].y)
			if pos[i].y < foot - Corslet.SHORT:
				for k in 4:
					if bones[i * 4 + k] >= h._skirt_bone:
						swung = maxf(swung, weights[i * 4 + k])
		near(low, foot - Corslet.LONG, 0.02, "%s: they hang a hand below its foot" % id)
		check(swung > 0.2, "%s: their ends swing with the skirts (%.2f)" % [id, swung])
		h.free()


func test_men_of_one_kind_share_it() -> void:
	# Arrange
	var a := _man("odysseus")
	var b := _man("odysseus")
	# Assert
	eq(a._flaps.mesh, b._flaps.mesh, "the flaps")
	eq(a._cloth.mesh, b._cloth.mesh, "the cloth")
	eq(a._torso.mesh, b._torso.mesh, "the corslet")
	a.free()
	b.free()


func test_plate_and_plain_cloth_are_as_they_were() -> void:
	# Arrange
	var plate := _man("menelaus")
	var plain := _man("suitor")
	# Assert
	check(plate._cloth == null and plate._flaps == null, "bronze has no draped tunic beneath")
	check(plain._cloth != null and plain._flaps == null, "a man without armour has no flaps")
	plate.free()
	plain.free()


func test_a_cloak_lies_over_the_corslet_and_its_straps() -> void:
	# Arrange: of all he has on his trunk, only the cloak falls to his knees.
	for id: String in WHO:
		var h := _man(id)
		if not h.look["cloak"] is Array:
			h.free()
			continue
		var trunk := FigureMesh.torso(h.look, {})
		var cloak := PackedVector3Array()
		var worn := PackedVector3Array()
		for i in trunk.get_surface_count():
			var at: PackedVector3Array = trunk.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			var low := 0.0
			for p in at:
				low = minf(low, p.y)
			if low < -0.3:
				for k: int in trunk.surface_get_arrays(i)[Mesh.ARRAY_INDEX]:
					cloak.append(at[k])
			else:
				worn.append_array(at)
		check(cloak.size() > 300, "%s: a cloak of %d corners" % [id, cloak.size()])
		# Act: what of the armour has the cloak on its inner side.
		var middle := Vector3(0.0, float(h.look["fit"]["neckline"]) - 0.16, 0.0)
		var through := 0
		var behind := 0
		for p in worn:
			if p.z < 0.03 or p.y < 0.1:
				continue
			behind += 1
			var inward := (middle - p).normalized()
			for k in range(0, cloak.size(), 3):
				var hit: Variant = Geometry3D.segment_intersects_triangle(p + inward * 0.001, p + inward * 0.05, cloak[k], cloak[k + 1], cloak[k + 2])
				if hit != null:
					through += 1
					break
		# Assert
		check(behind > 100, "%s: %d points of the armour behind" % [id, behind])
		eq(through, 0, "%s: points of it that come through the cloak" % id)
		h.free()
