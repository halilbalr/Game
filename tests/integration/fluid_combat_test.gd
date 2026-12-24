extends TestCase
## The fluid fight: blows that run together, the step in, the kick and what
## it throws a man into, the slide, and the dodge that leaves him open. The
## hero with his sword against Trojans on a floor.

const SETTLE := 12


class Stage:
	var root: Node3D
	var battle: Battlefield
	var player: Player
	var feats: Array[StringName] = []


func _stage() -> Stage:
	var st := Stage.new()
	st.root = Node3D.new()
	tree.root.add_child(st.root)
	_box(st, Vector3(80, 1, 80), Vector3(0, -0.5, 0))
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
	st.player.equip("sword")
	st.player.feat.connect(func(kind: StringName) -> void: st.feats.append(kind))
	return st


func _box(st: Stage, size: Vector3, at: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var shape := BoxShape3D.new()
	shape.size = size
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	body.position = at
	st.root.add_child(body)


## A Trojan [param ahead] metres in front of the hero, facing him and aware,
## stunned so that he does nothing of his own accord.
func _foe(st: Stage, ahead: float, aside: float = 0.0) -> Soldier:
	var foe := st.battle.spawn("trojan_swordsman", Vector3(aside, 0.1, -ahead), PI, {"aware": true, "engage_range": 0.0})
	foe.set("_stun", 30.0)
	return foe


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)


func _clear(st: Stage) -> void:
	for action: StringName in [&"attack", &"kick", &"move_forward", &"sprint", &"crouch", &"jump", &"move_left"]:
		Input.action_release(action)
	st.root.queue_free()
	await frames(2)


func test_a_blow_asked_for_during_another_follows_it_before_it_is_over() -> void:
	# Arrange
	var st := _stage()
	var foe := _foe(st, 1.5)
	foe.max_health = 1000.0
	foe.health = 1000.0
	await frames(SETTLE)
	await _tap(&"attack")
	await frames(8)
	var first: float = st.player.get("_attack_end")
	# Act: Strike again while the first blow is still on its way.
	await _tap(&"attack")
	var waited := 0
	while str(st.player.get("_move_id")) == "slash" and waited < 90:
		await frames(1)
		waited += 1
	# Assert: the second blow of the chain, and sooner than the first was over.
	eq(st.player.get("_move_id"), "backhand", "the chain goes on by itself")
	check((waited + 12) / 60.0 < first, "it cut the recovery short (%.2f s of %.2f)" % [(waited + 12) / 60.0, first])
	await _clear(st)


func test_he_steps_in_at_a_man_just_out_of_reach() -> void:
	var st := _stage()
	var foe := _foe(st, 2.9)
	foe.health = foe.max_health
	await frames(SETTLE)
	var before := foe.health
	# Act
	await _tap(&"attack")
	await frames(40)
	# Assert
	check(st.player.global_position.z < -0.6, "he went in (%.2f m)" % -st.player.global_position.z)
	check(foe.health < before, "and the blow landed")
	await _clear(st)


func test_a_kick_breaks_a_guard_and_throws_him_back_on_his_feet() -> void:
	var st := _stage()
	var foe := _foe(st, 1.3)
	foe.set("_stun", 0.0)
	foe.set("_block_show", 5.0)
	var health := foe.health
	await frames(SETTLE)
	var at := foe.global_position.z
	# Act
	await _tap(&"kick")
	await frames(45)
	# Assert
	check(&"guard_broken" in st.feats, "his guard is broken (%s)" % str(st.feats))
	check(at - foe.global_position.z > 0.9, "he is thrown back (%.2f m)" % (at - foe.global_position.z))
	check(not foe.is_down(), "but keeps his feet")
	check(foe.health > health - 10.0 and foe.is_alive(), "a kick is no killing blow")
	await _clear(st)


func test_a_kick_never_kills_by_itself() -> void:
	var st := _stage()
	var foe := _foe(st, 1.3)
	foe.health = 2.0
	await frames(SETTLE)
	await _tap(&"kick")
	await frames(20)
	check(foe.is_alive(), "he lives")
	await _clear(st)


