extends Mission
## The night raid on Rhesus. Odysseus and Diomedes go out through the dark,
## after a heron has flown over on their right hand, the sign of Athena's
## favour. In the Thracian camp the men lie asleep by the fire, and Rhesus in
## the middle of them. Odysseus takes them in their sleep, the king last. The
## white horses of his team stand tethered at the picket line; once they are
## untied they follow their new masters, and Odysseus leads them home. If the
## camp wakes, the fight is in the firelight and the horses wait.
## Sources: Iliad 10.274-277 (the heron), 10.469-500 (the camp, Rhesus, the
## horses). Dolon, the spy taken earlier in the book, is not part of this raid.

## How fast a freed horse walks behind its leader, and how near it keeps.
const TEAM_SPEED := 4.6
const TEAM_GAP := 2.6
## The Thracian camp on the open plain, west of the walls. It lies inside the
## navigation bake box (x >= -480, see TroyWorld), so the hero can path to it,
## and the ground rises less than 1.6 m across its 18 m.
const CAMP := Vector2(-400.0, 240.0)
## The men asleep round the fire, besides Rhesus.
const SLEEPERS := 12
## Diomedes works round his side of the fire: one sleeper every this many
## seconds, never Rhesus, who is left to the hero (Iliad 10.483-488).
const DIO_EVERY := 8.0

var diomedes: Soldier
var rhesus: Soldier
var _sleepers: Array[Soldier] = []
var _team: Array[TeamHorse] = []
var _leads: Array[Cord] = []
var _knot: Node3D
var _bivouac: Bivouac
var _team_free := false
var _camp := Vector3.ZERO
var _dir := Vector3.FORWARD
var _side := Vector3.RIGHT
var _home := Vector3.ZERO
## Men Diomedes has taken in their sleep.
var dio_kills: int = 0


func _init() -> void:
	id = "rhesus"
	hero = "odysseus"
	preset = "starlight"
	music = [&"lament", &"battle"]
	ambience = [&"battle_far", &"battle"]
	outfits = ["odysseus", "diomedes", "thracian", "rhesus"]


func _g(p: Vector3, lift: float = 0.15) -> Vector3:
	return Vector3(p.x, TroyLayout.height(p.x, p.z) + lift, p.z)


func prepare() -> void:
	_camp = _g(Vector3(CAMP.x, 0.0, CAMP.y))
	# The raid comes in from the west, the side of the Achaean lines.
	_dir = Vector3(-1.0, 0.0, 0.2).normalized()
	_side = Vector3(_dir.z, 0.0, -_dir.x)
	_home = _g(_camp + _dir * 60.0)
	var start := _g(_camp + _dir * 64.0)
	place_player(start, yaw_to(start, _camp))
	# Under the heron's sign nobody moves or strikes until the two set out.
	player.move_enabled = false
	player.combat_enabled = false
	# Diomedes goes at the hero's shoulder, and keeps out of the sleepers' way.
	diomedes = spawn("diomedes", _g(start + _side * 2.0), yaw_to(start, _camp), {"engage_range": 4.0})
	diomedes.leader = player
	diomedes.follow_offset = Vector3(-2.0, 0.0, 1.5)
	# The camp: the men asleep by the fire, and Rhesus in the middle.
	for i in SLEEPERS:
		var a := TAU * float(i) / SLEEPERS + 0.3
		var r := 6.0 + float(i % 2) * 2.5
		var at := _g(_camp + Vector3(cos(a), 0.0, sin(a)) * r)
		# On his back, or on his side with his knees drawn up.
		_sleepers.append(spawn("thracian", at, yaw_to(at, _camp),
			{"aware": false, "asleep": true, "stance": &"curled" if i % 3 == 1 else &"lie", "variant": i}))
	rhesus = spawn("rhesus", _g(_camp), yaw_to(_camp, start), {"aware": false, "asleep": true, "stance": &"lie"})
	_sleepers.append(rhesus)
	_bivouac = Bivouac.new(func(x: float, z: float) -> float: return TroyLayout.height(x, z))
	add_child(_bivouac)
	for i in _sleepers.size():
		_bivouac.bed(_sleepers[i].global_position, _sleepers[i].rotation.y, i)
		var wool: Array = Bivouac.CLOAKS[i % Bivouac.CLOAKS.size()] if _sleepers[i] != rhesus else [Color(0.36, 0.07, 0.22), Color(0.86, 0.66, 0.26)]
		_bivouac.cover(_sleepers[i], wool[0], wool[1])
	_bivouac.fire(_camp - _side * 2.7 + _dir * 0.3)
	_bivouac.chariot(_camp + _side * 2.6 - _dir * 1.3, yaw_to(_dir, Vector3.ZERO), Color(0.34, 0.07, 0.20), "round_great")
	# The white horses, tethered at the picket line on the far side of the fire.
	for i in 2:
		var at := _g(_camp - _dir * 5.0 + _side * (4.0 + 2.2 * i), 0.0)
		var h := TeamHorse.new()
		add_child(h)
		h.global_position = at
		h.rotation.y = yaw_to(at, _camp)
		h.build()
		# From left to right on the way home, or they would cross as they set out.
		_team.push_front(h)
	_tether()


