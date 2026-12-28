extends TestCase
## The rite at the pit among the dead, seen through the hero's own eyes: the
## sword goes into the ground where the pit is to be, both fists on it, and
## what he pours falls into the pit.

const HALF := BloodPit.HALF


## Before he digs the grass is whole; when he has dug, what he threw up runs
## out under the grass, and no edge of it stands over the ground like a mat's.
func test_the_spoil_lies_on_the_grass() -> void:
	for share: float in [0.3, 1.0]:
		for i in 90:
			var a := TAU * i / 90.0
			var edge := BloodPit._square(a) * 1.03 + BloodPit._thrown(a, share)
			check(BloodPit._heap(a, edge, share) < BloodPit._turf(edge), "its edge is under the grass at %.0f degrees" % rad_to_deg(a))
			var near_lip := BloodPit._square(a) * 1.03 + BloodPit._thrown(a, share) * 0.32
			check(BloodPit._heap(a, near_lip, share) > BloodPit._turf(near_lip) + 0.015 * share, "and heaped near the lip")
	var pit := BloodPit.new()
	tree.root.add_child(pit)
	pit.build(StandardMaterial3D.new())
	eq(pit._earth.mesh.get_surface_count(), 1, "nothing but grass before he digs")
	eq(pit._strewn.multimesh.visible_instance_count, 0, "and no clods")
	pit.dig(1.0)
	eq(pit._earth.mesh.get_surface_count(), 2, "then earth")
	check(pit._strewn.multimesh.visible_instance_count > 60, "and clods strewn round it")
	pit.queue_free()
	await frames(1)


## The hero's eye and hands kneeling (or standing, [param eye] m up) at
## [param off] m from a pit's middle, looking at it.
func _at_pit(off: float, eye: float) -> Array:
	var cam := Camera3D.new()
	tree.root.add_child(cam)
	cam.position = Vector3(0.0, eye, off)
	cam.look_at(Vector3.ZERO)
	var vm := Viewmodel.new()
	cam.add_child(vm)
	vm.setup(Humanoid.resolve_look("odysseus", Data.characters["outfits"]["odysseus"], 0))
	var pit := Node3D.new()
	tree.root.add_child(pit)
	return [cam, vm, pit]


func test_the_sword_digs_in_the_pit_with_both_hands_on_it() -> void:
	# Arrange
	var made := _at_pit(0.86, 0.86)
	var vm: Viewmodel = made[1]
	var pit: Node3D = made[2]
	vm.act(&"dig", pit)
	var deepest := INF
	var highest := -INF
	# Act: a thrust and a half and more, half way through the work.
	for i in 300:
		vm.progress = 0.5
		vm.update(1.0 / 60.0, 0.0, Vector2.ZERO, false)
		if i < 60 or vm.get("_shown") != &"dig":
			continue
		var blade: Node3D = vm._prop(&"blade")
		var steel: MeshInstance3D = blade.find_children("*", "MeshInstance3D", true, false)[0]
		var point := steel.global_transform * Vector3(0.0, 0.0, steel.mesh.get_aabb().position.z)
		# Assert: over the hole, and never past what an arm reaches.
		check(absf(point.x) < HALF and absf(point.z) < HALF, "the point is over the pit (%.2f, %.2f)" % [point.x, point.z])
		var far := blade.position.distance_to(vm._upright() * Viewmodel.SHOULDER_R)
		check(far < Viewmodel.UPPER + Viewmodel.LOWER, "the hilt is within his arm's reach (%.2f)" % far)
		deepest = minf(deepest, point.y)
		highest = maxf(highest, point.y)
	check(deepest < Viewmodel.DIG_TOP * 0.6, "it goes into the ground (%.2f)" % deepest)
	check(highest > deepest + 0.1, "and is drawn up out of it")
	check((vm.get("_touch_l") as Node3D).visible and (vm.get("_touch_r") as Node3D).visible, "both hands are at it")
	for n: Node in [made[0], pit]:
		n.queue_free()
	await frames(1)


func test_what_he_pours_falls_into_the_pit() -> void:
	# Arrange
	var made := _at_pit(0.72, 1.62)
	var vm: Viewmodel = made[1]
	vm.pouring_onto = 0.12
	vm.act(&"pour", made[2])
	# Act
	for i in 90:
		vm.progress = 0.5
		vm.update(1.0 / 60.0, 0.0, Vector2.ZERO, false)
	# Assert
	var run: MeshInstance3D = vm._prop(&"pour").get_node("Run")
	check(run.visible, "it runs")
	var jug: Node3D = vm._prop(&"pour")
	var far := (jug.transform * Vector3(0.107, 0.075, 0.0)).distance_to(vm._upright() * Viewmodel.SHOULDER_R)
	check(far < Viewmodel.UPPER + Viewmodel.LOWER, "his hand reaches its handle (%.2f)" % far)
	var ends := run.global_transform * Vector3(0.0, -1.0, -0.42)
	near(ends.y, 0.12, 0.03, "down to what it fills")
	check(absf(ends.x) < HALF and absf(ends.z) < HALF, "within the pit's sides (%.2f, %.2f)" % [ends.x, ends.z])
	for n: Node in [made[0], made[2]]:
		n.queue_free()
	await frames(1)
