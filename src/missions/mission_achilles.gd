extends Mission
## Achilles and Hector. He comes back to the war for Patroclus: the killing in
## the ford, Lycaon, Asteropaeus with his two spears, the river that rises
## against him; Hector alone before the gate, the run round the walls, the
## duel; and by night an old man in his house, come for his son.
## Source: Iliad 21.34-382, 22.25-404, 24.468-676.

## Where the hero comes to the Scamander, and the ford before him.
const FORD := Vector3(-406.0, 0.0, 303.0)

var hector: Soldier
var deiphobus: Soldier
var flood: Flood
var chase: Chase
var hut: AchillesHut
## The way the next wave comes from while one is under way (the harness's bot
## faces it and raises his shield), or INF.
var brace_from := Vector3.INF
var priam: Humanoid
var hecuba: Humanoid
var _gp: Vector3
var _out: Vector3
var _side: Vector3
var _river_men: Array[Soldier] = []
var _allies: Array[Soldier] = []
## The sky reddening over the burning banks.
var _glow: Tween
var _bank_fires: Array[Fire] = []
var _steam: Array[GPUParticles3D] = []
var _barking: bool = false
## Where a death in the flood is told as drowning.
var _in_flood: bool = false
var _wall_people: Array[Node3D] = []
var _archers: Array[Node3D] = []


func _init() -> void:
	id = "achilles"
	hero = "achilles"
	preset = "day"
	music = [&"battle", &"lament"]
	ambience = [&"battle_far", &"day", &"night"]
	outfits = ["achilles", "myrmidon", "trojan", "lycaon", "asteropaeus", "priam", "hecuba", "hector_last", "deiphobus",
		"townsman", "townswoman", "achilles_hut", "hector_dead"]


func _tune(key: String, fallback: float) -> float:
	return float((data.get("tuning", {}) as Dictionary).get(key, fallback))


func _table(key: String) -> Dictionary:
	return (data.get("tuning", {}) as Dictionary).get(key, {})


func _g(p: Vector3, lift: float = 0.1) -> Vector3:
	return Vector3(p.x, TroyLayout.height(p.x, p.z) + lift, p.z)


## A point before the Scaean Gate: [param out] metres off it, [param across]
## metres along the wall (positive to the north, away from the fig tree).
func _w(out: float, across: float, lift: float = 0.1) -> Vector3:
	return _g(_gp + _out * out + _side * across, lift)


## The first place in the river, going out from the east bank at [param z],
## that is [param deep] metres deep.
func _shallow(z: float, deep: float) -> Vector3:
	var x := TroyLayout.scamander_x(z) + 20.0
	while x > TroyLayout.scamander_x(z):
		if River.depth_at(TroyLayout.ground(x, z)) >= deep:
			break
		x -= 0.25
	return _g(Vector3(x, 0.0, z), 0.05)


## A line spoken in the fight, which goes on meanwhile.
func _bark(key: String) -> void:
	if autoplay or _barking:
		return
	_barking = true
	await speak(key)
	_barking = false


## Somebody in the story who is no soldier: a figure on a node of his own.
func _extra(outfit: String, at: Vector3, face: Vector3, called: String = "", weapon: String = "", size: float = 1.0) -> Humanoid:
	var holder := Node3D.new()
	add_child(holder)
	holder.global_position = at
	holder.rotation.y = yaw_to(at, face)
	var h := Humanoid.new()
	h.scale = Vector3.ONE * size
	holder.add_child(h)
	h.setup(outfit, Data.characters["outfits"][outfit], 0, weapon)
	h.called = called
	h.watching = false
	return h


func prepare() -> void:
	var gate := world.gate("scaean_gate")
	_gp = gate["pos"]
	_out = (gate["normal"] as Vector3).normalized()
	_side = Vector3(-_out.z, 0, _out.x)
	(gates["scaean_gate"] as GateDoors).snap(false, true)
	place_player(_g(FORD), PI * 0.5)
	player.combat_enabled = false
	_trees()
	# The rout: Trojans running for the water, and his own men behind him.
	for i in 6:
		var from := _g(FORD + Vector3(-9.0 - 3.5 * (i % 3), 0, -7.0 + i * 2.6))
		var man := spawn("trojan_spearman" if i % 2 == 0 else "trojan_swordsman", from, PI * 0.5, {"throws": 0})
		_river_men.append(man)
	for i in 3:
		var at := _g(FORD + Vector3(7.0 + 1.5 * i, 0, -3.0 + 3.0 * i))
		_allies.append(spawn("myrmidon", at, PI * 0.5, {"leader": player, "damage_scale": 0.5, "invulnerable": true}))


## Elms, willows and tamarisks along the banks (Iliad 21.350): what the fire
## of Hephaestus will burn.
func _trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 350
	var kinds: Array[String] = ["oak", "tamarisk", "olive"]
	for i in 12:
		var z := 262.0 + i * 8.5 + rng.randf_range(-2.0, 2.0)
		var bank := 1.0 if i % 3 != 0 else -1.0
		var x := TroyLayout.scamander_x(z) + bank * rng.randf_range(17.0, 22.0)
		if absf(z - FORD.z) < 15.0 and bank > 0.0:
			# (None where the fight is: nothing hangs in his eyes there.)
			z = FORD.z + 16.0 * signf(z - FORD.z)
			x += 5.0
		var tree := MeshInstance3D.new()
		tree.mesh = Props.tree_mesh(kinds[i % 3], 40 + i)
		tree.scale = Vector3.ONE * (0.8 if i % 3 == 0 else 1.25)
		tree.rotation.y = rng.randf_range(0.0, TAU)
		add_child(tree)
		tree.global_position = _g(Vector3(x, 0, z), -0.1)
		tree.set_meta(&"bank", true)
		tree.add_to_group(&"river_trees")


# --- the ford --------------------------------------------------------------------

## Along the water to the ford; the Trojans running into it; and the one they
## run from.
func _opening() -> Array:
	var up := Vector3.UP
	var mid := TroyLayout.scamander_x(330.0)
	var level := River.here.level_at(330.0)
	var near := River.here.level_at(FORD.z)
	var edge := _shallow(FORD.z, 0.3)
	_rout()
	walk_hero(_g(FORD + Vector3(22.0, 0, 0)), _g(FORD), 17.5)
	return [
		[Vector3(mid, level + 0.7, 338.0), Vector3(mid + 1.0, level + 0.6, 300.0), Vector3(mid + 2.0, level + 1.1, 326.0),
			Vector3(mid + 6.0, level + 1.4, 300.0), 0.8, 50.0],
		[Vector3(edge.x - 5.5, near + 0.45, FORD.z + 5.0), Vector3(edge.x + 9.0, near + 1.6, FORD.z - 1.0),
			Vector3(edge.x - 7.5, near + 0.55, FORD.z + 3.6), Vector3(edge.x + 1.0, near + 0.9, FORD.z - 2.0), 1.1, 50.0],
		[_g(FORD + Vector3(-5.5, 0, 1.9)) + up * 0.45, _g(FORD + Vector3(6, 0, 0)) + up * 1.4,
			_g(FORD + Vector3(-3.2, 0, 0.9)) + up * 1.2, _g(FORD) + up * 1.66, 1.3, 34.0],
	]


## They break and run for the water as the picture comes to them.
func _rout() -> void:
	for i in _river_men.size():
		var man := _river_men[i]
		man.civilian = true
		man.figure.stance = &"idle"
		man.global_position = _g(FORD + Vector3(-4.0 - 2.2 * (i % 3), 0, -7.5 + i * 2.6))
		man.rotation.y = PI * 0.5
	await wait(4.2)
	for i in _river_men.size():
		var man := _river_men[i]
		if is_instance_valid(man) and man.civilian:
			var z := man.global_position.z
			man.haste = 1.2 + 0.08 * (i % 3)
			man.set_goal(_g(Vector3(TroyLayout.scamander_x(z) + 6.0 + 1.5 * (i % 3), 0, z)), 1.0)


func _ford() -> void:
	mark("ford")
	for i in _river_men.size():
		var man := _river_men[i]
		if is_instance_valid(man):
			# Penned against the water, they turn.
			man.civilian = false
			man.haste = 1.0
			man.clear_goal()
			man.global_position = _shallow(FORD.z - 6.0 + i * 2.4, 0.15 + 0.12 * (i % 3))
			man.rotation.y = -PI * 0.5
	player.combat_enabled = true
	objective("ford", _g(Vector3(FORD.x - 22.0, 0, FORD.z)))
	Sfx.ambience(&"battle_far")
	await _bark("ford_1")
	_hint_in_water()
	await all_dead(_river_men)
	# The rest stand in the river itself.
	var men: Array[Soldier] = []
	for i in 7:
		var z := FORD.z - 10.0 + i * 3.4
		var from := _g(Vector3(TroyLayout.scamander_x(z) - 7.0 - 3.0 * (i % 2), 0, z))
		var man := spawn(["trojan_spearman", "trojan_swordsman"][i % 2], from, -PI * 0.5, {"throws": 1 if i % 3 == 0 else 0})
		if man != null:
			man.set_goal(_shallow(z, 0.7), 2.0)
			men.append(man)
	objective("ford2", men[0] if not men.is_empty() else null)
	_bark("myrmidon_1")
	await all_dead(men)
	hud.set_objective("")
	await wait(1.2)
	_bark("ford_2")


## The rule of the water, told when he first stands in it.
func _hint_in_water() -> void:
	await until(func() -> bool: return player.wading > 0.3 or ended or autoplay, 0.3)
	if not autoplay:
		hud.toast(text("hint_wade"), 7.0)


# --- Lycaon ----------------------------------------------------------------------

