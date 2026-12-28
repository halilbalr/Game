extends TestCase
## Scenes as film: a line is cut into pictures of the people in it, the hero
## is seen as others see him and never through his own eyes, and while the
## story's camera is out nobody walks or strikes. The choice of pictures is
## unit-tested in tests/unit/missions/coverage_test.gd.


class Stage:
	var m: Mission
	var other: Humanoid


## A bare mission: the hero (as Hector) and Andromache, [param apart] metres
## from each other on an open floor, in a scene.
func _stage(apart: float = 2.0) -> Stage:
	var st := Stage.new()
	var m := Mission.new()
	st.m = m
	m.id = "gate"
	m.hero = "hector"
	m.set_process(false)
	# The nodes a mission is made of, without the city of Troy round them.
	m.battle = Battlefield.new()
	m.player = Player.new()
	m.player.battle = m.battle
	m.player.configure("hector", Data.characters["roles"]["hector"])
	m.battle.player = m.player
	m.cinema = Cinema.new()
	m.cinema.battle = m.battle
	m.double = HeroDouble.new()
	var root := Node3D.new()
	root.name = "FilmStage"
	tree.root.add_child(root)
	for n: Node in [m.battle, m.player, m.cinema, m.double]:
		root.add_child(n)
	m.double.setup(m.player, "hector")
	m.player.camera.make_current()
	var holder := Node3D.new()
	root.add_child(holder)
	holder.position = Vector3(0, 0, -apart)
	holder.rotation.y = PI
	st.other = Humanoid.new()
	holder.add_child(st.other)
	st.other.setup("andromache", Data.characters["outfits"]["andromache"], 0, "")
	m._scene = true
	m._film_turn = 0
	return st


func _clear(st: Stage) -> void:
	st.m.player.get_parent().queue_free()
	st.m.free()
	await frames(2)


func test_a_line_is_cut_into_pictures_and_the_hero_is_in_them() -> void:
	# Arrange
	var st := _stage()
	await frames(3)
	check(not st.m.double.visible, "through his own eyes he is not drawn")
	# Act: Andromache speaks for nine seconds.
	st.m._frame_speaker(st.other, 9.0, &"sad", "andromache_1")
	await frames(2)
	# Assert
	check(st.m.cinema.is_rolling(), "the camera rolls")
	eq(st.m.cinema._queue.size(), 2, "two more pictures wait to be cut in")
	check(st.m.double.visible, "the hero stands in the picture")
	near(st.m.double.global_position.distance_to(st.m.player.global_position), 0.0, 0.05, "where the player stands")
	# Act: the scene ends.
	st.m.scene_end()
	for i in 2:
		await tree.process_frame
	check(not st.m.double.visible, "back behind his own eyes, he is gone")
	check(not st.m.cinematic, "and the controls are his")
	await _clear(st)


func test_the_hero_is_filmed_as_he_speaks() -> void:
	var st := _stage()
	await frames(3)
	var me := st.m.hero_figure()
	check(me != null and st.m._is_hero("Hector"), "he is known by his name")
	st.m._frame_speaker(me, 3.0, &"stern", "hector_1")
	await frames(2)
	var cam := st.m.cinema.camera
	check(cam.is_current(), "the story's camera holds the screen")
	var to := me.head_position() - cam.global_position
	check((-cam.global_basis.z).angle_to(to) < deg_to_rad(cam.fov * 0.6), "his face is in the picture")
	await _clear(st)


func test_a_mission_may_keep_a_line_in_the_heros_own_eyes() -> void:
	var st := _stage()
	st.m.data = {"shots": {"held": "eyes"}}
	await frames(3)
	st.m._frame_speaker(st.other, 6.0, &"sad", "held")
	check(not st.m.cinema.is_rolling(), "no picture is cut to")
	await _clear(st)


