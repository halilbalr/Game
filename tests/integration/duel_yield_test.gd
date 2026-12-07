extends TestCase
## A beaten man taken out of the fight by the story (Paris spent before
## Menelaus, then dragged off by the helmet) strikes no blow for as long as the
## scene runs, however long that is, and is moved only by the story. Given back
## to the fight, he fights again.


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
	shape.size = Vector3(120, 1, 120)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = Vector3(0, -0.5, 0)
	floor_body.add_child(cs)
	st.root.add_child(floor_body)
	st.battle = Battlefield.new()
	st.root.add_child(st.battle)
	st.player = Player.new()
	st.player.battle = st.battle
	st.player.configure("menelaus", Data.characters["roles"]["menelaus"])
	st.root.add_child(st.player)
	st.player.bot_control = true
	st.battle.player = st.player
	st.player.global_position = Vector3(0, 0.1, 0)
	return st


func _clear(st: Stage) -> void:
	st.root.queue_free()
	await frames(2)


## Paris in reach of the hero, facing him, in the fight.
func _paris_fighting(st: Stage) -> Soldier:
	var paris := st.battle.spawn("paris", Vector3(0.0, 0.1, -1.8), 0.0, {"aware": true, "engage_range": 40.0})
	paris.target = st.player
	return paris


func test_a_man_who_has_yielded_strikes_no_blow_however_long_the_scene_runs() -> void:
	# Arrange: Paris fighting the hero at arm's length, then beaten.
	var st := _stage()
	var paris := _paris_fighting(st)
	await frames(30)
	var blows := {"n": 0}
	st.player.damaged.connect(func(_a: float, _b: bool) -> void: blows["n"] += 1)
	# Act: he yields, and the scene runs twelve seconds with the hero beside him.
	paris.yield_fight()
	await frames(720)
	# Assert
	eq(blows["n"], 0, "no blow reached the hero while he was out of the fight")
	check(paris.is_alive(), "he is beaten, not dead")
	await _clear(st)


func test_a_man_who_has_yielded_does_not_walk_of_his_own_accord() -> void:
	# Arrange: Paris in the fight, six metres from the hero.
	var st := _stage()
	var paris := st.battle.spawn("paris", Vector3(0.0, 0.1, -6.0), 0.0, {"aware": true, "engage_range": 40.0})
	paris.target = st.player
	await frames(10)
	paris.yield_fight()
	var at := paris.global_position
	# Act: eight seconds.
	await frames(480)
	# Assert: only the story moves him (dragged, carried off).
	var moved := Vector2(paris.global_position.x - at.x, paris.global_position.z - at.z).length()
	check(moved < 0.3, "he stays where he yielded (moved %.2f m)" % moved)
	await _clear(st)


func test_a_man_given_back_to_the_fight_fights_again() -> void:
	# Arrange: Paris yields beside the hero, then is given back to the fight.
	var st := _stage()
	var paris := _paris_fighting(st)
	await frames(10)
	paris.yield_fight()
	await frames(60)
	var blows := {"n": 0}
	st.player.damaged.connect(func(_a: float, _b: bool) -> void: blows["n"] += 1)
	# Act
	paris.resume_fight()
	await frames(900)
	# Assert
	check(blows["n"] > 0, "he strikes at the hero again")
	await _clear(st)
