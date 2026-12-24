extends TestCase
## A champion's rush (Soldier.swoop_every): he falls back, gathers himself,
## and comes in at a run; what a dodge, a shield and a wound do to it. And the
## life the story keeps in a man (least_health).

var _root: Node3D
var _battle: Battlefield
var _player: Player
var _foe: Soldier
var _stages: Array[StringName] = []


func _stage() -> void:
	_stages.clear()
	_root = Node3D.new()
	tree.root.add_child(_root)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(80, 1, 80)
	cs.shape = box
	body.add_child(cs)
	body.position = Vector3(0, -0.5, 0)
	_root.add_child(body)
	_battle = Battlefield.new()
	_root.add_child(_battle)
	_player = Player.new()
	_player.battle = _battle
	_player.configure("achilles", Data.characters["roles"]["achilles"])
	_root.add_child(_player)
	_player.bot_control = true
	_player.combat_enabled = true
	_battle.player = _player
	_player.global_position = Vector3(0, 0.1, 0)
	_foe = _battle.spawn("hector_last", Vector3(0, 0.1, -2.6), PI, {"aware": true, "swoop_every": 0.2})
	_foe.swooped.connect(func(s: StringName) -> void: _stages.append(s))


func _done() -> void:
	_root.queue_free()
	await frames(2)


## Runs until the foe is at [param stage] of a rush; false when it never comes.
func _until(stage: StringName, limit: int = 600) -> bool:
	for i in limit:
		if _foe.swoop_stage() == stage:
			return true
		await frames(1)
	return false


func test_he_falls_back_gathers_and_comes() -> void:
	_stage()
	check(await _until(&"gather"), "he falls back and gathers himself")
	var far := _foe.global_position.distance_to(_player.global_position)
	check(far > 5.0, "some paces off (%.1f m)" % far)
	check(await _until(&"struck"), "and comes in to strike")
	check(_stages.slice(0, 4) == [&"back", &"gather", &"rush", &"struck"], "in that order: %s" % str(_stages))
	await _done()


func test_a_rush_hurts_the_man_who_stands_and_takes_it() -> void:
	_stage()
	await _until(&"struck")
	var before := _player.health
	await frames(40)
	check(_player.health < before, "it lands (%.0f to %.0f)" % [before, _player.health])
	await _done()


func test_a_rush_that_lands_on_nothing_leaves_him_open() -> void:
	_stage()
	await _until(&"rush")
	# Out of his way: he has chosen his line by the time he is half-way.
	for i in 60:
		if _foe.global_position.distance_to(_player.global_position) < 3.6:
			break
		await frames(1)
	_player.global_position = Vector3(5.0, 0.1, _player.global_position.z)
	check(await _until(&"past", 90), "he runs by")
	await frames(24)
	check(_foe.is_reeling(), "and is open")
	await _done()


func test_no_rush_from_a_common_man() -> void:
	_stage()
	var man := _battle.spawn("trojan_swordsman", Vector3(6, 0.1, -2.6), PI, {"aware": true})
	near(man.swoop_every, 0.0, 1e-6, "only a champion")
	await _done()


func test_the_life_the_story_keeps_in_him() -> void:
	_stage()
	_foe.least_health = 5.0
	for i in 12:
		_foe.receive_hit(_player, 400.0, 1.2, Vector3.FORWARD, "sword", true)
		await frames(2)
	check(_foe.is_alive(), "no blow in the fight kills him")
	near(_foe.health, 5.0, 0.01, "he is spent")
	await _done()


func test_a_man_in_haste_runs_faster() -> void:
	_stage()
	var went := {}
	for haste: float in [1.0, 1.5]:
		var man := _battle.spawn("trojan_swordsman", Vector3(20, 0.1, 20), 0.0, {"aware": true, "variant": 3, "engage_range": 0.0})
		man.haste = haste
		man.set_goal(Vector3(20, 0.1, -30), 1.0)
		await frames(120)
		went[haste] = 20.0 - man.global_position.z
		_battle.soldiers.erase(man)
		man.queue_free()
		await frames(2)
	check(went[1.5] > went[1.0] * 1.25, "%.1f m against %.1f m" % [went[1.5], went[1.0]])
	await _done()


func test_the_hero_can_be_taken_off_his_feet() -> void:
	_stage()
	_battle.soldiers.erase(_foe)
	_foe.queue_free()
	await frames(4)
	var before := _player.health
	_player.bowl_over(Vector3(0, 0, -5), 0.8, 10.0)
	check(_player.is_bowled(), "he is down")
	near(_player.health, before - 10.0, 0.01, "and hurt")
	Input.action_press(&"block")
	await frames(20)
	check(not _player.blocking, "no shield while he is down")
	check((_player.camera.global_position.y - _player.global_position.y) < 1.0, "his eyes are low")
	await frames(60)
	check(not _player.is_bowled() and _player.blocking, "he is up again, and can raise it")
	Input.action_release(&"block")
	await _done()