func test_while_the_camera_is_out_the_hero_neither_walks_nor_is_struck() -> void:
	var st := _stage()
	await frames(3)
	var before := st.m.player.health
	st.m.cinematic = true
	st.m.player.receive_hit(null, 40.0, 1.2, Vector3(0, 0, 1))
	eq(st.m.player.health, before, "no blow reaches him")
	check(st.m.player.staged and st.m.battle.staging, "and nobody strikes at him")
	st.m.cinematic = false
	check(not st.m.player.staged and not st.m.battle.staging, "until the picture is his own again")
	await _clear(st)


func test_a_film_ends_in_the_eyes_that_are_the_players_then() -> void:
	# (Odysseus stepped ashore in Hades while the film ran, and the player saw
	# the rest of the episode from the ship: it had gone back to the camera it
	# took the screen from.)
	var cinema := Cinema.new()
	tree.root.add_child(cinema)
	var helm := Camera3D.new()
	var ashore := Camera3D.new()
	for eye: Camera3D in [helm, ashore]:
		tree.root.add_child(eye)
	var now := [helm]
	cinema.view = func() -> Camera3D: return now[0]
	helm.make_current()
	var picture := {"from": Vector3(0, 1.6, -1.4), "to": Vector3(0, 1.6, -1.3), "look_from": Vector3(0, 1.6, 0), "look_to": Vector3(0, 1.6, 0),
		"seconds": 2.0, "fov": 23.0}
	# Act: he leaves the helm while it runs.
	cinema.sequence([picture])
	eq(tree.root.get_camera_3d(), cinema.camera, "the film has the screen")
	now[0] = ashore
	cinema.cut()
	# Assert
	eq(tree.root.get_camera_3d(), ashore, "he sees where he is")
	# And with the first camera gone altogether.
	helm.make_current()
	cinema.sequence([picture])
	helm.free()
	cinema.cut()
	eq(tree.root.get_camera_3d(), ashore, "whatever became of the other")
	ashore.free()
	cinema.free()


func test_every_mission_says_whose_eyes_the_screen_belongs_to() -> void:
	var script := FileAccess.get_file_as_string("res://src/missions/mission.gd")
	check(script.contains("cinema.view = view_camera"), "a film asks the mission")
	check(script.contains("cinema.ground = lens_floor"), "and it knows the ground")


func test_no_picture_is_taken_from_under_the_ground() -> void:
	# (Menelaus dragged Paris down a slope, and the grass was seen from its roots.)
	var cinema := Cinema.new()
	tree.root.add_child(cinema)
	cinema.ground = func(x: float, _z: float) -> float: return x * 0.5
	# Act: from beside a man, up the slope from him.
	cinema.sequence([{"from": Vector3(4, 0.4, 0), "to": Vector3(4, 0.4, 0), "look_from": Vector3(0, 1.6, 0), "look_to": Vector3(0, 1.6, 0),
		"seconds": 2.0, "fov": 40.0}])
	# Assert
	check(cinema.camera.global_position.y > 2.05, "over the ground beside him (%.2f)" % cinema.camera.global_position.y)
	cinema.sequence([{"from": Vector3(-4, 1.4, 0), "to": Vector3(-4, 1.4, 0), "look_from": Vector3(0, 1.6, 0), "look_to": Vector3(0, 1.6, 0),
		"seconds": 2.0, "fov": 40.0}])
	near(cinema.camera.global_position.y, 1.4, 0.1, "and where it was planned when nothing is in the way")
	cinema.sequence([{"from": Vector3(0, -60, 0), "to": Vector3(0, -60, 0), "look_from": Vector3(1, -60, 0), "look_to": Vector3(1, -60, 0),
		"seconds": 2.0, "fov": 40.0}])
	near(cinema.camera.global_position.y, -60.0, 0.1, "a place of its own, far below, is left where it is")
	cinema.free()


