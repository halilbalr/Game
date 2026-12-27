extends TestCase
## A diadem or a fillet goes round the outside of the hair, on every head
## (FigureMesh's hair band, MHBody.bound).


func test_no_hair_comes_through_a_band() -> void:
	for who: String in ["priam", "achilles_hut", "paris", "antinous"]:
		# Arrange
		var man := Humanoid.new()
		tree.root.add_child(man)
		man.setup(who, (Data.characters["outfits"][who] as Dictionary).duplicate(), 0, "")
		var body: String = man.look["body"]
		var style := HairGroom.style_of(man.look)
		var pos: PackedVector3Array = HairGroom.mesh(style, body).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		# (Hair that falls lies in the skeleton's space.)
		var from := MHBody.joint(body, "head") if style in HairGroom.FALLING else Vector3.ZERO
		# Act
		var y := 0.187 if man.look["helmet"] == "diadem" else 0.202
		var reach := MHBody.bound(body, y)
		# Assert
		var through := 0
		var near := 0
		for q in pos:
			var p := MHBody.to_sculpt(body, q - from)
			if absf(p.y - y) > 0.004:
				continue
			near += 1
			var a := fposmod(atan2(p.x, -p.z), TAU) / TAU * MHBody.BOUND_STEPS
			var r := lerpf(reach[int(a) % reach.size()], reach[(int(a) + 1) % reach.size()], a - int(a))
			if Vector2(p.x, p.z).length() - r > 0.004:
				through += 1
		check(near > 60, "%s has hair at that height" % who)
		# A loose strand may lie over a band; the hair as a whole does not.
		check(through < near * 0.06, "%s: %d of %d points of his hair stand out through the band" % [who, through, near])
		man.queue_free()