## Iliad 21.34-135. He comes up out of the river without helmet, shield or
## spear, and takes the hero by the knees.
func _lycaon() -> void:
	mark("lycaon")
	player.heal(30.0)
	await until(func() -> bool: return not _barking, 0.1)
	var z := clampf(player.global_position.z, FORD.z - 9.0, FORD.z + 9.0)
	var at := _shallow(z, 0.34)
	var from := _g(Vector3(at.x - 6.5, 0, z + 2.4), 0.05)
	var here := _g(at + Vector3(1.12, 0, 0), 0.05)
	scene_begin()
	_hold_allies(true)
	place_player(here, yaw_to(here, at))
	if double != null:
		# The shield on his back: the man at his knees is seen past him.
		double.figure.slung = true
		double.stand()
	var man := spawn("lycaon", from, yaw_to(from, here), {"invulnerable": true, "hold": true})
	man.yield_fight(&"idle")
	var him := man.figure
	var up := Vector3.UP
	Sfx.ambience(&"day")
	# Up out of the deep water, stumbling, and down before him.
	him.stance = &"wounded"
	him.speed = 1.5
	him.stride = Vector2(0, 1)
	him.mood = &"afraid"
	var on := create_tween()
	on.tween_property(man, "global_position", at, 4.2)
	var level := River.here.level_at(z)
	film([
		pic(Vector3(from.x + 3.2, level + 0.4, from.z + 2.6), from + up * 1.2, Vector3(from.x + 4.4, level + 0.5, from.z + 2.2), at + up * 1.2, 2.6, 40.0, {"follow": him}),
		pic(here + Vector3(0.5, 1.7, -1.5), at + up * 1.0, here + Vector3(0.35, 1.6, -1.3), at + up * 0.72, 2.6, 40.0),
	])
	for i in 3:
		await wait(1.0)
		Impact.splash(battle, man.global_position + up * 0.4, 0.7)
	await wait(1.25)
	on.kill()
	man.global_position = at
	him.speed = 0.0
	him.stance = &"beseech"
	Impact.splash(battle, at + up * 0.35, 1.4)
	Sfx.play_at(&"wade", at)
	if double != null:
		double.stance = &"idle"
		him.reach_l = here + Vector3(-0.14, 0.62, 0.16)
		him.reach_r = here + Vector3(-0.14, 0.72, -0.14)
	await wait(0.7)
	var me := hero_figure()
	await speak("lycaon_1")
	await speak("lycaon_2")
	await speak("achilles_1")
	await speak("achilles_2")
	await speak("achilles_3")
	# He lets go: the hands come away and stay in the air.
	him.reach_l = null
	him.reach_r = null
	await speak_over("lycaon_3", [
		pic(at + Vector3(-0.2, 0.9, 1.9), at + Vector3(0.1, 0.95, 0.0), at + Vector3(0.1, 0.8, 1.5), at + Vector3(0.2, 0.85, 0.0), 1.0, 40.0),
		portrait(&"close", him, 1.0, -1.0, me),
	])
	scene_end()
	objective("lycaon", man)
	var strike := add_interactable(at + up * 0.5, text("spare_prompt"), 0.0, 3.4, 0.3)
	player.move_enabled = false
	player.look_toward(at + up * 1.0)
	await used(strike)
	strike.queue_free()
	hud.set_objective("")
	player.viewmodel.attack(&"thrust", 0.3, 0.12, 0.6)
	await wait(0.34)
	man.invulnerable = false
	Sfx.play_at(&"stab", at + up * 1.0)
	Blood.spray(battle, at + up * 1.05, Vector3(-0.5, 0.4, 0.0), 1.2)
	him.mood = &"pain"
	player.jar(0.12)
	man.yielded = false
	man.kill(Vector3(-1.0, 0.0, 0.1))
	await wait(1.0)
	River.here.bleed(at, 1.4)
	# He takes him by the foot and throws him to the stream (21.120).
	scene_begin()
	await speak_over("achilles_4", [
		portrait(&"medium", me, 1.0, 1.0) if me != null else pic(here + up * 2.0, at, here + up * 2.2, at, 1.0),
		pic(Vector3(at.x - 2.5, level + 0.5, z - 9.0), Vector3(at.x - 1.0, level + 0.1, z), Vector3(at.x - 4.0, level + 0.9, z - 10.0),
			Vector3(at.x - 3.0, level, z - 5.0), 1.2, 38.0),
	])
	scene_end()
	if double != null:
		double.figure.slung = false
	player.move_enabled = true
	_hold_allies(false)


## His own men stand back out of a picture, and come on again after it.
func _hold_allies(on: bool) -> void:
	for i in _allies.size():
		var man := _allies[i]
		if not is_instance_valid(man) or not man.is_alive():
			continue
		man.hold = on
		if on:
			var at := _g(player.global_position + Vector3(9.0 + 1.6 * i, 0, 5.0 - 5.0 * i))
			man.global_position = at
			man.velocity = Vector3.ZERO


# --- Asteropaeus -----------------------------------------------------------------

## Iliad 21.139-204. A man who throws with either hand, two spears at once.
func _asteropaeus() -> void:
	mark("asteropaeus")
	player.heal(25.0)
	var z := clampf(player.global_position.z, FORD.z - 6.0, FORD.z + 6.0)
	var at := _g(Vector3(TroyLayout.scamander_x(z) - 9.5, 0, z), 0.05)
	var here := _shallow(z, 0.45)
	var man := spawn("asteropaeus", at, yaw_to(at, here), {"hold": true, "throws": 0, "engage_range": 0.0, "swoop_every": 0.0})
	man.invulnerable = true
	scene_begin()
	_hold_allies(true)
	place_player(here, yaw_to(here, at))
	if double != null:
		double.stand()
	_film_last = man.figure
	await speak("achilles_5")
	await speak("aster_1")
	scene_end()
	man.invulnerable = false
	hud.set_boss(man)
	Sfx.music(&"battle")
	objective("asteropaeus", man)
	hud.toast(text("hint_two"), 6.0)
	if not autoplay:
		await _volleys(man, int(_tune("volleys", 3)))
	if man.is_alive() and not autoplay:
		man.arm("sword")
		man.hold = false
		man.engage_range = float(Data.tune("ai.engage_range", 24.0))
		man.swoop_every = _tune("aster_swoop", 11.0)
		Sfx.play_at(&"whoosh_slash", man.global_position + Vector3(0, 1.2, 0))
	await all_dead([man])
	hud.set_boss(null)
	hud.set_objective("")
	_hold_allies(false)
	await wait(1.6)
	await speak("achilles_6")


## Two spears at once, [param count] times: one at the hero, one where he is
## going. If he comes within reach the man fights him with what is in his hand.
func _volleys(man: Soldier, count: int) -> void:
	for i in count:
		await wait(1.5 if i == 0 else 2.3)
		if not man.is_alive():
			return
		var gap := man.global_position.distance_to(player.global_position)
		if gap < 5.0:
			break
		man.engage_range = 0.0
		await _casts(man, _tune("aster_cast", 34.0), 2, 1.25)
		man.engage_range = 5.0


## [param man] draws back and casts [param spears] at the hero, who has
## [param windup] seconds to raise his shield. Returns "missed", "blocked" or "hit".
func _casts(man: Soldier, damage: float, spears: int = 1, windup: float = 1.2) -> String:
	var at := player.global_position
	man.rotation.y = yaw_to(man.global_position, at)
	man.figure.attack(&"throw", windup, 0.12, 0.6)
	Sfx.play_at(&"shout", man.global_position + Vector3(0, 1.5, 0), -4.0)
	await wait(windup)
	if not man.is_alive():
		return "missed"
	var outcome := {"what": "missed"}
	var on_hurt := func(_amount: float, blocked: bool) -> void:
		outcome["what"] = "blocked" if blocked else "hit"
	player.damaged.connect(on_hurt)
	var t := 0.0
	for i in spears:
		var ahead := (player.global_position - man.global_position)
		ahead.y = 0.0
		ahead = ahead.normalized()
		var hand := -0.3 if i == 0 else 0.32
		var from := man.eye_position() + ahead * 0.5 + ahead.cross(Vector3.UP) * hand
		var speed := _tune("cast_speed", 22.0)
		t = from.distance_to(player.global_position) / speed
		var aim := player.global_position + Vector3(0, 1.1, 0)
		if i > 0:
			aim += Vector3(player.velocity.x, 0, player.velocity.z) * t * 0.8
		battle.throw_spear(man, man.side, from, (aim - from) / maxf(t, 0.05) + Vector3(0, 4.9 * t, 0), damage * man.damage_scale)
		if spears > 1:
			await wait(0.16)
	await wait(t + 0.35)
	player.damaged.disconnect(on_hurt)
	return outcome["what"]


# --- the river ---------------------------------------------------------------------