func test_a_close_up_leaves_the_spear_out_and_gives_it_back() -> void:
	# Arrange
	var cinema := Cinema.new()
	tree.root.add_child(cinema)
	var man := Humanoid.new()
	tree.root.add_child(man)
	man.setup("menelaus", Data.characters["outfits"]["menelaus"], 0, "spear")
	var weapon: MeshInstance3D = man.get("_weapon")
	check(man.shaft().size() == 2, "a spear has two ends")
	var picture := {"from": Vector3(0, 1.6, -1.4), "to": Vector3(0, 1.6, -1.3), "look_from": Vector3(0, 1.6, 0), "look_to": Vector3(0, 1.6, 0),
		"seconds": 2.0, "fov": 23.0, "bare": man}
	# Act and assert
	cinema.sequence([picture])
	eq(weapon.layers, 0, "not seen in the picture")
	cinema.cut()
	eq(weapon.layers, 1, "and back in his hand after it")
	man.free()
	cinema.free()


func test_a_man_shut_in_from_the_front_is_filmed_from_where_he_can_be_seen() -> void:
	# Arrange: a wall a step before her face, wider than a camera steps aside.
	var st := _stage(6.0)
	var wall := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(5.0, 6.0, 0.2)
	cs.shape = box
	wall.add_child(cs)
	st.m.player.get_parent().add_child(wall)
	wall.global_position = st.other.global_position + Vector3(0, 1.5, 0.6)
	await frames(3)
	var her: Dictionary = st.m._cast(st.other)
	st.m._film_side = 1.0
	# Act
	var picture: Dictionary = st.m._picture(&"close", st.other, null, her, {})
	# Assert
	check(not picture.is_empty(), "she is still filmed")
	if not picture.is_empty():
		check(st.m._in_view(picture["from"], her["head"], [st.other]), "with nothing between")
		eq(picture["follow"], st.other)
	await _clear(st)


func test_a_shield_lowered_for_the_film_is_raised_when_the_scene_ends() -> void:
	# Arrange: a voice from nowhere tells of an armed man, who eases his shield.
	var st := _stage()
	st.other.look["shield"] = "round"
	st.m.data = {"shots": {"told": "medium:Andromache"}}
	await frames(3)
	# Act
	st.m._frame_speaker(null, 4.0, &"stern", "told")
	var eased := st.other.at_ease
	st.m.scene_end()
	# Assert
	check(eased, "lowered while he is filmed")
	check(not st.other.at_ease, "and up again for the fight")
	await _clear(st)


func test_the_lamp_is_held_by_the_face_however_far_the_camera() -> void:
	# Arrange
	var st := _stage()
	await frames(3)
	var head := st.other.head_position()
	var far := {"from": head + Vector3(0, 0, 7), "to": head + Vector3(0, 0, 7), "look_from": head, "look_to": head,
		"fov": 30.0, "seconds": 4.0, "follow": st.other}
	# Act
	st.m.cinema.sequence([far])
	await tree.process_frame
	await tree.process_frame
	# Assert
	var lamp: OmniLight3D = st.m.cinema._face_light
	check(lamp.visible)
	check(lamp.global_position.distance_to(head) < 1.5, "%.2f m from her face" % lamp.global_position.distance_to(head))
	st.m.cinema.cut()
	await _clear(st)


func test_the_hero_set_down_for_a_scene_is_filmed_where_he_now_stands() -> void:
	# Arrange: he is already in the picture, somewhere else.
	var st := _stage(30.0)
	st.m.world = null
	st.m.double.visible = true
	st.m.double.stand()
	await frames(2)
	# Act
	st.m.player.global_position = st.other.global_position + Vector3(0, 0, 1.7)
	st.m.stage_hero(st.other.get_parent() as Node3D, 1.7)
	# Assert
	var off := st.m.hero_figure().head_position() - st.other.global_position
	check(Vector2(off.x, off.z).length() < 2.6, "face to face (%.1f m)" % Vector2(off.x, off.z).length())
	await _clear(st)


