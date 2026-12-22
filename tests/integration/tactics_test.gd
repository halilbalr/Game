extends TestCase
## Men who fight as men do: waiting their turn round the hero, reading a
## blow wound up, giving ground and coming back, sharing out their enemies,
## and walking with their leader instead of trailing him.


class Stage:
	var root: Node3D
	var battle: Battlefield
	var player: Player


func _stage() -> Stage:
	# The men weigh their chances by the dice: the same throws every run.
	seed(1)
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
	for action: StringName in [&"attack", &"move_forward"]:
		Input.action_release(action)
	st.root.queue_free()
	await frames(2)


## Bearing of [param p] from the player, against the way he faces (radians, 0 ahead).
func _off_front(st: Stage, p: Vector3) -> float:
	var ahead := -st.player.global_transform.basis.z
	var to := p - st.player.global_position
	to.y = 0.0
	return absf(ahead.signed_angle_to(to, Vector3.UP))


func test_men_waiting_their_turn_spread_round_the_hero_instead_of_queueing_in_front() -> void:
	# Arrange: six Trojans in a knot ten metres ahead of him.
	var st := _stage()
	var men: Array[Soldier] = []
	for i in 6:
		men.append(st.battle.spawn("trojan_swordsman", Vector3(-1.5 + (i % 3) * 1.5, 0.1, -10.0 - int(i / 3) * 1.5), 0.0,
			{"aware": true, "engage_range": 30.0}))
	# Act
	await frames(360)
	# Assert
	var round := 0
	for m in men:
		if _off_front(st, m.global_position) > PI * 0.5:
			round += 1
	check(round >= 3, "at least three have worked round beside or behind him (%d)" % round)
	var striking := 0
	for m in men:
		if m.global_position.distance_to(st.player.global_position) < 2.2:
			striking += 1
	check(striking <= 3, "only a few at striking distance at once (%d)" % striking)
	await _clear(st)


func test_a_practised_man_steps_back_from_a_blow_wound_up_against_him() -> void:
	# Arrange: a suitor (no shield to hide behind), as quick as men come.
	var st := _stage()
	st.player.equip("sword")
	var foe := st.battle.spawn("suitor", Vector3(0, 0.1, -1.7), 0.0, {"aware": true, "engage_range": 30.0})
	foe.skill = 1.4
	await frames(10)
	foe.set("_cooldown", 10.0)
	var before := foe.global_position.distance_to(st.player.global_position)
	# Act: Strike held, a heavy blow being wound up (it is let fly by itself at 0.9 s).
	Input.action_press(&"attack")
	var after := before
	for i in 50:
		await frames(1)
		after = maxf(after, foe.global_position.distance_to(st.player.global_position))
	Input.action_release(&"attack")
	# Assert
	check(after > before + 0.5, "he gave ground out of its reach (%.2f m to %.2f m)" % [before, after])
	await _clear(st)


func test_a_wounded_man_outnumbered_gives_ground_and_then_comes_back() -> void:
	# Arrange: a hurt Trojan, the hero and two of his men close about him.
	var st := _stage()
	var foe := st.battle.spawn("trojan_swordsman", Vector3(0, 0.1, -2.2), 0.0, {"aware": true, "engage_range": 30.0})
	foe.health = foe.max_health * 0.2
	for x: float in [-2.0, 2.0]:
		st.battle.spawn("achaean_spearman", Vector3(x, 0.1, -1.0), PI, {"hold": true, "invulnerable": true, "engage_range": 0.0})
	await frames(10)
	var start := foe.global_position.distance_to(st.player.global_position)
	# Act
	var gave_ground := false
	var steadied := false
	var furthest := start
	for i in 50:
		await frames(12)
		furthest = maxf(furthest, foe.global_position.distance_to(st.player.global_position))
		if foe.mood() != &"steady":
			gave_ground = true
		elif gave_ground:
			steadied = true
			break
	# Assert
	check(gave_ground, "his nerve went (nerve %.2f)" % foe.nerve)
	check(furthest > start + 1.5, "he gave ground (%.1f m to %.1f m)" % [start, furthest])
	check(steadied, "and steadied again, to come back")
	await _clear(st)


func test_men_share_out_their_enemies_instead_of_all_going_for_one() -> void:
	# Arrange: two Achaeans six metres apart, four Trojans by the first; the hero far off.
	var st := _stage()
	st.player.global_position = Vector3(50, 0.1, 50)
	var near_one := st.battle.spawn("achaean_spearman", Vector3(0, 0.1, 0), 0.0, {"hold": true, "invulnerable": true, "engage_range": 0.0})
	var far_one := st.battle.spawn("achaean_spearman", Vector3(6.5, 0.1, 0), 0.0, {"hold": true, "invulnerable": true, "engage_range": 0.0})
	var foes: Array[Soldier] = []
	for i in 4:
		foes.append(st.battle.spawn("trojan_swordsman", Vector3(-1.0 + i * 0.6, 0.1, -3.0), 0.0, {"aware": true, "engage_range": 20.0}))
	# Act
	await frames(150)
	# Assert
	var on_near := 0
	var on_far := 0
	for f in foes:
		if f.target == near_one:
			on_near += 1
		elif f.target == far_one:
			on_far += 1
	check(on_far >= 1, "one or more went for the other man (%d near, %d far)" % [on_near, on_far])
	check(on_near >= 1, "and the nearer man is still fought")
	await _clear(st)


