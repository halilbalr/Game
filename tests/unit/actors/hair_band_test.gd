extends TestCase
## A diadem or a fillet goes round the outside of the hair, on every head
## (FigureMesh's hair band, MHBody.bound).


func test_no_hair_comes_through_a_band() -> void:
	for who: String in ["priam", "achilles_hut", "lycaon", "odysseus"]:
		# Arrange
		var man := Humanoid.new()
		tree.root.add_child(man)
		man.setup(who, (Data.characters["outfits"][who] as Dictionary).duplicate(), 0, "")
		var body: String = man.look["body"]
		var hair := MHBody.hair_mesh(body, man.look)
		var pos: PackedVector3Array = hair.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		# Act
		var y := 0.18
		var reach := MHBody.bound(body, man.look, y)
		# Assert
		var worst := 0.0
		var near := 0
		for q in pos:
			var p := MHBody.to_sculpt(body, q)
			if absf(p.y - y) > 0.004:
				continue
			near += 1
			var a := fposmod(atan2(p.x, -p.z), TAU) / TAU * MHBody.BOUND_STEPS
			var r := lerpf(reach[int(a) % reach.size()], reach[(int(a) + 1) % reach.size()], a - int(a))
			worst = maxf(worst, Vector2(p.x, p.z).length() - r)
		check(near > 6, "%s has hair at that height" % who)
		check(worst < 0.003, "%s: a lock stands %.1f mm out through the band" % [who, worst * 1000.0])
		man.queue_free()