## Iliad 21.211-382. The river speaks to him, is answered, and rises.
func _the_river() -> void:
	mark("river")
	var z := FORD.z
	var at := _g(Vector3(TroyLayout.scamander_x(z) + 5.0, 0, z), 0.05)
	_clear_field()
	flood = Flood.new()
	add_child(flood)
	flood.setup(player, battle, _table("flood"))
	flood.broke.connect(func(met: bool) -> void:
		hud.toast(text("wave_met" if met else "wave_down"), 2.2)
		if not met:
			feat_fail("waves"))
	hud.set_fade(1.0)
	scene_begin()
	place_player(at, 0.0)
	if double != null:
		double.stand()
	hud.fade(0.0, 0.8)
	Sfx.music(&"")
	var up := Vector3.UP
	var top := Vector3(at.x, River.here.level_at(z), z)
	var down := River.downstream(z)
	await speak_over("scamander_1", [
		pic(top + down * 26.0 + up * 0.45, top + up * 1.0, top + down * 19.0 + up * 0.35, top + up * 1.1, 1.1, 34.0),
		pic(top - down * 9.0 + up * 0.3 + Vector3(2.0, 0, 0), top + up * 1.2, top - down * 6.5 + up * 0.4 + Vector3(1.2, 0, 0), top + up * 1.3, 1.0, 38.0),
	])
	await speak("achilles_7")
	# It gathers itself: the colour goes out of it, and it climbs.
	flood.swell(_tune("rise", 0.3), 7.0)
	Sfx.play(&"thunder", -6.0)
	Sfx.ambience(&"battle")
	var face := hero_figure().head_position() if hero_figure() != null else top + up * 0.75
	await speak_over("scamander_2", [
		pic(top - down * 16.0 + up * 0.5 + Vector3(-5, 0, 0), top - down * 34.0 + up * 0.5, top - down * 11.0 + up * 0.7 + Vector3(-3, 0, 0),
			top - down * 40.0 + up * 1.2, 1.0, 40.0),
		pic(top + down * 3.2 + up * 0.55 + Vector3(1.5, 0, 0), face - up * 0.1, top + down * 2.4 + up * 0.7 + Vector3(1.1, 0, 0), face, 1.0, 40.0),
	])
	scene_end()
	hud.set_fade(0.0)
	_in_flood = true
	Sfx.music(&"battle")
	player.look_toward(at - down * 20.0 + up)
	objective("river", null)
	hud.toast(text("hint_wave"), 9.0)
	var waves := 1 if autoplay else int(_tune("waves", 4))
	for i in waves:
		if autoplay:
			break
		if not player.is_alive():
			await _never
		var here := player.global_position
		brace_from = here - River.downstream(here.z) * 30.0
		objective("river", brace_from + up)
		_brace_until_past()
		if i == 2:
			_bark("achilles_8")
		elif i == 1:
			hud.toast(text("hint_bank"), 4.0)
		await flood.wave()
		create_tween().tween_property(River.here, "rise", minf(River.here.rise + _tune("rise_each", 0.08), 0.6), 1.5)
		await wait(_tune("wave_gap", 0.6))
	brace_from = Vector3.INF
	await until(func() -> bool: return not _barking and not player.is_bowled(), 0.1)
	hud.set_objective("")
	_in_flood = false
	await _hephaestus()


## The bot's shield comes down once the wave has gone by.
func _brace_until_past() -> void:
	await until(func() -> bool: return flood.due < 0.0 or ended, 0.05)
	await wait(0.3)
	brace_from = Vector3.INF


## Iliad 21.328-382. Fire on the river: the trees along it burn, the water
## boils and gives way, and he walks out of it.
func _hephaestus() -> void:
	mark("fire")
	scene_begin()
	var z := player.global_position.z
	var mid := _g(Vector3(TroyLayout.scamander_x(z) + 6.0, 0, z), 0.05)
	var shore := _g(Vector3(TroyLayout.scamander_x(z) + 17.0, 0, z), 0.05)
	place_player(mid, yaw_to(mid, shore))
	var up := Vector3.UP
	var level := River.here.level_at(z)
	_light_the_banks()
	var down := River.downstream(z)
	Sfx.play(&"thunder")
	var top := Vector3(mid.x, level, z)
	if not autoplay:
		# On the bank, and still, by the time the river begs.
		walk_hero(mid, shore, _line_seconds("fire_1", 13.0))
	flood.ebb(13.0)
	await speak_over("fire_1", [
		pic(top + Vector3(-7.0, 0.8, 0) + down * 9.0, top + Vector3(14, 3.5, 0) - down * 14.0, top + Vector3(-6.0, 1.3, 0) + down * 7.0,
			top + Vector3(14, 4.0, 0) - down * 10.0, 1.2, 56.0),
		pic(top + Vector3(1.0, 9.0, 0) + down * 26.0, top - down * 12.0, top + Vector3(0, 7.0, 0) + down * 20.0, top - down * 14.0, 0.9, 48.0),
		pic(shore + Vector3(4.6, 0.7, 1.2), top + Vector3(5.0, 1.0, 0), shore + Vector3(3.4, 1.2, 0.9), shore + up * 1.5, 1.1, 42.0),
	])
	await speak_over("scamander_3", [
		pic(top - down * 14.0 + Vector3(-3, 0.35, 0), top - down * 40.0 + up * 0.6, top - down * 18.0 + Vector3(-3, 0.3, 0), top - down * 44.0 + up * 0.4, 1.0, 44.0),
		portrait(&"medium", hero_figure(), 1.2) if hero_figure() != null else pic(shore + up * 2.0, top, shore + up * 2.0, top, 1.0),
	])
	await hud.fade(1.0, 1.4 if not autoplay else 0.05)
	scene_end()
	flood.queue_free()
	flood = null
	River.here.calm()
	for f in _bank_fires:
		f.queue_free()
	_bank_fires.clear()
	for s in _steam:
		s.queue_free()
	_steam.clear()
	# (A scene skipped is over before the sky has finished reddening.)
	if _glow != null:
		_glow.kill()
	world.atmosphere.set_fire(0.0)
	Sfx.ambience(&"battle_far")


## Fire in every tree on the bank, one after another down the river, and
## steam off the water.
func _light_the_banks() -> void:
	var trees := get_tree().get_nodes_in_group(&"river_trees")
	trees.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.z > b.global_position.z)
	var step := 2 if Game.lite else 1
	for i in range(0, trees.size(), step):
		var tree := trees[i] as Node3D
		var fire := Fire.new(0.95, not Game.lite or i % 4 == 0)
		add_child(fire)
		fire.take_tree(tree, 0.25 * i, 2.4)
		_bank_fires.append(fire)
	# And the rushes and the galingale at the water's edge (21.351).
	for i in range(0, 10, step):
		var z := player.global_position.z - 38.0 + i * 8.0
		var edge := _shallow(z, 0.02) + Vector3(1.6, 0.1, 0)
		var low := Fire.new(0.5, i % 3 == 0)
		low.spread(1.4, 0.12, 2.4)
		add_child(low)
		low.global_position = edge
		low.scale = Vector3.ONE * 0.05
		low.create_tween().tween_property(low, "scale", Vector3(1.4, 1.2, 2.4), 1.6).set_delay(0.5 + 0.3 * i)
		_bank_fires.append(low)
	_glow = create_tween()
	_glow.tween_method(func(k: float) -> void: world.atmosphere.set_fire(k), 0.0, 0.5, 5.0)
	for i in (3 if Game.lite else 6):
		var z := player.global_position.z - 26.0 + i * 11.0
		var puff := _steam_puff()
		add_child(puff)
		puff.global_position = Vector3(TroyLayout.scamander_x(z), River.here.level_at(z), z)
		_steam.append(puff)


## White steam rising off a patch of the river.
func _steam_puff() -> GPUParticles3D:
	Fire._ensure_meshes()
	var p := GPUParticles3D.new()
	p.amount = 14 if Game.lite else 26
	p.lifetime = 3.6
	p.preprocess = 0.5
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(9.0, 0.1, 6.0)
	m.direction = Vector3.UP
	m.spread = 14.0
	m.gravity = Vector3(0.4, 0.5, 0.0)
	m.initial_velocity_min = 0.6
	m.initial_velocity_max = 1.6
	m.scale_min = 2.4
	m.scale_max = 5.0
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.92, 0.9, 0.86, 0.0))
	ramp.set_color(1, Color(0.8, 0.78, 0.75, 0.0))
	ramp.add_point(0.3, Color(0.93, 0.9, 0.85, 0.16))
	var tex := GradientTexture1D.new()
	tex.gradient = ramp
	m.color_ramp = tex
	p.process_material = m
	p.draw_pass_1 = Fire._smoke_mesh
	p.visibility_aabb = AABB(Vector3(-14, -1, -12), Vector3(28, 14, 24))
	return p


## Everyone still in the river of the fight just over goes.
func _clear_field() -> void:
	for s in battle.soldiers.duplicate():
		if is_instance_valid(s):
			battle.soldiers.erase(s)
			(s as Soldier).queue_free()
	_allies.clear()


func _on_player_died() -> void:
	if not _in_flood:
		super()
		return
	if ended:
		return
	await get_tree().create_timer(1.2).timeout
	fail(text("drowned_title"), text("drowned_text"), "text_drowned_text")


# --- the wall ----------------------------------------------------------------------

## Priam and Hecuba over the gate, others of the city by them, and Hector
## alone outside it, his shield against the tower (22.97).
func _man_the_wall() -> void:
	var tower := world.marker("great_tower")
	var south := world.marker("scaean_south_tower")
	var rim := tower + _out * 1.6
	priam = _extra("priam", rim + _side * -0.75, rim + _out * 20.0, "Priam", "", 0.98)
	hecuba = _extra("hecuba", rim + _side * 0.75 - _out * 0.15, rim + _out * 20.0, "Hecuba", "", 0.95)
	_wall_people.append_array([priam, hecuba])
	for i in 4:
		var kind := "townswoman" if i % 2 == 0 else "townsman"
		var h := _extra(kind, tower - _out * (0.5 + 0.5 * (i % 2)) + _side * (-1.8 + 1.2 * i), rim + _out * 20.0)
		_wall_people.append(h)
	for i in 3:
		var a := _extra("trojan", south + _out * 1.4 + _side * (-1.3 + 1.3 * i), south + _out * 20.0, "", "bow" if i > 0 else "spear")
		a.stance = &"sentry"
		_archers.append(a)
		_wall_people.append(a)


