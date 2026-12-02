extends TestCase
## The hero's day of glory in the field: an aristeia starts when his meter
## fills, the men against him falter where they stand, the men beside him
## take heart, and a wound ends it. The rules themselves are unit-tested in
## tests/unit/combat/prowess_test.gd.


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
	st.player.configure("odysseus", Data.characters["roles"]["odysseus"])
	st.root.add_child(st.player)
	st.player.bot_control = true
	st.player.invulnerable = true
	st.battle.player = st.player
	st.player.global_position = Vector3(0, 0.1, 0)
	return st


func _clear(st: Stage) -> void:
	st.root.queue_free()
	await frames(2)


func _cfg() -> Dictionary:
	return Data.tuning.get("prowess", {})


func test_a_full_meter_starts_the_aristeia_and_the_men_against_him_falter() -> void:
	# Arrange: a Trojan three metres off, and one Achaean at his side, nerves as they are.
	var st := _stage()
	var foe := st.battle.spawn("trojan_spearman", Vector3(3.0, 0.1, 0.0), 0.0, {"aware": false})
	var ally := st.battle.spawn("achaean_spearman", Vector3(-1.5, 0.1, 1.0), 0.0, {"aware": false})
	await frames(2)
	ally.nerve = 0.2
	foe.nerve = 1.0
	var before_foe := foe.nerve
	# Act: the feats that fill his meter, one after another.
	var started := false
	for i in 9:
		started = st.player._gain_prowess(&"finisher") or started
	# One tick of his prowess: the men beside him are rallied.
	st.player._tick_prowess(0.016)
	# Assert
	check(started, "the meter filled and the aristeia started")
	check(st.player.prowess.active(), "he is in it")
	check(foe.nerve < before_foe - 0.4, "the Trojan near him falters (nerve %.2f, was %.2f)" % [foe.nerve, before_foe])
	check(ally.nerve > 0.2 + 0.2, "his own man near him takes heart (nerve %.2f, was 0.20)" % ally.nerve)
	await _clear(st)


func test_a_man_far_off_is_not_moved_by_the_aristeia() -> void:
	var st := _stage()
	var far := st.battle.spawn("trojan_spearman", Vector3(0.0, 0.1, -30.0), 0.0, {"aware": false})
	await frames(2)
	far.nerve = 1.0
	for i in 9:
		st.player._gain_prowess(&"finisher")
	near(far.nerve, 1.0, 0.0001, "beyond the scare range, nothing happens")
	await _clear(st)


func test_a_wound_in_the_aristeia_ends_it_when_it_is_deep_enough() -> void:
	var st := _stage()
	for i in 9:
		st.player._gain_prowess(&"finisher")
	check(st.player.prowess.active(), "in it")
	# Act: a wound that takes half his life.
	st.player._apply_damage(st.player.max_health * 0.5, false)
	# Assert
	check(not st.player.prowess.active(), "a deep wound ends the aristeia")
	await _clear(st)


func test_an_aristeia_makes_his_blows_free_of_stamina() -> void:
	var st := _stage()
	st.player.stamina = 50.0
	for i in 9:
		st.player._gain_prowess(&"finisher")
	check(st.player.prowess.stamina_free(), "free of stamina while in it")
	check(st.player.prowess.damage_scale(_cfg()) > 1.0, "and harder")
	await _clear(st)


func test_a_shaken_hero_s_men_are_not_moved_by_the_story_hero() -> void:
	# Arrange: a man the story has named (not a soldier of the crowd).
	var st := _stage()
	var named := st.battle.spawn("trojan_spearman", Vector3(3.0, 0.1, 0.0), 0.0, {"aware": false})
	await frames(2)
	named.hero = true
	named.nerve = 1.0
	# Act
	named.shaken(0.5)
	# Assert
	near(named.nerve, 1.0, 0.0001, "a named man keeps his nerve")
	await _clear(st)
