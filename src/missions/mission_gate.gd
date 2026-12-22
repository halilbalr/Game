extends Mission
## The Scaean Gate. Hector parts from Andromache, leads the sortie, holds the
## ground before the gate, and meets Patroclus in the armour of Achilles.
## Sources: Iliad 6.237-529 and 16.684-867.

## Apollo strikes Patroclus back from the wall this many times (Iliad 16.702-711).
const APOLLO_PUSHES := 3
## Each strike also comes when Patroclus has lost this share of his health, so
## the strikes follow the fight even where it is not at the wall.
const APOLLO_HEALTH := [0.7, 0.5, 0.35]
## Seconds he is kept walking back to the oak after a strike. The next strike
## cannot come sooner, even when he is already below the health marks.
const APOLLO_GAP := 12.0
## How near the wall he must come to be struck back (metres from the gate).
const WALL_REACH := 34.0
## Paris fights at Hector's side until he has lost this share of his health;
## then he is wounded and goes back through the gate.
const PARIS_WOUNDED := 0.35
## Seconds the hero must kneel at Patroclus's body to strip the armour, and the
## Achaeans who come through the front ranks to take the body back.
const STRIP_HOLD := 2.4
const BODY_FIGHT := 4

var andromache: Soldier
var nurse: Soldier
var paris: Soldier
var patroclus: Soldier
## True once Paris has been wounded and gone back through the gate.
var paris_out: bool = false
var _allies: Array[Soldier] = []
var _gp: Vector3
var _inward: Vector3
var _side: Vector3
var _oak: Vector3
var _out: Vector3


func _init() -> void:
	id = "gate"
	hero = "hector"
	preset = "evening"
	music = [&"lament", &"battle"]
	ambience = [&"battle_far", &"battle"]
	outfits = ["hector", "andromache", "townswoman", "townsman", "trojan", "paris", "achaean", "myrmidon", "patroclus"]


func _g(p: Vector3, lift: float = 0.15) -> Vector3:
	return Vector3(p.x, TroyLayout.height(p.x, p.z) + lift, p.z)


## A point on the Scaean Way [param dist] metres inside the gate, offset
## [param across] metres to the side. Keeps people out of the houses that
## line the street.
func _way(dist: float, across: float = 0.0) -> Vector3:
	var gate2 := Vector2(_gp.x, _gp.z)
	var inner := gate2 + Vector2(_inward.x, _inward.z) * 10.0
	var bend := Vector2(-96.0, 140.0)
	var p := gate2 + Vector2(_inward.x, _inward.z) * dist
	var dir := Vector2(_inward.x, _inward.z)
	if dist > 10.0:
		dir = (bend - inner).normalized()
		p = inner + dir * minf(dist - 10.0, inner.distance_to(bend))
	p += dir.orthogonal() * across
	return Vector3(p.x, TroyLayout.height(p.x, p.y) + 0.15, p.y)


func prepare() -> void:
	var gate := world.gate("scaean_gate")
	_gp = gate["pos"]
	_out = (gate["normal"] as Vector3).normalized()
	_inward = -_out
	_side = Vector3(_inward.z, 0, -_inward.x)
	_oak = world.marker("oak")
	var start := _way(56.0)
	place_player(start, yaw_to(start, _way(30.0)))
	player.combat_enabled = false
	# Andromache, and the nurse with Astyanax, under the tower.
	var meet := _g(_gp + _inward * 12.0 + _side * 3.0)
	andromache = spawn("andromache", meet, yaw_to(meet, start), {"stance": &"idle", "invulnerable": true})
	nurse = spawn("townswoman", _g(meet + _side * 1.3 + _inward * 0.4), yaw_to(meet, start),
		{"stance": &"hold_child", "invulnerable": true, "name": "Nurse", "variant": 1})
	nurse.figure.add_child(_child_bundle())
	# The watch on the gate and people of the town looking on.
	for sgn: float in [-1.0, 1.0]:
		spawn("trojan_spearman", _g(_gp + _inward * 3.5 + _side * sgn * 4.4), yaw_to(_gp, _gp + _inward), {"stance": &"sentry", "hold": true, "engage_range": 6.0})
	for i in 5:
		var p := _way(22.0 + i * 6.0, 2.9 if i % 2 == 0 else -2.9)
		spawn("townsman" if i % 2 == 0 else "townswoman", p, yaw_to(p, _way(22.0 + i * 6.0)), {"stance": &"idle", "invulnerable": true})
	# The Trojan line at the oak.
	_allies = spawn_group(["trojan_spearman", "trojan_swordsman", "trojan_spearman"], 10, _g(_oak + _inward * 6.0), 6.0,
		yaw_to(_gp, _oak), {"damage_scale": 0.7, "hold": true, "engage_range": 10.0})


