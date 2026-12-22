extends TestCase
## Synthetic fingers on the touch layout: the stick walks, a drag turns the
## view, the buttons strike and raise the shield, and a drag never strikes.

const SETTLE := 6
const WALK_FRAMES := 60
const STICK_START := Vector2(220, 820)
const LOOK_START := Vector2(1150, 420)


class Stage:
	var root: Node3D
	var player: Player
	var touch: TouchControls


func _stage() -> Stage:
	Game.mobile = true
	Game._prepare_for_touch()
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
	var battle := Battlefield.new()
	st.root.add_child(battle)
	st.player = Player.new()
	st.player.battle = battle
	st.player.configure("hector", Data.characters["roles"]["hector"])
	st.root.add_child(st.player)
	battle.player = st.player
	st.player.global_position = Vector3(0, 0.1, 0)
	st.touch = TouchControls.new()
	st.touch.player = st.player
	st.root.add_child(st.touch)
	return st


func _clear(st: Stage) -> void:
	if is_instance_valid(st.touch):
		st.touch._release_all()
	st.root.queue_free()
	Game.mobile = false
	await frames(2)


## Events reach the engine in window pixels and are mapped to the canvas by
## the stretch transform. Tests think in canvas units, so map the other way.
func _to_window(canvas_pos: Vector2) -> Vector2:
	return tree.root.get_final_transform() * canvas_pos