func test_a_speakers_line_can_be_given_one_kind_of_picture() -> void:
	# Arrange: a line long enough for three.
	var st := _stage()
	st.m.data = {"shots": {"plea": "close"}}
	await frames(3)
	# Act
	st.m._frame_speaker(st.other, 9.0, &"sad", "plea")
	# Assert
	eq(st.m.cinema._queue.size(), 0, "one picture, and no cut")
	eq(st.m.cinema._shot.get("kind"), &"close")
	st.m.cinema.cut()
	await _clear(st)


func test_a_spearman_is_filmed_from_the_side_his_spear_leaves_free() -> void:
	# Arrange: he has yet to raise the spear upright, as he does to speak.
	var st := _stage(6.0)
	var man := Humanoid.new()
	st.other.get_parent().add_child(man)
	st.other.visible = false
	man.setup("menelaus", (Data.characters["outfits"]["menelaus"] as Dictionary).duplicate(), 0, "spear")
	man.stance = &"guard"
	await frames(3)
	var him: Dictionary = st.m._cast(man)
	# Act
	st.m._film_side = st.m._best_side(him, {}, [man, null])
	var picture: Dictionary = st.m._picture(&"medium", man, null, him, {})
	man.at_ease = true
	for i in 60:
		man._process(1.0 / 30.0)
	# Assert
	var shaft := man.shaft()
	eq(picture["kind"], &"medium")
	check(not Coverage.crosses(shaft[0], shaft[1], picture["from"], man.head_position()), "nothing before his face as it opens")
	check(not Coverage.crosses(shaft[0], shaft[1], picture["to"], man.head_position()), "nor as it ends")
	await _clear(st)


func test_no_spear_is_before_the_face_that_speaks_to_a_friend() -> void:
	# Arrange: two spearmen face to face, near enough to lay a hand on each other.
	var st := _stage(6.0)
	st.other.visible = false
	var men: Array[Humanoid] = []
	for i in 2:
		var stand := Node3D.new()
		st.other.get_parent().add_child(stand)
		stand.global_position = Vector3(0.0, 0.0, -0.8 + 1.6 * i)
		stand.rotation.y = PI * (1 - i)
		var man := Humanoid.new()
		stand.add_child(man)
		man.setup("menelaus", (Data.characters["outfits"]["menelaus"] as Dictionary).duplicate(), i, "spear")
		man.stance = &"idle"
		man.at_ease = true
		for k in 60:
			man._process(1.0 / 30.0)
		men.append(man)
	await frames(2)
	for apart: float in [1.0, 1.3, 1.6, 2.0, 2.5]:
		(men[1].get_parent() as Node3D).global_position.z = -0.8 + apart
		var him: Dictionary = st.m._cast(men[0])
		var other: Dictionary = st.m._cast(men[1])
		st.m._film_side = st.m._best_side(him, other, men)
		for kind: StringName in [&"close", &"medium", &"over"]:
			# Act
			var taken: Array[Dictionary] = [st.m._picture(kind, men[0], men[1], him, other),
				st.m.portrait(kind, men[0], 1.0, 1.0, men[1]), st.m.portrait(kind, men[0], 1.0, -1.0, men[1])]
			# Assert
			if kind == &"close":
				for picture in taken:
					check(picture.get("bare") == men[0], "at %.1f m: his own spear is left out of a close picture" % apart)
			for i in taken.size():
				for man in men:
					if taken[i].get("bare") == man:
						continue
					var shaft := man.shaft()
					for end: String in ["from", "to"]:
						check(not Coverage.crosses(shaft[0], shaft[1], taken[i][end], men[0].head_position()),
							"%s at %.1f m, picture %d: %s spear is out of the way" % [kind, apart, i, "his own" if man == men[0] else "his friend's"])
	await _clear(st)