func test_a_man_kicked_into_a_wall_is_stunned_and_hurt() -> void:
	var st := _stage()
	_box(st, Vector3(8, 4, 1), Vector3(0, 2, -3.0))
	var foe := _foe(st, 1.4)
	var health := foe.health
	await frames(SETTLE)
	# Act
	await _tap(&"kick")
	await frames(40)
	# Assert
	check(&"slam" in st.feats, "he met the wall (%s)" % str(st.feats))
	check(foe.is_reeling(), "he reels from it")
	check(foe.health <= health - 15.0, "and is hurt (%.0f of %.0f)" % [foe.health, health])
	check(st.player.prowess.meter > 0.0, "it counts to his prowess")
	await _clear(st)


func test_a_man_kicked_into_another_sends_both_stumbling() -> void:
	var st := _stage()
	var foe := _foe(st, 1.3)
	var other := _foe(st, 2.6)
	await frames(SETTLE)
	await _tap(&"kick")
	await frames(30)
	check(foe.is_reeling() and other.is_reeling(), "both stumble")
	check(other.is_alive() and foe.is_alive())
	await _clear(st)


func test_a_running_kick_fells_him_and_he_gets_up_again() -> void:
	var st := _stage()
	var foe := _foe(st, 4.5)
	await frames(SETTLE)
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	var waited := 0
	while st.player.global_position.distance_to(foe.global_position) > 2.0 and waited < 120:
		await frames(1)
		waited += 1
	# Act
	await _tap(&"kick")
	await frames(20)
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	# Assert
	check(&"felled" in st.feats, "he is felled (%s)" % str(st.feats))
	check(foe.is_down(), "he lies")
	check(foe.can_be_finished(), "open to the last blow")
	await frames(30)
	check(foe.figure.body_point(Vector3.ZERO).y - foe.global_position.y < 0.5, "his body is on the ground (%.2f)" % (foe.figure.body_point(Vector3.ZERO).y - foe.global_position.y))
	await frames(190)
	check(not foe.is_down() and foe.is_alive(), "he is up again")
	check(foe.figure.body_point(Vector3.ZERO).y - foe.global_position.y > 0.8, "on his feet (%.2f)" % (foe.figure.body_point(Vector3.ZERO).y - foe.global_position.y))
	await _clear(st)


func test_a_felled_man_is_finished_with_the_point_downward() -> void:
	var st := _stage()
	var foe := _foe(st, 1.5)
	await frames(SETTLE)
	check(foe.knock_down(Vector3(0, 0, -2.0), st.player), "he goes down")
	await frames(40)
	# Act
	await _tap(&"attack")
	await frames(45)
	# Assert
	eq(st.player.get("_move_id"), "plunge", "struck down into him")
	check(not foe.is_alive(), "and it reaches him where he lies")
	await _clear(st)


func test_a_hero_keeps_his_feet() -> void:
	var st := _stage()
	var foe := _foe(st, 1.3)
	foe.hero = true
	await frames(SETTLE)
	check(not foe.knock_down(Vector3(0, 0, -3), st.player), "no hero is knocked down")
	check(not foe.is_down())
	await _clear(st)


func test_a_dodge_from_under_a_blow_leaves_him_reeling_and_the_hero_unhurt() -> void:
	var st := _stage()
	var foe := _foe(st, 1.4)
	await frames(SETTLE)
	var health := st.player.health
	# Act: he steps aside, and the blow comes while he does.
	Input.action_press(&"move_left")
	await frames(2)
	await _tap(&"jump")
	var result := st.player.receive_hit(foe, 30.0, 1.2, Vector3(0, 0, 1), "sword", false)
	await frames(2)
	# Assert
	check(result.is_empty(), "the blow finds nothing")
	near(st.player.health, health, 0.01, "he is unhurt")
	check(foe.is_reeling(), "the striker is thrown off his balance")
	eq(st.feats.count(&"evade"), 1, "told once")
	await _clear(st)


