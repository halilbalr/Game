extends TestCase
## Odysseus at his post on the ship (src/sea/helm_view.gd): at the helm his
## whole body is drawn, both hands on the tiller's grips, and the screen is
## over his shoulder; View gives the screen back to his own eyes.

## How near a hand must be to its grip (m).
const GRIP_TOLERANCE := 0.15
const SETTLE := 20


class Stage:
	var root: Node3D
	var player: Player
	var ship: Ship
	var view: HelmView


## The player aboard at the helm, as SeaMission.board puts him.
func _stage() -> Stage:
	var st := Stage.new()
	st.root = Node3D.new()
	tree.root.add_child(st.root)
	st.ship = Ship.new()
	st.root.add_child(st.ship)
	var battle := Battlefield.new()
	st.root.add_child(battle)
	st.player = Player.new()
	st.player.battle = battle
	st.player.configure("odysseus", Data.characters["roles"]["odysseus"])
	st.root.add_child(st.player)
	battle.player = st.player
	st.player.riding = true
	st.player.move_enabled = false
	st.player.reparent(st.ship.helm, false)
	st.player.position = Vector3.ZERO
	st.player.rotation = Vector3.ZERO
	st.player.set_action(&"helm", st.ship.tiller)
	st.player.camera.make_current()
	st.view = HelmView.new()
	st.root.add_child(st.view)
	st.view.setup(st.player, st.ship)
	return st


func _settle() -> void:
	for i in SETTLE:
		await tree.process_frame


func test_at_the_helm_his_body_is_drawn_and_seen_over_his_shoulder() -> void:
	# Arrange
	HelmView.third = true
	var st := _stage()
	# Act
	await _settle()
	# Assert
	check(st.view.showing(), "his body is drawn at the helm")
	check(tree.root.get_camera_3d() == st.view.camera, "the screen is over his shoulder")
	var to_head := st.view.figure.head_position() - st.view.camera.global_position
	check(to_head.length() > 1.5 and to_head.length() < 5.0, "the camera a few paces from him (%.1f m)" % to_head.length())
	check(not st.player.combat_enabled, "no fighting hand at the tiller")
	st.root.queue_free()


func test_both_his_hands_are_on_the_tiller_grips() -> void:
	# Arrange
	HelmView.third = true
	var st := _stage()
	# Act
	await _settle()
	# Assert
	var hands := st.view.figure.grip_points()
	var grip_l := (st.ship.tiller.get_node("GripL") as Node3D).global_position
	var grip_r := (st.ship.tiller.get_node("GripR") as Node3D).global_position
	check(hands[0].distance_to(grip_l) < GRIP_TOLERANCE, "left hand %.2f m off its grip" % hands[0].distance_to(grip_l))
	check(hands[1].distance_to(grip_r) < GRIP_TOLERANCE, "right hand %.2f m off its grip" % hands[1].distance_to(grip_r))
	for left: bool in [true, false]:
		check(st.view.figure.hand_back(left).y > 0.6, "his %s hand lies over the bar" % ("left" if left else "right"))
	st.root.queue_free()


func test_his_hands_stay_on_the_bar_as_a_wave_throws_her() -> void:
	# (They used to follow a frame behind.)
	HelmView.third = true
	var st := _stage()
	await _settle()
	st.ship.set_physics_process(false)
	var grip := st.ship.tiller.get_node("GripL") as Node3D
	await tree.process_frame
	var off := 0.0
	for i in 8:
		st.ship.global_position.y += 0.1 if i % 2 == 0 else -0.1
		# (The frame that is drawn with her there is over when the next begins.)
		await tree.process_frame
		off = maxf(off, st.view.figure.grip_points()[0].distance_to(grip.to_global(HelmView.BAR)))
	check(off < 0.03, "his hand is %.3f m from the bar at the most" % off)
	st.root.queue_free()


func test_what_he_looks_at_far_off_is_in_the_middle_of_the_screen() -> void:
	# Arrange: his eyes drawn to something 400 m off, as the Sirens' song
	# draws them through a view narrowed to a few degrees.
	HelmView.third = true
	var st := _stage()
	await _settle()
	var away := 400.0
	st.view.focus = away
	st.view.camera.fov = 3.0
	var look := -st.player.camera.global_basis.z
	# Act
	await _settle()
	# Assert: from over his shoulder that thing is in the middle of the view,
	# not off toward its edge.
	var far := st.view.figure.head_position() + look * away
	var at := st.view.camera.unproject_position(far)
	var half := st.view.camera.get_viewport().get_visible_rect().size * 0.5
	var off := (at - half) / half.y
	check(off.length() < 0.05, "%.0f m off along his look it shows %.2f half-screens from the middle" % [away, off.length()])
	st.root.queue_free()


func test_view_gives_the_screen_back_to_his_own_eyes() -> void:
	# Arrange
	HelmView.third = true
	var st := _stage()
	await _settle()
	var press := InputEventAction.new()
	press.action = &"toggle_view"
	press.pressed = true
	# Act
	tree.root.push_input(press)
	await _settle()
	# Assert
	check(not HelmView.third, "the choice is his own eyes now")
	check(not st.view.showing(), "his body is not drawn over his own eyes")
	check(tree.root.get_camera_3d() == st.player.camera, "the screen is his own eyes")
	check(st.player.combat_enabled, "his hands are his own again")
	HelmView.third = true
	st.root.queue_free()


func test_under_way_the_camera_keeps_clear_of_the_high_stern() -> void:
	# Arrange
	HelmView.third = true
	var st := _stage()
	await _settle()
	# Act: she runs at eight metres a second.
	for i in SETTLE * 2:
		st.ship.global_position -= st.ship.global_basis.z * 8.0 / 60.0
		st.view.call("_follow", 1.0 / 60.0)
	# Assert
	var at := st.ship.to_local(st.view.camera.global_position)
	check(at.z <= st.ship.stern_clear + 0.05, "%.2f m aft of amidships, the stern rises at %.2f" % [at.z, st.ship.stern_clear])
	st.root.queue_free()


func test_he_turns_from_the_tiller_to_one_he_calls_to() -> void:
	# Arrange: a voice astern on his left, and the player looking with his own eyes.
	HelmView.third = false
	var st := _stage()
	st.player.staged = true
	st.view.calls_to = Vector3(-30.0, 5.0, 60.0)
	# Act
	await _settle()
	# Assert
	check(st.view.showing(), "a film shows him at his post")
	check(st.view.figure.rotation.y > 0.8, "turned to his left (%.2f)" % st.view.figure.rotation.y)
	check(st.view.figure.reach_l == null and st.view.figure.reach_r != null, "one hand still on the tiller")
	HelmView.third = true
	st.root.queue_free()