func test_a_portrait_is_taken_from_the_side_the_shield_leaves_free() -> void:
	# Arrange: he stands behind his shield.
	var st := _stage(6.0)
	st.other.visible = false
	var stand := Node3D.new()
	st.other.get_parent().add_child(stand)
	var man := Humanoid.new()
	stand.add_child(man)
	man.setup("achilles", (Data.characters["outfits"]["achilles"] as Dictionary).duplicate(), 0, "long_spear")
	man.stance = &"guard"
	for k in 60:
		man._process(1.0 / 30.0)
	await frames(2)
	for side: float in [1.0, -1.0]:
		# Act
		man.at_ease = false
		var picture: Dictionary = st.m.portrait(&"medium", man, 1.0, side)
		for k in 60:
			man._process(1.0 / 30.0)
		# Assert
		var disc := man.shield_disc()
		for end: String in ["from", "to"]:
			check(not Coverage.hides(disc[0], disc[1], picture[end], man.head_position()), "asked for from side %.0f: his face is seen over the shield" % side)
	st.m.scene_end()
	check(not man.at_ease, "and he raises it again when the scene is over")
	await _clear(st)


func test_the_face_of_one_who_kneels_to_a_shield_is_seen() -> void:
	# Arrange: one has the other by the knees, who stands over him with his shield.
	var st := _stage(6.0)
	st.other.visible = false
	var folk: Array[Humanoid] = []
	for who: String in ["lycaon", "achilles"]:
		var stand := Node3D.new()
		st.other.get_parent().add_child(stand)
		var man := Humanoid.new()
		stand.add_child(man)
		man.setup(who, (Data.characters["outfits"][who] as Dictionary).duplicate(), 0, "" if who == "lycaon" else "spear")
		folk.append(man)
	folk[0].stance = &"beseech"
	(folk[1].get_parent() as Node3D).global_position = Vector3(0.0, 0.0, -1.12)
	(folk[1].get_parent() as Node3D).rotation.y = PI
	folk[1].at_ease = true
	for man in folk:
		for k in 60:
			man._process(1.0 / 30.0)
	await frames(2)
	for slung: bool in [false, true]:
		folk[1].slung = slung
		for k in 60:
			folk[1]._process(1.0 / 30.0)
		var him: Dictionary = st.m._cast(folk[0])
		var other: Dictionary = st.m._cast(folk[1])
		st.m._film_side = st.m._best_side(him, other, folk)
		for kind: StringName in [&"close", &"medium", &"over"]:
			# Act
			var shot: Dictionary = st.m._picture(kind, folk[0], folk[1], him, other)
			# Assert
			var disc := folk[1].shield_disc()
			for end: String in ["from", "to"]:
				check(not Coverage.hides(disc[0], disc[1], shot[end], folk[0].head_position()),
					"%s, the shield %s: the face is not behind it" % [kind, "on his back" if slung else "on his arm"])
	await _clear(st)


func test_the_hero_speaks_to_the_one_at_his_feet_not_the_one_across_the_room() -> void:
	# Arrange: a woman on her knees before him, and a man standing far behind her.
	var st := _stage(1.2)
	st.other.stance = &"kneel"
	var far := Node3D.new()
	st.other.get_parent().get_parent().add_child(far)
	far.global_position = Vector3(0.1, 0.0, -7.0)
	var man := Humanoid.new()
	far.add_child(man)
	man.setup("telemachus", (Data.characters["outfits"]["telemachus"] as Dictionary).duplicate(), 0, "spear")
	man.stance = &"idle"
	await frames(2)
	st.m._film_last = null
	# Act
	var heard := st.m._hearer(st.m.hero_figure())
	# Assert
	check(heard == st.other, "she hears him")
	# And when she is gone, the man does.
	st.other.visible = false
	check(st.m._hearer(st.m.hero_figure()) == man, "else the one he looks at")
	await _clear(st)


func test_a_follower_stands_still_while_he_is_filmed_and_follows_again_after() -> void:
	# Arrange
	var st := _stage(4.0)
	var man := st.m.battle.spawn("menelaus", Vector3(3.0, 0.0, -4.0), 0.0, {"leader": st.m.player})
	st.m.player.global_position = Vector3(0.0, 0.0, 6.0)
	st.other.visible = false
	await frames(2)
	check(man._travel_velocity(0.02).length() > 0.5, "he follows his leader")
	# Act
	st.m._frame_speaker(man.figure, 4.0, &"calm", "")
	# Assert
	check(man._travel_velocity(0.02).length() < 0.01, "he stands where he speaks")
	st.m.scene_end()
	check(man._travel_velocity(0.02).length() > 0.5, "and follows again when the scene is over")
	await _clear(st)


