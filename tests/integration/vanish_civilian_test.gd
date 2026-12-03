extends TestCase
## Two things the new missions depend on. A man taken into the mist (Paris
## under Menelaus's hand, Aeneas in Aphrodite's arms) is gone without dying:
## no death, no kill, nothing left for the fight to count. A spectator (the
## hosts who sit and watch the truce, the men of the camp at the duel) is not
## an enemy and cannot be struck down.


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


func test_a_man_taken_into_the_mist_is_gone_without_dying_or_being_counted() -> void:
	# Arrange: an enemy of the hero, standing three metres off.
	var st := _stage()
	var paris := st.battle.spawn("paris", Vector3(3.0, 0.1, 0.0), 0.0, {"aware": false, "hold": true})
	await frames(2)
	var died := {"n": 0}
	paris.died.connect(func(_s: Soldier, _k: Node3D) -> void: died["n"] += 1)
	var kills_before := st.player.kills
	check(st.battle.enemies_of(&"achaean").has(paris), "before the mist he is an enemy")
	# Act
	paris.vanish()
	await frames(2)
	# Assert
	check(not paris.is_alive(), "he is no longer alive")
	check(not paris.visible, "he is no longer seen")
	check(not st.battle.enemies_of(&"achaean").has(paris), "nothing fights him any more")
	eq(died["n"], 0, "no death is signalled")
	eq(st.player.kills, kills_before, "and no kill is counted")
	await _clear(st)


func test_a_spectator_is_not_an_enemy_and_cannot_be_struck_down() -> void:
	# Arrange: a Trojan who sits and watches the truce, not aware of the hero.
	var st := _stage()
	var host := st.battle.spawn("trojan_spearman", Vector3(3.0, 0.1, 0.0), 0.0,
		{"aware": false, "hold": true, "invulnerable": true, "civilian": true})
	await frames(2)
	check(host.civilian, "he is a civilian")
	# Assert: the Achaeans do not count him as an enemy.
	check(not st.battle.enemies_of(&"achaean").has(host), "not an enemy of the hero's side")
	# Act: a blow that would kill any fighting man.
	host.receive_hit(st.player, 999.0, 1.2, Vector3.FORWARD, "spear")
	await frames(2)
	# Assert
	check(host.is_alive(), "a spectator survives a blow that would kill a fighting man")
	await _clear(st)
