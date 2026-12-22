extends Mission
## Diomedes' day. Athena takes the mist from his eyes, so that he can tell a
## god from a man, and fills him with her strength: the men on the plain give
## way before him. Pandarus shoots at him from the Trojan line and is killed.
## Aeneas comes out to stand over the body, and Aphrodite carries her son out
## of the fight in a cloud of mist. Athena bids Diomedes not to fight the gods,
## and he goes back to his own lines.
## Sources: Iliad 5.1-8 (Athena's gift), 5.95-110 (the arrow), 5.290-318
## (Pandarus, Aeneas), 5.330-432 (Aphrodite, the warning against the gods).

## The meter Athena fills at the start: half of a day's glory.
const ATHENA_GIFT := 0.5
## Pandarus looses an arrow at the hero this often while he lives.
const SHOT_EVERY := 4.5
## The damage of one arrow to the hero: a wound, not a death.
const ARROW_DAMAGE := 32.0
## Aeneas is lifted away in the mist when he is this far spent.
const SPENT_AT := 0.35

var pandarus: Soldier
var aeneas: Soldier
var _gp := Vector3.ZERO
var _out := Vector3.FORWARD
var _inward := Vector3.BACK
var _side := Vector3.RIGHT
var _camp := Vector3.ZERO
var _home := Vector3.ZERO
var _line: Array[Soldier] = []


func _init() -> void:
	id = "diomedes"
	hero = "diomedes"
	preset = "day"
	music = [&"lament", &"battle"]
	ambience = [&"battle_far", &"battle"]
	outfits = ["diomedes", "achaean", "trojan", "deiphobus"]


func _g(p: Vector3, lift: float = 0.15) -> Vector3:
	return Vector3(p.x, TroyLayout.height(p.x, p.z) + lift, p.z)


func prepare() -> void:
	var gate := world.gate("scaean_gate")
	_gp = gate["pos"]
	_out = (gate["normal"] as Vector3).normalized()
	_inward = -_out
	_side = Vector3(_inward.z, 0, -_inward.x)
	_camp = _g(_gp + _out * 56.0)
	_home = _g(_gp + _out * 74.0)
	var at := _g(_gp + _out * 44.0)
	place_player(at, yaw_to(at, _camp))
	# Under the herald's call nobody moves or strikes until the day begins.
	player.move_enabled = false
	player.combat_enabled = false
	_line = spawn_group(["achaean_spearman", "achaean_swordsman"], 10, _camp, 9.0, yaw_to(_camp, _gp),
		{"hold": true, "engage_range": 8.0})
	pandarus = spawn("pandarus", _g(_gp + _out * 26.0 + _side * 5.0), yaw_to(_gp + _out * 26.0, _camp),
		{"hold": true, "engage_range": 14.0, "damage_scale": 0.8})


func _release_line() -> void:
	for s in _line:
		if is_instance_valid(s) and s.is_alive():
			s.hold = false
			s.engage_range = float(Data.tune("ai.engage_range", 24.0))


## A wave of men sent out of the gate, [param dist] metres out and
## [param across] to the side, toward the Achaean line.
func _send(roles: Array, count: int, dist: float, across: float) -> Array[Soldier]:
	var from := _g(_gp + _out * dist + _side * across)
	var wave := spawn_group(roles, count, from, 6.0, yaw_to(from, _camp))
	for s in wave:
		s.set_goal(_g(_camp + Vector3(randf_range(-7.0, 7.0), 0.0, randf_range(-7.0, 7.0))), 3.0)
	Sfx.play(&"horn", -4.0)
	return wave


## Pandarus looses an arrow at the hero every few seconds while he lives and
## the hero is in sight (Iliad 4.105-126, 5.95-110). Runs beside the script.
func _archery() -> void:
	while is_instance_valid(self) and not ended and pandarus.is_alive():
		await wait(SHOT_EVERY)
		if not is_instance_valid(self) or ended or not pandarus.is_alive():
			return
		if player.is_alive() and pandarus.global_position.distance_to(player.global_position) < 60.0:
			_loose_at(pandarus, player)


## Looses an arrow from [param archer] at [param target], flying in a
## ballistic arc so that it lands on the target's body.
func _loose_at(archer: Soldier, target: Node3D) -> void:
	var speed := 44.0
	var from := archer.global_position + Vector3(0.0, 1.6, 0.0)
	var to := target.global_position + Vector3(0.0, 1.25, 0.0)
	var flat := Vector3(to.x - from.x, 0.0, to.z - from.z)
	var t := maxf(flat.length(), 0.01) / speed
	var v := flat.normalized() * speed
	v.y = (to.y - from.y + 0.5 * 9.8 * t * t) / t
	battle.shoot_arrow(archer, archer.side, from, v, ARROW_DAMAGE)


