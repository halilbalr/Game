extends TestCase
## Five men at the stake in the Cyclops's eye (src/missions/stake_crew.gd).


func _stage() -> Dictionary:
	var root := Node3D.new()
	tree.root.add_child(root)
	var five: Array[Humanoid] = []
	for i in 5:
		var man := Humanoid.new()
		root.add_child(man)
		man.setup("achaean", Data.characters["outfits"]["achaean"], i, "")
		five.append(man)
	var crew := StakeCrew.new()
	root.add_child(crew)
	var stake := Node3D.new()
	crew.setup(Vector3(0.0, 0.8, 0.0), Vector3.RIGHT, stake, five[0], five.slice(1), 0.0)
	return {"root": root, "crew": crew, "five": five, "stake": stake}


## How far [param at] is from the middle line of the shaft (m).
func _off(crew: StakeCrew, at: Vector3) -> float:
	var on := crew.to_local(at)
	return Vector2(on.x, on.y).length()


func test_every_hand_is_on_the_shaft() -> void:
	# Arrange
	var st := _stage()
	var crew: StakeCrew = st.crew
	# Act
	await frames(40)
	# Assert
	for man: Humanoid in st.five:
		for hand in man.grip_points():
			check(_off(crew, hand) < 0.2, "a hand %.2f m from the middle of the stake" % _off(crew, hand))
		near(man.global_position.y, 0.0, 0.001, "feet on the ground")
	st.root.queue_free()


func test_the_point_goes_in_as_it_is_driven() -> void:
	var st := _stage()
	var crew: StakeCrew = st.crew
	await frames(5)
	var before := crew.to_local((st.stake as Node3D).global_position).z
	crew.driven = 1.0
	await frames(60)
	var after := crew.to_local((st.stake as Node3D).global_position).z
	near(before - after, StakeCrew.OFF + StakeCrew.DEEP, 0.05, "from over the eye to its full depth")
	st.root.queue_free()


func test_they_let_go_of_it() -> void:
	var st := _stage()
	(st.crew as StakeCrew).let_go()
	await frames(2)
	for man: Humanoid in st.five:
		eq(man.deed, &"", "his hands are his own")
	st.root.queue_free()
