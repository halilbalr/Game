extends TestCase
## The Sirens' dress (src/sea/siren.gd): a woman of the "sirens" outfit
## given wings and a tail, feathered legs on a hawk's feet and long hair,
## crouched on her crag; wings that lift and spread as she sings, and the
## bones of men lying on the ground about her.

const GROUND := 2.0
## Frames of singing for the wings to lift a good part of the way.
const SONG_FRAMES := 60
## Physics frames (at 60 a second) for a perched figure's pose to settle
## and her wings to open as far as they go while she sings.
const SETTLE_FRAMES := 180
## The height of the crag the perch tests set her on (m).
const CRAG := 2.0


func _siren() -> Humanoid:
	var her := Humanoid.new()
	tree.root.add_child(her)
	her.setup("sirens", Data.characters["outfits"]["sirens"], 0, "")
	her.stance = &"sit"
	return her


func test_dress_gives_her_two_wings_and_a_tail() -> void:
	# Arrange
	var her := _siren()
	# Act
	var wings := Siren.dress(her)
	# Assert
	check(Siren.of(her) == wings, "her wings are found on her")
	var spread := 0
	for c in wings.get_children():
		if c.get_child_count() > 0 and c.get_child(0) is MeshInstance3D:
			spread += 1
	eq(spread, 2, "a wing on each shoulder")
	check(her.find_child("Tail", true, false) is MeshInstance3D, "a bird's tail at her hips")
	her.queue_free()


func test_singing_lifts_her_wings_from_her_back() -> void:
	# Arrange
	var her := _siren()
	var wings := Siren.dress(her)
	var folded: Basis = (wings.get_child(0) as Node3D).basis
	# Act
	wings.singing = true
	for i in SONG_FRAMES:
		await tree.process_frame
	# Assert: the wing has swung up and out from where it lay folded.
	var open: Basis = (wings.get_child(0) as Node3D).basis
	check(open.get_euler().distance_to(folded.get_euler()) > 0.1, "the wing has moved as she sings")
	check(float(wings.get("_open")) > 0.05, "half open while she sings (%.2f)" % float(wings.get("_open")))
	her.queue_free()


func test_wings_are_built_once_for_every_siren() -> void:
	# Arrange / Act
	var a := Siren.wing_mesh(1.0)
	var b := Siren.wing_mesh(1.0)
	# Assert
	check(a == b, "one mesh per side, shared")
	check(a.get_surface_count() > 0, "the wing has feathers")


func test_the_bones_lie_on_the_ground() -> void:
	# Arrange: flat ground.
	var ground := func(_x: float, _z: float) -> float: return GROUND
	var centre := Vector3(0.0, GROUND, 0.0)
	# Act
	var mesh := Siren.bones_mesh(centre, 6.0, ground, 3)
	# Assert: relative to the centre they are laid round, the heap is low
	# and none of it is under the ground.
	var box := mesh.get_aabb()
	check(box.position.y > -0.05, "nothing sunk in the ground (%.2f)" % box.position.y)
	check(box.end.y < 0.6, "a low heap (%.2f m)" % box.end.y)
	check(box.size.x > 6.0 and box.size.z > 6.0, "strewn round about (%.1f x %.1f m)" % [box.size.x, box.size.z])


func test_dress_gives_her_a_hawks_feet_feathered_legs_and_long_hair() -> void:
	# Arrange
	var her := _siren()
	# Act
	Siren.dress(her)
	# Assert
	for part: String in ["Talons_l", "Talons_r", "Plumes_thigh_l", "Plumes_thigh_r", "Tresses"]:
		check(her.find_child(part, true, false) is MeshInstance3D, "she has her %s" % part)
	her.queue_free()


func test_on_a_phone_all_of_her_shows_from_far_out_on_the_water() -> void:
	# Arrange: a phone keeps only the near part of a far figure.
	var was := Game.lite
	Game.lite = true
	var her := _siren()
	# Act
	Siren.dress(her)
	# Assert: the song's narrowed view finds her whole from the ship.
	for mi: Node in her.find_children("*", "MeshInstance3D", true, false):
		eq((mi as MeshInstance3D).visibility_range_end, 0.0, "%s shows at any distance" % mi.name)
	Game.lite = was
	her.queue_free()


## A Siren set on her crag as the mission sets her, in [param stance], and
## singing if [param sings], after her pose has settled: [rock, her].
func _perched(stance: StringName, sings: bool) -> Array:
	var rock := MeshInstance3D.new()
	rock.mesh = Siren.crag_mesh(CRAG, 31)
	tree.root.add_child(rock)
	var her := Humanoid.new()
	tree.root.add_child(her)
	her.setup("sirens", Data.characters["outfits"]["sirens"], 0, "")
	her.scale = Vector3.ONE * Siren.SIZE
	her.global_position = Vector3(0.0, Siren.perch_at(CRAG), 0.0)
	her.rotation.y = -PI * 0.5
	her.stance = stance
	Siren.dress(her).singing = sings
	await frames(SETTLE_FRAMES)
	return [rock, her]


## The lowest point of [param mi]'s mesh in the world.
func _lowest(mi: MeshInstance3D) -> float:
	var low := INF
	for k in mi.mesh.get_surface_count():
		for v: Vector3 in mi.mesh.surface_get_arrays(k)[Mesh.ARRAY_VERTEX]:
			low = minf(low, (mi.global_transform * v).y)
	return low


func test_perched_on_her_crag_she_stands_on_its_top_not_sunk_in_it() -> void:
	# Arrange / Act
	var made: Array = await _perched(&"perch", false)
	var rock: MeshInstance3D = made[0]
	var her: Humanoid = made[1]
	# Assert: her claws rest on the rock's top and her body is above it.
	var top := (rock.global_transform * rock.mesh.get_aabb()).end.y
	for side: String in ["l", "r"]:
		near(_lowest(her.find_child("Talons_" + side, true, false) as MeshInstance3D), top, 0.12,
			"her %s foot's claws on the rock's top" % side)
	var hip := (her.find_child("Plumes_thigh_l", true, false) as Node3D).global_position.y
	check(hip > top + 0.35, "her hips well above the rock, not sunk in it (%.2f m over)" % (hip - top))
	rock.queue_free()
	her.queue_free()


func test_singing_spreads_her_wings_wide_and_raised() -> void:
	# Arrange / Act
	var made: Array = await _perched(&"perch", true)
	var her: Humanoid = made[1]
	# Assert: the tips far apart, both lifted above the wings' roots.
	var wings := Siren.of(her)
	var tips: Array[Vector3] = []
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var pivot := wings.get_child(i) as Node3D
		tips.append(pivot.global_transform * Vector3(side * Siren.SPAN, -0.05, 0.3))
		check(tips[i].y > pivot.global_position.y + 0.4, "wing %d raised over her shoulder (%.2f m)" % [i, tips[i].y - pivot.global_position.y])
	var apart := Vector2(tips[0].x - tips[1].x, tips[0].z - tips[1].z).length()
	check(apart > 4.0, "spread wide, the tips %.1f m apart" % apart)
	(made[0] as Node).queue_free()
	her.queue_free()
