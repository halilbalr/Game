extends TestCase
## The bow: drawn with Strike held, loosed on letting go; arrows fly and
## kill; an empty quiver gives way to the next weapon.


class Stage:
	var root: Node3D
	var battle: Battlefield
	var player: Player


func _stage(weapons: Array) -> Stage:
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
	var role: Dictionary = (Data.characters["roles"]["odysseus"] as Dictionary).duplicate()
	role["weapons"] = weapons
	st.player.configure("odysseus", role)
	st.root.add_child(st.player)
	st.player.bot_control = true
	st.player.combat_enabled = true
	st.battle.player = st.player
	st.player.global_position = Vector3(0, 0.1, 0)
	return st


func _clear(st: Stage) -> void:
	Input.action_release(&"attack")
	st.root.queue_free()
	await frames(2)


func test_a_loosed_arrow_kills_a_man_twelve_metres_off() -> void:
	# Arrange: a suitor, unarmoured, standing twelve metres ahead.
	var st := _stage(["bow"])
	st.player.give_bow(5)
	var foe := st.battle.spawn("suitor", Vector3(0, 0.1, -12.0), PI, {"aware": true, "hold": true, "engage_range": 0.0})
	await frames(6)
	st.player.look_toward(foe.global_position + Vector3(0, 1.2, 0))
	# Act: Strike held to full draw, then let go.
	Input.action_press(&"attack")
	await frames(60)
	Input.action_release(&"attack")
	await frames(45)
	# Assert
	eq(st.player.arrows, 4, "one arrow gone from the quiver")
	check(not foe.is_alive(), "he is dead (health %.0f)" % foe.health)
	await _clear(st)


func test_a_tap_looses_the_arrow_once_the_string_is_half_back() -> void:
	# Arrange
	var st := _stage(["bow"])
	st.player.give_bow(5)
	await frames(3)
	var w: Dictionary = Data.weapons["bow"]
	var half := float(w["draw_time"]) * float(w["quick_draw"])
	# Act: a tap of Strike.
	Input.action_press(&"attack")
	await frames(2)
	Input.action_release(&"attack")
	await frames(int(half * 60.0 * 0.5))
	var early := st.player.arrows
	await frames(int(half * 60.0) + 6)
	# Assert
	eq(early, 5, "not yet loosed a moment after the tap")
	eq(st.player.arrows, 4, "loosed once the string was half back")
	await _clear(st)


func test_an_empty_quiver_gives_way_to_the_next_weapon() -> void:
	# Arrange: one arrow left, and a sword at his side.
	var st := _stage(["sword"])
	st.player.give_bow(1)
	await frames(3)
	eq(st.player.current_weapon(), "bow", "the bow in hand")
	# Act
	Input.action_press(&"attack")
	await frames(2)
	Input.action_release(&"attack")
	await frames(90)
	# Assert
	eq(st.player.arrows, 0, "the quiver is empty")
	eq(st.player.current_weapon(), "sword", "the sword taken up")
	await _clear(st)


func test_the_bow_is_held_in_both_hands_with_the_arrow_on_the_string() -> void:
	# Arrange
	var st := _stage(["sword"])
	# Act
	st.player.give_bow(3)
	await frames(30)
	# Assert
	eq(st.player.viewmodel.action, &"bow", "both hands on the bow")
	check(st.player.viewmodel.nocked, "an arrow on the string")
	await _clear(st)
