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

var diomedes: Soldier
var rhesus: Soldier
var _sleepers: Array[Soldier] = []
var _team: Array[TeamHorse] = []
var _team_free := false
var _camp := Vector3.ZERO
var _dir := Vector3.FORWARD
var _side := Vector3.RIGHT
var _home := Vector3.ZERO


func _init() -> void:
	id = "rhesus"
	hero = "odysseus"
	preset = "night"
	music = [&"lament", &"battle"]
	ambience = [&"battle_far", &"battle"]
	outfits = ["odysseus", "diomedes", "trojan", "hector"]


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
		_sleepers.append(spawn("trojan_spearman", at, yaw_to(at, _camp),
			{"aware": false, "asleep": true, "stance": &"lie"}))
	rhesus = spawn("rhesus", _g(_camp), yaw_to(_camp, start), {"aware": false, "asleep": true, "stance": &"lie"})
	_sleepers.append(rhesus)
	# The white horses, tethered at the picket line on the far side of the fire.
	for i in 2:
		var at := _g(_camp - _dir * 5.0 + _side * (4.0 + 2.2 * i), 0.0)
		var h := TeamHorse.new()
		add_child(h)
		h.global_position = at
		h.rotation.y = yaw_to(at, _camp)
		h.build()
		_team.append(h)


## The men who woke, by themselves or by a blow: the whole camp goes up.
func _alarmed() -> bool:
	for s in _sleepers:
		if is_instance_valid(s) and s.is_alive() and s.aware and not s.asleep:
			return true
	return false


func _process(delta: float) -> void:
	if ended or not _team_free or not is_instance_valid(player):
		return
	for h in _team:
		if not is_instance_valid(h):
			continue
		var to := player.global_position - h.global_position
		to.y = 0.0
		var d := to.length()
		if d > TEAM_GAP:
			h.global_position += to.normalized() * minf(d - TEAM_GAP, TEAM_SPEED * delta)
		h.global_position.y = TroyLayout.height(h.global_position.x, h.global_position.z)
		if d > 0.01:
			h.rotation.y = atan2(-to.x, -to.z)


func run() -> void:
	hud.set_fade(1.0)
	Sfx.music(&"lament")
	scene_begin()
	await wait(0.5)
	await card(8.0)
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
	await until(func() -> bool:
		return _alarmed() or _sleepers_all_dead() or autoplay)
	if autoplay:
		for s in _sleepers:
			if is_instance_valid(s) and s.is_alive():
				s.kill(_dir)
	elif _alarmed():
		# The camp is up: every man in it is awake, and the fight is in the firelight.
		mark("alarm")
		hud.toast(text("alarm"), 6.0)
		Sfx.play(&"alarm")
		for s in _sleepers:
			if is_instance_valid(s) and s.is_alive():
				s.alert(player)
		objective("fight", rhesus)
		hud.set_boss(rhesus)
		await speak("odysseus_3")
	await all_dead(_sleepers)
	hud.set_boss(null)

	# The horses: untie the team at the picket line.
	mark("horses")
	objective("horses", _team[0])
	var untie := add_interactable(_team[0].global_position + Vector3(0.0, 1.4, 0.0), "Untie the team", 1.2, 3.2, 0.8)
	untie.aim_cone = 1.3
	var freed := {"done": false}
	untie.used.connect(func(_p: Node3D) -> void: freed["done"] = true)
	if autoplay:
		untie.interact(player)
	await until(func() -> bool:
		return freed["done"] or autoplay)
	untie.queue_free()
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


func _sleepers_all_dead() -> bool:
	for s in _sleepers:
		if is_instance_valid(s) and s.is_alive():
			return false
	return true