func _child_bundle() -> Node3D:
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	var wrap := PackedVector2Array([Vector2(0.0, -0.2), Vector2(0.07, -0.16), Vector2(0.09, 0.0), Vector2(0.075, 0.12), Vector2(0.0, 0.16)])
	gb.lathe(&"tint", Transform3D(Basis(Vector3(0, 0, 1), 1.2), Vector3.ZERO), wrap, 8, Color(0.86, 0.8, 0.66))
	var head := PackedVector2Array([Vector2(0.0, -0.07), Vector2(0.06, -0.03), Vector2(0.065, 0.02), Vector2(0.0, 0.07)])
	gb.lathe(&"tint", Transform3D(Basis.IDENTITY, Vector3(-0.2, 0.09, 0.0)), head, 8, Color(0.78, 0.6, 0.48))
	var mi := MeshInstance3D.new()
	mi.mesh = gb.build_mesh(Mats.all())
	mi.position = Vector3(0.02, 1.2, -0.27)
	return mi


func _release_allies() -> void:
	for s in _allies:
		if is_instance_valid(s) and s.is_alive():
			s.hold = false
			s.engage_range = float(Data.tune("ai.engage_range", 24.0))
			s.set_goal(_g(_oak + Vector3(randf_range(-9, 9), 0, randf_range(-7, 7))), 3.0)


func _reinforce(count: int) -> void:
	var from := _g(_gp + _out * 6.0)
	for s in spawn_group(["trojan_spearman", "trojan_swordsman"], count, from, 2.5, yaw_to(_gp, _oak), {"damage_scale": 0.7}):
		s.set_goal(_g(_oak + Vector3(randf_range(-9, 9), 0, randf_range(-7, 7))), 3.0)
		_allies.append(s)


## Paris fights beside Hector until he is badly hurt. Then he is wounded out of
## the fight: he goes back through the gate and takes no more part in it.
func _watch_paris() -> void:
	await until(func() -> bool:
		return not is_instance_valid(paris) or paris.health < paris.max_health * PARIS_WOUNDED or ended, 0.3)
	if ended or not is_instance_valid(paris) or not paris.is_alive():
		return
	paris_out = true
	feat_fail("paris")
	paris.invulnerable = true
	# Out of the fight: no longer anyone's enemy, so nobody follows him in.
	paris.civilian = true
	paris.leader = null
	paris.engage_range = 0.0
	paris.stagger(1.2)
	var inside := _g(_gp + _inward * 10.0)
	paris.set_goal(inside, 2.0)
	hud.toast(text("paris_wounded"), 5.0)
	_trace("paris wounded")
	var clock := [0.0]
	await until(func() -> bool:
		clock[0] += 0.3
		return not is_instance_valid(paris) or paris.global_position.distance_to(inside) < 3.0 or clock[0] > 30.0, 0.3)
	if is_instance_valid(paris):
		battle.soldiers.erase(paris)
		paris.queue_free()


## Hector kneels and strips the armour of Achilles from the body; then the
## Achaeans come through the front ranks to take the body back (Iliad 16.828-17.122).
func _strip_armour() -> void:
	var body := patroclus.global_position if is_instance_valid(patroclus) else _g(_oak)
	var strip := add_interactable(body + Vector3(0, 0.3, 0), text("strip_prompt"), STRIP_HOLD, 3.0, 0.0)
	objective("strip", strip)
	await used(strip)
	strip.queue_free()
	hud.set_objective("")
	Sfx.play(&"helmet")
	_trace("armour stripped")
	await speak("strip")
	var from := _g(body + _out * 28.0)
	var men := spawn_group(["achaean_spearman", "achaean_swordsman"], BODY_FIGHT, from, 3.0, yaw_to(from, body))
	for m in men:
		m.set_goal(_g(body), 2.0)
	Sfx.play(&"horn", -4.0)
	objective("body", null)
	mark("body")
	await speak("menelaus_comes")
	await all_dead(men)
	hud.set_objective("")