func test_running_he_slides_low_and_takes_the_legs_from_under_a_man() -> void:
	var st := _stage()
	var foe := _foe(st, 7.0)
	await frames(SETTLE)
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	var waited := 0
	while st.player.global_position.distance_to(foe.global_position) > 4.0 and waited < 160:
		await frames(1)
		waited += 1
	# Act
	Input.action_press(&"crouch")
	await frames(14)
	var eye := st.player.camera.global_position.y - st.player.global_position.y
	Input.action_release(&"crouch")
	await frames(30)
	# Assert
	check(&"slide" in st.feats, "he slides")
	check(eye < 1.1, "his eyes are near the ground (%.2f m)" % eye)
	check(&"swept" in st.feats and foe.is_down(), "the man goes down (%s)" % str(st.feats))
	check(st.player.global_position.z < -4.5, "he slid on (%.1f m)" % -st.player.global_position.z)
	await _clear(st)


func test_a_kick_breaks_off_a_blow_still_being_drawn_back() -> void:
	var st := _stage()
	var foe := _foe(st, 1.4)
	await frames(SETTLE)
	var health := foe.health
	await _tap(&"attack")
	await frames(3)
	# Act
	await _tap(&"kick")
	await frames(4)
	# Assert
	check(float(st.player.get("_kick_t")) >= 0.0, "the foot goes out at once")
	check(float(st.player.get("_attack_t")) < 0.0, "the blow is given up")
	await frames(20)
	check(foe.health >= health - 7.0, "only the kick landed")
	await _clear(st)


func test_a_spear_is_offered_only_to_a_hero_with_room_for_it() -> void:
	# Arrange: a spear at his feet, before his eyes, and his hands full.
	var st := _stage()
	st.player.weapons.append("spear")
	st.player.spears = int(Data.tuning["player"]["spear_capacity"])
	st.battle.drop_spear(Vector3(0, 0.0, -1.2))
	await frames(SETTLE)
	# Act / Assert
	st.player.look_toward(Vector3(0, 0.24, -1.2))
	await frames(40)
	check(st.player.focus == null, "nothing to take while he carries all he can")
	st.player.spears -= 1
	await frames(20)
	check(st.player.focus != null, "with a hand free it is his to take")
	await _clear(st)


## How far (m) a man standing before the hero goes back when [param move]
## (combat_moves.json) lands on him, [param heavy] or not.
func _driven_back(move: String, heavy: bool) -> float:
	var st := _stage()
	var foe := _foe(st, 1.5)
	await frames(SETTLE)
	var from := foe.global_position
	foe.knock(Vector3.FORWARD, Combat.knock_metres((Data.moves["moves"] as Dictionary)[move], heavy, Data.tuning["combat"]))
	await frames(90)
	var went := foe.global_position.distance_to(from)
	await _clear(st)
	return went


func test_a_blow_drives_a_man_back_a_step_and_the_hardest_of_them_a_few() -> void:
	# Act
	var common: float = await _driven_back("slash", false)
	var heavy: float = await _driven_back("slash", true)
	var drive: float = await _driven_back("drive", true)
	var impale: float = await _driven_back("impale", true)
	# Assert
	check(common > 0.6 and common < 1.2, "a common blow: a step (%.2f m)" % common)
	check(heavy > common * 1.4, "a heavy one: more (%.2f m)" % heavy)
	check(drive > heavy, "a spear driven home: more again (%.2f m)" % drive)
	var most := float(Data.tune("combat.knockback_most", 3.0))
	check(maxf(drive, impale) < most * 1.15, "and none sends him flying (%.2f and %.2f m)" % [drive, impale])


func test_the_edge_of_the_shield_shoves_a_man_out_of_reach_and_no_farther() -> void:
	# Arrange
	var st := _stage()
	var foe := _foe(st, 1.3)
	await frames(SETTLE)
	var from := foe.global_position
	# Act
	st.player._bash()
	await frames(90)
	# Assert
	var went := foe.global_position.distance_to(from)
	check(went > 1.0 and went < 2.6, "a stride or two (%.2f m)" % went)
	await _clear(st)
