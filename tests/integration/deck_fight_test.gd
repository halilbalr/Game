extends TestCase
## Fighting from the deck of a ship drawn up on land, over men on the sand:
## who can reach whom, what falls lies where it fell, no one walks off the
## edge, and the fire in her stern.


class Strand:
	var root: Node3D
	var battle: Battlefield
	var ship: FightingShip
	var player: Player


## A flat strand with one ship on it, and Ajax on her deck at the rail,
## looking down to her side (+X).
func _strand() -> Strand:
	var s := Strand.new()
	s.root = Node3D.new()
	tree.root.add_child(s.root)
	var ground := StaticBody3D.new()
	ground.collision_layer = 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(80, 1, 80)
	cs.shape = box
	cs.position.y = -0.5
	ground.add_child(cs)
	s.root.add_child(ground)
	s.ship = FightingShip.new()
	s.root.add_child(s.ship)
	s.battle = Battlefield.new()
	s.root.add_child(s.battle)
	s.player = Player.new()
	s.player.battle = s.battle
	s.player.configure("ajax_ships", Data.characters["roles"]["ajax_ships"])
	s.root.add_child(s.player)
	s.player.bot_control = true
	s.battle.player = s.player
	s.player.global_position = Vector3(0.9, FightingShip.DECK_Y + 0.05, 7.4)
	s.player.rotation.y = -PI * 0.5
	return s


func test_the_pike_goes_down_over_the_rail_to_a_man_on_the_sand() -> void:
	# Arrange
	var s := _strand()
	var man := s.battle.spawn("trojan_torch", Vector3(3.6, 0.05, 7.4), PI * 0.5, {"engage_range": 0.0})
	s.player.weapons.assign(["pike", "sword"])
	s.player.equip("pike")
	await frames(10)
	s.player.look_toward(man.global_position + Vector3(0, 1.1, 0))
	# (Now and then he takes it on his shield: it has reached him all the same.)
	var struck := [0]
	man.hit_taken.connect(func(_by: Node3D, _how: Dictionary) -> void: struck[0] += 1)
	# Act
	Input.action_press(&"attack")
	await frames(3)
	Input.action_release(&"attack")
	await frames(60)
	# Assert
	eq(struck[0], 1, "the thrust reaches him")
	s.root.queue_free()
	await frames(1)


func test_a_man_on_the_sand_does_not_reach_the_man_on_the_deck() -> void:
	# Arrange: beside the plank's head there is no rail between them.
	var s := _strand()
	s.player.global_position = Vector3(1.5, FightingShip.DECK_Y + 0.05, 3.0)
	s.battle.nav_ready = false
	var man := s.battle.spawn("trojan_spearman", Vector3(3.2, 0.05, 3.0), PI * 0.5, {"hold": true})
	await frames(4)
	var before := s.player.health
	man.target = s.player
	# Act: his blow comes to its end again and again.
	for i in 20:
		man._resolve_attack()
		await frames(1)
	# Assert
	near(s.player.health, before, 0.01, "no blow goes up two metres")
	s.root.queue_free()
	await frames(1)


func test_a_spear_let_fall_on_the_deck_lies_on_the_deck() -> void:
	var s := _strand()
	await frames(2)
	s.battle.drop_spear(Vector3(0.0, FightingShip.DECK_Y + 0.9, 3.0))
	s.battle.drop_spear(Vector3(8.0, 0.8, 3.0))
	var heights: Array[float] = []
	for node in tree.get_nodes_in_group(&"shafts"):
		if s.root.is_ancestor_of(node):
			heights.append((node as Node3D).global_position.y)
	eq(heights.size(), 2)
	near(heights[0], FightingShip.DECK_Y, 0.08, "on the deck")
	near(heights[1], 0.0, 0.08, "on the sand")
	s.root.queue_free()
	await frames(1)


func test_men_who_fight_on_a_deck_look_to_their_feet() -> void:
	# Arrange: a man at the edge, where no rail is, who would go for one far off.
	var s := _strand()
	s.battle.edges = true
	s.player.global_position = Vector3(30.0, 0.05, 2.0)
	var man := s.battle.spawn("trojan_swordsman", Vector3(1.0, FightingShip.DECK_Y + 0.05, 2.0), -PI * 0.5, {"engage_range": 0.0})
	man.set_goal(Vector3(30.0, 0.0, 2.0), 1.0)
	s.battle.nav_ready = false
	# Act
	await frames(120)
	# Assert
	check(man.global_position.y > FightingShip.DECK_Y - 0.3, "he is still on the deck (y %.2f)" % man.global_position.y)
	s.root.queue_free()
	await frames(1)


func test_the_fire_takes_hold_is_put_out_and_takes_her() -> void:
	# Arrange
	var s := _strand()
	var lost := [0]
	s.ship.burnt_out.connect(func() -> void: lost[0] += 1)
	# Act and assert: a brand, and water on it.
	s.ship.kindle(0.24)
	await frames(3)
	near(s.ship.heat, 0.24, 0.001)
	s.ship.douse(0.5)
	eq(s.ship.heat, 0.0, "the fire is out")
	await frames(2)
	eq(lost[0], 0)
	# Left to burn, she is lost, once, and no water helps her then.
	s.ship.kindle(1.2)
	await frames(5)
	eq(lost[0], 1, "she says so once")
	s.ship.douse(1.0)
	eq(s.ship.heat, 1.0)
	s.root.queue_free()
	await frames(1)
