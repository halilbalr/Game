extends Mission
## Ithaca: the bow of Odysseus. In the likeness of a beggar, Odysseus
## watches the suitors fail to string his bow; he strings it, sends an arrow
## through the twelve axes, shoots Antinous from the threshold, and fights
## the suitors in his hall with Telemachus, Eumaeus and Philoetius.
## Sources: Odyssey 21 and 22.

## Arrows in the quiver Eumaeus brings with the bow.
const QUIVER := 14
## Times Telemachus gathers the spent arrows back from the floor at the axes,
## and how many he finds each time. Out of arrows after that, the trial fails.
const REFETCH := 1
const REFETCH_ARROWS := 6
## Whatever is left at the axes is what he carries to the threshold, but never
## fewer than this, so that Antinous can always be shot.
const THRESHOLD_MIN := 3
## Seconds to silence Eurycleia once she knows the scar, before her cry is heard.
const SCAR_WINDOW := 4.0
## How near (m) the nurse is drawn to the man who sits.
const HUSH_NEAR := 0.66
## How far from the line of the axes an arrow may be aimed and still pass
## (degrees): the rings are a hand's breadth, but a player is not Odysseus.
const AXE_TOLERANCE_DEG := 2.5
const AXE_TOLERANCE_TOUCH_DEG := 3.5
## Suitors who must fall before Melanthius arms the rest, and how many he arms.
const MELANTHIUS_AFTER := 6
const ARMED := 4

var hall: Hall
var atmosphere: Atmosphere
var penelope: Soldier
var telemachus: Soldier
var eumaeus: Soldier
var philoetius: Soldier
var antinous: Soldier
var eurymachus: Soldier
var leodes: Soldier
## Every suitor still to be fought, Antinous aside.
var suitors: Array[Soldier] = []
var _fallen: int = 0
## True when the first arrow at the axes went through.
var _first_shot: bool = false


func _init() -> void:
	id = "ithaca"
	troy = false
	hero = "odysseus_beggar"
	preset = "night"
	music = [&"night", &"battle", &"lament", &"odyssey"]
	ambience = [&"feast", &"battle"]
	outfits = ["odysseus_beggar", "penelope", "telemachus_home", "eumaeus_home", "philoetius_home", "telemachus", "eumaeus", "philoetius", "suitor", "suitor_armed", "antinous",
		"eurymachus", "leodes", "eurycleia"]


func build_stage() -> void:
	atmosphere = Atmosphere.new()
	atmosphere.fog_floor = -10.0
	add_child(atmosphere)
	atmosphere.apply("night", int(Game.settings["quality"]), Game.lite, Game.lite_tier() if Game.lite else {})
	# Indoors: the moon only through the smoke hole, the fires lighting the
	# hall, and the smoke of them hanging under the roof.
	atmosphere.sun.light_energy = 0.12
	var env := atmosphere.env
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	# Night in the shadows, so the firelight has something to be warm against.
	env.ambient_light_color = Color(0.13, 0.14, 0.18)
	env.ambient_light_energy = 0.9
	env.adjustment_saturation = 1.04
	env.fog_light_color = Color(0.32, 0.22, 0.14)
	env.fog_density = 0.012 if not Game.lite else 0.008
	hall = Hall.new()
	add_child(hall)
	hall.build(float((Data.tuning.get("player", {}) as Dictionary).get("eye_height", 1.62)))
	hall.bake_navigation()


func ground_y(_x: float, _z: float) -> float:
	return 0.0