func test_the_tellers_voice_is_nobodys_in_the_picture() -> void:
	# Arrange: Andromache stands there; nobody has given her a name to be called by.
	var st := _stage()
	await frames(3)
	eq(st.other.called, "", "a figure like most")
	# Act
	var who := Humanoid.speak_as("", 4.0, false, &"neutral", null, "And so the night went by.")
	# Assert
	check(who == null, "no one there speaks the story")
	check(st.other._talk_until <= Game.clock, "and no mouth moves to it")
	await _clear(st)


func test_the_lamp_stands_between_two_who_talk_close_together() -> void:
	# Arrange: she looks into his face from less than a metre.
	var st := _stage(0.9)
	await frames(3)
	var me := st.m.hero_figure()
	st.m.double.stand()
	var a := st.other.head_position()
	var b := me.head_position()
	var lens := b + (b - a).normalized() * 1.0 + Vector3(0.4, 0.1, 0.0)
	# Act: her face, over his shoulder.
	st.m.cinema.lamp = 1.0
	st.m.cinema.sequence([{"from": lens, "to": lens, "look_from": a, "look_to": a, "fov": 40.0, "seconds": 4.0,
		"follow": st.other, "carry": me}])
	await tree.process_frame
	await tree.process_frame
	# Assert
	var lamp: OmniLight3D = st.m.cinema._face_light
	var at := lamp.global_position
	check(at.distance_to(a) < at.distance_to(b), "%.2f m from her, %.2f m from him" % [at.distance_to(a), at.distance_to(b)])
	check((at - b).dot(a - b) > 0.0, "before his face, not on the back of his neck")
	check(lamp.light_energy < 1.0, "and turned down, being so near")
	# Act: alone in the picture she has the whole lamp again.
	st.m.cinema.sequence([{"from": lens, "to": lens, "look_from": a, "look_to": a, "fov": 40.0, "seconds": 4.0,
		"follow": st.other}])
	await tree.process_frame
	await tree.process_frame
	near(lamp.light_energy, 1.0, 0.001, "at its full strength")
	st.m.cinema.cut()
	await _clear(st)


func test_two_who_sit_down_as_the_scene_opens_are_filmed_where_they_sit() -> void:
	# Arrange: both told to sit in the very moment the first line is spoken.
	var st := _stage(1.1)
	await frames(3)
	st.other.stance = &"sit"
	st.m.double.stance = &"sit"
	st.m.player.set_physics_process(false)  # There is no floor here to stand on.
	st.m.data = {"shots": {"foot": "two:Andromache"}}
	# Act
	st.m._frame_speaker(null, 6.0, &"neutral", "foot")
	eq(st.m.cinema._shot.get("kind", &""), &"two", "both are in it")
	for i in 60:
		await tree.process_frame
	# Assert
	var cam := st.m.cinema.camera
	for h: Humanoid in [st.other, st.m.double.figure]:
		check(h.head_position().y < 1.1, "%s sits (%.2f m)" % [h.look.get("id", "?"), h.head_position().y])
		var to := cam.to_local(h.head_position())
		check(absf(atan2(to.y, -to.z)) < deg_to_rad(cam.fov * 0.5), "%s's head is in the picture (%.1f deg of %.1f)" % [
			h.look.get("id", "?"), rad_to_deg(atan2(to.y, -to.z)), cam.fov * 0.5])
	await _clear(st)