func _wave(roles: Array, count: int, offset: Vector3) -> Array[Soldier]:
	var from := _g(_oak + _out * 88.0 + offset)
	var wave := spawn_group(roles, count, from, 7.0, yaw_to(from, _oak))
	for s in wave:
		s.set_goal(_g(_oak + Vector3(randf_range(-8, 8), 0, randf_range(-8, 8))), 4.0)
	Sfx.play(&"horn", -4.0)
	return wave


## The city at evening from the plain, the street behind the gate as Hector
## comes down it, and Andromache with the nurse, watching for him.
func _opening() -> Array:
	var up := Vector3.UP
	var far := _way(66.0)
	var near := _way(56.0)
	walk_hero(far, near, 14.0)
	var down := (near - far).normalized()
	var across := down.cross(up)
	var her := andromache.global_position
	var to_him := (near - her).normalized()
	return [
		[_gp + _out * 80.0 + _side * 34.0 + up * 5.0, _gp + up * 9.0, _gp + _out * 58.0 + _side * 24.0 + up * 11.0, _gp + up * 12.0, 1.0, 40.0],
		[near + down * 4.0 + across * 0.9 + up * 0.7, far + up * 1.3, near + down * 3.0 + across * 0.7 + up * 0.9, near + up * 1.5, 1.1, 36.0],
		[her + to_him * 3.4 + _side * 1.4 + up * 1.2, her + up * 1.35, her + to_him * 2.2 + _side * 0.9 + up * 1.4, her + up * 1.45, 0.9, 34.0],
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
	objective("find", andromache)
	await reach(andromache.global_position, 4.5)
	player.move_enabled = false
	player.look_toward(andromache.global_position + Vector3(0, 1.5, 0))
	hud.set_objective("")
	mark("andromache")
	scene_begin()
	stage_hero(andromache)
	await speak("andromache_1")
	await speak("andromache_2")
	await speak("andromache_3")
	await speak("hector_1")
	await speak("hector_2")
	player.look_toward(nurse.global_position + Vector3(0, 1.3, 0))
	await speak("child")
	scene_end()
	var helm := add_interactable(nurse.global_position, "Take off your helmet", 0.0, 6.0, 1.2)
	objective("helmet", nurse)
	await used(helm)
	helm.queue_free()
	hud.set_objective("")
	Sfx.play(&"helmet")
	scene_begin()
	await speak("laugh")
	await speak("prayer")
	await speak("fate")
	var home := _way(78.0)
	andromache.set_goal(home, 2.0)
	nurse.set_goal(home + Vector3(1.5, 0, 0), 2.0)
	await speak("parting")
	# Paris comes down from the citadel in his armour (Iliad 6.503-529).
	var from := _way(46.0)
	paris = spawn("paris", from, yaw_to(from, _gp), {"damage_scale": 0.6})
	# He cannot die here; wounded, he falls back (see _watch_paris).
	paris.invulnerable = true
	paris.set_goal(player.global_position + _inward * 2.0, 2.0)
	await wait(4.0)
	await speak("paris_1")
	await speak("hector_3")
	scene_end()
	paris.clear_goal()
	paris.leader = player
	paris.follow_offset = Vector3(-2.0, 0, 1.5)
	paris.invulnerable = false
	_watch_paris()
	player.move_enabled = true
	player.combat_enabled = true

	# The sortie.
	objective("sortie", _oak)
	await reach(_oak + _inward * 8.0, 13.0)
	Sfx.music(&"battle")
	await speak("rally")
	_release_allies()
	var wave := _wave(["achaean_spearman", "achaean_swordsman", "achaean_spearman"], 8, Vector3.ZERO)
	objective("hold", null)
	mark("battle")
	hud.toast(text("hint_block"), 8.0)
	Sfx.ambience(&"battle")
	await speak("wave_1")
	await all_dead(wave)

	player.heal(35.0)
	_reinforce(3)
	await wait(4.0)
	wave = _wave(["achaean_swordsman", "achaean_spearman", "achaean_spearman", "myrmidon"], 6, _side * 18.0)
	wave.append_array(_wave(["achaean_spearman", "achaean_swordsman"], 5, _side * -26.0))
	objective("hold2", null)
	hud.toast(text("hint_throw"), 8.0)
	await speak("wave_2")
	await all_dead(wave)

	# Patroclus (Iliad 16).
	player.heal(40.0)
	_reinforce(4)
	await wait(3.5)
	await speak("achilles_cry")
	var myrmidons := _wave(["myrmidon"], 9, Vector3.ZERO)
	var pfrom := _g(_oak + _out * 80.0)
	patroclus = spawn("patroclus", pfrom, yaw_to(pfrom, _oak), {"damage_scale": 1.0})
	patroclus.player_kill_only = true
	patroclus.set_goal(_g(_gp + _out * 16.0 - _side * 9.0), 4.0)
	hud.set_boss(patroclus)
	mark("patroclus")
	objective("myrmidons", patroclus)
	await speak("patroclus_1")
	# Three times at the angle of the wall: each time he comes to it, Apollo
	# strikes him back toward the oak, and he must come on again.
	for push in APOLLO_PUSHES:
		# Game-time clocks (one tick per poll) bound each wait, so a man held up on
		# the way cannot stop the fight for good.
		var clock := [0.0]
		await until(func() -> bool:
			clock[0] += 0.15
			return not patroclus.is_alive() or patroclus.global_position.distance_to(_gp) < WALL_REACH \
				or patroclus.health < patroclus.max_health * float(APOLLO_HEALTH[push]) \
				or clock[0] > 90.0 or autoplay)
		if not patroclus.is_alive():
			break
		_trace("apollo push %d of %d" % [push + 1, APOLLO_PUSHES])
		patroclus.stagger(1.6)
		Sfx.play(&"thunder")
		patroclus.set_goal(_g(_oak), 4.0)
		if push < APOLLO_PUSHES - 1:
			hud.toast(text("apollo_push"), 3.0)
			# Back to the oak for a fixed time, then on again toward the wall.
			var back := [0.0]
			await until(func() -> bool:
				back[0] += 0.15
				return not patroclus.is_alive() or back[0] >= APOLLO_GAP or autoplay)
			if patroclus.is_alive():
				patroclus.set_goal(_g(_gp + _out * 16.0 - _side * 9.0), 4.0)
		else:
			await speak("apollo_2")
			await speak("apollo_1")
	await until(func() -> bool:
		var left := 0
		for m in myrmidons:
			if is_instance_valid(m) and m.is_alive():
				left += 1
		return not patroclus.is_alive() or patroclus.health < patroclus.max_health * 0.5 or left <= 2 or autoplay)
	if patroclus.is_alive():
		# Apollo, unseen.
		Sfx.play(&"thunder")
		var env := world.atmosphere.env
		var base_fog := env.fog_density
		var tw := create_tween()
		tw.tween_property(env, "fog_density", 0.03, 1.2)
		tw.tween_interval(5.0)
		tw.tween_property(env, "fog_density", base_fog, 4.0)
		patroclus.stagger(4.0)
		patroclus.figure.remove_helmet()
		patroclus.skill = 0.3
		patroclus.health = minf(patroclus.health, patroclus.max_health * 0.38)
		# The blow out of the mist and what it does to him, seen from close by.
		mark("apollo")
		scene_begin()
		await speak("apollo_strike")
		patroclus.health = minf(patroclus.health, patroclus.max_health * 0.26)
		Blood.spray(battle, patroclus.global_position + Vector3(0, 1.2, 0), Vector3.UP, 1.5)
		patroclus.stagger(1.5)
		await speak("euphorbus")
		objective("patroclus", patroclus)
		await speak("hector_4")
		scene_end()
		player.look_toward(patroclus.figure.head_position())
	await all_dead([patroclus])
	hud.set_boss(null)
	hud.set_objective("")
	Sfx.music(&"lament")
	scene_begin()
	await wait(1.0)
	await speak("patroclus_2")
	await speak("patroclus_3")
	await speak("hector_5")
	scene_end()
	await _strip_armour()
	await hud.fade(1.0, 2.5)
	complete(text("end_title"), text("end_text"))