func prepare() -> void:
	var stool: Vector3 = hall.markers["stool"]
	place_player(stool + Vector3(0, 0.05, 0), 0.0)
	player.move_enabled = false
	player.rooted = true
	player.combat_enabled = false
	# The great hearth fire, and the fires on their stands.
	var logs := Hearth.new(1.0, 8, false, 6.0)
	add_child(logs)
	logs.global_position = hall.markers["hearth"]
	var hearth := logs.burn(0.5, true, not Game.lite)
	hearth.light.omni_range = 16.0
	hearth.light.light_energy *= 1.6
	for p: Vector3 in hall.markers["braziers"]:
		# (Dry billets and pine splinters, heaped on the stand: 18.308-310.)
		var heap := Hearth.new(0.3, 7, false, p.x + p.z)
		add_child(heap)
		heap.global_position = p
		var f := heap.burn(0.26)
		f.light.omni_range = 9.0
	var stool_at := stool + Vector3(0, 1.5, 0)
	penelope = _person("penelope", hall.markers["penelope"], PI)
	telemachus = _person("telemachus_home", Vector3(1.4, 0.0, 3.4), yaw_to(Vector3(1.4, 0, 3.4), stool_at))
	eumaeus = _person("eumaeus_home", Vector3(1.6, 0.0, 9.0), yaw_to(Vector3(1.6, 0, 9.0), stool_at))
	philoetius = _person("philoetius_home", Vector3(2.6, 0.0, 9.6), yaw_to(Vector3(2.6, 0, 9.6), stool_at))
	leodes = _person("leodes", (hall.markers["krater"] as Vector3) + Vector3(0.9, 0.0, 0.5), PI * 0.8)
	# The suitors at their tables, Antinous in the middle of the right-hand
	# side and Eurymachus across from him.
	var seats: Array = hall.markers["seats"]
	for i in seats.size():
		var seat: Array = seats[i]
		var role := "suitor"
		if i == 3:
			role = "eurymachus"
		elif i == seats.size() - 4:
			role = "antinous"
		var s := spawn(role, seat[0], seat[1], {"stance": &"seated", "hold": true, "invulnerable": true, "engage_range": 0.0,
			"variant": i * 2 + 1})
		s.figure.seat_top = Hall.BENCH_TOP
		s.civilian = true
		if role == "antinous":
			antinous = s
		else:
			suitors.append(s)
		if role == "eurymachus":
			eurymachus = s
	battle.soldier_died.connect(func(s: Soldier, _killer: Node3D) -> void:
		if s.side == &"suitor":
			_fallen += 1)


## Someone of the household, standing, who takes no part until the fight.
func _person(role: String, at: Vector3, yaw: float) -> Soldier:
	var s := spawn(role, at, yaw, {"stance": &"idle", "hold": true, "invulnerable": true, "engage_range": 0.0})
	s.civilian = true
	return s


## The hall by firelight from one end to the other, the suitors at their
## tables, and the beggar on his stool by the threshold.
func _opening() -> Array:
	var up := Vector3.UP
	var stool: Vector3 = hall.markers["stool"]
	var table := antinous.global_position
	var in_from := -signf(table.x)
	return [
		[Vector3(1.5, 3.6, 10.0), Vector3(0.0, 1.0, -4.0), Vector3(0.6, 2.1, 5.5), Vector3(0.0, 1.2, -8.0), 1.0, 54.0],
		[table + Vector3(in_from * 2.6, 1.2, 2.4), table + up * 0.9, table + Vector3(in_from * 2.3, 1.15, -1.6), table + up * 0.9, 0.9, 36.0],
		[stool + Vector3(1.9, 0.75, -2.2), stool + up * 0.85, stool + Vector3(1.2, 0.9, -1.5), stool + up * 0.95, 1.1, 36.0],
	]