func test_a_shot_started_over_another_gives_the_controls_back() -> void:
	# Arrange
	var st := _stage()
	await frames(3)
	check(st.m.player.control_enabled, "the controls are his to begin with")
	# Act: one shot takes the screen from another that has not run out.
	var at := Vector3(3.0, 1.6, 0.0)
	st.m.roll(at, Vector3.ZERO, at, Vector3.ZERO, 30.0)
	await frames(2)
	st.m.roll(-at, Vector3.ZERO, -at, Vector3.ZERO, 30.0)
	await frames(2)
	check(not st.m.player.control_enabled, "while they run they are not")
	st.m.cut()
	await frames(2)
	# Assert
	check(st.m.player.control_enabled, "when the last one is cut he can move again")
	check(not st.m.cinematic, "and strike")
	await _clear(st)


func test_the_cut_back_to_his_own_eyes_never_shows_his_own_neck() -> void:
	# Arrange: he is filmed from the side.
	var st := _stage()
	await frames(3)
	var at := Vector3(3.0, 1.6, 0.0)
	st.m.roll(at, Vector3.UP * 1.4, at, Vector3.UP * 1.4, 30.0)
	await frames(3)
	check(st.m.double.visible, "the film shows him")
	# Act: cut, and he is set down a step back in the same moment.
	st.m.cut()
	st.m.player.global_position += Vector3(0.0, 0.0, 1.0)
	# Assert: what is drawn next is drawn without him.
	check(st.m.player.camera.is_current(), "the picture is his own again")
	check(not st.m.double.visible, "and he does not stand before himself in it")
	await _clear(st)


func test_the_crowd_is_kept_out_from_before_the_lens() -> void:
	# Arrange: a wide floor with a man of the crowd between the lens and her.
	var st := _stage()
	var man := st.m.battle.spawn("trojan_spearman", Vector3(-1.2, 0.0, 0.3), 0.0, {"hold": true, "civilian": true})
	var known := st.m.battle.spawn("hector", Vector3(1.4, 0.0, 0.3), 0.0, {"hold": true, "civilian": true})
	await frames(3)
	var from := Vector3(0.0, 1.6, 2.6)
	var look := Vector3(0.0, 1.6, -2.0)
	# Act: he stands out of the way.
	st.m.film([Mission.pic(from, look, from, look, 6.0)])
	await frames(2)
	check(man.visible, "one who is not in the way is seen")
	# Act: he walks before the lens; so does Hector, whom the story knows.
	man.global_position = Vector3(0.1, 0.0, 0.6)
	known.global_position = Vector3(-0.2, 0.0, 0.2)
	await frames(2)
	# Assert
	check(not man.visible, "one who walks before the lens is left out of the picture")
	check(known.visible, "but a man with a name is not")
	check(Humanoid.find_speaker("trojan") == man.figure or man.figure.passed_over, "and he can still be spoken for")
	# Act
	st.m.scene_end()
	await frames(2)
	check(man.visible, "the scene over, he is there again")
	await _clear(st)


func test_a_hero_put_elsewhere_is_filmed_where_he_is() -> void:
	# Arrange: the scene has him before the lens already.
	var st := _stage()
	await frames(3)
	var from := Vector3(3.0, 1.6, 0.0)
	st.m.film([Mission.pic(from, Vector3(0, 1.6, 0), from, Vector3(0, 1.6, 0), 6.0)])
	await frames(2)
	check(st.m.double.visible, "his double stands in the picture")
	# Act: the story puts him elsewhere, and he speaks in the same moment.
	var there := Vector3(0.0, 0.0, 9.0)
	st.m.place_player(there, 0.0)
	# Assert
	near(st.m.hero_figure().head_position().distance_to(there + Vector3(0, 1.6, 0)), 0.0, 0.4, "his face is where he now stands")
	await _clear(st)


