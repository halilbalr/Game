extends TestCase
## The rite at the pit among the dead, seen through the hero's own eyes: the
## sword goes into the ground where the pit is to be, both fists on it, and
## what he pours falls into the pit.

const HALF := BloodPit.HALF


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
	var made := _at_pit(0.72, 0.86)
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
		check(blade.position.distance_to(Viewmodel.SHOULDER_R) < Viewmodel.UPPER + Viewmodel.LOWER,
			"the hilt is within his arm's reach (%.2f)" % blade.position.distance_to(Viewmodel.SHOULDER_R))
		deepest = minf(deepest, point.y)
		highest = maxf(highest, point.y)
	check(deepest < Viewmodel.DIG_TOP * 0.6, "it goes into the ground (%.2f)" % deepest)
	check(highest > deepest + 0.18, "and is drawn up out of it")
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
	# (He bows his head to look; his shoulders stay over his hips.)
	var level := (vm.global_basis.inverse() * Basis(Vector3.UP, 0.0))
	for grip: Array in [[Viewmodel.SHOULDER_R, Vector3(0.112, 0.07, 0.0)], [Viewmodel.SHOULDER_L, Vector3(-0.092, 0.0, 0.0)]]:
		var far := (jug.transform * (grip[1] as Vector3)).distance_to(level * (grip[0] as Vector3))
		check(far < Viewmodel.UPPER + Viewmodel.LOWER, "his hands reach it (%.2f)" % far)
	var ends := run.global_transform * Vector3(0.0, -1.0, -0.42)
	near(ends.y, 0.12, 0.03, "down to what it fills")
	check(absf(ends.x) < HALF and absf(ends.z) < HALF, "within the pit's sides (%.2f, %.2f)" % [ends.x, ends.z])
	for n: Node in [made[0], made[2]]:
		n.queue_free()
	await frames(1)