func _the_wall() -> void:
	mark("wall")
	hud.toast("", 0.0)
	preset = "evening"
	world.set_preset(preset, Game.settings["quality"])
	_man_the_wall()
	var from := _w(94.0, 12.0)
	place_player(from, yaw_to(from, _gp))
	player.heal(60.0)
	var at := _w(11.5, 1.5)
	hector = spawn("hector_last", at, yaw_to(at, from), {"name": "Hector", "variant": 0, "civilian": true, "invulnerable": true,
		"hold": true, "stance": &"guard", "least_health": 1.0})
	hector.figure.watching = false
	Sfx.music(&"lament")
	hud.fade(0.0, 1.6 if not autoplay else 0.05)
	# The city drinks and gets its breath; the gate is shut; one man is outside.
	scene_begin()
	var gate_at := _gp + Vector3.UP * 3.0
	await speak_over("wall_1", [
		pic(_w(52.0, 20.0) + Vector3.UP * 13.0, _gp + Vector3.UP * 6.0, _w(38.0, 14.0) + Vector3.UP * 9.5, _gp + Vector3.UP * 7.0, 1.1, 46.0),
		pic(_w(27.0, 7.0) + Vector3.UP * 1.0, gate_at, _w(21.0, 5.0) + Vector3.UP * 1.3, at + Vector3.UP * 1.6, 1.2, 46.0),
		pic(from + _out * 3.0 + _side * 1.2 + Vector3.UP * 1.9, _gp + Vector3.UP * 5.0, from + _out * 2.4 + _side * 1.0 + Vector3.UP * 1.85, _gp + Vector3.UP * 4.5, 0.8, 40.0),
	])
	scene_end()
	objective("wall", hector)
	if autoplay:
		await reach(_w(46.0, 5.0), 10.0)
	await until(func() -> bool: return player.global_position.distance_to(_gp) < 52.0)
	hud.set_objective("")
	mark("pleas")
	scene_begin()
	var here := _w(46.0, 5.0)
	place_player(here, yaw_to(here, at))
	if double != null:
		double.stand()
	var up := Vector3.UP
	var ph := priam.head_position()
	var hh := hecuba.head_position()
	var man := hector.figure
	priam.look_point = man.head_position()
	hecuba.look_point = man.head_position()
	await speak_over("priam_1", [
		pic(ph + _out * 2.7 - _side * 1.1 - up * 0.5, ph - up * 0.1, ph + _out * 2.1 - _side * 0.9 - up * 0.4, ph - up * 0.05, 1.0, 30.0, {"follow": priam}),
		# What he sees: down over the edge of the wall, his son alone before it.
		pic(ph + _out * 2.3 - _side * 1.4 + up * 0.7, man.head_position() - up * 0.4, ph + _out * 2.7 - _side * 1.1 + up * 0.3, man.head_position() - up * 0.2, 1.0, 34.0),
	])
	await speak_over("priam_2", [
		pic(ph + _out * 1.3 - _side * 0.55 - up * 0.06, ph - up * 0.04, ph + _out * 1.1 - _side * 0.45 - up * 0.04, ph - up * 0.03, 1.0, 26.0, {"follow": priam}),
	])
	await speak_over("hecuba_1", [
		pic(hh + _out * 1.4 + _side * 0.6 - up * 0.04, hh - up * 0.04, hh + _out * 1.15 + _side * 0.5 - up * 0.03, hh - up * 0.03, 1.1, 27.0, {"follow": hecuba}),
		pic(at + _out * 9.0 + _side * 3.0 + up * 0.8, at + up * 2.6, at + _out * 7.5 + _side * 2.4 + up * 0.9, at + up * 2.2, 0.9, 50.0),
	])
	var face := man.head_position()
	await speak_over("hector_1", [
		portrait(&"medium", man, 1.0, 1.0),
		portrait(&"close", man, 1.2, 1.0),
	])
	# Achilles comes on, the bronze blazing on him like the rising sun
	# (22.131-135); and the shaking takes the other.
	var near := _w(25.0, 3.0)
	walk_hero(_w(40.0, 5.0), near, 6.5)
	var run := func() -> void:
		await wait(6.6)
		man.mood = &"afraid"
		man.flinch(0.6, 0.4, &"body")
		await wait(1.5)
		hector.hold = false
		hector.haste = _hector_haste(6.4)
		hector.set_goal(_fig(), 3.0)
	run.call()
	await speak_over("runs", [
		pic(_w(20.0, 4.6) + up * 0.6, _w(38.0, 5.0) + up * 1.4, _w(19.0, 4.2) + up * 1.0, _w(26.0, 3.2) + up * 1.6, 1.1, 34.0),
		pic(face + _out * 1.5 + _side * 0.7, face - up * 0.05, face + _out * 1.2 + _side * 0.55, face - up * 0.04, 0.75, 25.0, {"follow": man, "carry": man}),
		pic(_w(15.0, 9.0) + up * 0.9, at + up * 1.2, _w(14.0, 6.0) + up * 1.4, at - _side * 14.0 + up * 1.2, 1.0, 46.0),
	])
	scene_end()


func _fig() -> Vector3:
	return _g(Vector3(-150.0, 0, 296.0))


## The run speed he needs as a share of a common man's (see Soldier.haste).
func _hector_haste(speed: float) -> float:
	return speed / (float(Data.tune("ai.run_speed", 4.4)) * hector._pace)


## Once round toward the fig tree and out by the springs, twice at the gate
## and twice turned from it (22.136-207).
func _the_run() -> void:
	mark("chase")
	chase = Chase.new(_gp + _out * 3.0, _table("chase"))
	chase.add_leg(_fig(), "chase_2")
	chase.add_leg(_g(Vector3(-232.0, 0, 292.0)))
	chase.add_leg(_g(Vector3(-300.0, 0, 236.0)), "chase_3")
	chase.add_leg(_g(Vector3(-331.0, 0, 168.0)))
	chase.add_leg(_w(34.0, 70.0))
	chase.add_leg(_w(62.0, 30.0), "", true)
	chase.add_leg(chase.gate, "", true)
	chase.add_leg(_w(74.0, -6.0), "chase_4")
	chase.add_leg(_w(58.0, -62.0))
	chase.add_leg(_w(30.0, -78.0))
	chase.add_leg(_w(40.0, -40.0), "", true)
	chase.add_leg(chase.gate, "", true)
	chase.add_leg(_w(100.0, 12.0))
	chase.add_leg(_w(66.0, 30.0))
	var from := _w(24.0, 3.0)
	if player.global_position.distance_to(from) > 8.0 or autoplay:
		place_player(from, yaw_to(from, _w(12.0, -20.0)))
	hector.hold = false
	hector.invulnerable = true
	# "Swift-footed": he can run like this three times round a city.
	player.role = player.role.duplicate()
	var tires: Variant = player.role.get("sprint_cost")
	player.role["sprint_cost"] = float(_table("chase").get("sprint_cost", 1.6))
	player.stamina = player.max_stamina
	Sfx.music(&"battle")
	hud.toast(text("hint_chase"), 8.0)
	objective("chase", hector)
	_bark("chase_1")
	if autoplay:
		hector.clear_goal()
		await wait(0.1)
		return
	var shot_t := 0.0
	var said := -1
	var ahead := -1
	var told_far := 0.0
	var nearest := INF
	while true:
		await wait(0.1)
		shot_t += 0.1
		told_far = maxf(told_far - 0.1, 0.0)
		var him := hector.global_position
		var me := player.global_position
		nearest = minf(nearest, Vector2(him.x - chase.gate.x, him.z - chase.gate.z).length())
		var now := chase.step(him, me)
		if now == &"in":
			await _he_is_in()
		if now == &"over":
			break
		if now == &"turned":
			hud.toast(text("chase_turned"), 3.0)
			Sfx.play(&"horn", -10.0)
			hector.figure.flinch(0.7, 0.8, &"legs")
			if nearest < 10.0:
				feat_fail("gate")
			nearest = INF
			objective("chase", hector)
		if chase.leg != ahead:
			ahead = chase.leg
			hector.set_goal(chase.heading(), 2.0)
			if chase.dashing() and not bool(chase.legs[ahead - 1]["dash"]):
				hud.toast(text("chase_gate"), 5.0)
				Sfx.play(&"horn", -4.0)
				hud.set_objective(str((data["objectives"] as Dictionary)["chase"]), chase.gate + Vector3(0, 1.5, 0), text("chase_gate"))
		hector.haste = _hector_haste(chase.speed(him, me))
		if ahead != said and not _barking and str(chase.legs[ahead]["line"]) != "":
			said = ahead
			_bark(str(chase.legs[ahead]["line"]))
		if told_far <= 0.0 and him.distance_to(me) > 34.0 and not chase.dashing():
			told_far = 14.0
			hud.toast(text("chase_far"), 3.0)
		# From the tower they shoot at the man under the wall.
		if shot_t > _tune("wall_shot_every", 1.6) and me.distance_to(_gp) < _tune("wall_reach", 46.0):
			shot_t = 0.0
			_shoot_from_wall()
	hector.clear_goal()
	if tires == null:
		player.role.erase("sprint_cost")
	else:
		player.role["sprint_cost"] = tires
	hud.set_objective("")
	await until(func() -> bool: return not _barking, 0.1)


func _shoot_from_wall() -> void:
	if _archers.is_empty():
		return
	var man: Humanoid = _archers[randi() % _archers.size()]
	var from := man.head_position() + _out * 0.6
	var t := from.distance_to(player.global_position) / 34.0
	var aim := player.global_position + Vector3(player.velocity.x, 0, player.velocity.z) * t * randf_range(0.7, 1.15) \
		+ Vector3(randf_range(-1.4, 1.4), 0.8, randf_range(-1.4, 1.4))
	battle.shoot_arrow(man, &"trojan", from, (aim - from) / t + Vector3(0, 4.9 * t, 0), _tune("wall_arrow", 9.0))


## He has got to the gate: it opens a hand's breadth, and it is over.
func _he_is_in() -> void:
	player.control_enabled = false
	(gates["scaean_gate"] as GateDoors).open(1.2)
	hector.set_goal(_g(_gp - _out * 9.0), 1.0)
	await hud.fade(1.0, 1.6)
	fail(text("lost_title"), text("lost_text"), "text_lost_text")
	await _never


# --- the duel ----------------------------------------------------------------------

