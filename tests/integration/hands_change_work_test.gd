extends TestCase
## The hero's hands going from one work to another: they stay on the first
## thing until they are down from it, and only then reach for the next.


func test_hands_on_the_tiller_stay_on_it_until_they_leave_it() -> void:
	# Arrange: at the helm, both hands on the tiller's grips.
	var cam := Camera3D.new()
	tree.root.add_child(cam)
	var vm := Viewmodel.new()
	cam.add_child(vm)
	vm.setup(Humanoid.resolve_look("odysseus", Data.characters["outfits"]["odysseus"], 0))
	var tiller := Node3D.new()
	tree.root.add_child(tiller)
	for grip: String in ["GripL", "GripR"]:
		var g := Node3D.new()
		g.name = grip
		tiller.add_child(g)
	vm.act(&"helm", tiller)
	for i in 40:
		vm.update(1.0 / 60.0, 0.0, Vector2.ZERO, false)
	eq(vm.get("_shown"), &"helm")
	# Act: something else to do, at a thing with no such grips.
	var other := Node3D.new()
	tree.root.add_child(other)
	vm.act(&"bound", other)
	vm.update(1.0 / 60.0, 0.0, Vector2.ZERO, false)
	# Assert
	eq(vm.get("_shown"), &"helm", "the hands are still going down from the tiller")
	check(vm.get("_anchor") == tiller, "and it is the tiller they are on")
	for i in 60:
		vm.update(1.0 / 60.0, 0.0, Vector2.ZERO, false)
	eq(vm.get("_shown"), &"bound")
	check(vm.get("_anchor") == other, "then they are at the other")
	for n: Node in [cam, tiller, other]:
		n.queue_free()
	await frames(1)


func test_a_tool_he_carries_is_in_his_hand_again_after_a_deed() -> void:
	# Arrange: the mallet in his fist, and a peg to drive.
	var player := Player.new()
	player.configure("odysseus", Data.characters["roles"]["odysseus"])
	tree.root.add_child(player)
	await frames(2)
	player.set_action(&"carry_mallet")
	var peg := Node3D.new()
	tree.root.add_child(peg)
	peg.position = Vector3(0.0, 0.3, -0.7)
	for i in 90:
		player._run_deed(1.0 / 60.0)
		player._process(1.0 / 60.0)
	check(player.viewmodel.progress >= Handwork.contact(&"carry_mallet") - 0.01, "it is up in his hand")
	# Act: one stroke of the work.
	player.perform(&"peg", peg)
	player._run_deed(1.0 / 60.0)
	player._process(1.0 / 60.0)
	eq(player.viewmodel.action, &"peg", "he does the deed")
	# (He puts what he holds out of the way first: 0.2 s.)
	for i in roundi((Handwork.seconds(&"peg") + 0.2) * 60.0) + 4:
		player._run_deed(1.0 / 60.0)
		player._process(1.0 / 60.0)
	# Assert: he takes it up again, from below, as at first.
	eq(player.deed, &"", "the deed is done")
	check(player.viewmodel.progress < Handwork.contact(&"carry_mallet"), "he is taking it up again")
	for i in 90:
		player._run_deed(1.0 / 60.0)
		player._process(1.0 / 60.0)
	near(player.viewmodel.progress, Handwork.contact(&"carry_mallet"), 0.02, "and holds it")
	for n: Node in [player, peg]:
		n.queue_free()
	await frames(1)


func test_he_stoops_no_lower_than_a_little_over_what_he_works_at() -> void:
	# Arrange: a peg to drive at his feet, and one at the height of his belt,
	# where the shore falls away under him.
	var player := Player.new()
	player.configure("odysseus", Data.characters["roles"]["odysseus"])
	tree.root.add_child(player)
	await frames(1)
	var peg := Node3D.new()
	tree.root.add_child(peg)
	var over := Handwork.number(&"peg", "over")
	check(over > 0.0, "the deed says how far his eyes stay above it")
	peg.position = Vector3(0.0, 0.05, -0.7)
	player.perform(&"peg", peg)
	# Act / Assert
	near(player._stoops_to(&"peg", 1.7), maxf(Handwork.number(&"peg", "eye", 1.7), 0.05 + over), 0.001, "down by it")
	peg.position.y = player.global_position.y + 0.95
	near(player._stoops_to(&"peg", 1.7), 0.95 + over, 0.001, "never with his eyes under it")
	for n: Node in [player, peg]:
		n.queue_free()
	await frames(1)