func run() -> void:
	# The hearth and the braziers light the faces already.
	lamp_share = 0.5
	hud.set_fade(1.0)
	Sfx.music(&"night")
	Sfx.ambience(&"feast")
	scene_begin()
	await wait(0.5)
	if double != null:
		double.stance = &"seated"
		double.figure.seat_top = Hall.STOOL_TOP
	await card(9.0, false, _opening())
	hud.fade(0.0, 1.5 if not autoplay else 0.1)
	if not await _footbath():
		return
	mark("hall")
	scene_begin()
	player.look_toward(penelope.figure.head_position())
	await speak("penelope_1")
	await speak("penelope_2")
	await speak("leodes")
	await speak("antinous_1")
	await speak("eurymachus_1")
	await speak("odysseus_1")
	await speak("antinous_2")
	await speak("penelope_3")
	await speak("telemachus_1")
	scene_end()
	# Penelope goes up to her room; Eumaeus brings the bow.
	penelope.set_goal(hall.markers["stair_top"], 0.8)
	get_tree().create_timer(9.0).timeout.connect(_penelope_gone)
	# (Near enough for a man who sits to take it from his hands.)
	var hand_over := player.global_position + Vector3(0.55, 0.0, -0.95)
	eumaeus.set_goal(hand_over, 0.2)
	await until(func() -> bool: return eumaeus.global_position.distance_to(hand_over) < 0.35 or autoplay)
	eumaeus.clear_goal()
	eumaeus.look_at(Vector3(player.global_position.x, eumaeus.global_position.y, player.global_position.z))
	await speak("eumaeus_1")
	mark("bow")
	# He holds it out to him, in both hands.
	var bow := _the_bow()
	eumaeus.figure.perform(&"hold_out", null, bow)
	eumaeus.figure.deed_t = Handwork.contact(&"hold_out") - 0.6 if not autoplay else Handwork.contact(&"hold_out")
	var take := add_interactable(eumaeus.global_position + Vector3(0, 1.1, 0), "Take the bow", 0.0, 3.0, 0.0, &"take_bow", bow)
	objective("take", take)
	await used(take)
	take.queue_free()
	bow.queue_free()
	eumaeus.figure.end_deed()
	hud.set_objective("")

	# Stringing it.
	mark("string")
	player.viewmodel.nocked = false
	var string_it := add_interactable(player.eye_position() + Vector3(0.0, -0.45, -0.7), "String the bow", 0.0, 3.0, 0.0, &"string_bow")
	string_it.begun.connect(func(_p: Node3D) -> void:
		player.deed_till = Handwork.number(&"string_bow", "braced"))
	objective("string", string_it)
	hud.toast(text("hint_string"), 6.0)
	var bend_at := string_it.global_position
	if autoplay:
		await used(string_it)
	else:
		await string_it.begun
	string_it.queue_free()
	# Bent against the knee, a breath at a time, until the loop slips over the
	# horn; then he holds it out and tries the string.
	var bends: Array = [1.6, 2.3, INF]
	await rhythm(text("bend"), bends.size(), bend_at, 0.9, 0.7, func(n: int) -> void:
		player.deed_till = bends[n - 1]
		Sfx.play(&"bow_draw", -4.0))
	hud.set_objective("")
	await until(func() -> bool: return player.deed == &"" or autoplay, 0.05)
	await _strung()

	# Through the axes.
	mark("axes")
	player.combat_enabled = true
	player.bow_assist = false
	var rings: Array[Vector3] = hall.markers["rings"]
	objective("axes", rings[rings.size() - 1])
	hud.toast(text("hint_axes"), 8.0)
	var misses := 0
	var fetched := 0
	_arrows_objective()
	while not autoplay:
		var shot: Array = await player.loosed
		if _through_axes(shot[0], shot[1]):
			break
		misses += 1
		feat_fail("first_shot")
		_arrows_objective()
		if player.arrows <= 0:
			if fetched >= REFETCH:
				fail(text("axes_fail_title"), text("axes_fail_text"))
				return
			# Telemachus gathers what he can find of them from the floor.
			fetched += 1
			player.arrows = REFETCH_ARROWS
			player.weapon_changed.emit(player.current_weapon())
			hud.toast(text("refetch"), 5.0)
			_arrows_objective()
		if misses <= 2:
			await speak("miss_%d" % misses)
	_first_shot = misses == 0
	player.bow_assist = true
	hud.set_objective("")
	await _arrow_through(rings)
	scene_begin()
	await speak("axes_done")
	await speak("odysseus_2")
	scene_end()

	# On the threshold.
	await hud.fade(1.0, 0.8 if not autoplay else 0.05)
	_remove(leodes)
	# Penelope is in her room by now, whether or not she has reached the stair.
	_remove(penelope)
	var threshold: Vector3 = hall.markers["threshold"]
	place_player(threshold, 0.0)
	player.rooted = false
	# (Telemachus has girt on his sword and taken his spear, 21.431-434, and
	# armed the herdsmen with him.)
	telemachus = _armed(telemachus, "telemachus", threshold + Vector3(1.4, -0.2, -0.6))
	eumaeus = _armed(eumaeus, "eumaeus", threshold + Vector3(-1.6, -0.2, -0.8))
	philoetius = _armed(philoetius, "philoetius", threshold + Vector3(2.2, -0.2, -1.6))
	player.arrows = maxi(player.arrows, THRESHOLD_MIN)
	player.weapon_changed.emit(player.current_weapon())
	player.look_toward(antinous.figure.head_position())
	hud.fade(0.0, 0.8 if not autoplay else 0.05)
	scene_begin()
	await speak("threshold")
	await speak("odysseus_3")
	scene_end()
	antinous.civilian = false
	antinous.invulnerable = false
	antinous.player_kill_only = true
	antinous.max_health = 30.0
	antinous.health = 30.0
	objective("antinous", antinous)
	mark("antinous")
	await all_dead([antinous])
	hud.set_objective("")

	# The suitors leap up.
	Sfx.ambience(&"battle")
	for s in suitors:
		s.figure.stance = &"guard"
		s.idle_stance = &"guard"
	scene_begin()
	await speak("suitors_cry")
	await speak("odysseus_4")
	await speak("eurymachus_2")
	await speak("odysseus_5")
	await speak("eurymachus_3")
	scene_end()
	Sfx.music(&"battle")
	player.move_enabled = true
	if not "sword" in player.weapons:
		player.weapons.append("sword")
	if not "spear" in player.weapons:
		player.weapons.append("spear")
	player.spears = 2
	player.weapon_changed.emit(player.current_weapon())
	for s in suitors:
		_to_battle(s)
	for s in [telemachus, eumaeus, philoetius]:
		# They stand by him and hold the suitors off; the killing is his.
		s.civilian = false
		s.hold = false
		s.damage_scale = 0.45
		s.engage_range = 10.0
		s.idle_stance = &"guard"
		s.figure.stance = &"guard"
	mark("fight")
	hud.toast(text("hint_fight"), 8.0)
	await speak("telemachus_2")
	await _fight_until(func() -> bool: return _fallen >= MELANTHIUS_AFTER + 1 or _alive(suitors) == 0)

	# Melanthius brings armour from the storeroom.
	var door: Vector3 = hall.markers["side_door"]
	for i in ARMED:
		var s := spawn("suitor_armed", door + Vector3(1.2 + (i % 2) * 1.0, 0.0, -0.6 + int(i / 2) * 1.2), PI * 0.5,
			{"engage_range": 30.0, "variant": 40 + i})
		suitors.append(s)
		s.set_goal(player.global_position, 3.0)
	Sfx.play(&"knock", -2.0)
	await speak("melanthius")
	await _fight_until(func() -> bool: return _alive(suitors) <= 4)

	# Athena's aegis.
	Sfx.play(&"thunder")
	for s in suitors:
		if is_instance_valid(s) and s.is_alive():
			s.skill = 0.1
			s.damage_scale = 0.3
			s.stagger(1.0)
			# They flee across the hall like cattle maddened by the gadfly.
			s.panic(randf_range(4.0, 6.0))
	await speak("athena")
	await _fight_until(func() -> bool: return _alive(suitors) == 0)
	hud.set_objective("")

	# Eurycleia.
	Sfx.music(&"lament")
	Sfx.ambience(&"")
	var nurse := _person("eurycleia", Vector3(-3.0, 0.0, -9.0), 0.0)
	nurse.set_goal(player.global_position + Vector3(0.0, 0.0, -2.5), 1.0)
	scene_begin()
	await wait(2.0)
	await speak("eurycleia")
	player.look_toward(nurse.figure.head_position())
	await speak("odysseus_6")
	scene_end()
	await hud.fade(1.0, 2.5)
	complete(text("end_title"), text("end_text"))


