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
