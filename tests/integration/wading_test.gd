extends TestCase
## Water about a man's legs (River.depth_at, Combat.wade): how deep it is, how
## it slows the hero and his enemies, how the river rises, and what becomes of
## blood spilt in it.

const Z := 300.0

var _root: Node3D
var _battle: Battlefield
var _player: Player


## The Scamander, and in it a floor [param depth] metres under the water.
func _stage(depth: float) -> River:
	_root = Node3D.new()
	tree.root.add_child(_root)
	var course := River.scamander_course()
	var river := River.new()
	river.build(course["points"], course["half_widths"])
	_root.add_child(river)
	var at := Vector3(TroyLayout.scamander_x(Z), river.level_at(Z) - depth, Z)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(60, 1, 60)
	cs.shape = box
	body.add_child(cs)
	body.position = at - Vector3(0, 0.5, 0)
	_root.add_child(body)
	_battle = Battlefield.new()
	_root.add_child(_battle)
	_player = Player.new()
	_player.battle = _battle
	_player.configure("achilles", Data.characters["roles"]["achilles"])
	_root.add_child(_player)
	_player.bot_control = true
	_battle.player = _player
	_player.global_position = at + Vector3(0, 0.05, 0)
	return river


func _done() -> void:
	Input.action_release(&"move_forward")
	_root.queue_free()
	await frames(2)


## Metres the hero walks straight ahead in a second over that floor.
func _walk(depth: float) -> float:
	_stage(depth)
	await frames(12)
	var from := _player.global_position
	Input.action_press(&"move_forward")
	await frames(60)
	var went := from.distance_to(_player.global_position)
	await _done()
	return went


func test_no_river_no_depth() -> void:
	check(River.here == null, "no river stands in the tree")
	near(River.depth_at(Vector3(TroyLayout.scamander_x(Z), -30.0, Z)), 0.0, 1e-6, "and nothing is wet")


func test_depth_is_from_the_ground_to_the_water() -> void:
	var river := _stage(0.7)
	var mid := Vector3(TroyLayout.scamander_x(Z), river.level_at(Z) - 0.7, Z)
	near(River.depth_at(mid), 0.7, 0.001, "over the bed")
	near(River.depth_at(mid + Vector3(0, 2, 0)), 0.0, 1e-6, "above the water")
	near(River.depth_at(mid + Vector3(90, 0, 0)), 0.0, 1e-6, "out on the plain, however low")
	await _done()


func test_the_river_rises_and_falls_back() -> void:
	var river := _stage(0.7)
	var mid := Vector3(TroyLayout.scamander_x(Z), river.level_at(Z) - 0.7, Z)
	river.rise = 0.5
	near(River.depth_at(mid), 1.2, 0.001, "deeper by the flood")
	# (A metre high, it leans River.LEAN metres over its foot.)
	river.bore = Vector4(Z + River.LEAN, 1.0, 7.0, 2.4)
	near(River.depth_at(mid), 2.2, 0.001, "and by the wave where its crest is")
	check(river.wave_at(Z - 8.0) < 0.05, "no wave eight metres before it (%f)" % river.wave_at(Z - 8.0))
	river.calm()
	near(River.depth_at(mid), 0.7, 0.001, "as it was")
	await _done()


func test_water_slows_a_man_the_deeper_it_is() -> void:
	var cfg := {"wade_from": 0.12, "wade_full": 1.1}
	near(Combat.wade(0.0, 0.5, cfg), 1.0, 1e-6, "dry")
	near(Combat.wade(0.1, 0.5, cfg), 1.0, 1e-6, "a wet sole is nothing")
	near(Combat.wade(3.0, 0.5, cfg), 0.5, 1e-6, "out of his depth")
	check(Combat.wade(0.4, 0.5, cfg) > Combat.wade(0.8, 0.5, cfg), "slower the deeper")


func test_the_hero_wades_slower_than_he_walks() -> void:
	var dry: float = await _walk(-0.5)
	var wet: float = await _walk(0.9)
	check(dry > 2.0, "he walks on dry ground (%.2f m)" % dry)
	check(wet < dry * 0.85 and wet > dry * 0.4, "and wades (%.2f m)" % wet)


func test_the_current_carries_him() -> void:
	_stage(0.9)
	await frames(12)
	var from := _player.global_position
	_player.carried = River.downstream(Z) * 1.5
	await frames(60)
	var went := _player.global_position - from
	check(went.z < -1.0, "downstream, to the north (%.2f m)" % went.z)
	check(_player.is_on_floor(), "on his feet")
	await _done()


func test_a_soldier_wades() -> void:
	_stage(0.9)
	var man := _battle.spawn("trojan_swordsman", _player.global_position + Vector3(8, 0.1, 0), 0.0, {"aware": true})
	await frames(20)
	near(man.wading, 0.9, 0.1, "he knows the water he stands in")
	await _done()


func test_the_stream_takes_the_blood() -> void:
	var was: bool = Game.settings.get("blood", true)
	Game.settings["blood"] = true
	var river := _stage(0.7)
	await frames(4)
	var before := _battle.get_child_count()
	Blood.pool(_battle, _player.global_position)
	check(_battle.get_child_count() == before, "no pool lies on the water")
	var stains: Array = river.get("_stains")
	check(stains.size() == 1, "the water carries it")
	var z0: float = stains[0].y
	await frames(60)
	stains = river.get("_stains")
	check(stains.size() == 1 and stains[0].y < z0 - 0.2, "downstream")
	Game.settings["blood"] = was
	await _done()


func test_the_river_carries_the_dead() -> void:
	var river := _stage(1.1)
	var man := _battle.spawn("trojan_swordsman", _player.global_position + Vector3(3, 0.1, 0), 0.0, {"aware": true})
	await frames(10)
	var from := man.figure.body_point(Vector3.ZERO)
	man.kill()
	await frames(240)
	var at := man.figure.body_point(Vector3.ZERO)
	check(at.y > river.level_at(at.z) - 0.55, "he floats: %.2f m under the water" % (river.level_at(at.z) - at.y))
	check(at.z < from.z - 0.5, "and goes down the stream (%.1f m)" % (from.z - at.z))
	await _done()


## A flood upon the hero, over that floor.
func _flood(river: River) -> Flood:
	var flood := Flood.new()
	_root.add_child(flood)
	flood.setup(_player, _battle, {"wave_from": 12.0, "wave_height": 1.0})
	check(flood._river == river, "it takes the river that lies there")
	return flood


func test_a_wave_carries_its_spray_on_its_crest() -> void:
	# Arrange
	var river := _stage(0.7)
	var flood := _flood(river)
	await frames(4)
	# Act
	flood.wave()
	await frames(50)
	# Assert
	var sprays := flood.find_children("*", "GPUParticles3D", false, false)
	eq(sprays.size(), 1, "one spray to the wave")
	var spray := sprays[0] as GPUParticles3D
	check(spray.emitting and spray.amount_ratio > 0.3, "thrown while it stands high (%.2f)" % spray.amount_ratio)
	near(spray.global_position.y, river.crest_at(0.0).y, 0.05, "at the height of the crest")
	await _done()


func test_a_wave_whose_scene_is_left_ends_quietly() -> void:
	# Arrange
	var flood := _flood(_stage(0.7))
	await frames(4)
	var told: Array = []
	var run := func() -> void:
		var met: Variant = await flood.wave()
		told.append(met)
	# Act
	run.call()
	await frames(6)
	_root.remove_child(flood)
	await frames(4)
	# Assert
	# (The runner fails it for a script error, too.)
	eq(told, [false], "whoever waits for the wave hears that it was not met")
	flood.queue_free()
	await _done()
