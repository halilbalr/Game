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