## The picket the team is tied to: a post in the ground before them, a rope
## from it to each halter, and the knot.
func _tether() -> void:
	var heads := (_team[0].halter() + _team[1].halter()) * 0.5
	var at := _g(heads - (_team[0].global_basis.z + _team[1].global_basis.z).normalized() * 0.75)
	var post := Node3D.new()
	add_child(post)
	post.global_position = at
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	gb.cylinder(&"wood_dark", Vector3(0.0, -0.3, 0.0), 0.062, 0.05, 1.42, 9)
	var hemp := Color(0.5, 0.42, 0.29)
	# The turns round it, and the hitch.
	for i in 4:
		gb.cylinder(&"cloth", Vector3(0.0, 0.93 + 0.021 * i, 0.0), 0.066, 0.066, 0.019, 12, hemp.darkened(0.05 * (i % 2)))
	gb.commit(post, Mats.all_local())
	_knot = Node3D.new()
	post.add_child(_knot)
	var tie := GeoBuilder.new()
	tie.chunk_size = 0.0
	tie.cylinder(&"cloth", Vector3(-0.034, 0.0, 0.0), 0.017, 0.017, 0.068, 9, hemp, true, true, Basis(Vector3(0, 0, 1), -PI * 0.5 + 0.35))
	tie.cylinder(&"cloth", Vector3(-0.03, 0.006, -0.012), 0.015, 0.015, 0.06, 9, hemp.darkened(0.08), true, true, Basis(Vector3(0, 0, 1), -PI * 0.5 - 0.5))
	tie.cylinder(&"cloth", Vector3(0.012, -0.115, 0.0), 0.009, 0.012, 0.11, 8, hemp, true, true)
	tie.commit(_knot, Mats.all_local(), false)
	# On the side a man comes to it from.
	var out := (_team[0].global_basis.z + _team[1].global_basis.z).normalized() * -1.0
	_knot.position = post.global_basis.inverse() * out * 0.075 + Vector3(0.0, 0.965, 0.0)
	_knot.rotation.y = atan2(out.x, out.z)
	for h in _team:
		var lead := Cord.new(0.011, 9, hemp)
		add_child(lead)
		_leads.append(lead)


## The leads go with the horses' heads; untied, their ends hang.
func _hang_leads() -> void:
	for i in _leads.size():
		var ring := _team[i].halter()
		if _team_free:
			_leads[i].span(ring, ring + Vector3(0.0, -0.62, 0.0) - _team[i].global_basis.z * 0.05, 0.0)
		else:
			_leads[i].span(ring, _knot.global_position, 0.05)


## The men who woke, by themselves or by a blow: the whole camp goes up.
func _alarmed() -> bool:
	for s in _sleepers:
		if is_instance_valid(s) and s.is_alive() and s.aware and not s.asleep:
			return true
	return false


func _process(delta: float) -> void:
	if ended or not is_instance_valid(player):
		return
	if _team_free:
		TeamHorse.lead(_team, player.global_position, TEAM_SPEED, TEAM_GAP, delta)
	for h in _team:
		if not _team_free:
			h.go(0.0, delta)
		h.global_position.y = TroyLayout.height(h.global_position.x, h.global_position.z)
	_hang_leads()


## The Thracian camp from the dark above it, the sleepers and the king's
## white horses by their fire, and the two who come in over the plain.
func _opening() -> Array:
	var up := Vector3.UP
	var to := player.global_position
	walk_hero(to + _dir * 11.0, to, 15.0)
	diomedes.global_position = _g(to + _dir * 11.0 + _side * 2.0)
	diomedes.set_goal(_g(to + _side * 2.0), 0.6)
	var team := _team[0].global_position
	return [
		[_camp + _dir * 34.0 - _side * 20.0 + up * 15.0, _camp, _camp + _dir * 22.0 - _side * 12.0 + up * 7.0, _camp, 1.0, 42.0],
		[_camp + _dir * 6.0 + _side * 1.0 + up * 0.6, team + up * 1.1, _camp + _dir * 3.5 + _side * 2.0 + up * 0.8, team + up * 1.2, 0.9, 38.0],
		[to - _dir * 4.5 + _side * 1.0 + up * 0.8, to + _dir * 5.0 + _side * 1.0 + up * 1.3, to - _dir * 3.4 + _side * 1.0 + up * 1.2, to + _side * 1.0 + up * 1.5, 1.1, 36.0],
	]


