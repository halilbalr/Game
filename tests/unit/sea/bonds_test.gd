extends TestCase
## The rope that binds Odysseus to the mast (Odyssey 12.178-179) is a rope
## drawn round him and it: outside both, close to him, and on both sides.


func test_the_rope_goes_round_the_man_and_the_mast() -> void:
	for i in Ship.GIRTH.size():
		var by: Array = Ship.GIRTH[i]
		var mesh := Ship.bond_mesh(i)
		var before := false
		var behind := false
		var loose := 0.0
		for v: Vector3 in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var off := Vector2(v.x, v.z) - Vector2(0.0, -1.36)
			var oval := Vector2(off.x / float(by[1]), off.y / float(by[2])).length()
			check(oval > 0.9, "bond %d is not in his body (%.2f)" % [i, oval])
			check(Vector2(v.x, v.z - Ship.MAST_AT).length() > Ship.MAST_THICK * 0.97, "nor in the mast")
			if v.z < -1.36:
				before = true
				loose = maxf(loose, oval)
			if v.z > Ship.MAST_AT + Ship.MAST_THICK * 0.8:
				behind = true
		check(before and behind, "bond %d goes before him and behind the mast" % i)
		check(loose < 1.45, "and is drawn tight (%.2f)" % loose)