## The washing of his feet: Eurycleia knows the scar the boar gave him on
## Parnassus, and must be silenced before the hall hears her (Odyssey 19.386-490).
## False when she was not, and the mission has failed.
func _footbath() -> bool:
	mark("footbath")
	var stool: Vector3 = hall.markers["stool"]
	var out := Vector3(0.5, 0.0, -0.9).normalized()
	var at := stool + out * 1.18
	var nurse := _person("eurycleia", at, yaw_to(at, stool))
	nurse.figure.stance = &"wash"
	nurse.idle_stance = &"wash"
	var basin := _basin(stool + out * 0.74)
	player.look_toward(nurse.figure.head_position())
	var him := hero_figure()
	if him != null:
		him.foot_out = 1.0
	scene_begin()
	var washing := _wash(nurse.figure)
	await speak("footbath")
	washing.kill()
	if him != null:
		create_tween().tween_property(him, "foot_out", 0.0, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	nurse.figure.reach_weight = 0.0
	# Her hand comes to the scar: his foot falls, and the bronze goes over.
	nurse.figure.stance = &"kneel"
	nurse.idle_stance = &"kneel"
	if not autoplay:
		Sfx.play_at(&"helmet", basin.global_position, -2.0)
		Sfx.play_at(&"splash", basin.global_position, -10.0)
	var tip := create_tween().set_parallel().set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tip.tween_property(basin, "rotation:z", 1.15, 0.7)
	# (It rolls out of the way.)
	tip.tween_property(basin, "global_position", basin.global_position + out.cross(Vector3.UP) * 0.62, 0.9).set_trans(Tween.TRANS_QUAD)
	(basin.get_child(1) as Node3D).visible = false
	await speak("scar")
	scene_end()
	var hush := add_interactable(nurse.figure.head_position() + Vector3(0, -0.3, 0), text("hint_scar_prompt"), 0.0, 3.2, 0.0, &"hush",
		nurse.figure.mouth_anchor())
	hush.begun.connect(func(_p: Node3D) -> void:
		get_tree().create_timer(HANDS_UP + 0.45).timeout.connect(func() -> void: nurse.figure.flinch(0.35))
		# He sits: it is she who is drawn close to him (19.480-481).
		var drawn := create_tween()
		drawn.tween_property(nurse, "global_position", stool + out * HUSH_NEAR, 0.55).set_delay(HANDS_UP * 0.6) \
			.set_trans(Tween.TRANS_SINE))
	objective("scar", hush)
	hud.toast(text("hint_scar"), SCAR_WINDOW)
	var clock := [0.0]
	var done := [false]
	hush.used.connect(func(_p: Node3D) -> void: done[0] = true)
	if autoplay:
		player.use(hush)
	await until(func() -> bool:
		clock[0] += 0.15
		return done[0] or clock[0] >= SCAR_WINDOW or autoplay, 0.15)
	var silenced: bool = done[0] or autoplay
	hush.queue_free()
	hud.set_objective("")
	if not silenced:
		fail(text("scar_fail_title"), text("scar_fail_text"))
		return false
	scene_begin()
	# His hand stays where it is while he speaks into her ear.
	var me := hero_figure()
	if me != null and not autoplay:
		me.perform(&"hush", nurse.figure.mouth_anchor())
		me.deed_t = Handwork.contact(&"hush")
		me.deed_waits = true
	await speak("odysseus_hush")
	if me != null:
		me.end_deed()
	await speak("eurycleia_hush")
	scene_end()
	nurse.set_goal(hall.markers["stair_top"], 0.8)
	get_tree().create_timer(8.0).timeout.connect(func() -> void: _remove(nurse))
	return true


## The great bow, unstrung, as Eumaeus carries it down the hall.
func _the_bow() -> Node3D:
	var bow := Node3D.new()
	add_child(bow)
	var mi := MeshInstance3D.new()
	mi.mesh = Gear.weapon_mesh("bow", Mats.all())
	bow.add_child(mi)
	return bow


## The bronze basin the beggar's feet are washed in, with the water in it.
## Her hands at his foot: the left under the ankle, the right up and down the
## shin (Odyssey 19.467), for as long as the tween returned runs.
func _wash(nurse: Humanoid) -> Tween:
	var rub := create_tween().set_loops()
	var stroke := func(k: float) -> void:
		var him := hero_figure()
		if him == null:
			return
		var ankle := him.handhold(&"foot")
		var up_the_shin := ankle.global_basis.y.normalized()
		var to_her := (nurse.global_position - ankle.global_position) * Vector3(1, 0, 1)
		to_her = to_her.normalized()
		nurse.reach_l = ankle.global_position + to_her * 0.05 - up_the_shin * 0.05
		nurse.reach_r = ankle.global_position + to_her * 0.075 + up_the_shin * lerpf(0.02, 0.17, 0.5 - 0.5 * cos(k * TAU))
		nurse.reach_weight = minf(nurse.reach_weight + 0.05, 1.0)
	rub.tween_method(stroke, 0.0, 1.0, 2.2)
	return rub


func _basin(at: Vector3) -> Node3D:
	var basin := Node3D.new()
	add_child(basin)
	basin.global_position = at
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	Sculpt.lathe_hard(gb, &"bronze", Transform3D.IDENTITY, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.15, 0.0),
		Vector2(0.23, 0.06), Vector2(0.25, 0.13), Vector2(0.27, 0.136)]), 28, Color.WHITE, 1.0, Vector3(0.0, 0.2, 0.0))
	Sculpt.inward = true
	Sculpt.lathe_hard(gb, &"bronze", Transform3D.IDENTITY, PackedVector2Array([Vector2(0.27, 0.136), Vector2(0.24, 0.13),
		Vector2(0.215, 0.062), Vector2(0.14, 0.012), Vector2(0.0, 0.012)]), 28, Color.WHITE, 1.0, Vector3(0.0, 0.2, 0.0))
	Sculpt.inward = false
	var bowl := MeshInstance3D.new()
	bowl.mesh = gb.build_mesh(Mats.all())
	basin.add_child(bowl)
	var water := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.235
	disc.bottom_radius = 0.235
	disc.height = 0.004
	disc.rings = 1
	water.mesh = disc
	var wet := StandardMaterial3D.new()
	wet.albedo_color = Color(0.16, 0.17, 0.15)
	wet.roughness = 0.06
	water.material_override = wet
	water.position.y = 0.1
	basin.add_child(water)
	return basin


