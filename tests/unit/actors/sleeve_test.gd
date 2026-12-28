extends TestCase
## A man's arm goes through the opening of his sleeve wherever he holds it, and
## takes the sleeve along: it never comes out through the cloth of his breast.

## Where the hands are held (left and right, in his own space, m): hanging,
## before him as when he speaks, one raised, both held out, one across him.
const HELD := {
	"before him": [Vector3(-0.2, 1.12, -0.38), Vector3(0.2, 1.12, -0.38)],
	"one aside": [Vector3(-0.5, 1.2, -0.25), Vector3(0.1, 1.2, -0.42)],
	"held out": [Vector3(-0.18, 1.4, -0.55), Vector3(0.18, 1.4, -0.55)],
	"one raised": [Vector3(-0.3, 0.95, -0.25), Vector3(0.35, 1.65, -0.3)],
}


## How many times the opening goes round the arm (1, or 0 when the arm is
## outside it), for the arm on the [param left] or the right of [param man].
func _round(man: Humanoid, left: bool) -> int:
	var arrays := man._cloth.mesh.surface_get_arrays(0)
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var edge: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var own: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM0]
	var at := Humanoid.posed(man._cloth)
	# The points of the opening: down its front, and up its back.
	var ring: Array[Vector2i] = []
	var mid := 0.0
	for i in uv.size():
		if edge[i].y < 0.0015 and absf(uv[i].x) > 0.24 and (own[i * 4] < 0.0) == left:
			ring.append(Vector2i(i, 0))
			mid += own[i * 4 + 2]
	mid /= maxf(ring.size(), 1.0)
	ring.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return _place(uv[a.x].y, own[a.x * 4 + 2] < mid) < _place(uv[b.x].y, own[b.x * 4 + 2] < mid))
	var from := (man._arm_l if left else man._arm_r).global_position
	var way := (man._fore_l if left else man._fore_r).global_position - from
	var side := way.cross(Vector3(0.3, 0.2, 1.0)).normalized()
	var up := side.cross(way).normalized()
	var turned := 0.0
	var was := INF
	for k in ring.size() + 1:
		var p := at[ring[k % ring.size()].x] - from
		var a := atan2(p.dot(up), p.dot(side))
		if was != INF:
			turned += wrapf(a - was, -PI, PI)
		was = a
	return absi(roundi(turned / TAU))


func _place(down: float, front: bool) -> float:
	return down if front else 1.0 - down


func test_the_arm_goes_through_its_sleeve() -> void:
	for who: String in ["odysseus_raft", "achilles_hut", "priam", "andromache", "eurycleia"]:
		var man := Humanoid.new()
		tree.root.add_child(man)
		man.setup(who, Data.characters["outfits"][who], 0, "")
		man.settle()
		if man._cloth == null:
			check(false, "%s is dressed in cloth" % who)
			continue
		for how: String in HELD:
			for i in 12:
				man.reach_l = man.global_transform * (HELD[how][0] as Vector3)
				man.reach_r = man.global_transform * (HELD[how][1] as Vector3)
				man.reach_weight = 1.0
				man._process(0.05)
			eq(_round(man, true), 1, "%s, hands %s: his left arm is in its sleeve" % [who, how])
			eq(_round(man, false), 1, "%s, hands %s: his right arm is in its sleeve" % [who, how])
		man.queue_free()
		await frames(1)


func test_a_sleeve_does_not_twist_with_the_arm() -> void:
	var lifted := Basis.from_euler(Vector3(0.7, 0.0, 0.2))
	var twisted := lifted * Basis(Vector3.UP, 1.2)
	near(Garment.sleeve_turn(lifted).angle_to(Garment.sleeve_turn(twisted)), 0.0, 0.01, "twisted about itself, the arm leaves its sleeve as it was")
	var way := Garment.sleeve_turn(twisted) * Vector3.DOWN
	near(way.angle_to(twisted * Vector3.DOWN), 0.0, 0.01, "and it lies along the arm")


## Drawn after the arm by the bones alone, the cloth before the shoulder went in
## under the skin when he held his hands out, and the sleeve gaped: from before
## him its inside was seen (see [constant Garment.REACH]). (Into the end of a
## sleeve that points at one, past the arm in it, one may look.)
func test_no_sleeve_gapes_when_he_holds_out_his_hands() -> void:
	for who: String in ["odysseus_raft", "priam", "andromache", "eurycleia"]:
		var man := Humanoid.new()
		tree.root.add_child(man)
		man.setup(who, Data.characters["outfits"][who], 0, "")
		man.settle()
		for how: String in ["held out", "before him"]:
			for i in 12:
				man.reach_l = man.global_transform * (HELD[how][0] as Vector3)
				man.reach_r = man.global_transform * (HELD[how][1] as Vector3)
				man.reach_weight = 1.0
				man._process(0.05)
			var at := Humanoid.posed(man._cloth)
			var index: PackedInt32Array = man._cloth.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
			var edge: PackedVector2Array = man._cloth.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
			var skins: Array = []
			for s in man._skin.mesh.get_surface_count():
				skins.append([Humanoid.posed(man._skin, s), man._skin.mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX]])
			for left: bool in [true, false]:
				var shoulder := (man._arm_l if left else man._arm_r).global_position
				var gapes := 0
				var seen := 0
				for i in 7:
					for k in 6:
						# In from before him, beside the breast and below the shoulder.
						var x := shoulder.x + (0.09 - 0.022 * i) * (1.0 if left else -1.0)
						var y := shoulder.y - 0.05 - 0.028 * k
						var cloth := _side_seen(at, index, Vector2(x, y))
						if cloth.x > 0.0:
							seen += 1
						elif cloth.x < 0.0 and cloth.y < shoulder.z and edge[int(cloth.z)].y > 0.07 and not skins.any(func(part: Array) -> bool:
								var skin := _side_seen(part[0], part[1], Vector2(x, y))
								return skin.x > 0.0 and skin.y < cloth.y):
							gapes += 1
				check(seen > 15, "%s, hands %s: his breast is under cloth (%d)" % [who, how, seen])
				check(gapes <= 3, "%s, hands %s: at %d of 42 places by his %s shoulder the inside of the cloth is seen" % [who, how, gapes, "left" if left else "right"])
		man.queue_free()
		await frames(1)


