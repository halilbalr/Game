extends TestCase
## Blows with their own shapes, finishing blows and severing: the hero
## (Odysseus, sword, dagger and spear) against Trojans on a floor.

const SETTLE := 12
const BLOW_FRAMES := 60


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
	shape.size = Vector3(80, 1, 80)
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
	st.player.combat_enabled = true
	st.battle.player = st.player
	st.player.global_position = Vector3(0, 0.1, 0)
	return st


## A Trojan [param ahead] metres in front of the hero (-Z), facing him, aware
## and held where he stands; stunned, so he raises no shield.
func _foe(st: Stage, ahead: float, aside: float = 0.0) -> Soldier:
	var foe := st.battle.spawn("trojan_swordsman", Vector3(aside, 0.1, -ahead), PI, {"aware": true, "hold": true, "engage_range": 0.0})
	foe.set("_stun", 30.0)
	return foe


func _strike(st: Stage) -> void:
	Input.action_press(&"attack")
	await frames(2)
	Input.action_release(&"attack")
	await frames(BLOW_FRAMES)


func _clear(st: Stage) -> void:
	for action: StringName in [&"attack", &"move_forward", &"sprint"]:
		Input.action_release(action)
	Game.settings["blood"] = true
	st.root.queue_free()
	await frames(2)


func test_a_finishing_blow_with_the_sword_takes_his_head() -> void:
	# Arrange: a man nearly spent, within the sword's reach.
	var st := _stage()
	st.player.equip("sword")
	var foe := _foe(st, 1.6)
	foe.health = foe.max_health * 0.2
	await frames(SETTLE)
	check(st.player.finish_target == foe, "he is marked to be finished")
	# Act
	await _strike(st)
	# Assert
	eq(st.player.get("_move_id"), "behead", "the finishing blow of the sword")
	check(foe.state == Soldier.State.DEAD, "he is dead")
	check(foe.figure.is_severed(&"head"), "his head is off")
	check((foe.figure.get("_head") as Node3D).get_parent() is RigidBody3D, "and flies free")
	await _clear(st)


func test_no_finishing_blow_on_a_man_still_strong() -> void:
	# Arrange
	var st := _stage()
	st.player.equip("sword")
	var foe := _foe(st, 1.6)
	var landed := {}
	st.player.struck.connect(func(_t: Node3D, result: Dictionary) -> void: landed.merge(result, true))
	await frames(SETTLE)
	# Act
	await _strike(st)
	# Assert
	check(st.player.finish_target == null or st.player.finish_target == foe and foe.health < foe.max_health * 0.31,
		"no man to finish before the blow")
	eq(st.player.get("_move_id"), "slash", "the first blow of the chain")
	check(not bool(landed.get("finisher", false)), "not a finishing blow")
	# A critical cut to the head (about one blow in five) may still take it off; nothing else may.
	check(not foe.figure.is_severed(&"head") or bool(landed.get("crit", false)), "his head stays on unless the cut was critical")
	await _clear(st)


func test_without_blood_a_finishing_blow_kills_but_cuts_nothing_off() -> void:
	# Arrange
	var st := _stage()
	Game.settings["blood"] = false
	st.player.equip("sword")
	var foe := _foe(st, 1.6)
	foe.health = foe.max_health * 0.2
	await frames(SETTLE)
	# Act
	await _strike(st)
	# Assert
	check(foe.state == Soldier.State.DEAD, "he is dead")
	check(not foe.figure.is_severed(&"head"), "but whole")
	await _clear(st)


func test_a_sweep_of_the_spear_strikes_two_men() -> void:
	# Arrange: two men side by side, and the hero two blows into a chain.
	var st := _stage()
	st.player.spears = 1
	st.player.equip("spear")
	var a := _foe(st, 1.7, -0.7)
	var b := _foe(st, 1.7, 0.7)
	await frames(SETTLE)
	st.player.set("_combo", 1)
	st.player.set("_combo_left", 2.0)
	# Act
	await _strike(st)
	# Assert
	eq(st.player.get("_move_id"), "sweep", "the third blow of the spear's chain")
	check(a.health < a.max_health and b.health < b.max_health, "both men struck (%.0f, %.0f)" % [a.health, b.health])
	await _clear(st)


func test_a_blow_struck_running_is_a_lunge_that_carries_him_forward() -> void:
	# Arrange
	var st := _stage()
	st.player.equip("sword")
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	await frames(20)
	var before := st.player.global_position
	# Act: the blow starts as Strike is let go, still running.
	Input.action_press(&"attack")
	await frames(2)
	Input.action_release(&"attack")
	await frames(3)
	Input.action_release(&"sprint")
	Input.action_release(&"move_forward")
	await frames(10)
	# Assert
	eq(st.player.get("_move_id"), "lunge", "the running blow")
	check(before.distance_to(st.player.global_position) > 0.8, "he went on into it (%.2f m)" % before.distance_to(st.player.global_position))
	await _clear(st)


func test_the_trojans_vary_their_blows() -> void:
	# Arrange: a swordsman who will strike again and again.
	var st := _stage()
	var foe := st.battle.spawn("trojan_swordsman", Vector3(0, 0.1, -1.5), PI, {"aware": true, "hold": true})
	await frames(2)
	var kinds := {}
	# Act
	for i in 12:
		foe.call("_begin_attack")
		kinds[foe.figure.get("_attack_kind")] = true
	# Assert
	check(kinds.size() >= 2, "more than one kind of blow (%s)" % str(kinds.keys()))
	await _clear(st)


func test_a_critical_blow_that_does_not_kill_leaves_him_reeling() -> void:
	# Arrange: a man at full strength, steady.
	var st := _stage()
	var foe := st.battle.spawn("trojan_swordsman", Vector3(0, 0.1, -1.5), PI, {"aware": true, "hold": true})
	foe.set("_stun", 30.0)
	await frames(2)
	# Act: a light critical blow.
	var result: Dictionary = foe.receive_hit(st.player, 5.0, 1.1, Vector3(0, 0, -1), "sword", false, {"crit": true, "from": "right"})
	# Assert
	check(result.get("crit", false) and not result.get("killed", true), "struck, critically, alive")
	check(foe.is_reeling(), "he reels")
	check(foe.can_be_finished(), "and is open to a finishing blow")
	await _clear(st)


func test_the_dead_push_no_one_aside_and_the_living_push_apart() -> void:
	# Arrange: a man with one standing close on his left and a body close on his right.
	var st := _stage()
	var me := st.battle.spawn("trojan_swordsman", Vector3(10, 0.1, 10), 0.0, {"aware": false, "hold": true})
	var left := st.battle.spawn("trojan_swordsman", Vector3(9.5, 0.1, 10), 0.0, {"aware": false, "hold": true})
	var dead := st.battle.spawn("trojan_swordsman", Vector3(10.3, 0.1, 10), 0.0, {"aware": false, "hold": true})
	dead.kill()
	await frames(3)
	# Act
	var push := st.battle.separation(me, 0.95)
	# Assert: away from the living man (toward +X), never back toward the body.
	check(push.x > 0.5, "pushed away from the man on his left (%.2f)" % push.x)
	near(push.z, 0.0, 0.001, "and not sideways")
	check(left.is_alive(), "the living one still stands")
	await _clear(st)