## The axes objective, with the arrows still in the quiver under it.
func _arrows_objective() -> void:
	var rings: Array[Vector3] = hall.markers["rings"]
	hud.set_objective(str((data.get("objectives", {}) as Dictionary).get("axes", "")), rings[rings.size() - 1],
		text("arrows_left") % player.arrows)


## Takes someone out of the scene (untyped: he may be gone already).
## The hall sees it done: as a man who knows the lyre slips a new string over
## its peg he strung the great bow, and tried the cord, and it sang (21.404-411).
func _strung() -> void:
	var held := GreatBow.new()
	scene_begin()
	if double != null:
		add_child(held)
		double.empty_handed = true
		double.stand()
		var him := double.figure
		him.perform(&"string_bow", null, held)
		him.deed_t = 0.8 if not autoplay else Handwork.seconds(&"string_bow") - 0.1
		var at := player.global_position
		film([pic(at + Vector3(-1.5, 1.2, -1.9), at + Vector3(0.0, 0.85, -0.2), at + Vector3(-1.2, 1.15, -1.6), at + Vector3(0.0, 0.95, -0.2), 5.4, 40.0),
			portrait(&"close", him, 4.0, -1.0),
			pic(at + Vector3(1.6, 1.0, 1.2), antinous.figure.head_position(), at + Vector3(1.3, 1.05, 0.9), antinous.figure.head_position(), 4.0, 34.0)])
		if not autoplay:
			get_tree().create_timer(Handwork.number(&"string_bow", "let_go") - 0.8).timeout.connect(func() -> void:
				if is_instance_valid(held):
					Sfx.play(&"bow_sing", -3.0))
	await speak("string")
	Sfx.play(&"thunder")
	await speak("thunder")
	scene_end()
	if double != null:
		double.figure.end_deed()
		double.empty_handed = false
	held.queue_free()
	player.give_bow(QUIVER)