## Which side of the cloth is met first at [param at] from before him (1 its
## outside, -1 its inside, 0 when there is none there), how far in, and one of
## the points there.
func _side_seen(points: PackedVector3Array, index: PackedInt32Array, at: Vector2) -> Vector3:
	var nearest := INF
	var side := 0
	var point := 0
	for t in range(0, index.size(), 3):
		var a := points[index[t]]
		if absf(a.x - at.x) > 0.04 or absf(a.y - at.y) > 0.04:
			continue
		var b := points[index[t + 1]]
		var c := points[index[t + 2]]
		var hit: Variant = Geometry3D.ray_intersects_triangle(Vector3(at.x, at.y, -3.0), Vector3.BACK, a, b, c)
		if hit is Vector3 and (hit as Vector3).z < nearest:
			nearest = (hit as Vector3).z
			point = index[t]
			# (A front face's corners go clockwise.)
			side = 1 if (b - a).cross(c - a).z > 0.0 else -1
	return Vector3(side, nearest, point)


## Halfway up, as in nearly everything one says with one's hands, the front of
## the cuff lay under the skin of the arm, which showed through it in rags.
func test_no_arm_comes_through_its_sleeve_in_a_gesture() -> void:
	for who: String in ["odysseus_raft", "achilles_hut", "priam", "andromache", "ino", "eurycleia"]:
		var man := Humanoid.new()
		tree.root.add_child(man)
		man.setup(who, Data.characters["outfits"][who], 0, "")
		man.settle()
		man.set_process(false)
		for how: StringName in [&"offer", &"spread", &"plead", &"open"]:
			var made: Array = Gesture.MADE[how]
			man._cur.arm_r = made[0]
			man._cur.fore_r = made[1]
			man._cur.arm_l = made[2]
			man._cur.fore_l = made[3]
			man._apply(man._cur)
			man._sync_bones()
			for left: bool in [true, false]:
				var under := _under_the_skin(man, left)
				check(under <= 0.15, "%s, %s: %d%% of his %s cuff is under his skin" % [who, how, roundi(under * 100.0), "left" if left else "right"])
		man.queue_free()
		await frames(1)


## How much of a sleeve's end lies nearer the middle of the arm than the arm's
## own skin does there.
func _under_the_skin(man: Humanoid, left: bool) -> float:
	var arm := man._arm_l if left else man._arm_r
	var fore := man._fore_l if left else man._fore_r
	var way := (fore.global_position - arm.global_position).normalized()
	var side := way.cross(Vector3(0.3, 0.2, 1.0)).normalized()
	var frame := Transform3D(Basis(side, way, side.cross(way)), arm.global_position).affine_inverse()
	# The skin, by its place along the arm and round it: how far out it is.
	var skin := {}
	var bone := man._skel.find_bone("arm_l" if left else "arm_r")
	for s in man._skin.mesh.get_surface_count():
		var arrays := man._skin.mesh.surface_get_arrays(s)
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var shares: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var at := Humanoid.posed(man._skin, s)
		var each := bones.size() / at.size()
		for i in at.size():
			var own := 0.0
			for k in each:
				if bones[i * each + k] == bone:
					own += shares[i * each + k]
			if own > 0.7:
				var p := frame * at[i]
				var cell := _cell(p)
				skin[cell] = maxf(float(skin.get(cell, 0.0)), Vector2(p.x, p.z).length())
	var cloth := man._cloth.mesh.surface_get_arrays(0)
	var edge: PackedVector2Array = cloth[Mesh.ARRAY_TEX_UV2]
	var from_middle: PackedFloat32Array = cloth[Mesh.ARRAY_CUSTOM0]
	var points := Humanoid.posed(man._cloth)
	var all := 0
	var under := 0
	for i in points.size():
		if edge[i].y < 0.05 and (from_middle[i * 4] < 0.0) == left:
			var p := frame * points[i]
			if skin.has(_cell(p)):
				all += 1
				if Vector2(p.x, p.z).length() < float(skin[_cell(p)]) - 0.0005:
					under += 1
	check(all > 30, "a sleeve is there to be looked at (%d)" % all)
	return under / maxf(all, 1.0)


func _cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.y / 0.012), floori(atan2(p.z, p.x) / TAU * 24.0))