## The golden scales of Zeus (22.209-213), hung in the air of the plain.
func _scales() -> void:
	var up := Vector3.UP
	var at := _w(80.0, 10.0) + up * 130.0
	var root := Node3D.new()
	add_child(root)
	root.global_position = at
	root.rotation.y = yaw_to(Vector3.ZERO, -_out)
	var beam := Node3D.new()
	root.add_child(beam)
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	var gold := &"gold"
	for sx: float in [-1.0, 1.0]:
		for i in 8:
			var a := i / 8.0
			var b := (i + 1) / 8.0
			var p := Vector3(sx * a * 1.5, 0.16 * sin(a * PI), 0)
			var q := Vector3(sx * b * 1.5, 0.16 * sin(b * PI), 0)
			var m := (p + q) * 0.5
			gb.box(gold, Transform3D(Basis(Vector3(0, 0, 1), atan2(q.y - p.y, q.x - p.x)), m), Vector3(p.distance_to(q) * 1.08, 0.085 - 0.045 * a, 0.06), Color.WHITE, false, 0)
	gb.lathe(gold, Transform3D(Basis.IDENTITY, Vector3(0, 0.0, 0)), PackedVector2Array([Vector2(0.0, -0.12), Vector2(0.07, -0.06), Vector2(0.05, 0.05), Vector2(0.09, 0.14), Vector2(0.03, 0.26), Vector2(0.0, 0.3)]), 14)
	var bar := MeshInstance3D.new()
	bar.mesh = gb.build_mesh(Mats.all_local())
	beam.add_child(bar)
	var pans: Array[Node3D] = []
	for sx: float in [-1.0, 1.0]:
		var pan := Node3D.new()
		root.add_child(pan)
		pans.append(pan)
		var pb := GeoBuilder.new()
		pb.chunk_size = 0.0
		pb.lathe(gold, Transform3D(Basis.IDENTITY, Vector3(0, -1.36, 0)), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.3, 0.03), Vector2(0.5, 0.13), Vector2(0.52, 0.15), Vector2(0.48, 0.15), Vector2(0.28, 0.06), Vector2(0.0, 0.035)]), 26)
		for i in 3:
			var a := TAU * i / 3.0 + 0.4
			var foot := Vector3(cos(a) * 0.5, -1.22, sin(a) * 0.5)
			var along := foot.normalized()
			pb.box(gold, Transform3D(Basis(Quaternion(Vector3.DOWN, along)), foot * 0.5), Vector3(0.014, foot.length(), 0.014), Color.WHITE, false, 0)
		var pm := MeshInstance3D.new()
		pm.mesh = pb.build_mesh(Mats.all_local())
		pan.add_child(pm)
		# A man's death, in each: a small flame.
		var doom := Fire.new(0.09)
		doom.position = Vector3(0, -1.28, 0)
		pan.add_child(doom)
	var lean := func(a: float) -> void:
		beam.rotation.z = a
		for i in 2:
			var sx := -1.0 if i == 0 else 1.0
			pans[i].position = Basis(Vector3(0, 0, 1), a) * Vector3(sx * 1.5, 0, 0)
	lean.call(0.0)
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void: lean.call(0.05 * sin(k * 9.0) * (1.0 - k)), 0.0, 1.0, 4.2)
	tw.tween_method(func(k: float) -> void: lean.call(-0.34 * k), 0.0, 1.0, 3.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var ahead := -root.global_basis.z
	await speak_over("scales", [
		pic(at - ahead * -5.6 + up * -1.6, at + up * -0.4, at - ahead * -4.4 + up * -1.3, at + up * -0.55, 1.0, 40.0),
	])
	tw.kill()
	root.queue_free()


func _the_duel() -> void:
	mark("duel")
	var stand := _w(66.0, 30.0)
	var here := _w(78.0, 24.0)
	hector.clear_goal()
	hector.yield_fight(&"guard")
	hector.global_position = stand
	hector.rotation.y = yaw_to(stand, here)
	place_player(here, yaw_to(here, stand))
	scene_begin()
	await _scales()
	if double != null:
		double.stand()
	Sfx.music(&"lament")
	await speak("athena_1")
	# Deiphobus, as he seems to be.
	var up := Vector3.UP
	var beside := _g(stand - _side * 1.7 - _out * 0.5)
	var from := _g(stand - _out * 9.0 - _side * 4.0)
	deiphobus = spawn("deiphobus", from, yaw_to(from, stand), {"civilian": true, "invulnerable": true, "stance": &"guard"})
	deiphobus.yield_fight(&"guard")
	var brother := deiphobus.figure
	brother.speed = 2.6
	brother.stride = Vector2(0, 1)
	hector.rotation.y = yaw_to(stand, from)
	var on := create_tween()
	on.tween_property(deiphobus, "global_position", beside, 3.2)
	on.tween_property(brother, "speed", 0.0, 0.1)
	var man := hector.figure
	await speak_over("deiphobus_1", [
		pic(_g(stand + _side * 2.6 + _out * 1.4) + up * 1.3, stand + up * 1.5, _g(stand + _side * 2.2 + _out * 1.0) + up * 1.4, beside + up * 1.5, 1.0, 44.0),
		pic(stand + (beside - stand).normalized() * -0.9 + _out * 0.75 + up * 1.72, beside + up * 1.6, stand + (beside - stand).normalized() * -0.7 + _out * 0.65 + up * 1.7,
			beside + up * 1.62, 1.1, 34.0),
	])
	# Turned to him, to say it to his face.
	on.kill()
	brother.speed = 0.0
	deiphobus.global_position = beside
	deiphobus.rotation.y = yaw_to(beside, stand)
	hector.rotation.y = yaw_to(stand, beside)
	await speak_over("hector_2", [portrait(&"over", man, 1.0, 1.0, brother), portrait(&"close", man, 1.4, 1.0, brother)])
	# Out to meet each other.
	var a := _w(68.5, 28.6)
	var b := _w(74.5, 25.6)
	hector.global_position = a
	hector.rotation.y = yaw_to(a, b)
	place_player(b, yaw_to(b, a))
	if double != null:
		double.stand()
	_film_last = man
	await speak("hector_3")
	await speak("achilles_9")
	await _first_casts()
	scene_end()
	await _fight()


## His spear over Hector's head; Hector's at him, to be taken on the shield;
## and no one there when he calls for another (22.273-311).
func _first_casts() -> void:
	var up := Vector3.UP
	var man := hector.figure
	var a := hector.global_position
	var b := player.global_position
	var line := (a - b).normalized()
	var aside := line.cross(up)
	var me := hero_figure()
	if me != null:
		film([
			pic(b - line * 1.7 + aside * 1.1 + up * 1.7, a + up * 1.2, b - line * 1.5 + aside * 1.0 + up * 1.65, a + up * 1.2, 1.5, 44.0),
			pic(a - line * 2.6 + aside * 1.3 + up * 0.8, b + up * 1.7, a - line * 2.4 + aside * 1.2 + up * 0.85, b + up * 1.9, 1.7, 44.0),
		])
		me.attack(&"throw", 0.95, 0.12, 0.7)
		await wait(1.0)
		var from := me.head_position() + line * 0.5
		var over := a + up * 1.95 + line * 1.0
		var t := from.distance_to(over) / 17.0
		battle.throw_spear(player, &"achaean", from, (over - from) / t + Vector3(0, 4.9 * t, 0), 0.0)
		await wait(0.12)
		man.crouching = true
		await wait(1.6)
		man.crouching = false
		await wait(0.4)
	await speak("hector_4")
	scene_end()
	# His own eyes now: the shield up, or not.
	player.look_toward(a + up * 1.5)
	player.move_enabled = false
	objective("duel", hector)
	hector.yielded = false
	hector.hold = true
	hector.engage_range = 0.0
	var what := "blocked"
	if not autoplay:
		what = await _casts(hector, _tune("hector_cast", 70.0), 1, 1.7)
	if what == "blocked":
		player.jar(0.6)
	scene_begin()
	hector.yield_fight(&"guard")
	man.set_weapon("")
	player.move_enabled = true
	# He looks round for Deiphobus, and there is no one there.
	battle.soldiers.erase(deiphobus)
	deiphobus.queue_free()
	hector.rotation.y = yaw_to(a, a - _out)
	await speak("hector_5")
	await speak_over("alone", [
		pic(a + _out * 1.9 + aside * 0.9 + up * 1.9, a - _out * 12.0 + up * 0.8, a + _out * 2.4 + aside * 1.3 + up * 2.8, a - _out * 10.0 + up * 0.6, 1.0, 50.0)])
	await wait(0.8)
	await speak_over("hector_6", [portrait(&"close", man, 1.0, 1.0)])
	hector.rotation.y = yaw_to(a, b)
	hector.arm("sword")
	Sfx.play_at(&"whoosh_slash", a + up * 1.2)
	_film_last = null
	await speak("hector_7")


## The fight: he is worn down through the phases of "phases" in the mission's
## tuning, each with its own lines, his own pace and how often he swoops, until
## no life is left him but what the story keeps.
func _fight() -> void:
	mark("fight")
	if hector.weapon_id != "sword":
		hector.arm("sword")
	hector.civilian = false
	hector.resume_fight()
	hector.hold = false
	hector.invulnerable = false
	hector.aware = true
	hector.engage_range = 60.0
	hector.max_health = _tune("hector_health", 900.0)
	hector.health = hector.max_health
	hector.least_health = hector.max_health * 0.04
	hector.nerve = 1.0
	player.combat_enabled = true
	player.move_enabled = true
	player.heal(100.0)
	hud.set_boss(hector)
	objective("duel", hector)
	Sfx.music(&"battle")
	Sfx.ambience(&"battle")
	var phases: Array = (data.get("tuning", {}) as Dictionary).get("phases", [])
	var next := 0
	var told := {"swoop": false}
	hector.swooped.connect(func(stage: StringName) -> void:
		if stage == &"back" and not told["swoop"]:
			told["swoop"] = true
			hud.toast(text("hint_swoop"), 5.0))
	var queue: Array[String] = []
	while not autoplay and hector.is_alive() and hector.health > hector.least_health + 1.0:
		if next < phases.size() and hector.health <= hector.max_health * float(phases[next]["from"]):
			var p: Dictionary = phases[next]
			hector.skill = float(p.get("skill", hector.skill))
			hector.damage_scale = float(p.get("damage", 1.0))
			hector.swoop_every = float(p.get("swoop", 0.0))
			for key: String in p.get("lines", []):
				queue.append(key)
			if next > 0:
				Sfx.play_at(&"shout", _gp + Vector3(0, 9, 0), 4.0)
			next += 1
			_trace("duel phase %d" % next)
		if not queue.is_empty() and not _barking:
			_bark(queue.pop_front())
		await wait(0.1)
	await until(func() -> bool: return not _barking, 0.1)
	await _the_opening_in_the_bronze()


## The one place the bronze leaves bare (22.321-327), and what is said over it.
func _the_opening_in_the_bronze() -> void:
	mark("opening")
	hud.set_boss(null)
	hud.set_objective("")
	Sfx.music(&"lament")
	var man := hector.figure
	hector.invulnerable = true
	hector.yield_fight(&"wounded")
	hector.collision_layer = 0
	scene_begin()
	stage_hero(hector, 2.3)
	var up := Vector3.UP
	var a := hector.global_position
	var b := player.global_position
	hector.rotation.y = yaw_to(a, b)
	var line := (b - a).normalized()
	var aside := line.cross(up)
	man.settle()
	var head := man.head_position()
	await speak_over("opening", [
		pic(head + line * 1.5 + aside * 1.0 - up * 0.1, head - up * 0.2, head + line * 0.95 + aside * 0.62 + up * 0.02, head - up * 0.14, 1.0, 34.0, {"follow": man, "carry": man}),
	])
	scene_end()
	player.look_toward(head - up * 0.15)
	objective("opening", hector)
	player.move_enabled = false
	player.equip("spear")
	var blow := add_interactable(a + up * 1.2, text("opening_prompt"), 0.0, 4.0, 0.3)
	await used(blow)
	blow.queue_free()
	hud.set_objective("")
	player.viewmodel.attack(&"thrust", 0.34, 0.1, 0.8)
	await wait(0.4)
	var throat := man.head_position() - up * 0.16 + line * 0.06
	Sfx.play_at(&"stab", throat)
	Blood.spray(battle, throat, line * 0.5 + up * 0.35, 1.4)
	player.jar(0.25)
	scene_begin()
	man.mood = &"pain"
	man.flinch(1.5, 0.2, &"head")
	man.bloody(man.body_point(Vector3(0.05, 0.42, -0.1)), 0.24)
	film([
		pic(a + aside * 3.0 + line * 0.9 + up * 1.2, a + line * 0.7 + up * 1.2, a + aside * 2.7 + line * 0.9 + up * 0.8, a + line * 0.5 + up * 0.75, 3.2, 42.0),
		pic(a + line * 1.7 + aside * 0.9 + up * 0.5, a + up * 0.55, a + line * 1.5 + aside * 0.8 + up * 0.45, a + up * 0.5, 2.0, 40.0),
	])
	if hero_figure() != null:
		hero_figure().attack(&"thrust", 0.05, 0.1, 1.6)
	await wait(0.9)
	man.stance = &"spent"
	Sfx.play_at(&"fall", a)
	Impact.dust(battle, a + up * 0.1, 0.9)
	man.drop_shield(-aside * 3.0 - line * 0.6)
	man.set_weapon("")
	await wait(1.5)
	man.remove_helmet()
	Sfx.play_at(&"helmet", a + up)
	# On his back in the dust, his feet to the man who stands over him.
	hector.rotation.y = yaw_to(a, b)
	man.stance = &"dying"
	await wait(1.3)
	Blood.pool(battle, a)
	_film_last = man
	await speak("achilles_11")
	await speak("hector_10")
	await speak("achilles_12")
	await speak("hector_11")
	# The head goes down; the eyes close; the picture goes up from him.
	head = man.head_position()
	man.stance = &"lie"
	man.sleeping = true
	await speak_over("soul", [
		pic(head + line * 0.5 + aside * 1.4 + up * 0.7, head, head + line * 0.4 + aside * 1.5 + up * 0.9, head, 0.7, 32.0),
		pic(a + aside * 2.0 + up * 3.2, a + line * 0.8 + up * 0.2, a + aside * 2.6 + up * 9.0, a + line * 0.6, 1.2, 44.0),
	])
	await speak("achilles_13")
	await _behind_the_chariot(a)


## Iliad 22.395-411. What he does to him, seen from the wall by those who
## have to see it.
func _behind_the_chariot(at: Vector3) -> void:
	mark("dragged")
	if autoplay:
		scene_end()
		return
	hud.set_fade(1.0)
	hector.visible = false
	player.global_position = _w(120.0, 60.0)
	if double != null:
		double.enabled = false
	var up := Vector3.UP
	var car := Chariot.new()
	# "Yellow" Xanthus and "dappled" Balius (Iliad 16.149).
	car.coats = ["chestnut", "dapple"]
	add_child(car)
	car.build()
	var driver := _extra("achilles", Vector3.ZERO, Vector3.FORWARD, "", "", 1.07)
	car.carry(driver)
	driver.drive = 1.0
	var body := _extra("hector_dead", at, at + _out, "", "", 1.05)
	body.stance = &"trailed"
	body.sleeping = true
	body.settle()
	var trail := body.get_parent() as Node3D
	var thong := MeshInstance3D.new()
	var strand := CylinderMesh.new()
	strand.top_radius = 0.014
	strand.bottom_radius = 0.014
	strand.height = 1.0
	strand.radial_segments = 6
	thong.mesh = strand
	thong.material_override = StandardMaterial3D.new()
	(thong.material_override as StandardMaterial3D).albedo_color = Color(0.32, 0.2, 0.11)
	add_child(thong)
	# Along beyond the ditch and then away over the plain, well clear of the oak.
	var way: Array[Vector3] = [_w(66.0, 74.0), _w(61.0, 38.0), _w(68.0, 12.0), _w(98.0, 4.0), _w(180.0, 26.0)]
	var curve := Curve3D.new()
	for i in way.size():
		var tangent := (way[mini(i + 1, way.size() - 1)] - way[maxi(i - 1, 0)]) * 0.2
		curve.add_point(way[i], -tangent, tangent)
	var whole := curve.get_baked_length()
	var pace := 7.5
	var gone := {"d": 0.0, "on": true}
	Impact.road_dust(trail)
	var drive := func() -> void:
		while gone["on"] and is_inside_tree():
			var dt := get_process_delta_time()
			gone["d"] += pace * dt
			var d: float = minf(gone["d"], whole)
			var p := _g(curve.sample_baked(d), 0.0)
			var q := _g(curve.sample_baked(minf(d + 1.0, whole)), 0.0)
			car.global_position = p
			if p.distance_to(q) > 0.05:
				car.look_at(q, up)
			car.roll_on(pace, dt)
			var back := _g(curve.sample_baked(maxf(d - 3.4, 0.0)), 0.02)
			var tail := _g(curve.sample_baked(maxf(d - 1.6, 0.0)), 0.02)
			# By the feet, flat on the ground as it goes, and jolted by it.
			trail.global_position = back.lerp(tail, 0.4)
			trail.look_at(tail, up)
			trail.rotate_object_local(Vector3.BACK, 0.12 * sin(d * 1.3))
			trail.rotate_object_local(up, 0.05 * sin(d * 1.7))
			var feet := trail.global_position + (tail - back).normalized() * 0.95 + up * 0.14
			var bar := car.global_position + (back - tail).normalized() * 0.4 + up * 0.42
			thong.global_position = (feet + bar) * 0.5
			thong.global_basis = Basis(Quaternion(up, (bar - feet).normalized())).scaled_local(Vector3(1.0, feet.distance_to(bar), 1.0))
			await get_tree().process_frame
	drive.call()
	hud.fade(0.0, 0.9)
	Sfx.play_at(&"shout", _gp + Vector3(0, 9, 0), 6.0)
	hecuba.mood = &"sad"
	priam.mood = &"sad"
	var hh := hecuba.head_position()
	var ph := priam.head_position()
	hecuba.look_point = _w(50.0, 10.0) + up
	priam.look_point = _w(50.0, 10.0) + up
	# How long each picture holds, as shares of the line.
	var holds: Array[float] = [1.2, 0.9, 1.2, 1.0]
	var share := _line_seconds("dragged", 12.0) / (holds[0] + holds[1] + holds[2] + holds[3])
	var veil := func() -> void:
		await wait((holds[0] + holds[1]) * share + 1.2)
		if not _skipping and is_instance_valid(hecuba):
			hecuba.reach_l = hecuba.head_position() + Vector3(0, 0.12, 0) + _side * 0.12
			hecuba.reach_r = hecuba.head_position() + Vector3(0, 0.12, 0) - _side * 0.12
			hecuba.reach_weight = 1.0
			await wait(0.9)
			var cloth := hecuba.take_helmet(self)
			if cloth != null:
				var fall := create_tween().set_parallel()
				fall.tween_property(cloth, "global_position", cloth.global_position - up * 9.0 + _out * 3.0, 3.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
				fall.tween_property(cloth, "rotation", Vector3(1.6, 1.0, -1.2), 3.6)
			hecuba.reach_l = null
			hecuba.reach_r = null
			hecuba.stance = &"pray"
	veil.call()
	# Where the car is as each of them opens.
	var at_car := func(held: float) -> Vector3:
		return _g(curve.sample_baked(minf(pace * share * held, whole)), 0.0)
	var by: Vector3 = at_car.call(0.0)
	var on_way: Vector3 = (at_car.call(1.0) - by).normalized()
	var beside := on_way.cross(up)
	var under: Vector3 = at_car.call(holds[0])
	var going: Vector3 = at_car.call(holds[0] + holds[1])
	var off: Vector3 = at_car.call(holds[0] + holds[1] + holds[2])
	await speak_over("dragged", [
		# Beside him, going with the wheels.
		pic(by - on_way * 4.6 - beside * 3.0 + up * 1.5, by - on_way * 1.9 + up * 0.35, by - on_way * 2.4 - beside * 3.6 + up * 1.7,
			by + on_way * 0.4 + up * 0.6, holds[0], 44.0, {"follow": car, "carry": car}),
		# From the wall, over his father's shoulder.
		pic(ph - _out * 2.6 - _side * 1.1 + up * 2.0, under + up * 0.5, ph - _out * 2.3 - _side * 0.9 + up * 1.9, going + up * 0.5, holds[1], 24.0),
		pic(hh + _out * 1.9 + _side * 0.9 - up * 0.1, hh - up * 0.02, hh + _out * 1.5 + _side * 0.7, hh, holds[2], 30.0, {"follow": hecuba}),
		pic(ph + up * 5.0 - _out * 2.0, off + up * 1.0, ph + up * 7.0 - _out * 2.5, at_car.call(holds[0] + holds[1] + holds[2] + holds[3]) + up * 1.0, holds[3], 17.0),
	])
	await hud.fade(1.0, 1.4)
	gone["on"] = false
	scene_end()
	car.queue_free()
	trail.queue_free()
	thong.queue_free()


# --- the house of Achilles -----------------------------------------------------------

func _build_hut() -> void:
	battle.soldiers.erase(hector)
	if is_instance_valid(hector):
		hector.queue_free()
	for h in _wall_people:
		if is_instance_valid(h):
			h.get_parent().queue_free()
	_wall_people.clear()
	_archers.clear()
	preset = "night"
	world.set_preset("night", Game.settings["quality"])
	hut = AchillesHut.new()
	add_child(hut)
	hut.global_position = AchillesHut.ground()
	# Its door to the east, to Troy.
	hut.rotation.y = PI * 0.5
	hut.build()
	lamp_share = 0.45
	world.atmosphere.shelter(AchillesHut.SHADE, 1.0)
	Sfx.ambience(&"night")
	Sfx.music(&"lament")


## Iliad 24.468-676.
func _the_old_man() -> void:
	mark("hut")
	_build_hut()
	var up := Vector3.UP
	if double != null:
		double.enabled = true
		double.dress("achilles_hut", 1.07)
		double.stance = &"seated"
	player.combat_enabled = false
	player.move_enabled = false
	player.stoop = true
	# Nothing in his hands: they are what the old man has come for.
	player.weapons.clear()
	player.viewmodel.set_weapon("")
	player.weapon_changed.emit("")
	player.heal(100.0)
	var seat := hut.at("seat")
	var door := hut.at("door")
	place_player(seat, yaw_to(seat, door))
	priam = _extra("priam", hut.at("yard"), seat, "Priam", "", 0.98)
	var old := priam.get_parent() as Node3D
	var kneel := hut.at("kneel")
	var ahead := (door - seat).normalized()
	var aside := ahead.cross(up)
	scene_begin()
	await wait(0.4)
	hud.fade(0.0, 2.0 if not autoplay else 0.05)
	# He comes in out of the dark, past the fire, and nobody sees him.
	priam.speed = 1.0
	priam.stride = Vector2(0, 1)
	var hearth := hut.at("hearth")
	var round_fire := hearth - aside * 1.35
	var walk := create_tween()
	walk.tween_method(func(k: float) -> void:
		var at := hut.at("yard").lerp(door, minf(k * 2.2, 1.0))
		if k > 0.4545:
			var j := (k - 0.4545) / 0.5455
			at = door.lerp(round_fire, minf(j * 1.7, 1.0)) if j < 0.588 else round_fire.lerp(kneel, (j - 0.588) / 0.412)
		at.y = seat.y - 0.02 if at.distance_to(seat) < door.distance_to(seat) + 0.2 else hut.at("yard").y
		var to := at - old.global_position
		to.y = 0.0
		if to.length() > 0.004:
			old.rotation.y = lerp_angle(old.rotation.y, atan2(-to.x, -to.z), 0.12)
		old.global_position = at, 0.0, 1.0, maxf(_line_seconds("hut_1", 14.0) - 1.4, 5.0) if not autoplay else 0.1)
	await speak_over("hut_1", [
		pic(hut.at("yard") + ahead * 13.0 + aside * 3.0 + up * 2.2, door + up * 1.4, hut.at("yard") + ahead * 9.5 + aside * 2.0 + up * 2.0, door + up * 1.4, 1.0, 40.0),
		pic(hut.at("chair") - ahead * 1.2 - aside * 1.5 + up * 1.9, door + up * 1.2, hut.at("chair") - ahead * 1.0 - aside * 1.4 + up * 1.8, door + up * 1.1, 1.0, 50.0),
		pic(kneel + aside * 2.3 + ahead * 1.3 + up * 1.1, kneel + ahead * 0.6 + up * 1.2, kneel + aside * 2.0 + ahead * 1.0 + up * 1.0, kneel - ahead * 0.3 + up * 1.0, 1.1, 44.0),
	])
	walk.kill()
	old.global_position = kneel
	old.rotation.y = yaw_to(kneel, seat)
	priam.speed = 0.0
	priam.stance = &"beseech"
	var me := hero_figure()
	# He takes the hand in both of his, and puts his lips to it (24.478).
	var hands := seat + ahead * 0.5 + up * 0.74
	var held := Marker3D.new()
	add_child(held)
	held.global_position = hands
	priam.perform(&"kiss_hand", held)
	if me != null:
		me.perform(&"hand_taken", held)
	_film_last = priam
	if not autoplay and not _skipping:
		# (Up to his lips, a moment there, and down again on the knee.)
		var kiss := create_tween()
		kiss.tween_interval(0.7)
		kiss.tween_method(func(k: float) -> void:
			held.global_position = hands.lerp(priam.mouth_anchor().global_position - up * 0.03, k), 0.0, 1.0, 0.9).set_trans(Tween.TRANS_SINE)
		kiss.tween_interval(1.0)
		kiss.tween_property(held, "global_position", hands, 0.9).set_trans(Tween.TRANS_SINE)
		film([pic(hands + aside * 1.15 + ahead * 0.5 + up * 0.5, hands + ahead * 0.22 + up * 0.16, hands + aside * 1.0 + ahead * 0.42 + up * 0.44, hands + ahead * 0.2 + up * 0.18, 1.0, 36.0)])
		await wait(3.7)
		kiss.kill()
	# (He does not let go of it while he speaks.)
	for each: Humanoid in [priam, me]:
		if each != null:
			each.deed_t = Handwork.seconds(each.deed) - 0.4
			each.deed_waits = true
	held.global_position = hands
	await speak("priam_4")
	# The two of them, and then the face of the one who has to hear it.
	var between := seat.lerp(kneel, 0.5)
	var two := pic(between + aside * 2.3 + ahead * 0.25 + up * 1.2, between + up * 1.0, between + aside * 1.95 + ahead * 0.2 + up * 1.12, between + up * 0.98, 1.0, 40.0)
	await speak_over("priam_5", [two, portrait(&"close", me, 1.1, -1.0, priam)] if me != null else [two])
	if me != null:
		me.mood = &"sad"
	await speak_over("priam_6", [portrait(&"close", priam, 1.0, -1.0, me), portrait(&"close", me, 0.8, 1.0, priam)] if me != null else [two])
	await speak_over("priam_7", [
		portrait(&"close", priam, 1.0, 1.0, me),
		pic(hands + aside * 0.95 + ahead * 0.42 + up * 0.32, hands + ahead * 0.12 + up * 0.12, hands + aside * 0.8 + ahead * 0.36 + up * 0.28, hands + ahead * 0.11 + up * 0.13, 0.7, 34.0),
		portrait(&"close", priam, 0.8, 1.0, me),
	])
	# Both of them, and the fire.
	if double != null:
		double.stance = &"grieve"
	if me != null:
		me.end_deed()
	priam.end_deed()
	held.queue_free()
	priam.stance = &"kneel"
	priam.mood = &"sad"
	var ph := priam.head_position()
	await speak_over("weep", [
		pic(kneel + aside * 2.4 + ahead * 0.1 + up * 1.05, kneel - ahead * 0.3 + up * 0.95, kneel + aside * 2.0 + up * 1.0, kneel - ahead * 0.3 + up * 0.95, 1.0, 42.0),
		pic(ph + ahead * -0.9 + aside * 0.8 + up * 0.05, ph - up * 0.05, ph + ahead * -0.8 + aside * 0.65, ph - up * 0.05, 1.0, 30.0, {"follow": priam}),
		pic(hearth + ahead * 1.3 + aside * 0.95 + up * 0.8, seat + up * 1.0, hearth + ahead * 1.8 + aside * 0.8 + up * 1.15, seat + up * 1.0, 1.1, 40.0),
	])
	scene_end()
	player.look_toward(ph - up * 0.1)
	objective("priam", ph)
	var hand := add_interactable(kneel + up * 0.8, text("raise_prompt"), 0.0, 3.0, 0.25, &"raise", priam.handhold(&"hands"))
	hand.begun.connect(func(_p: Node3D) -> void:
		# The old man lets his hands be taken.
		var to := priam.handhold(&"hands").global_position
		var across := priam.global_basis.x.normalized()
		priam.reach_l = to - across * 0.08
		priam.reach_r = to + across * 0.08
		create_tween().tween_property(priam, "reach_weight", 1.0, 0.6))
	await used(hand)
	hand.queue_free()
	hud.set_objective("")
	await _raised(old)
	await _his_son()


## He takes the old man by the hand and lifts him up, and seats him (24.515).
func _raised(old: Node3D) -> void:
	mark("raised")
	scene_begin()
	var up := Vector3.UP
	var seat := hut.at("seat")
	var kneel := hut.at("kneel")
	var ahead := (hut.at("door") - seat).normalized()
	var aside := ahead.cross(up)
	var stool := hut.at("stool")
	player.stoop = false
	if double != null:
		double.stance = &"idle"
	place_player(seat + ahead * 0.12, yaw_to(seat, kneel))
	var me := hero_figure()
	# By both hands, and the hands go up with him.
	var clasp := Marker3D.new()
	add_child(clasp)
	clasp.global_position = kneel - ahead * 0.42 + up * 0.92
	if me != null and not autoplay:
		me.perform(&"raise", clasp)
		me.deed_t = Handwork.contact(&"raise")
		me.deed_waits = true
		me.reach_weight = 1.0
	var hold := func(_k: float) -> void:
		# (In his own hands, wherever they are by now.)
		var in_l: Vector3 = clasp.global_position + aside * 0.08
		var in_r: Vector3 = clasp.global_position - aside * 0.08
		if me != null and me.deed == &"raise" and me.reach_l is Vector3 and me.reach_r is Vector3:
			in_l = (me.reach_r as Vector3) + ahead * 0.03 - up * 0.03
			in_r = (me.reach_l as Vector3) + ahead * 0.03 - up * 0.03
		priam.reach_l = in_l
		priam.reach_r = in_r
		priam.reach_weight = 1.0
	hold.call(0.0)
	film([pic(kneel + aside * 2.5 + ahead * 0.4 + up * 1.2, kneel - ahead * 0.4 + up * 1.1, kneel + aside * 2.2 + ahead * 0.3 + up * 1.35, kneel - ahead * 0.4 + up * 1.35, 3.0, 42.0)])
	await wait(0.5)
	priam.stance = &"idle"
	if me != null and me.deed == &"raise":
		# (He straightens his back as the old man comes up.)
		me.deed_t = Handwork.contact(&"raise") + 0.31
	if not autoplay and not _skipping:
		var rise := create_tween().set_parallel()
		rise.tween_property(clasp, "global_position", kneel - ahead * 0.42 + up * 1.1, 1.3).set_trans(Tween.TRANS_SINE)
		rise.tween_method(hold, 0.0, 1.0, 2.2)
	await wait(2.2)
	if me != null:
		me.end_deed()
	clasp.queue_free()
	priam.reach_l = null
	priam.reach_r = null
	priam.reach_weight = 0.0
	# To the stool, and down on it.
	old.global_position = stool + (seat - stool).normalized() * 0.12
	old.rotation.y = yaw_to(stool, seat)
	priam.stance = &"seated"
	priam.settle()
	place_player(seat, yaw_to(seat, stool))
	if double != null:
		double.stance = &"seated"
		double.stand()
		double.figure.settle()
	_film_last = priam
	if double != null and not autoplay and not _skipping:
		# Two men in two chairs by one fire: both of them, and each as he
		# hears it, not one face for half a minute.
		var him := double.figure
		var half := (seat + stool) * 0.5
		var off := (stool - seat).normalized().cross(up)
		if off.dot(aside) < 0.0:
			off = -off
		await speak_over("achilles_14", [
			pic(half + off * 2.7 + up * 1.15, half + up * 0.85, half + off * 2.35 + up * 1.1, half + up * 0.9, 4.2, 40.0, {"lit": priam}),
			portrait(&"over", him, 4.0, 1.0, priam), portrait(&"close", priam, 4.2, 1.0)])
		await speak_over("achilles_15", [portrait(&"close", him, 5.0, 1.0), portrait(&"close", priam, 3.6, -1.0), portrait(&"close", him, 4.3, -1.0)])
	else:
		await speak("achilles_14")
		await speak("achilles_15")
	await speak("achilles_16")
	scene_end()


## He lifts Hector on to the bier and the wagon himself (24.589).
func _his_son() -> void:
	mark("body")
	lamp_share = 1.0
	var up := Vector3.UP
	var bier := hut.at("bier")
	var body := _extra("hector_dead", bier + up * 0.57, bier + up * 0.57 + hut.global_basis * Vector3(0.34, 0, 0.94), "", "", 1.05)
	body.sleeping = true
	var rest := body.get_parent() as Node3D
	# A good cloak thrown over him, dyed (24.588): as it hangs when he is borne,
	# and as it lies over him laid out.
	var cloaks := {}
	for how: StringName in [&"borne", &"laid"]:
		body.stance = how
		body.settle()
		cloaks[how] = Draped.cloak_over(body, Color(0.36, 0.1, 0.14), Color(0.74, 0.58, 0.28))
		(cloaks[how] as Node3D).visible = false
	(cloaks[&"laid"] as Node3D).visible = true
	# Up from his chair, with the door before him.
	var chair := hut.at("seat")
	var out := (hut.at("door") - chair).normalized()
	place_player(chair + out * 0.6 + out.cross(up) * 0.5, yaw_to(chair, hut.at("door")))
	player.move_enabled = true
	if double != null:
		double.stance = &"idle"
	# Out by the door first: the way to the bier lies through no wall.
	var step := hut.at("door") + out * 1.0
	objective("body", step + up * 0.4)
	await reach(step, 1.7)
	create_tween().tween_method(func(k: float) -> void: world.atmosphere.shelter(AchillesHut.SHADE, k), 1.0, 0.0, 1.5)
	objective("body", bier + up * 0.8)
	var lift := add_interactable(bier + up * 0.7, text("body_prompt"), 0.0, 2.6, 0.2, &"lift")
	await used(lift)
	lift.queue_free()
	# Up into his arms, and heavy: eight paces to the wagon.
	var lay := body.body_point(Vector3.ZERO)
	body.stance = &"borne"
	body.settle()
	# (The two lie at different heights over their own feet: he stays where he
	# lay, and goes up from there.)
	rest.global_position += lay - body.body_point(Vector3.ZERO)
	(cloaks[&"laid"] as Node3D).visible = false
	(cloaks[&"borne"] as Node3D).visible = true
	rest.reparent(player)
	player.pace = _tune("burden", 0.42)
	player.set_action(&"bear")
	var borne := Transform3D(Basis(up, PI * 0.5), Vector3(0.12, -0.02, -0.52))
	if autoplay:
		rest.transform = borne
	else:
		var rise := create_tween()
		rise.tween_property(rest, "transform", borne, Handwork.seconds(&"lift") - Handwork.contact(&"lift")).set_trans(Tween.TRANS_SINE)
	_trace("bearing the body")
	var wagon := hut.at("wagon")
	objective("body", wagon + up * 0.9)
	var bed := hut.at("bed")
	var on_bed := Transform3D(Basis(up, hut.global_rotation.y), bed - up * 0.12)
	var down := add_interactable(wagon + up * 0.9, text("wagon_prompt"), 0.0, 3.2, 0.2, &"lay")
	down.begun.connect(func(_p: Node3D) -> void:
		# He goes down with the arms that hold him.
		rest.reparent(self)
		body.stance = &"laid"
		body.settle()
		(cloaks[&"borne"] as Node3D).visible = false
		(cloaks[&"laid"] as Node3D).visible = true
		create_tween().tween_property(rest, "global_transform", on_bed, HANDS_UP + Handwork.contact(&"lay")).set_trans(Tween.TRANS_SINE))
	await used(down)
	down.queue_free()
	hud.set_objective("")
	mark("wagon")
	player.pace = 1.0
	player.set_action(&"")
	rest.global_transform = on_bed
	body.settle()
	await wait(Handwork.seconds(&"lay") - Handwork.contact(&"lay"))
	await _the_truce(body, bed)


## A prayer to Patroclus, and the days for the burying.
func _the_truce(body: Humanoid, bed: Vector3) -> void:
	scene_begin()
	var up := Vector3.UP
	var out := (hut.at("door") - hut.at("seat")).normalized()
	var aside := out.cross(up)
	var here := bed - aside * 1.35
	here.y = hut.at("yard").y + 0.05
	if here.distance_to(hut.at("yard")) > bed.distance_to(hut.at("yard")):
		here = bed + aside * 1.35
		here.y = hut.at("yard").y + 0.05
	place_player(here, yaw_to(here, bed))
	var old := priam.get_parent() as Node3D
	var by := here + out * 1.9
	old.global_position = by
	old.rotation.y = yaw_to(by, here)
	priam.stance = &"idle"
	priam.settle()
	if double != null:
		double.stance = &"idle"
		double.stand()
		double.figure.settle()
	var me := hero_figure()
	var head := body.head_position()
	var away := (here - bed)
	away.y = 0.0
	away = away.normalized()
	await speak_over("achilles_17", [
		pic(bed - away * 1.7 + out * 1.0 + up * 0.75, here + up * 1.5, bed - away * 1.5 + out * 0.7 + up * 0.7, here + up * 1.55, 1.0, 40.0),
		pic(head + away * 0.9 + up * 0.9, head, head + away * 0.75 + up * 0.75, head, 0.8, 34.0),
	])
	_film_last = priam
	await speak("achilles_18")
	await speak("priam_8")
	await speak("achilles_19")
	# Up and back from the wagon and its lamps, over the camp and the ships.
	film([pic(here + out * 5.0 + up * 2.6, bed + up * 0.6, here + out * 15.0 + up * 12.0, bed, 7.0, 44.0)])
	if me != null:
		me.hear(&"sad", 6.0)
	await wait(4.2)
	await hud.fade(1.0, 2.6 if not autoplay else 0.05)
	scene_end()


# --- the story ------------------------------------------------------------------------

func run() -> void:
	hud.set_fade(1.0)
	Sfx.music(&"lament")
	scene_begin()
	await wait(0.5)
	await card(8.0, false, _opening())
	scene_end()
	hud.fade(0.0, 1.6 if not autoplay else 0.05)
	Sfx.music(&"battle")
	await _ford()
	await _lycaon()
	await _asteropaeus()
	await _the_river()
	await _the_wall()
	await _the_run()
	await _the_duel()
	await _the_old_man()
	complete(text("end_title"), text("end_text"))