## [param was] no more in the dress of the house but in arms, as [param role],
## at [param at], and looking down the hall.
func _armed(was: Soldier, role: String, at: Vector3) -> Soldier:
	_remove(was)
	return _person(role, at, yaw_to(at, Vector3(0.0, at.y, 0.0)))


func _remove(who: Variant) -> void:
	if is_instance_valid(who):
		battle.soldiers.erase(who as Soldier)
		(who as Soldier).queue_free()


func _penelope_gone() -> void:
	_remove(penelope)


## Sends a suitor into the fight.
func _to_battle(s: Soldier) -> void:
	if not is_instance_valid(s) or not s.is_alive():
		return
	s.civilian = false
	s.invulnerable = false
	s.hold = false
	s.aware = true
	s.engage_range = 30.0
	s.idle_stance = &"guard"
	s.figure.stance = &"guard"


func _alive(list: Array[Soldier]) -> int:
	var n := 0
	for s in list:
		if is_instance_valid(s) and s.is_alive():
			n += 1
	return n


## Fights on, the count of the living shown, until [param done] is true.
func _fight_until(done: Callable) -> void:
	var label := str((data.get("objectives", {}) as Dictionary).get("fight", ""))
	while not done.call():
		# The last of them is shown, wherever he has got to.
		var last: Soldier = null
		if _alive(suitors) == 1:
			for s in suitors:
				if is_instance_valid(s) and s.is_alive():
					last = s
		hud.set_objective(label, last, "%d left" % _alive(suitors))
		if autoplay:
			for s in suitors:
				if is_instance_valid(s) and s.is_alive():
					s.kill()
					await wait(0.02)
					if done.call():
						break
			continue
		await wait(0.4)