## The Achaean line before the walls, along its shields, and the man who
## stands out in front of it.
func _opening() -> Array:
	var up := Vector3.UP
	var him := player.global_position
	return [
		[_camp + _out * 34.0 + _side * 16.0 + up * 12.0, _gp + up * 6.0, _camp + _out * 22.0 + _side * 6.0 + up * 6.0, _gp + up * 8.0, 1.0, 44.0],
		[_camp - _out * 11.0 + _side * 9.0 + up * 1.0, _camp + _side * 2.0 + up * 1.3, _camp - _out * 11.0 - _side * 3.0 + up * 1.1, _camp - _side * 4.0 + up * 1.3, 0.9, 36.0],
		[him - _out * 4.2 + _side * 1.6 + up * 0.5, him + up * 1.4, him - _out * 2.4 + _side * 1.0 + up * 1.2, him + up * 1.6, 1.0, 34.0],
	]


func run() -> void:
	hud.set_fade(1.0)
	Sfx.music(&"lament")
	scene_begin()
	await wait(0.5)
	player.rotation.y = yaw_to(player.global_position, _gp)
	await card(8.0, false, _opening())
	scene_end()
	hud.fade(0.0, 2.5 if not autoplay else 0.1)
	Sfx.ambience(&"battle_far")

	# Athena takes the mist from his eyes and gives him her strength (Iliad 5.1-8).
	mark("athena")
	scene_begin()
	await speak("athena_1")
	scene_end()
	player.prowess.meter = ATHENA_GIFT
	hud.toast(text("gift"), 6.0)

	scene_begin()
	await speak("diomedes_1")
	scene_end()
	player.move_enabled = true
	player.combat_enabled = true
	_release_line()
	Sfx.music(&"battle")
	mark("battle")
	objective("fight", null)
	Sfx.ambience(&"battle")
	var wave := _send(["trojan_spearman", "trojan_swordsman"], 8, 22.0, 0.0)
	_archery()
	await speak("pandarus_1")
	await all_dead(wave)

	# Pandarus, who boasted of his bow, is the one to kill.
	mark("pandarus")
	objective("pandarus", pandarus)
	hud.set_boss(pandarus)
	await until(func() -> bool:
		return not pandarus.is_alive() or autoplay)
	if pandarus.is_alive():
		pandarus.kill(_out)
	hud.set_boss(null)
	scene_begin()
	await speak("diomedes_2")
	scene_end()

	# Aeneas comes out with his men to stand over the body (Iliad 5.297-318).
	mark("aeneas")
	_send(["trojan_swordsman", "trojan_spearman"], 6, 20.0, -6.0)
	var from := _g(_gp + _out * 20.0 - _side * 4.0)
	aeneas = spawn("aeneas", from, yaw_to(from, _camp), {"damage_scale": 0.9})
	aeneas.set_goal(_g(pandarus.global_position), 2.5)
	hud.set_boss(aeneas)
	objective("aeneas", aeneas)
	scene_begin()
	await speak("aeneas_1")
	scene_end()
	await until(func() -> bool:
		return not aeneas.is_alive() or aeneas.health <= aeneas.max_health * SPENT_AT or autoplay)
	if aeneas.is_alive():
		aeneas.health = minf(aeneas.health, aeneas.max_health * SPENT_AT)
		# Aphrodite takes her son out of the fight in a cloud (Iliad 5.330-345).
		hud.set_boss(null)
		objective("")
		scene_begin()
		var env := world.atmosphere.env
		var base_fog := env.fog_density
		Sfx.play(&"thunder", -4.0)
		var mist := create_tween()
		mist.tween_property(env, "fog_density", 0.05, 1.0)
		await wait(0.8)
		aeneas.vanish()
		await speak("aphrodite_1")
		var clear := create_tween()
		clear.tween_property(env, "fog_density", base_fog, 3.0)
		await speak("athena_2")
		await speak("diomedes_3")
		scene_end()
	else:
		hud.set_boss(null)
		objective("")

	# Back to the lines: the day is his, and the gods are not for him to fight.
	mark("withdraw")
	objective("withdraw", _home)
	await reach(_home, 8.0)
	hud.set_objective("")
	await hud.fade(1.0, 2.5)
	complete(text("end_title"), text("end_text"))