func test_a_picture_yet_to_come_goes_with_the_ship_it_was_planned_on() -> void:
	# Arrange: two pictures of a man aboard a ship that is under way.
	var st := _stage()
	await frames(3)
	var ship := Node3D.new()
	st.m.player.get_parent().add_child(ship)
	var from := Vector3(3.0, 1.6, 0.0)
	st.m.film([Mission.pic(from, Vector3.ZERO, from, Vector3.ZERO, 0.4, 40.0, {"follow": ship, "carry": ship}),
		Mission.pic(from, Vector3.ZERO, from, Vector3.ZERO, 30.0, 40.0, {"follow": ship, "carry": ship})])
	# Act: she has made twenty metres before the second is cut to.
	for i in 40:
		ship.position.z -= 0.5
		await frames(1)
	await frames(30)
	# Assert
	var camera := st.m.cinema.camera
	check(camera.global_position.distance_to(ship.global_position + from) < 1.5, "the camera is beside her: %s" % str(camera.global_position - ship.global_position))
	await _clear(st)


func test_the_camera_never_goes_under_the_sea() -> void:
	# Arrange: a picture of a swimmer taken from beneath the swell.
	var st := _stage()
	await frames(3)
	var water := SeaWorld.new()
	water.sea = Sea.new()
	water.add_child(water.sea)
	st.m.player.get_parent().add_child(water)
	SeaWorld.here = water
	# Act
	st.m.film([Mission.pic(Vector3(2.0, -1.5, 0.0), Vector3.ZERO, Vector3(1.0, -1.2, 0.0), Vector3.ZERO, 30.0, 40.0)])
	# Assert: over the water at every step as it heaves.
	var lowest := 9.0
	for i in 40:
		await frames(1)
		var eye := st.m.cinema.camera.global_position
		lowest = minf(lowest, eye.y - water.sea.height(eye.x, eye.z))
	check(lowest > 0.2, "%.2f m over the water at the least" % lowest)
	SeaWorld.here = null
	await _clear(st)


## A view of a moment's own (the men about the stake, a swimmer's) that is
## gone by the time the story's camera is done with the screen.
func test_the_hero_has_his_eyes_back_when_the_view_he_had_is_gone() -> void:
	for filmed: bool in [true, false]:
		# Arrange
		var st := _stage()
		var hero: Camera3D = st.m.player.camera
		st.m.cinema.view = st.m.view_camera
		var other := Camera3D.new()
		st.m.cinema.get_parent().add_child(other)
		other.make_current()
		# Act: he loses it during a picture, or with none being shown.
		if filmed:
			st.m.cinema.sequence([{"from": Vector3(0, 2, 5), "to": Vector3(0, 2, 5), "look_from": Vector3.ZERO, "look_to": Vector3.ZERO,
				"seconds": 2.0, "fov": 45.0}])
		other.free()
		st.m.cinema.cut()
		await frames(3)
		# Assert
		check(tree.root.get_viewport().get_camera_3d() == hero, "%s: the hero sees again" % ("after a picture" if filmed else "with no picture"))
		_clear(st)


func test_the_mountain_over_the_cave_is_not_the_floor_of_a_picture() -> void:
	var script: GDScript = load("res://src/missions/mission_cyclops.gd")
	var mission: Mission = script.new()
	var at: Vector2 = script.CAVE
	near(mission.lens_floor(at.x, at.y), script.CAVE_FLOOR, 0.01, "in the middle of the cave")
	near(mission.lens_floor(at.x + 3.0, at.y + Cave.FACE_Z), script.CAVE_FLOOR, 0.01, "and in its mouth")
	mission.free()


## A stand-in taken away in the same moment as the hero steps back into his
## own place is gone from the picture already, though not yet from the tree.
func test_one_who_is_being_taken_away_stands_in_nobodys_way() -> void:
	# Arrange: a second figure on the very spot where the hero is filmed.
	var st := _stage()
	st.other.get_parent().queue_free()
	var holder := Node3D.new()
	st.m.player.get_parent().add_child(holder)
	var standing := Humanoid.new()
	holder.add_child(standing)
	standing.setup("hector", Data.characters["outfits"]["hector"], 0, "")
	await frames(3)
	# Act
	holder.queue_free()
	st.m._frame_speaker(st.m.hero_figure(), 4.0, &"angry", "")
	# Assert
	check(st.m.cinema.is_rolling(), "the hero is filmed")
	await _clear(st)