## True when an arrow loosed from [param origin] along [param dir] passes the
## rings of all twelve axes.
func _through_axes(origin: Vector3, dir: Vector3) -> bool:
	return Hall.through_rings(origin, dir, hall.markers["rings"], AXE_TOLERANCE_TOUCH_DEG if Game.mobile else AXE_TOLERANCE_DEG)


## The arrow on its way through the rings, watched from beside the line.
func _arrow_through(rings: Array[Vector3]) -> void:
	# The loosed arrow is replaced by one that flies the line exactly.
	for c in battle.get_children():
		if c is SpearProjectile and (c as SpearProjectile).arrow:
			c.queue_free()
	if autoplay:
		return
	var first := rings[0]
	var last := rings[rings.size() - 1]
	var along := (last - first).normalized()
	var end := last + along * ((last.z - (Hall.FAR_Z + 0.3)) / maxf(-along.z, 0.01))
	var arrow := MeshInstance3D.new()
	arrow.mesh = Gear.weapon_mesh("arrow", Mats.all())
	add_child(arrow)
	var start := first - along * 1.2
	arrow.global_transform = Transform3D(Basis.looking_at(along, Vector3.UP), start)
	var side := along.cross(Vector3.UP).normalized()
	roll(first + side * 0.7 + Vector3(0, 0.15, 0) - along * 0.8, first + along * 3.0,
		last + side * 0.9 + Vector3(0, 0.3, 0) + along * 1.5, end, 2.6, 40.0)
	var tw := create_tween()
	tw.tween_property(arrow, "global_position", end - along * 0.3, 1.6).set_delay(0.5)
	await tw.finished
	Sfx.play_at(&"spear_stick", end, -4.0)
	await wait(1.0)
	cut()