func _touch(index: int, pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = index
	ev.position = _to_window(pos)
	ev.pressed = pressed
	Input.parse_input_event(ev)


func _drag(index: int, from: Vector2, to: Vector2) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = index
	ev.position = _to_window(to)
	ev.relative = _to_window(to) - _to_window(from)
	Input.parse_input_event(ev)


func test_stick_pushed_forward_walks_the_player_forward() -> void:
	var st := _stage()
	await frames(SETTLE)
	_touch(0, STICK_START, true)
	_drag(0, STICK_START, STICK_START + Vector2(0, -70))
	await frames(WALK_FRAMES)
	check(st.player.global_position.z < -1.0, "player should have walked forward, z = %f" % st.player.global_position.z)
	check(Input.is_action_pressed(&"move_forward"))
	_touch(0, STICK_START + Vector2(0, -70), false)
	await frames(SETTLE)
	check(not Input.is_action_pressed(&"move_forward"), "lifting the thumb stops the walk")
	await _clear(st)


func test_lifting_the_thumb_while_paused_still_stops_the_walk() -> void:
	# Arrange: walking forward on the stick.
	var st := _stage()
	await frames(SETTLE)
	_touch(0, STICK_START, true)
	_drag(0, STICK_START, STICK_START + Vector2(0, -70))
	await frames(SETTLE)
	# Act: the game pauses (the menu, a checkpoint chosen), the thumb lifts
	# meanwhile, and play goes on.
	tree.paused = true
	_touch(0, STICK_START + Vector2(0, -70), false)
	await frames(3)
	tree.paused = false
	await frames(SETTLE)
	# Assert
	check(not Input.is_action_pressed(&"move_forward"), "no walk left behind by the pause")
	await _clear(st)


func test_a_lost_release_does_not_leave_the_stick_stuck() -> void:
	# Arrange: the stick held forward, and its release never arrives (a
	# browser that drops it, a switch of app).
	var st := _stage()
	await frames(SETTLE)
	_touch(0, STICK_START, true)
	_drag(0, STICK_START, STICK_START + Vector2(0, -70))
	await frames(SETTLE)
	# Act: the next thumb down on the stick comes with the same finger index.
	_touch(0, STICK_START, true)
	await frames(2)
	_touch(0, STICK_START, false)
	await frames(SETTLE)
	# Assert: that thumb took the stick back, and lifting it stopped the walk.
	check(not Input.is_action_pressed(&"move_forward"), "the stick answers again and the walk stops")
	await _clear(st)


func test_leaving_the_screen_lets_go_of_everything() -> void:
	# Arrange
	var st := _stage()
	await frames(SETTLE)
	_touch(0, STICK_START, true)
	_drag(0, STICK_START, STICK_START + Vector2(0, -70))
	await frames(SETTLE)
	# Act: the controls go (a mission swapped for another, a checkpoint).
	st.touch.queue_free()
	await frames(2)
	# Assert
	check(not Input.is_action_pressed(&"move_forward"), "nothing held after the controls are gone")
	await _clear(st)


func test_stick_pushed_to_its_rim_runs() -> void:
	var st := _stage()
	await frames(SETTLE)
	_touch(0, STICK_START, true)
	_drag(0, STICK_START, STICK_START + Vector2(0, -TouchControls.STICK_RADIUS * 1.2))
	await frames(SETTLE)
	check(Input.is_action_pressed(&"sprint"))
	_touch(0, STICK_START, false)
	await _clear(st)


func test_drag_on_the_right_turns_the_view() -> void:
	var st := _stage()
	await frames(SETTLE)
	var before := st.player.rotation.y
	_touch(1, LOOK_START, true)
	_drag(1, LOOK_START, LOOK_START + Vector2(100, 0))
	await frames(SETTLE)
	near(st.player.rotation.y, before - 100.0 * TouchControls.LOOK_SPEED, 0.01, "dragging right turns right")
	_touch(1, LOOK_START + Vector2(100, 0), false)
	await _clear(st)


func test_drag_through_a_narrowed_view_turns_less() -> void:
	# Arrange: the view narrowed to a fifth, as the Sirens' song draws it in.
	var st := _stage()
	await frames(SETTLE)
	st.player.look_scale = 0.2
	var before := st.player.rotation.y
	# Act
	_touch(1, LOOK_START, true)
	_drag(1, LOOK_START, LOOK_START + Vector2(100, 0))
	await frames(SETTLE)
	# Assert
	near(st.player.rotation.y, before - 100.0 * TouchControls.LOOK_SPEED * 0.2, 0.002,
		"a narrowed view turns a fifth as far")
	_touch(1, LOOK_START + Vector2(100, 0), false)
	await _clear(st)


func test_drag_to_look_does_not_strike() -> void:
	var st := _stage()
	await frames(SETTLE)
	_touch(1, LOOK_START, true)
	_drag(1, LOOK_START, LOOK_START + Vector2(60, 20))
	await frames(SETTLE)
	check(not st.player.viewmodel.is_busy(), "a look-drag must not start an attack")
	_touch(1, LOOK_START, false)
	await _clear(st)


func test_strike_tapped_starts_a_light_blow() -> void:
	var st := _stage()
	await frames(SETTLE)
	var pos := st.touch._button_centre("strike")
	_touch(2, pos, true)
	await frames(3)
	_touch(2, pos, false)
	await frames(SETTLE)
	check(st.player.viewmodel.is_busy(), "tapping STRIKE should start an attack")
	check(not st.player._attack_heavy, "a tap is a light blow")
	await _clear(st)


func test_strike_held_then_released_starts_a_heavy_blow() -> void:
	var st := _stage()
	await frames(SETTLE)
	var pos := st.touch._button_centre("strike")
	_touch(2, pos, true)
	# Well past the heavy threshold (0.32 s) at 60 physics ticks a second.
	await frames(36)
	check(not st.player.viewmodel.is_busy(), "nothing is thrown while STRIKE is held")
	_touch(2, pos, false)
	await frames(SETTLE)
	check(st.player.viewmodel.is_busy(), "releasing STRIKE should start the attack")
	check(st.player._attack_heavy, "a held STRIKE is a heavy blow")
	await _clear(st)


func test_shield_button_holds_and_releases_the_block() -> void:
	var st := _stage()
	await frames(SETTLE)
	var pos := st.touch._button_centre("shield")
	_touch(3, pos, true)
	await frames(SETTLE)
	check(st.player.blocking, "holding SHIELD raises the shield")
	_touch(3, pos, false)
	await frames(SETTLE)
	check(not st.player.blocking, "lifting the thumb lowers it")
	await _clear(st)


func test_crouch_while_running_is_a_slide_and_he_is_up_again_after() -> void:
	# Arrange: the stick pushed to its edge.
	var st := _stage()
	await frames(SETTLE)
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	await frames(20)
	check(st.player.is_sprinting(), "he runs")
	# Act
	var pos := st.touch._button_centre("crouch")
	_touch(3, pos, true)
	await frames(2)
	_touch(3, pos, false)
	await frames(6)
	# Assert
	check(float(st.player.get("_slide_left")) > 0.0, "he slides")
	await frames(60)
	check(not st.player.crouching, "and stands again of himself")
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	await _clear(st)


func test_crouch_button_toggles() -> void:
	var st := _stage()
	await frames(SETTLE)
	var pos := st.touch._button_centre("crouch")
	_touch(4, pos, true)
	_touch(4, pos, false)
	await frames(SETTLE)
	check(st.player.crouching, "first tap crouches")
	_touch(4, pos, true)
	_touch(4, pos, false)
	await frames(SETTLE)
	check(not st.player.crouching, "second tap stands")
	await _clear(st)


func test_buttons_all_sit_inside_a_phone_screen() -> void:
	var st := _stage()
	await frames(SETTLE)
	var size := st.touch._size()
	for id: String in TouchControls.BUTTONS:
		var c := st.touch._button_centre(id)
		var r: float = TouchControls.BUTTONS[id][1]
		check(c.x - r >= 0.0 and c.x + r <= size.x and c.y - r >= 0.0 and c.y + r <= size.y, "%s is off screen" % id)
	# No two buttons that can be shown together may overlap.
	var ids := TouchControls.BUTTONS.keys()
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			if _share_place(ids[i], ids[j]):
				continue
			var gap := st.touch._button_centre(ids[i]).distance_to(st.touch._button_centre(ids[j]))
			check(gap > (TouchControls.BUTTONS[ids[i]][1] as float) + (TouchControls.BUTTONS[ids[j]][1] as float),
				"%s overlaps %s" % [ids[i], ids[j]])
	await _clear(st)


## An iPhone held sideways: 956 x 440 points, drawn at the phone interface
## scale of 1.7 over a 1080-unit-high design.
const PHONE_SCREEN := Vector2(1380.0, 635.0)


func test_phone_buttons_fit_a_phone_held_sideways_without_touching() -> void:
	# Arrange: every button of the phone layout as a circle on that screen.
	var circles := {}
	for id: String in TouchControls.PHONE_OFFSETS:
		circles[id] = [PHONE_SCREEN + (TouchControls.PHONE_OFFSETS[id][0] as Vector2), TouchControls.PHONE_OFFSETS[id][1] as float]
	check(circles.size() == TouchControls.BUTTONS.size(), "every button has a phone position")
	# Fixed furniture they must stay clear of: the resting stick, Pause, Skip.
	var stick := [Vector2(170.0, PHONE_SCREEN.y - 160.0), TouchControls.STICK_RADIUS]
	var pause := [Vector2(PHONE_SCREEN.x - 64.0, 62.0), 34.0]
	var skip := Rect2(PHONE_SCREEN.x - 276.0, 30.0, 160.0, 64.0)
	# Assert.
	var ids := circles.keys()
	for i in ids.size():
		var c: Vector2 = circles[ids[i]][0]
		var r: float = circles[ids[i]][1]
		check(c.x - r >= 0.0 and c.x + r <= PHONE_SCREEN.x and c.y - r >= 0.0 and c.y + r <= PHONE_SCREEN.y, "%s is off screen" % ids[i])
		# 45 units is 5.2 mm on a 6.9-inch phone: a button at least 10 mm across.
		check(r >= 45.0, "%s is too small to hit" % ids[i])
		check(c.distance_to(stick[0]) > r + (stick[1] as float), "%s sits on the stick" % ids[i])
		check(c.distance_to(pause[0]) > r + (pause[1] as float), "%s sits on Pause" % ids[i])
		check(not skip.grow(r).has_point(c), "%s sits on Skip" % ids[i])
		for j in range(i + 1, ids.size()):
			if _share_place(ids[i], ids[j]):
				continue
			check(c.distance_to(circles[ids[j]][0]) > r + (circles[ids[j]][1] as float), "%s overlaps %s" % [ids[i], ids[j]])


## True for two buttons that take one place and are never shown together.
func _share_place(a: String, b: String) -> bool:
	return TouchControls.SHARES_PLACE.get(a, "") == b or TouchControls.SHARES_PLACE.get(b, "") == a


func test_look_drag_with_two_thumbs_down_turns_by_the_distance_moved() -> void:
	# Arrange: one thumb on the stick, one looking. In a browser the engine
	# measures a drag from whichever finger came first in the previous touch
	# event, so with two thumbs down the relative it reports can be hundreds
	# of pixels off. The position it reports is always right.
	var st := _stage()
	await frames(SETTLE)
	_touch(0, STICK_START, true)
	_touch(1, LOOK_START, true)
	await frames(2)
	var yaw_before := st.player.rotation.y
	var moved_to := LOOK_START + Vector2(10, 0)
	# Act: the looking thumb moves 10 units right; the event claims it came
	# from where the stick thumb is.
	var ev := InputEventScreenDrag.new()
	ev.index = 1
	ev.position = _to_window(moved_to)
	ev.relative = _to_window(moved_to) - _to_window(STICK_START)
	Input.parse_input_event(ev)
	await frames(2)
	# Assert
	var expected := -10.0 * TouchControls.LOOK_SPEED * float(Game.settings.get("mouse_sensitivity", 1.0))
	var turned := st.player.rotation.y - yaw_before
	check(absf(turned - expected) < 0.002, "turned %.4f rad, expected %.4f" % [turned, expected])
	_touch(1, moved_to, false)
	_touch(0, STICK_START, false)
	await _clear(st)


## Puts an Achaean (Hector's enemy) at [param at], holding his ground.
func _foe(st: Stage, at: Vector3) -> Node3D:
	# Aware of the hero: a blow at an unaware man's back within reach would be
	# a silent takedown, not the blow these tests aim.
	var foe := st.player.battle.spawn("achaean_spearman", at, 0.0, {"hold": true, "engage_range": 0.0, "aware": true})
	await frames(2)
	return foe


func _walk_and_measure_turn(st: Stage) -> float:
	var yaw_before := st.player.rotation.y
	Input.action_press(&"move_forward")
	await frames(30)
	Input.action_release(&"move_forward")
	return st.player.rotation.y - yaw_before


func test_aim_assist_turns_the_view_toward_a_man_near_the_crosshair() -> void:
	# Arrange: a man ten degrees right of the line of sight, five metres off.
	var st := _stage()
	await frames(SETTLE)
	Game.settings["aim_assist"] = true
	await _foe(st, Vector3(0.85, 0.1, -4.9))
	# Act: walk toward him for half a second.
	var turned := await _walk_and_measure_turn(st)
	# Assert: the view turned right (yaw decreases), by a little.
	check(turned < -0.01, "turned %.3f rad toward him" % turned)
	check(turned > -0.2, "a nudge, not a snap (%.3f rad)" % turned)
	await _clear(st)


func test_aim_assist_off_leaves_the_view_alone() -> void:
	var st := _stage()
	await frames(SETTLE)
	Game.settings["aim_assist"] = false
	await _foe(st, Vector3(0.85, 0.1, -4.9))
	var turned := await _walk_and_measure_turn(st)
	check(absf(turned) < 0.001, "no turn with the assist off (%.4f rad)" % turned)
	Game.settings["aim_assist"] = true
	await _clear(st)


func test_a_blow_turns_the_last_few_degrees_onto_the_man_in_reach() -> void:
	# Arrange: a man about 11 degrees right, inside a spear's reach.
	var st := _stage()
	await frames(SETTLE)
	Game.settings["aim_assist"] = true
	var foe := await _foe(st, Vector3(0.4, 0.1, -2.1))
	var off_before := absf(st.player._aim_error(st.player._assist_point(foe)).x)
	# Act: a quick blow, standing still.
	var pos := st.touch._button_centre("strike")
	_touch(2, pos, true)
	await frames(2)
	_touch(2, pos, false)
	await frames(20)
	# Assert: the crosshair has come round onto him.
	var off_after := absf(st.player._aim_error(st.player._assist_point(foe)).x)
	check(off_before > 0.12, "started %.3f rad off" % off_before)
	check(off_after < 0.05, "ended %.3f rad off" % off_after)
	await _clear(st)