func run() -> void:
	hud.set_fade(1.0)
	Sfx.music(&"lament")
	scene_begin()
	await wait(0.5)
	await card(8.0, false, _opening())
	scene_end()
	hud.fade(0.0, 2.5 if not autoplay else 0.1)
	Sfx.ambience(&"battle_far")

	mark("heron")
	hud.toast(text("gift"), 6.0)
	scene_begin()
	await speak("odysseus_1")
	await speak("diomedes_1")
	scene_end()
	player.move_enabled = true
	player.combat_enabled = true

	# Out through the dark to the edge of the camp.
	var edge := _g(_camp + _dir * 18.0)
	objective("approach", edge)
	await reach(edge, 6.0)

	# The camp is quiet. Each man is taken in his sleep, if he can be.
	mark("camp")
	objective("sleepers", rhesus)
	await speak("odysseus_2")
	hud.toast(text("dio_works"), 6.0)
	_diomedes_works()
	await until(func() -> bool:
		return _alarmed() or _sleepers_all_dead() or autoplay)
	if autoplay:
		for s in _sleepers:
			if is_instance_valid(s) and s.is_alive():
				s.kill(_dir)
	elif _alarmed():
		# The camp is up: every man in it is awake, and the fight is in the firelight.
		mark("alarm")
		feat_fail("silent")
		hud.toast(text("alarm"), 6.0)
		Sfx.play(&"alarm")
		for s in _sleepers:
			if is_instance_valid(s) and s.is_alive():
				s.alert(player)
		diomedes.engage_range = 20.0
		objective("fight", rhesus)
		hud.set_boss(rhesus)
		await speak("odysseus_3")
	await all_dead(_sleepers)
	hud.set_boss(null)

	# The horses: untie the team at the picket line.
	mark("horses")
	objective("horses", _team[0])
	var untie := add_interactable(_knot.global_position, "Untie the team", 0.0, 3.2, 0.0, &"untie", _knot)
	untie.aim_cone = 1.3
	untie.begun.connect(func(_p: Node3D) -> void:
		for i in _team.size():
			get_tree().create_timer(0.3 + 0.7 * i).timeout.connect(_team[i].toss))
	await used(untie)
	untie.queue_free()
	_knot.visible = false
	_team_free = true
	await speak("diomedes_2")

	# Back to our lines, with the team behind them.
	mark("home")
	objective("home", _home)
	await speak("odysseus_4")
	await reach(_home, 9.0)
	hud.set_objective("")
	await hud.fade(1.0, 2.5)
	complete(text("end_title"), text("end_text"))


## Diomedes takes the sleepers on the far side of the fire from the hero, one
## at a time, until the camp wakes or none is left to him.
func _diomedes_works() -> void:
	while not ended and not autoplay and not _alarmed():
		await wait(DIO_EVERY)
		if ended or _alarmed():
			break
		var mark_ := _far_sleeper()
		if mark_ == null:
			break
		diomedes.set_goal(mark_.global_position, 1.0)
		var clock := [0.0]
		await until(func() -> bool:
			clock[0] += 0.15
			return not is_instance_valid(mark_) or not mark_.is_alive() or _alarmed() or clock[0] > 20.0 \
				or diomedes.global_position.distance_to(mark_.global_position) < 1.6)
		if is_instance_valid(mark_) and mark_.is_alive() and not _alarmed() and clock[0] <= 20.0:
			Sfx.play_at(&"stab", mark_.global_position, -10.0)
			# Quietly: a man taken in his sleep makes no cry (Soldier._die, quiet).
			mark_._die(diomedes, (mark_.global_position - diomedes.global_position).normalized(), true)
			dio_kills += 1
			_trace("diomedes takes a sleeper (%d)" % dio_kills)
		diomedes.clear_goal()
	if is_instance_valid(diomedes):
		diomedes.clear_goal()


## The living sleeper, Rhesus aside, farthest from the hero.
func _far_sleeper() -> Soldier:
	var best: Soldier = null
	var best_d := -1.0
	for s in _sleepers:
		if s == rhesus or not is_instance_valid(s) or not s.is_alive():
			continue
		var d := s.global_position.distance_to(player.global_position)
		if d > best_d:
			best_d = d
			best = s
	return best


func _sleepers_all_dead() -> bool:
	for s in _sleepers:
		if is_instance_valid(s) and s.is_alive():
			return false
	return true
