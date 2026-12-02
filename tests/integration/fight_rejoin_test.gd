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