func test_followers_walk_beside_and_behind_the_hero_not_in_a_file() -> void:
	# Arrange: four of his men following him.
	var st := _stage()
	var men: Array[Soldier] = []
	for i in 4:
		men.append(st.battle.spawn("achaean_spearman", Vector3(-1.5 + i, 0.1, 3.0), 0.0,
			{"leader": st.player, "invulnerable": true, "engage_range": 0.0}))
	await frames(30)
	# Act: he walks ahead for four seconds.
	Input.action_press(&"move_forward")
	await frames(240)
	Input.action_release(&"move_forward")
	await frames(60)
	# Assert: in his frame, spread across and behind him, none far off.
	var xs: Array[float] = []
	for m in men:
		var local := st.player.global_transform.affine_inverse() * m.global_position
		xs.append(local.x)
		check(local.z > -0.5, "behind or beside him, not ahead (z %.1f)" % local.z)
		check(m.global_position.distance_to(st.player.global_position) < 8.0, "kept up with him (%.1f m)" % m.global_position.distance_to(st.player.global_position))
	xs.sort()
	check(xs[xs.size() - 1] - xs[0] > 2.5, "spread across, not a file at his heels (%.1f m)" % (xs[xs.size() - 1] - xs[0]))
	# He stands and looks round behind him: they hold their places instead of
	# running round to stay at his back.
	var held: Array[Vector3] = []
	for m in men:
		held.append(m.global_position)
	st.player.rotation.y += PI
	await frames(120)
	var moved := 0.0
	for i in men.size():
		moved = maxf(moved, men[i].global_position.distance_to(held[i]))
	check(moved < 1.2, "turning his head does not swing them round him (moved %.1f m)" % moved)
	await _clear(st)


## A wall four metres long across the way ahead of the hero, and ground to
## walk on round both its ends.
func _wall_between(st: Stage) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var shape := BoxShape3D.new()
	shape.size = Vector3(4.0, 3.0, 0.3)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = Vector3(0, 1.5, -0.75)
	body.add_child(cs)
	st.root.add_child(body)
	var mesh := NavigationMesh.new()
	var xs := [-10.0, -2.5, 2.5, 10.0]
	var zs := [-10.0, -1.4, -0.1, 10.0]
	var points := PackedVector3Array()
	for z: float in zs:
		for x: float in xs:
			points.append(Vector3(x, 0.0, z))
	mesh.vertices = points
	for iz in 3:
		for ix in 3:
			if ix != 1 or iz != 1:
				var a := iz * 4 + ix
				mesh.add_polygon(PackedInt32Array([a, a + 1, a + 5, a + 4]))
	var region := NavigationRegion3D.new()
	region.navigation_mesh = mesh
	st.root.add_child(region)


func test_no_man_strikes_through_a_wall() -> void:
	# Arrange: a Trojan at arm's length, with a house wall between.
	var st := _stage()
	_wall_between(st)
	st.player.invulnerable = false
	var foe := st.battle.spawn("trojan_swordsman", Vector3(0, 0.1, -1.45), PI, {"aware": true, "engage_range": 30.0})
	# (He knows no way round, so there he stays.)
	st.battle.nav_ready = false
	var whole := st.player.health
	# Act
	await frames(300)
	# Assert
	check(foe.global_position.z < -0.9, "he is still behind it (%.2f)" % foe.global_position.z)
	eq(st.player.health, whole, "and the hero has not a scratch")
	await _clear(st)


func test_a_man_kept_off_by_a_corner_walks_round_it() -> void:
	# Arrange
	var st := _stage()
	_wall_between(st)
	var foe := st.battle.spawn("trojan_swordsman", Vector3(0, 0.1, -1.45), PI, {"aware": true, "engage_range": 30.0})
	st.battle.nav_ready = true
	# Act
	var met := false
	for i in 48:
		await frames(10)
		if foe.global_position.z > -0.4 and foe.global_position.distance_to(st.player.global_position) < 2.6:
			met = true
			break
	# Assert
	check(met, "he has come round to the hero's side (at %s)" % foe.global_position.snappedf(0.1))
	await _clear(st)


func test_nor_does_the_hero_reach_a_man_through_one() -> void:
	# Arrange: a sleeping watchman's place taken by one who only stands there.
	var st := _stage()
	_wall_between(st)
	st.battle.nav_ready = false
	var foe := st.battle.spawn("trojan_sentry", Vector3(0, 0.1, -1.3), 0.0, {"hold": true, "asleep": true})
	await frames(20)
	# Act / Assert: no silent hand round his throat, and no boot or shield.
	check(st.player._find_takedown() == null, "he cannot be taken through the wall")
	var at := foe.global_position
	st.player._land_kick()
	st.player._bash()
	await frames(20)
	check(foe.global_position.distance_to(at) < 0.05, "nor kicked, nor shoved (moved %.2f m)" % foe.global_position.distance_to(at))
	check(foe.asleep, "and he sleeps on")
	await _clear(st)
