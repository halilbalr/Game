extends TestCase
## A cloak thrown over one who lies covers him: no fold of his tunic, no hand
## and no knee stands up through it.


func test_a_cloak_covers_the_man_under_it() -> void:
	for how: StringName in [&"laid", &"borne", &"lie", &"curled"]:
		var man := Humanoid.new()
		tree.root.add_child(man)
		man.setup("hector_dead", Data.characters["outfits"]["hector_dead"], 0, "")
		man.sleeping = true
		man.stance = how
		man.settle()
		var under := man.posed_points(7)
		check(under.size() > 2000, "%s: what is drawn of him is known" % how)
		var cloak := Draped.cloak_over(man, Color.RED, Color.YELLOW)
		var through := 0
		var covered := 0
		var net := {}
		var pos: PackedVector3Array = cloak.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var idx: Variant = cloak.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
		var faces := pos.size() / 3 if idx == null else (idx as PackedInt32Array).size() / 3
		# Which triangles lie over which handbreadth of ground.
		for t in faces:
			var tri: Array[Vector3] = []
			for k in 3:
				tri.append(cloak.global_transform * pos[t * 3 + k if idx == null else (idx as PackedInt32Array)[t * 3 + k]])
			for x in range(floori(minf(minf(tri[0].x, tri[1].x), tri[2].x) * 20.0), floori(maxf(maxf(tri[0].x, tri[1].x), tri[2].x) * 20.0) + 1):
				for z in range(floori(minf(minf(tri[0].z, tri[1].z), tri[2].z) * 20.0), floori(maxf(maxf(tri[0].z, tri[1].z), tri[2].z) * 20.0) + 1):
					var at := Vector2i(x, z)
					if not net.has(at):
						net[at] = []
					(net[at] as Array).append(tri)
		for p in under:
			var over := -INF
			for tri: Array in net.get(Vector2i(floori(p.x * 20.0), floori(p.z * 20.0)), []):
				var hit: Variant = Geometry3D.ray_intersects_triangle(p + Vector3.UP * 3.0, Vector3.DOWN, tri[0], tri[1], tri[2])
				if hit is Vector3:
					over = maxf(over, (hit as Vector3).y)
			if over > -INF:
				covered += 1
				if p.y > over + 0.003:
					through += 1
		check(covered > 1500, "%s: it lies over his body (%d points of it)" % [how, covered])
		check(through < covered * 0.004, "%s: nothing of him stands through it (%d of %d)" % [how, through, covered])
		man.queue_free()
		await frames(1)
