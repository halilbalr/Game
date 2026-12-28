extends TestCase
## A battle is not left to idle men far off: a man who has fought, steadied,
## and finds himself out of reach of the fight walks back to it. Men who have
## never fought (watchmen, posted men) stay where they are.


class Stage:
	var root: Node3D
	var battle: Battlefield
	var player: Player


func _stage() -> Stage:
	var st := Stage.new()
	st.root = Node3D.new()
	tree.root.add_child(st.root)
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var shape := BoxShape3D.new()
	shape.size = Vector3(160, 1, 160)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = Vector3(0, -0.5, 0)
	floor_body.add_child(cs)
	st.root.add_child(floor_body)
	st.battle = Battlefield.new()
	st.root.add_child(st.battle)
	st.player = Player.new()
	st.player.battle = st.battle
	st.player.configure("odysseus", Data.characters["roles"]["odysseus"])
	st.root.add_child(st.player)
	st.player.bot_control = true
	st.player.invulnerable = true
	st.battle.player = st.player
	st.player.global_position = Vector3(0, 0.1, 0)
	return st


func _clear(st: Stage) -> void:
	st.root.queue_free()
	await frames(2)


func test_a_man_who_fought_and_steadied_far_off_walks_back_to_the_fight() -> void:
	# Arrange: a Trojan sixty metres off, steady, who has been in a fight.
	var st := _stage()
	var far := st.battle.spawn("trojan_spearman", Vector3(0.0, 0.1, -60.0), 0.0, {"aware": true})
	await frames(2)
	far.has_fought = true
	far.nerve = 1.0
	var before := far.global_position.distance_to(st.player.global_position)
	# Act: eight seconds.
	await frames(480)
	# Assert
	var after := far.global_position.distance_to(st.player.global_position)
	check(after < before - 10.0, "he has come back toward the fight (%.1f m, was %.1f m)" % [after, before])
	await _clear(st)


func test_a_man_who_never_fought_stays_where_he_is() -> void:
	# Arrange: the same man, aware, but never in a fight.
	var st := _stage()
	var posted := st.battle.spawn("trojan_spearman", Vector3(0.0, 0.1, -60.0), 0.0, {"aware": true})
	await frames(2)
	posted.has_fought = false
	posted.nerve = 1.0
	var before := posted.global_position
	# Act
	await frames(480)
	# Assert
	check(posted.global_position.distance_to(before) < 0.5, "a posted man does not wander off to a fight (moved %.2f m)"
		% posted.global_position.distance_to(before))
	await _clear(st)


func test_a_man_walking_back_follows_the_fight_as_it_moves_away() -> void:
	# Arrange: a Trojan who has fought walks toward the hero from sixty metres.
	var st := _stage()
	var far := st.battle.spawn("trojan_spearman", Vector3(0.0, 0.1, -60.0), 0.0, {"aware": true})
	await frames(2)
	far.has_fought = true
	far.nerve = 1.0
	await frames(60)
	# Act: the hero goes a long way off before the man gets there.
	st.player.global_position = Vector3(0.0, 0.1, -200.0)
	await frames(600)
	# Assert: the man's goal was the hero's old place; he must follow him, not stop short of it.
	check(far.global_position.z < -40.0, "he follows the hero to where he is now (z %.1f)" % far.global_position.z)
	await _clear(st)


func test_a_man_who_fled_out_of_sight_of_the_fight_steadies_and_comes_back() -> void:
	# Arrange: he has run so far that no enemy is in reach of him, and his
	# fear has two seconds left.
	var st := _stage()
	var far := st.battle.spawn("trojan_spearman", Vector3(0.0, 0.1, -60.0), 0.0, {"aware": true})
	await frames(2)
	far.has_fought = true
	far.panic(2.0)
	var before := far.global_position.distance_to(st.player.global_position)
	# Act: ten seconds.
	await frames(600)
	# Assert
	eq(far.mood(), &"steady", "his fear has passed, though he sees no enemy")
	var after := far.global_position.distance_to(st.player.global_position)
	check(after < before - 10.0, "and he comes back toward the fight (%.1f m, was %.1f m)" % [after, before])
	await _clear(st)


func test_the_marker_shows_him_the_last_man_who_stays_far_off() -> void:
	# Arrange: one of two Trojans is dead at his feet, the other stands forty
	# metres off; the marker is on the place where they were to be fought.
	var st := _stage()
	var m := Mission.new()
	m.set_process(false)
	m.battle = st.battle
	m.player = st.player
	st.root.add_child(m)
	var near := st.battle.spawn("trojan_spearman", Vector3(0.0, 0.1, -3.0), 0.0, {"hold": true})
	var far := st.battle.spawn("trojan_spearman", Vector3(0.0, 0.1, -40.0), 0.0, {"hold": true})
	await frames(2)
	near.kill()
	var place := Vector3(5.0, 0.0, 5.0)
	m.hud.set_objective("Drive the Trojans into the ford", place)
	var over := [false]
	var wait := func() -> void:
		await m.all_dead([near, far])
		over[0] = true
	# Act and assert
	wait.call()
	await frames(120)
	eq(m.hud.marker_position(), place, "not at once: he may be on his way")
	await frames(int(60.0 * float(Data.tune("objective.point_out_after", 8.0))))
	near_enough(m.hud.marker_position(), far.global_position, "then it is on the man who is left")
	eq(m.hud.objective_text(), "Drive the Trojans into the ford", "and the objective is the same")
	check(not over[0], "it is not over while he lives")
	far.kill()
	await frames(20)
	check(over[0], "and it is when he is dead")
	await _clear(st)


func test_the_marker_goes_from_him_who_falls_to_the_next() -> void:
	# Arrange: he has been shown the last two, far off.
	var st := _stage()
	var m := Mission.new()
	m.set_process(false)
	m.battle = st.battle
	m.player = st.player
	st.root.add_child(m)
	var one := st.battle.spawn("trojan_spearman", Vector3(0.0, 0.1, -30.0), 0.0, {"hold": true})
	var two := st.battle.spawn("trojan_spearman", Vector3(6.0, 0.1, -42.0), 0.0, {"hold": true})
	await frames(2)
	m.hud.set_objective("Drive them back")
	var wait := func() -> void: await m.all_dead([one, two])
	wait.call()
	await frames(int(60.0 * (float(Data.tune("objective.point_out_after", 8.0)) + 2.0)))
	near_enough(m.hud.marker_position(), one.global_position, "the nearer is shown him")
	# Act: he goes there and strikes him down; the other stands fourteen metres on.
	m.player.global_position = one.global_position + Vector3(0.0, 0.0, 1.5)
	one.kill()
	await frames(30)
	# Assert
	near_enough(m.hud.marker_position(), two.global_position, "then the one who still fights, not the dead man")
	two.kill()
	await frames(20)
	eq(m.hud.marker_position(), Vector3.INF, "and nobody, when all are down")
	await _clear(st)


func near_enough(at: Vector3, want: Vector3, msg: String) -> void:
	check(at.distance_to(want) < 0.1, "%s (%s, expected %s)" % [msg, at, want])
