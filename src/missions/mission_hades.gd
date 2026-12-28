extends SeaMission
## The House of the Dead. Odysseus sails out of the sunset to the land that
## has no sun, digs the pit and pours to the dead, and holds the throng of
## them off the blood with his sword until Tiresias has come; speaks with
## Elpenor, the seer, his mother, whom he cannot hold, Achilles, and Ajax,
## who will not answer; and runs from the thousands back to his ship.
## Source: Odyssey 10.504-540, 11.1-640.

## Where the ship lies on the black beach, her bow to the sea.
const BERTH := Vector3(0.0, 0.0, 164.0)
const SEA_ROAD := Vector3(0.0, 0.0, 192.0)
## How far from the middle of the pit two who talk across it stand.
const ACROSS := 1.75
## The men at their fire, off to one side of the glade.
const FIRE_AT := Vector2(8.2, 68.5)

var land: Erebus
var pit: BloodPit
## The dead held off the blood (read by the harness bot).
var watch: BloodWatch
var throng: Array[Shade] = []
var elpenor: Shade
var tiresias: Shade
var mother: Shade
var achilles: Shade
var ajax: Shade
var men: Array[Soldier] = []
var sheep: Array[Sheep] = []
var ropes: Array[MeshInstance3D] = []
var _beacon: Node3D
var _t: Dictionary = {}
var _voyage: bool = false
var _hour_wait: float = 0.0
var _heard_shore: bool = false
var _led: bool = false
var _glimpses: Array = []
var _barked: Dictionary = {}
var _reached_n: int = 0
# The run to the ship.
var _chasing: bool = false
var _way := PackedVector2Array()
var _front: float = 0.0
var _cold: float = 0.0
var _behind: Array[Shade] = []
var _reachers: Array = []


func _init() -> void:
	super()
	id = "hades"
	preset = "evening"
	music = [&"odyssey", &"erebus", &"shades", &"lament"]
	ambience = [&"sea", &"erebus"]
	outfits = ["odysseus", "achaean", "oarsman", "elpenor", "tiresias", "anticleia", "achilles_shade", "ajax"]


func build_islands() -> void:
	land = Erebus.new()
	sea_world.add_child(land)
	land.raise(sea_world)
	pit = BloodPit.new()
	land.add_child(pit)
	pit.position = Vector3(Erebus.GLADE.x, Erebus.GLADE_Y, Erebus.GLADE.y)
	pit.build(land.isle.material)
	sea_world.bake_navigation(AABB(Vector3(-32.0, -2.0, 34.0), Vector3(64.0, 20.0, 128.0)))


func _num(key: String, fallback: float) -> float:
	return float(_t.get(key, fallback))


func prepare() -> void:
	_t = data.get("tuning", {})
	var start := Vector3(24.0, 0.0, _num("start_z", 640.0))
	ship.place(start, yaw_to(start, SEA_ROAD))
	ship.max_speed = _num("sail_speed", 7.0)
	board(ship.helm, true)
	_beacon = Node3D.new()
	add_child(_beacon)
	Shade.set_mist(Color(0.22, 0.27, 0.29))
	# The dead: brides and boys, old men, and many killed in war, in the
	# armour they were killed in.
	var kinds := [["trojan", "spear"], ["townswoman", ""], ["achaean", ""], ["townsman", ""], ["penelope", ""], ["achaean", "sword"],
		["hecuba", ""], ["trojan", ""], ["telemachus", ""], ["eumaeus", ""], ["myrmidon", "spear"], ["townswoman", ""]]
	var n := maxi(roundi(_num("throng", 30.0) * Game.crowd_scale()), int(_num("throng_least", 12.0)))
	for i in n:
		var kind: Array = kinds[i % kinds.size()]
		throng.append(_raise(Shade.of(str(kind[0]), i, str(kind[1]))))
	elpenor = _raise(Shade.raise("elpenor"))
	tiresias = _raise(Shade.raise("tiresias"))
	tiresias.lean_on_staff()
	tiresias.blind()
	mother = _raise(Shade.raise("anticleia"))
	ajax = _raise(Shade.raise("ajax"))
	# Bareheaded and with no shield: his arms went to Odysseus after him.
	achilles = _raise(Shade.of("achilles_shade", 0, "", 1.07))
	achilles.figure.called = "Shade of Achilles"
	watch = BloodWatch.new()
	watch.name = "BloodWatch"
	add_child(watch)
	watch.ground = land.ground
	watch.setup(pit, player, battle, throng, _t.get("watch", {}))
	watch.hide_all(true, 0.0)
	watch.reached.connect(_on_reached)
	watch.rose.connect(_on_rose)
	watch.turned.connect(func(_s: Shade, by_blade: bool) -> void:
		if by_blade:
			_bark(["back_1", "back_2", "back_3"][mini(int(_barked.get("n", 0)), 2)]))
	_way.append(Vector2(Erebus.GLADE.x, Erebus.GLADE.y + 2.0))
	_way.append_array(PackedVector2Array([Erebus.PATH[4], Erebus.PATH[3], Erebus.PATH[2], Erebus.PATH[1], Vector2(0.0, 150.0)]))


## A dead man not yet seen.
func _raise(s: Shade) -> Shade:
	add_child(s)
	s.gather = 0.0
	return s


## The ground [param x] m to his right and [param z] m toward the shore of the
## middle of the pit, up on the swell of turned earth where it is.
func _by_pit(x: float, z: float) -> Vector3:
	var at := pit.global_position + Vector3(x, 0.0, z)
	var off := Vector2(x, z).length()
	if off > BloodPit.REACH:
		at.y = land.ground(at.x, at.z)
	else:
		at.y += BloodPit.SWELL * clampf((BloodPit.REACH - off) / (BloodPit.REACH - 1.0), 0.0, 1.0)
	return at


## Feet on the turned earth of the pit, too.
func ground_y(x: float, z: float) -> float:
	if pit != null and Vector2(x, z).distance_to(Erebus.GLADE) < BloodPit.REACH:
		return _by_pit(x - pit.global_position.x, z - pit.global_position.z).y
	return super(x, z)


func _put_hero(at: Vector3, look: Vector3) -> void:
	place_player(at + Vector3(0.0, 0.05, 0.0), yaw_to(at, look))
	player.look_toward(look)
	if double != null and double.ready_to_film():
		double.stand()


func _shake(amount: float) -> void:
	player._shake = maxf(player._shake, amount)


# ---- the script ----

func run() -> void:
	hud.set_fade(1.0)
	Sfx.music(&"odyssey")
	Sfx.ambience(&"sea")
	scene_begin()
	await wait(0.4)
	await card(10.0, false, [
		[Vector3(-19.0, 4.5, 15.0), Vector3(0.0, 4.0, -6.0), Vector3(-15.0, 3.2, 5.0), Vector3(0.0, 4.4, -8.0), 0.40, 40.0, ship],
		[Vector3(2.6, 3.4, 1.6), Vector3(0.0, 3.4, 9.4), Vector3(1.9, 3.3, 3.6), Vector3(0.0, 3.5, 9.4), 0.30, 36.0, ship],
		[Vector3(3.4, 7.5, 17.0), Vector3(0.0, 4.0, -40.0), Vector3(2.4, 6.2, 13.5), Vector3(0.0, 5.0, -60.0), 0.30, 46.0, ship]])
	hud.fade(0.0, 1.2)
	scene_end()
	objective("sail", SEA_ROAD)
	if not autoplay:
		hud.toast(text("hint_sail"), 8.0)
	_voyage = true
	mark("sailing")
	if not autoplay:
		_talk_at_sea()
	await sail_to(SEA_ROAD, 26.0)
	await _landing()
	await _walk_up()
	await _rite()
	await _gathering()
	await _first_watch()
	await _elpenor()
	await _second_watch()
	await _tiresias()
	await _mother()
	await _heroes()
	await _thousands()
	await _run_for_it()
	await _away()


# ---- the voyage ----

## What Circe told him, and what the men ask, while the light goes.
func _talk_at_sea() -> void:
	for key: String in ["circe_1", "circe_2", "eurylochus_1", "odysseus_1", "circe_3"]:
		await wait(2.0)
		if not _voyage or ended:
			return
		await speak(key)


## The hour goes with the way made: out of the sunset, into the dark land's
## own grey.
func _hours() -> void:
	var start := _num("start_z", 640.0)
	var k := clampf((start - ship.global_position.z) / (start - SEA_ROAD.z - 30.0), 0.0, 1.0)
	if k < 0.4:
		sea_world.cross("evening", "dusk", k / 0.4)
	elif k < 0.55:
		sea_world.cross("evening", "dusk", 1.0)
	else:
		sea_world.cross("dusk", "erebus", (k - 0.55) / 0.45)
	if k > 0.7 and not _heard_shore:
		_heard_shore = true
		Sfx.ambience(&"erebus")
		Sfx.music(&"erebus")


func _landing() -> void:
	_voyage = false
	await hud.fade(1.0, 0.9 if not autoplay else 0.05)
	set_hour("erebus")
	Sfx.ambience(&"erebus")
	Sfx.music(&"erebus")
	ship.place(BERTH, PI)
	ship.moored = true
	var at := Vector3(0.0, ground_y(0.0, 146.5) + 0.3, 146.5)
	go_ashore(at, yaw_to(at, Vector3(Erebus.PATH[1].x, 0.0, Erebus.PATH[1].y)))
	player.equip("sword")
	player.combat_enabled = false
	var opts := {"leader": player, "invulnerable": true, "engage_range": 0.0}
	for i in 2:
		var spot := Vector3(-2.6 + 5.2 * i, 0.0, 149.0)
		spot.y = ground_y(spot.x, spot.z) + 0.1
		var man := spawn("achaean_swordsman", spot, 0.0, opts)
		man.figure.called = ["Eurylochus", "Perimedes"][i]
		men.append(man)
		# A young ram, and a black ewe (10.527). They know where they are.
		sheep.append(Sheep.place(self, spot + Vector3(0.0, -0.1, 1.5), 0.0, Sheep.Kind.RAM if i == 0 else Sheep.Kind.EWE, i == 1))
		sheep[i].fear = 0.6
		ropes.append(_rope())
	_led = true
	hud.fade(0.0, 1.2 if not autoplay else 0.05)
	scene_begin()
	if not autoplay and not _skipping:
		_landing_pictures()
	await speak("land")
	cut()
	scene_end()
	player.combat_enabled = true
	objective("walk", _by_pit(0.0, 2.5))
	mark("ashore")


func _landing_pictures() -> void:
	var s := _line_seconds("land", 8.0)
	roll(Vector3(-30.0, 3.4, 176.0), Vector3(2.0, 4.0, 150.0), Vector3(-22.0, 2.6, 166.0), Vector3(4.0, 5.0, 146.0), s * 0.5, 40.0)
	await wait(s * 0.5 - 0.1)
	if not _scene:
		return
	var from := player.global_position
	walk_hero(from, from + Vector3(1.4, 0.0, -5.0), s * 0.55)
	_next(func() -> void: roll(Vector3(4.6, ground_y(4.6, 153.0) + 1.0, 153.0), Vector3(-1.0, 3.4, 134.0),
		Vector3(3.6, ground_y(3.6, 151.0) + 1.5, 151.0), Vector3(0.0, 8.0, 120.0), s * 0.55, 44.0))


## A length of rope, stretched between a hand and a sheep's neck each frame.
func _rope() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.011
	c.bottom_radius = 0.011
	c.height = 1.0
	c.radial_segments = 5
	c.rings = 1
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.30, 0.25, 0.17)
	m.roughness = 1.0
	c.material = m
	mi.mesh = c
	add_child(mi)
	return mi


## The sheep go where they are led, a rope's length behind their men.
func _lead_sheep(delta: float) -> void:
	for i in mini(men.size(), sheep.size()):
		var man := men[i]
		var ewe := sheep[i]
		if not is_instance_valid(man) or not is_instance_valid(ewe):
			continue
		var to := man.global_position - ewe.global_position
		to.y = 0.0
		var step := maxf(to.length() - 1.45, 0.0) * minf(1.0, 5.0 * delta)
		var at := ewe.global_position + to.normalized() * step
		at.y = ground_y(at.x, at.z)
		ewe.global_position = at
		if step > 0.002:
			ewe.rotation.y = lerp_angle(ewe.rotation.y, atan2(-to.x, -to.z), minf(1.0, 4.0 * delta))
		if step > 0.01 and randf() < delta * 0.12:
			ewe.bleat(-8.0)
		var a := man.figure.hand_transform().origin
		var b := ewe.collar()
		var along := b - a
		if along.length() > 0.05:
			var y := along.normalized()
			var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.UP).normalized()
			ropes[i].global_transform = Transform3D(Basis(x, along, x.cross(y)), (a + b) * 0.5)


## Up from the shore through Persephone's wood. Something stands among the
## trees, and is not there when he looks again.
func _walk_up() -> void:
	var spots := [[Vector2(-7.5, 124.0), 11.0], [Vector2(8.0, 104.0), 10.0], [Vector2(-12.5, 88.0), 9.5]]
	for i in spots.size():
		var at: Vector2 = spots[i][0]
		var s := throng[i * 2 + 1]
		s.stand(Vector3(at.x, ground_y(at.x, at.y), at.y), 0.0)
		s.face(Vector3(0.0, 0.0, at.y + 8.0))
		_glimpses.append({"shade": s, "at": at, "near": float(spots[i][1]), "state": 0})
	await reach(_by_pit(0.0, 2.5), 4.0)
	for g: Dictionary in _glimpses:
		(g["shade"] as Shade).scatter(0.4)
	_glimpses.clear()


func _glimpse() -> void:
	for g: Dictionary in _glimpses:
		var s: Shade = g["shade"]
		var d := Vector2(player.global_position.x, player.global_position.z).distance_to(g["at"])
		if int(g["state"]) == 0 and d < float(g["near"]) + 15.0:
			g["state"] = 1
			s.appear(2.2)
		elif int(g["state"]) == 1:
			if d < float(g["near"]):
				g["state"] = 2
				s.scatter(0.9)
				Sfx.play_at(&"shade_breath", s.global_position + Vector3(0.0, 1.5, 0.0), 3.0)


# ---- the rite ----

## Something done at the pit with his own hands: [param each] is called with
## how far it has come, 0 to 1, as Use is held.
func _work(key: String, prompt: String, action: StringName, seconds: float, each: Callable) -> void:
	objective(key, pit.global_position + Vector3(0.0, 0.25, 0.0))
	var it := add_interactable(pit.global_position, prompt, seconds, 3.4, 0.15)
	it.aim_cone = 0.7
	it.action = action
	if autoplay:
		await used(it)
	else:
		var state := {"done": false, "far": 0.0}
		it.used.connect(func(_p: Node3D) -> void: state["done"] = true, CONNECT_ONE_SHOT)
		while not state["done"]:
			await get_tree().physics_frame
			if ended:
				await _never
			if player.focus == it and player.hold_progress > float(state["far"]) + 0.02:
				state["far"] = player.hold_progress
				each.call(player.hold_progress)
	each.call(1.0)
	it.queue_free()


func _rite() -> void:
	hud.set_objective("")
	_seat_men()
	scene_begin()
	_put_hero(_by_pit(0.0, 1.9), _by_pit(0.0, 0.0) + Vector3(0.0, 0.6, -6.0))
	await speak("here")
	scene_end()
	mark("rite")
	# A paleness over the place: he looks down on black earth while he works.
	var pale := OmniLight3D.new()
	pale.name = "Paleness"
	pale.light_color = Color(0.66, 0.76, 0.86)
	pale.light_energy = _num("rite_light", 2.4)
	pale.light_specular = 0.2
	pale.omni_range = 5.0
	pale.omni_attenuation = 0.8
	add_child(pale)
	pale.global_position = pit.global_position + Vector3(-0.9, 1.9, -0.7)
	# At the edge of it, down on one knee.
	_put_hero(_by_pit(0.0, 0.86), pit.global_position + Vector3(0.0, 0.36, 0.0))
	var hand := player.viewmodel
	var thrusts := [0]
	var throw_up := func(kind: StringName) -> void:
		if kind == &"dig":
			thrusts[0] += 1
			pit.toss(1.0 if int(thrusts[0]) % 2 == 0 else -1.0)
	hand.beat.connect(throw_up)
	await _work("dig", "Dig the pit", &"dig", _num("dig_seconds", 5.0), func(k: float) -> void: pit.dig(k))
	hand.beat.disconnect(throw_up)
	_put_hero(_by_pit(0.0, 0.72), pit.global_position + Vector3(0.0, 0.2, 0.0))
	var held := _num("pour_seconds", 2.6)
	hand.pouring_onto = pit.global_position.y + 0.12
	hand.pouring = Color(0.80, 0.72, 0.52)
	var runs := func(stuff: Color, level: float) -> void:
		pit.pour(stuff, level)
		pit.stir(hand.poured_at, 1.0)
	await _work("milk", "Pour milk and honey", &"pour", held, func(k: float) -> void: runs.call(BloodPit.MILK, 0.16 * k))
	hand.pouring = Color(0.20, 0.015, 0.05)
	await _work("wine", "Pour sweet wine", &"pour", held,
		func(k: float) -> void: runs.call(BloodPit.MILK.lerp(BloodPit.WINE, k), 0.16 + 0.12 * k))
	hand.pouring = Color(0.42, 0.48, 0.50)
	await _work("water", "Pour water", &"pour", held,
		func(k: float) -> void: runs.call(BloodPit.WINE.lerp(BloodPit.WATER, k), 0.28 + 0.08 * k))
	pit.stir(hand.poured_at, 0.0)
	await _work("barley", "Scatter the barley", &"sow", _num("sow_seconds", 2.4), func(k: float) -> void: pit.sow(k))
	hud.set_objective("")
	await _slaughter()


## The two men, each with his beast, on either side of the pit.
func _seat_men() -> void:
	for i in men.size():
		var side := -1.0 if i == 0 else 1.0
		var at := _by_pit(3.9 * side, 1.6)
		men[i].leader = null
		men[i].hold = true
		men[i].velocity = Vector3.ZERO
		men[i].global_position = at + Vector3(0.0, 0.05, 0.0)
		men[i].rotation.y = yaw_to(at, pit.global_position)
		men[i].figure.at_ease = true
		sheep[i].global_position = _by_pit(2.7 * side, 1.0)
		sheep[i].rotation.y = yaw_to(sheep[i].global_position, _by_pit(-2.0 * side, 0.2))


## The vow, and the blood. What the blade does is seen in his face, and in
## the pit.
func _slaughter() -> void:
	scene_begin()
	_put_hero(_by_pit(0.0, 1.75), _by_pit(0.0, -6.0) + Vector3(0.0, 1.5, 0.0))
	if double != null:
		double.stance = &"pray"
	if not autoplay and not _skipping:
		var s := _line_seconds("vow", 12.0)
		roll(_by_pit(2.9, -4.4) + Vector3(0.0, 0.55, 0.0), _by_pit(-0.2, 1.6) + Vector3(0.0, 1.3, 0.0),
			_by_pit(1.5, -2.4) + Vector3(0.0, 1.1, 0.0), _by_pit(0.0, 1.75) + Vector3(0.0, 1.55, 0.0), s, 40.0)
	await speak("vow")
	cut()
	if double != null:
		double.stance = &"idle"
	# Bent over the beast, the blade out of the picture below him.
	_put_hero(_by_pit(-0.9, 1.75), sheep[0].global_position + Vector3(0.0, 0.7, 0.0))
	if not autoplay and not _skipping:
		var face_at := _by_pit(-0.9, 1.75) + Vector3(0.0, 1.55, 0.0)
		_next(func() -> void:
			roll(face_at + Vector3(-1.5, 0.05, -1.3), face_at, face_at + Vector3(-1.2, 0.0, -1.0), face_at, 2.4, 32.0)
			cinema.light(hero_figure()))
		hero_figure().hear(&"fierce", 2.4)
		hero_figure().attack(&"slash", 0.75, 0.15, 0.7)
		await wait(0.85)
		sheep[0].bleat(-7.0)
		await wait(0.25)
		Sfx.play_at(&"hit_cut", sheep[0].global_position, -9.0)
		await wait(1.0)
	var fill := {"s": 0.0}
	if not autoplay and not _skipping:
		_lay_sheep()
		var s := _line_seconds("blood", 9.0)
		_next(func() -> void: roll(_by_pit(1.25, 0.85) + Vector3(0.0, 0.75, 0.0), _by_pit(-0.05, 0.0) + Vector3(0.0, -0.35, 0.0),
			_by_pit(0.75, 1.15) + Vector3(0.0, 0.95, 0.0), _by_pit(0.0, -1.6) + Vector3(0.0, 0.2, 0.0), s, 44.0))
		var tw := create_tween()
		tw.tween_method(func(k: float) -> void:
			fill["s"] = k
			pit.blood = k, 0.0, 1.0, s * 0.62)
		Sfx.play_at(&"pour", pit.global_position, -4.0)
		await speak("blood")
		cut()
	_lay_sheep()
	pit.blood = 1.0
	scene_end()


## The beasts lie by the fire, where the men flay and burn them.
func _lay_sheep() -> void:
	for i in sheep.size():
		if sheep[i].mood == Sheep.Mood.LIMP:
			continue
		sheep[i].mood = Sheep.Mood.LIMP
		var at := Vector3(FIRE_AT.x + 1.7, 0.0, FIRE_AT.y + 1.0 - 1.9 * i)
		at.y = ground_y(at.x, at.z) + 0.30
		sheep[i].global_position = at
		sheep[i].rotation = Vector3(0.0, 0.6 + 2.2 * i, PI * 0.5)
		ropes[i].visible = false
	_led = false


## The men go to their fire, with their backs to what is coming, and pray.
func _to_the_fire() -> void:
	if get_node_or_null("Paleness") != null:
		get_node("Paleness").queue_free()
	if get_node_or_null("Offering") == null:
		var fire := Fire.new(0.75, true, true)
		fire.name = "Offering"
		add_child(fire)
		fire.global_position = Vector3(FIRE_AT.x, ground_y(FIRE_AT.x, FIRE_AT.y) + 0.05, FIRE_AT.y)
	for i in men.size():
		var at := Vector3(FIRE_AT.x - 0.4 + 1.5 * i, 0.0, FIRE_AT.y + 1.7 - 0.5 * i)
		at.y = ground_y(at.x, at.z) + 0.05
		men[i].leader = null
		men[i].hold = true
		men[i].velocity = Vector3.ZERO
		men[i].global_position = at
		men[i].rotation.y = yaw_to(at, Vector3(FIRE_AT.x, 0.0, FIRE_AT.y))
		men[i].idle_stance = &"pray"
		men[i].figure.stance = &"pray"
		men[i].figure.at_ease = true
	watch.keep_off = [Vector3(FIRE_AT.x, 0.0, FIRE_AT.y), men[0].global_position, men[1].global_position]


# ---- the dead come ----

func _gathering() -> void:
	_lay_sheep()
	_to_the_fire()
	scene_begin()
	Sfx.music(&"")
	_put_hero(_by_pit(0.0, 1.9), Vector3(Erebus.ROCK.x, 6.0, Erebus.ROCK.y))
	watch.post_all()
	if not autoplay and not _skipping:
		var s := _line_seconds("gather", 14.0)
		var tw := create_tween()
		tw.tween_property(land, "gathered", 1.0, s * 0.8)
		Sfx.play(&"thousands", -14.0)
		# Out of the dark under the rock, low over the blood.
		roll(_by_pit(-1.6, 3.4) + Vector3(0.0, 0.75, 0.0), _by_pit(0.0, -14.0) + Vector3(0.0, 2.6, 0.0),
			_by_pit(-0.9, 1.7) + Vector3(0.0, 0.95, 0.0), _by_pit(0.6, -14.0) + Vector3(0.0, 2.2, 0.0), s * 0.42, 46.0)
		watch.hide_all(false, 2.6)
		var state := {"done": false}
		_speak_flag("gather", state)
		await wait(s * 0.40)
		if not _skipping:
			hero_figure().hear(&"afraid", s * 0.3)
			var eye := _by_pit(0.0, 1.9) + Vector3(0.0, 1.58, 0.0)
			_next(func() -> void:
				roll(eye + Vector3(0.55, -0.12, -1.35), eye, eye + Vector3(0.35, -0.05, -0.95), eye + Vector3(0.0, 0.02, 0.0), s * 0.26, 34.0)
				cinema.light(hero_figure()))
			await wait(s * 0.24)
		if not _skipping:
			# From over the trees: the pit, and one living man, and all of them.
			_next(func() -> void: roll(_by_pit(-9.0, 15.0) + Vector3(0.0, 11.5, 0.0), _by_pit(0.0, 0.0), _by_pit(-5.0, 9.0) + Vector3(0.0, 6.5, 0.0),
				_by_pit(0.0, 0.0) + Vector3(0.0, 0.8, 0.0), s * 0.42, 48.0))
		await until(func() -> bool: return state["done"] or _skipping)
		cut()
	land.gathered = 1.0
	watch.hide_all(false, 0.6 if _skipping or autoplay else 1.0)
	await speak("hold")
	scene_end()


## One of them has got to the blood.
func _on_reached(_s: Shade) -> void:
	_reached_n += 1
	if _reached_n > int(_num("every_side_at", 2.0)):
		feat_fail("every_side")
	_bark("behind")


## The last of them is the worst: their cry goes up all round, and those
## beyond the glade press in to see.
func _on_rose(at: int, of: int) -> void:
	if at < of - 1 or of < 2 or autoplay:
		return
	Sfx.play(&"thousands", -9.0)
	_shake(0.35)
	var on := create_tween()
	on.tween_method(func(k: float) -> void: land.press(pit.global_position, k, 11.0), 0.0, 0.35, 3.0)


## A word thrown at them in the thick of it, not one on top of another.
func _bark(key: String) -> void:
	var now := Time.get_ticks_msec() * 0.001
	if _barked.has(key) or now < float(_barked.get("until", 0.0)) or _scene or autoplay or ended or Sfx.is_speaking():
		return
	_barked[key] = true
	if key != "behind":
		_barked["n"] = int(_barked.get("n", 0)) + 1
	_barked["until"] = now + 7.0
	speak(key)


## Holds the blood through the waves of [param name].
func _hold(name: String, key: String) -> void:
	_barked.erase("behind")
	watch.widen(1.0)
	objective(key, _beacon)
	player.combat_enabled = true
	Sfx.music(&"shades")
	watch.blood = maxf(watch.blood, 0.6)
	watch.begin(name)
	if autoplay:
		await wait(0.1)
	else:
		if name == "first":
			hud.toast(text("hint_hold"), 9.0)
		var god := Game.args.has("god")
		await until(func() -> bool:
			if god:
				watch.blood = maxf(watch.blood, 0.05)
			return watch.over() or watch.blood <= 0.0)
		if watch.blood <= 0.0:
			fail(text("death_title"), text("death_text"), "text_death_text")
			await _never
	watch.halt()
	land.press(pit.global_position, 0.0, 11.0)
	watch.widen(1.35)
	hud.set_meter("", -1.0)
	hud.set_objective("")
	Sfx.music(&"erebus")
	_trace("blood left %.2f, turned %d, reached %d" % [watch.blood, watch.turned_back, watch.sipped])


func _first_watch() -> void:
	mark("watch")
	await _hold("first", "hold")


# ---- those he speaks with ----

## Brings [param s] out of the dark to [param at] over [param seconds].
func _come(s: Shade, from: Vector3, at: Vector3, seconds: float, look: Vector3) -> void:
	s.figure.stance = &"drift"
	s.figure.drive = 0.0
	s.life = 0.0
	if autoplay or _skipping:
		s.stand(at, 0.0)
		s.gather = 1.0
	else:
		s.stand(from, 0.0)
		s.gather = 0.0
		s.appear(minf(seconds, 2.4))
		s.glide(at, seconds)
	s.face(look)


## He goes back into it, and is not seen again.
func _go(s: Shade, to: Vector3, seconds: float) -> void:
	if autoplay or _skipping:
		s.stand(to, 0.0)
		s.scatter(0.0)
		return
	s.face(to, 1.2)
	s.glide(to, seconds)
	await wait(seconds * 0.55)
	s.scatter(seconds * 0.45)


func _elpenor() -> void:
	mark("elpenor")
	scene_begin()
	player.combat_enabled = false
	var me := _by_pit(0.0, ACROSS)
	var him := _by_pit(0.1, -ACROSS)
	_put_hero(me, him + Vector3(0.0, 1.5, 0.0))
	_come(elpenor, _by_pit(-2.6, -9.0), him, 4.2, me)
	if not autoplay and not _skipping:
		roll(_by_pit(1.0, 3.3) + Vector3(0.0, 1.75, 0.0), _by_pit(-1.2, -5.0) + Vector3(0.0, 1.4, 0.0),
			_by_pit(0.75, 2.9) + Vector3(0.0, 1.7, 0.0), him + Vector3(0.0, 1.35, 0.0), 4.4, 40.0)
		await wait(4.3)
		cut()
	await speak("elpenor_see")
	await speak("elpenor_1")
	if not autoplay:
		create_tween().tween_property(elpenor.figure, "drive", 0.55, 2.0)
	await speak("elpenor_2")
	await speak("elpenor_od")
	if not autoplay and not _skipping:
		create_tween().tween_property(elpenor.figure, "drive", 0.0, 1.0)
		roll(_by_pit(1.0, 3.2) + Vector3(0.0, 1.7, 0.0), him + Vector3(0.0, 1.3, 0.0), _by_pit(1.2, 3.6) + Vector3(0.0, 1.8, 0.0),
			_by_pit(-2.0, -8.0) + Vector3(0.0, 1.4, 0.0), 4.2, 42.0)
	await _go(elpenor, _by_pit(-3.4, -10.0), 4.0)
	cut()
	# And there, among them, is one he knows.
	var hers := _her_place()
	_come(mother, _by_pit(4.6, -10.5), hers, 4.6, me)
	_put_hero(me, hers + Vector3(0.0, 1.45, 0.0))
	if not autoplay and not _skipping:
		_next(func() -> void: roll(_by_pit(-0.6, 0.4) + Vector3(0.0, 1.5, 0.0), _by_pit(3.6, -7.0) + Vector3(0.0, 1.4, 0.0),
			_by_pit(0.5, -1.0) + Vector3(0.0, 1.45, 0.0), hers + Vector3(0.0, 1.4, 0.0), 5.2, 36.0))
		await wait(5.1)
		cut()
	await speak("mother_seen")
	mother.figure.drive = 0.35
	await speak("mother_held")
	scene_end()
	_settle(mother, hers, me)


## Where she waits, near the blood and not let to it.
func _her_place() -> Vector3:
	return _by_pit(3.0, -3.1)


## [param s] at [param at] facing [param look], however the scene ended.
func _settle(s: Shade, at: Vector3, look: Vector3) -> void:
	s.stand(at, 0.0)
	s.appear(0.0)
	s.face(look)


func _second_watch() -> void:
	mark("watch2")
	watch.keep_off.append(_her_place())
	await _hold("second", "hold_mother")


func _tiresias() -> void:
	mark("tiresias")
	scene_begin()
	player.combat_enabled = false
	var me := _by_pit(0.0, ACROSS)
	var him := _by_pit(0.0, -ACROSS)
	_put_hero(me, him + Vector3(0.0, 1.5, 0.0))
	_come(tiresias, _by_pit(0.6, -13.0), him, 6.0, me)
	if not autoplay and not _skipping:
		# The crowd stands back from him, and the gold comes first.
		roll(_by_pit(-1.4, 2.6) + Vector3(0.0, 0.8, 0.0), _by_pit(0.5, -11.0) + Vector3(0.0, 1.9, 0.0),
			_by_pit(-0.9, 1.1) + Vector3(0.0, 1.0, 0.0), him + Vector3(0.0, 1.5, 0.0), 6.2, 42.0)
		await wait(6.1)
		cut()
	await speak("tiresias_1")
	scene_end()
	player.combat_enabled = true
	mark("let_drink")
	objective("give", pit.global_position + Vector3(0.0, 0.3, 0.0))
	await _put_up("Put up your sword", pit.global_position, 0.2, &"sheathe")
	hud.set_objective("")
	player.combat_enabled = false
	scene_begin()
	_put_hero(_by_pit(0.0, 2.5), him + Vector3(0.0, 1.0, 0.0))
	await _drinks(tiresias, him, _by_pit(0.0, -0.95), 0.82, 0.8)
	_put_hero(me, him + Vector3(0.0, 1.5, 0.0))
	await speak("tiresias_2")
	await speak("tiresias_3")
	await speak("tiresias_4")
	mother.figure.drive = 0.0
	await speak("odysseus_2")
	if not autoplay and not _skipping:
		# She sits by, and looks past him.
		var hers := mother.figure.head_position()
		mother.figure.look_point = hers + Vector3(-1.0, -0.8, 1.4)
		roll(hers + Vector3(-1.5, 0.0, 1.3), hers, hers + Vector3(-1.2, 0.05, 1.0), hers, 3.2, 32.0)
		cinema.light(mother.figure)
		await wait(3.1)
		mother.figure.look_point = null
		cut()
	await speak("tiresias_5")
	if not autoplay and not _skipping:
		roll(_by_pit(1.1, 3.3) + Vector3(0.0, 1.6, 0.0), him + Vector3(0.0, 1.4, 0.0), _by_pit(1.4, 3.9) + Vector3(0.0, 1.9, 0.0),
			_by_pit(0.0, -9.0) + Vector3(0.0, 1.6, 0.0), 4.4, 40.0)
	await _go(tiresias, _by_pit(0.6, -13.0), 4.2)
	cut()
	scene_end()
	tiresias.scatter(0.0)


## The sword put away, or a hand held out: one press of Use at [param at].
func _put_up(prompt: String, at: Vector3, height: float, deed: StringName) -> void:
	var it := add_interactable(at, prompt, 0.0, 5.5, height, deed)
	it.aim_cone = 0.6
	await used(it)
	it.queue_free()
	await wait(Handwork.seconds(deed) - Handwork.contact(deed))


## [param s] kneels to the blood from [param from], at [param lip], and drinks:
## the colour comes into him, and he stands up knowing (at [param from]).
func _drinks(s: Shade, from: Vector3, lip: Vector3, level: float, life: float) -> void:
	if autoplay or _skipping:
		pit.blood = minf(pit.blood, level)
		watch.blood = pit.blood
		s.stand(from, 0.0)
		s.face(player.global_position)
		s.life = life
		return
	var across := (lip - pit.global_position)
	across.y = 0.0
	var out := across.normalized()
	var side := out.cross(Vector3.UP)
	# From the side, all of him; then down with him to the blood.
	roll(lip + side * 3.3 + out * 0.9 + Vector3(0.0, 1.05, 0.0), lip + out * 0.35 + Vector3(0.0, 1.0, 0.0), lip + side * 2.0 - out * 0.35 + Vector3(0.0, 0.62, 0.0),
		lip + out * 0.1 + Vector3(0.0, 0.62, 0.0), 6.7, 40.0)
	s.glide(lip, 1.3)
	s.face(pit.global_position, 0.6)
	await wait(1.0)
	s.figure.stance = &"drink"
	await wait(1.0)
	Sfx.play_at(&"gulp", lip + Vector3(0.0, 0.4, 0.0), 0.0)
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void: pit.blood = k, pit.blood, minf(pit.blood, level), 2.4)
	s.warm(life, 2.8)
	await wait(1.7)
	Sfx.play_at(&"gulp", lip + Vector3(0.0, 0.4, 0.0), 0.0)
	await wait(1.7)
	s.figure.stance = &"drift"
	s.glide(from, 1.3)
	s.face(player.global_position, 0.8)
	await wait(1.3)
	cut()
	watch.blood = pit.blood
	s.stand(from, 0.0)
	s.face(player.global_position)
	s.life = life


# ---- his mother ----

func _mother() -> void:
	mark("mother")
	var hers := _her_place()
	_settle(mother, hers, player.global_position)
	objective("let_her", mother)
	await _put_up("Let her come to the blood", mother.global_position, 1.3, &"offer")
	hud.set_objective("")
	player.combat_enabled = false
	Sfx.music(&"lament")
	scene_begin()
	var me := _by_pit(2.3, 1.9)
	var her := _by_pit(2.5, 0.05)
	_put_hero(me, her + Vector3(0.0, 1.4, 0.0))
	await _drinks(mother, her, _by_pit(0.95, 0.0), 0.7, 1.0)
	_put_hero(me, her + Vector3(0.0, 1.45, 0.0))
	if not autoplay and not _skipping:
		# She sees who it is.
		var head := mother.figure.head_position()
		mother.figure.hear(&"surprised", 2.2)
		roll(head + Vector3(-0.75, -0.02, 1.15), head, head + Vector3(-0.6, 0.0, 0.92), head, 2.3, 32.0)
		cinema.light(mother.figure)
		await wait(2.2)
		cut()
	for key: String in ["mother_1", "odysseus_3", "mother_2", "mother_3"]:
		await speak(key)
	scene_end()
	mark("embrace")
	await _embraces(me, her)
	scene_begin()
	for key: String in ["odysseus_4", "mother_4"]:
		await speak(key)
	if not autoplay and not _skipping:
		create_tween().tween_property(mother.figure, "drive", 0.45, 1.4)
		roll(me + Vector3(0.75, 1.75, 1.2), her + Vector3(0.0, 1.35, 0.0), me + Vector3(0.9, 1.8, 1.7), her + Vector3(1.8, 1.4, -6.0), 5.0, 40.0)
	await _go(mother, _by_pit(6.0, -10.0), 4.8)
	cut()
	if double != null:
		double.empty_handed = false
	scene_end()
	mother.scatter(0.0)


## Three times he goes to her, by the player's own hands; three times the
## story shows what they closed on.
func _embraces(me: Vector3, her: Vector3) -> void:
	player.move_enabled = false
	if double != null:
		double.empty_handed = true
	for n in 3:
		_settle(mother, her, me)
		mother.figure.stance = &"embrace"
		mother.figure.drive = 0.0
		_put_hero(me.lerp(her, 0.18), her + Vector3(0.0, 1.35, 0.0))
		objective("embrace", mother)
		var it := add_interactable(her, "Hold her", _num("embrace_seconds", 1.5), 4.0, 1.3)
		it.aim_cone = 0.6
		it.action = &"reach"
		if autoplay:
			await used(it)
		else:
			var state := {"done": false}
			it.used.connect(func(_p: Node3D) -> void: state["done"] = true, CONNECT_ONE_SHOT)
			while not state["done"]:
				await get_tree().physics_frame
				if ended:
					await _never
				var k: float = player.hold_progress if player.focus == it else 0.0
				# She holds out her arms as well; and as his close, she is not there.
				mother.figure.drive = k * 0.55
				mother.gather = 1.0 - 0.55 * smoothstep(0.62, 1.0, k)
		it.queue_free()
		hud.set_objective("")
		Sfx.play_at(&"shade_breath", her + Vector3(0.0, 1.4, 0.0), 2.0)
		if autoplay:
			continue
		scene_begin()
		await _through(n, me, her)
		if double != null:
			double.stance = &"idle"
			double.figure.drive = 0.0
		scene_end()
	player.move_enabled = true
	_settle(mother, her, me)
	mother.figure.stance = &"drift"
	mother.figure.drive = 0.0
	_put_hero(me, her + Vector3(0.0, 1.45, 0.0))


## She goes through his arms: from the side, then over her shoulder with his
## hands closing on the air, then his face.
func _through(n: int, me: Vector3, her: Vector3) -> void:
	if double == null or hero_figure() == null:
		return
	var to := her - me
	to.y = 0.0
	var ahead := to.normalized()
	var right := ahead.cross(Vector3.UP)
	var near := her - ahead * 0.34
	var past := me - ahead * 0.55
	past.y = ground_y(past.x, past.z)
	double.stance = &"embrace"
	double.figure.drive = 0.0
	mother.gather = 1.0
	mother.figure.drive = 0.25
	double.figure.hear(&"pleading" if n < 2 else &"pain", 5.0)
	mother.figure.hear(&"sad", 5.0)
	var breast := Vector3(0.0, 1.28, 0.0)
	var mid := me.lerp(her, 0.62) + breast
	var arms := create_tween()
	match n:
		0:
			walk_hero(me, near, 1.5)
			arms.tween_property(double.figure, "drive", 1.0, 1.9).set_delay(0.5)
			# The picture follows her through him, and ends with the two of
			# them back to back.
			var both := near.lerp(past, 0.5) + breast
			roll(mid + right * 3.0 + Vector3(0.0, 0.05, 0.0), mid, both + right * 2.9 + Vector3(0.0, 0.05, 0.0), both, 5.2, 36.0)
			await wait(1.35)
			mother.glide(past, 2.6)
			create_tween().tween_property(mother, "gather", 0.5, 0.8)
			await wait(1.2)
			mother.appear(1.0)
			await wait(2.5)
		1:
			walk_hero(me, near, 1.3)
			arms.tween_property(double.figure, "drive", 1.0, 1.7).set_delay(0.35)
			var eye := her + Vector3(0.0, 1.42, 0.0)
			roll(eye + ahead * 1.75 - right * 0.75 + Vector3(0.0, 0.12, 0.0), eye - ahead * 0.35, eye + ahead * 1.4 - right * 0.6 + Vector3(0.0, 0.06, 0.0),
				eye - ahead * 0.35, 4.0, 36.0)
			create_tween().tween_property(mother.figure, "drive", 0.8, 1.2)
			await wait(1.25)
			mother.scatter(1.5)
			await wait(2.7)
		_:
			walk_hero(me, near, 1.1)
			arms.tween_property(double.figure, "drive", 1.0, 1.4).set_delay(0.3)
			var face_at := near + Vector3(0.0, 1.52, 0.0)
			roll(face_at + ahead * 1.55 + right * 0.85, face_at - Vector3(0.0, 0.16, 0.0), face_at + ahead * 1.15 + right * 0.62,
				face_at - Vector3(0.0, 0.06, 0.0), _line_seconds("embrace", 8.5) + 0.8, 34.0)
			cinema.light(double.figure)
			await wait(0.7)
			mother.scatter(1.1)
			var state := {"done": false}
			_speak_flag("embrace", state)
			await wait(2.6)
			# He stands holding nothing; his arms come down.
			arms = create_tween()
			arms.tween_property(double.figure, "drive", 0.0, 2.6)
			await until(func() -> bool: return state["done"] or _skipping)
	cut()


# ---- the heroes ----

func _heroes() -> void:
	mark("heroes")
	Sfx.music(&"erebus")
	scene_begin()
	player.combat_enabled = false
	var me := _by_pit(0.0, ACROSS)
	var him := _by_pit(-0.1, -ACROSS - 0.25)
	var apart := land.round_glade(PI + 0.62, 8.2)
	_put_hero(me, him + Vector3(0.0, 1.6, 0.0))
	_come(achilles, _by_pit(-3.0, -12.0), him, 5.0, me)
	achilles.life = 0.35
	_come(ajax, apart + Vector3(-1.5, 0.0, -3.0), apart, 5.0, apart + Vector3(-3.0, 0.0, -2.0))
	ajax.life = 0.2
	if not autoplay and not _skipping:
		roll(_by_pit(1.7, 2.7) + Vector3(0.0, 1.0, 0.0), _by_pit(-2.4, -10.0) + Vector3(0.0, 1.8, 0.0),
			_by_pit(1.1, 1.9) + Vector3(0.0, 1.15, 0.0), him + Vector3(0.0, 1.55, 0.0), 5.2, 40.0)
		await wait(5.1)
		cut()
	for key: String in ["achilles_1", "odysseus_5", "achilles_2", "achilles_3", "odysseus_6"]:
		await speak(key)
	# Glad: over the meadow with long strides.
	if not autoplay and not _skipping:
		achilles.figure.hear(&"glad", 2.4)
		var head := achilles.figure.head_position()
		roll(head + Vector3(0.6, -0.05, 1.25), head, head + Vector3(0.45, 0.0, 1.0), head, 2.4, 32.0)
		cinema.light(achilles.figure)
		create_tween().tween_property(achilles, "life", 0.75, 1.8)
		await wait(2.3)
		var s := _line_seconds("achilles_4", 6.5)
		_next(func() -> void: roll(_by_pit(2.6, 2.8) + Vector3(0.0, 1.5, 0.0), him + Vector3(0.0, 1.5, 0.0), _by_pit(3.0, 3.2) + Vector3(0.0, 2.3, 0.0),
			_by_pit(-9.0, -12.0) + Vector3(0.0, 1.8, 0.0), s, 42.0))
		_go(achilles, _by_pit(-9.0, -13.0), s * 0.95)
	await speak("achilles_4")
	cut()
	scene_end()
	achilles.scatter(0.0)
	_settle(ajax, apart, apart + Vector3(-3.0, 0.0, -2.0))
	mark("ajax")
	await _ajax(me, apart)


## Ajax, who has not forgiven him. He says nothing, and it is all in how he
## stands.
func _ajax(me: Vector3, apart: Vector3) -> void:
	_put_hero(me, apart + Vector3(0.0, 1.6, 0.0))
	player.move_enabled = false
	objective("call", ajax)
	var it := add_interactable(apart, "Call to Ajax", 0.0, 16.0, 1.6, &"call")
	await used(it)
	it.queue_free()
	hud.set_objective("")
	player.move_enabled = true
	scene_begin()
	_put_hero(me, apart + Vector3(0.0, 1.6, 0.0))
	if autoplay or _skipping:
		await speak("ajax_od")
	else:
		var head := ajax.figure.head_position()
		var eyes := me + Vector3(0.0, 1.55, 0.0)
		var toward := eyes - head
		toward.y = 0.0
		toward = toward.normalized()
		var aside := toward.cross(Vector3.UP)
		var state := {"done": false}
		var s := _line_seconds("ajax_od", 17.0)
		_speak_flag("ajax_od", state)
		await wait(s * 0.34)
		if not _skipping:
			# The other's face, who stands with his back to him and hears it.
			ajax.figure.hear(&"stern", s + 9.0)
			roll(head - toward * 1.5 - aside * 0.75, head + toward * 0.3 - aside * 0.12, head - toward * 1.3 - aside * 0.6, head + toward * 0.3 - aside * 0.12, s * 0.32, 32.0)
			cinema.light(ajax.figure)
			await wait(s * 0.31)
		if not _skipping:
			_next(func() -> void:
				roll(eyes - toward * 1.55 + aside * 0.6, eyes, eyes - toward * 1.2 + aside * 0.45, eyes, s * 0.36, 32.0)
				cinema.light(hero_figure()))
		await until(func() -> bool: return state["done"] or _skipping)
		# He has heard. The head comes round, and only the head.
		roll(head + toward * 1.0 + aside * 1.1 + Vector3(0.0, 0.06, 0.0), head, head + toward * 0.82 + aside * 0.9, head, 6.6, 32.0)
		cinema.light(ajax.figure)
		await wait(1.1)
		ajax.figure.look_point = eyes
		await wait(3.4)
		# He looks at him as long as he can bear to, and then he does not.
		ajax.figure.look_point = head - toward * 2.0 + aside * 2.0 - Vector3(0.0, 1.2, 0.0)
		await wait(1.9)
	if not autoplay and not _skipping:
		var away := land.round_glade(PI + 0.85, 19.0)
		# Past the shoulder of the one who is left standing.
		var out := (apart - me).normalized()
		var left := Vector3.UP.cross(out)
		_next(func() -> void: roll(me - out * 2.3 + left * 1.0 + Vector3(0.0, 1.85, 0.0), apart + Vector3(0.0, 1.4, 0.0),
			me - out * 1.8 + left * 0.9 + Vector3(0.0, 1.8, 0.0), apart.lerp(away, 0.4) + Vector3(0.0, 1.4, 0.0), _line_seconds("ajax_go", 6.0) + 2.0, 36.0))
		ajax.figure.look_point = null
		await wait(0.8)
		_go(ajax, away, _line_seconds("ajax_go", 6.0) + 0.8)
		await wait(1.2)
	await speak("ajax_go")
	cut()
	scene_end()
	ajax.scatter(0.0)


# ---- the thousands ----

func _thousands() -> void:
	mark("thousands")
	var me := _by_pit(0.0, 1.9)
	scene_begin()
	_put_hero(me, _by_pit(0.0, -8.0) + Vector3(0.0, 1.6, 0.0))
	_men_to_ship()
	if not autoplay and not _skipping:
		Sfx.music(&"")
		var s := _line_seconds("thousands", 11.0)
		watch.widen(0.95)
		watch.hide_all(false, 2.0)
		var on := create_tween()
		on.tween_method(func(k: float) -> void:
			land.press(pit.global_position, k, 6.5)
			land.thicken(1.0 + 0.6 * k), 0.0, 0.8, s)
		roll(_by_pit(1.6, 4.6) + Vector3(0.0, 1.9, 0.0), _by_pit(0.0, -16.0) + Vector3(0.0, 4.5, 0.0), _by_pit(0.9, 3.5) + Vector3(0.0, 1.8, 0.0),
			_by_pit(0.0, -12.0) + Vector3(0.0, 2.0, 0.0), s * 0.52, 48.0)
		var state := {"done": false}
		_speak_flag("thousands", state)
		await wait(s * 0.45)
		Sfx.play(&"thousands", -2.0)
		if not _skipping:
			hero_figure().hear(&"afraid", s * 0.6)
			var eye := me + Vector3(0.0, 1.58, 0.0)
			_next(func() -> void:
				roll(eye + Vector3(-0.6, -0.1, -1.3), eye, eye + Vector3(-0.4, 0.0, -0.85), eye, s * 0.6, 34.0)
				cinema.light(hero_figure()))
		await until(func() -> bool: return state["done"] or _skipping)
		cut()
	scene_end()


## The men are away to the ship already.
func _men_to_ship() -> void:
	for i in men.size():
		var at := Vector3(-2.0 + 4.0 * i, 0.0, 150.5)
		at.y = ground_y(at.x, at.z) + 0.1
		men[i].idle_stance = &"idle"
		men[i].figure.stance = &"idle"
		men[i].global_position = at
		men[i].rotation.y = yaw_to(at, Vector3(0.0, 0.0, 110.0))


## Metres along the way down from the pit nearest to [param at].
static func along(way: PackedVector2Array, at: Vector2) -> float:
	var best := INF
	var far := 0.0
	var run := 0.0
	for i in way.size() - 1:
		var p := Geometry2D.get_closest_point_to_segment(at, way[i], way[i + 1])
		var d := p.distance_to(at)
		if d < best:
			best = d
			far = run + way[i].distance_to(p)
		run += way[i].distance_to(way[i + 1])
	return far


## The point [param far] metres along [param way] (beyond either end, straight on).
static func point_along(way: PackedVector2Array, far: float) -> Vector2:
	var left := far
	for i in way.size() - 1:
		var piece := way[i].distance_to(way[i + 1])
		if left <= piece or i == way.size() - 2:
			return way[i] + (way[i + 1] - way[i]).normalized() * left
		left -= piece
	return way[way.size() - 1]


## Where the front of the dead is after [param dt] s: it comes on at its own
## pace, and never falls further than [param give] m behind him.
static func front_after(front: float, him: float, dt: float, cfg: Dictionary) -> float:
	return maxf(front + float(cfg.get("front_speed", 3.7)) * dt, him - float(cfg.get("front_give", 17.0)))


## How cold he is after [param dt] s with the front [param gap] m behind him.
static func cold_after(cold: float, gap: float, dt: float, cfg: Dictionary) -> float:
	var near := float(cfg.get("near", 4.5))
	if gap < near:
		return minf(cold + float(cfg.get("cold_rise", 0.3)) * dt * clampf(1.0 - gap / near, 0.25, 1.0), 1.0)
	return maxf(cold - float(cfg.get("cold_fall", 0.16)) * dt, 0.0)


func _run_for_it() -> void:
	mark("run")
	var cfg: Dictionary = _t.get("chase", {})
	var at := _by_pit(0.0, 3.6)
	place_player(at + Vector3(0.0, 0.05, 0.0), PI)
	player.look_toward(Vector3(Erebus.PATH[4].x, at.y + 1.4, Erebus.PATH[4].y))
	player.combat_enabled = true
	watch.hide_all(true, 0.8)
	Sfx.music(&"shades")
	var stern := Vector3(0.0, ground_y(0.0, 151.5) + 0.6, 151.5)
	objective("run", stern)
	hud.toast(text("hint_run"), 6.0)
	_cold = 0.0
	_front = along(_way, Vector2(at.x, at.z)) - float(cfg.get("front_lead", 7.0))
	_behind.clear()
	_reachers.clear()
	var third := maxi(throng.size() / 3, 5)
	for i in throng.size():
		if i < third:
			_behind.append(throng[i])
			throng[i].figure.stance = &"drift"
			throng[i].figure.drive = 0.9
	for r: Array in cfg.get("reachers", []):
		_reachers.append({"at": float(r[0]) * along(_way, Vector2(0.0, 150.0)), "off": float(r[1]), "shade": null, "state": 0})
	_chasing = not autoplay
	if not autoplay:
		speak("run")
	await reach(stern, 4.5)
	# The rope: one stroke, while they come down the beach.
	objective("off", stern)
	var it := add_interactable(stern, "Cut the stern rope", 1.0, 4.6, 0.5)
	it.aim_cone = 0.6
	it.action = &"cut"
	await used(it)
	it.queue_free()
	_chasing = false
	hud.set_meter("", -1.0)
	hud.set_objective("")
	player.pace = 1.0
	battle.others.clear()


## The dead at his heels, and those who reach for him from the trees.
func _chase(delta: float) -> void:
	var cfg: Dictionary = _t.get("chase", {})
	var here := Vector2(player.global_position.x, player.global_position.z)
	var him := along(_way, here)
	var last := along(_way, Vector2(0.0, 150.0))
	_front = minf(front_after(_front, him, delta, cfg), last - 5.5)
	var gap := him - _front
	_cold = cold_after(_cold, gap, delta, cfg)
	for i in _behind.size():
		var s := _behind[i]
		var lane := (i - (_behind.size() - 1) * 0.5) * 1.25
		var back := _front - 0.9 * absf(fposmod(i * 0.618, 1.0) * 2.4) + 0.4 * sin(Game.clock * 1.4 + i)
		var on := point_along(_way, back)
		var ahead := (point_along(_way, back + 1.0) - on).normalized()
		var p := on + Vector2(-ahead.y, ahead.x) * lane
		if s.gather < 0.05 and s.is_visible_in_tree() == false or s.gather <= 0.0:
			s.stand(Vector3(p.x, ground_y(p.x, p.y), p.y), 0.0)
			s.appear(0.8)
		s.global_position = Vector3(p.x, ground_y(p.x, p.y), p.y)
		s.rotation.y = atan2(-ahead.x, -ahead.y)
	land.press(player.global_position, clampf(0.45 + 0.5 * him / last, 0.0, 1.0), 10.0)
	for r: Dictionary in _reachers:
		_reach_for(r, him, here, delta, cfg)
	player.pace = 1.0 - float(cfg.get("slow", 0.45)) * _cold
	hud.set_meter("THE COLD", _cold, Color(0.55, 0.78, 0.92))
	if _cold >= 1.0:
		if Game.args.has("god"):
			_cold = 0.9
			return
		_chasing = false
		hud.set_meter("", -1.0)
		fail(text("slain_title"), text("slain_text"), "text_slain_text")


func _reach_for(r: Dictionary, him: float, here: Vector2, delta: float, cfg: Dictionary) -> void:
	match int(r["state"]):
		0:
			if him < float(r["at"]) - float(cfg.get("wake", 17.0)):
				return
			var s: Shade = null
			for t in throng:
				if not t in _behind and t.gather <= 0.01 and not t in battle.others:
					s = t
					break
			if s == null:
				return
			var on := point_along(_way, float(r["at"]))
			var ahead := (point_along(_way, float(r["at"]) + 1.0) - on).normalized()
			var p := on + Vector2(-ahead.y, ahead.x) * float(r["off"])
			s.stand(Vector3(p.x, ground_y(p.x, p.y), p.y), 0.0)
			s.figure.stance = &"drift"
			s.appear(0.9)
			s.struck = func(hit: Shade) -> void:
				r["state"] = 2
				battle.others.erase(hit)
				Sfx.play_at(&"shade_cry", hit.global_position + Vector3(0.0, 1.5, 0.0), 0.0)
				hit.scatter(0.35)
			battle.others.append(s)
			r["shade"] = s
			r["state"] = 1
			Sfx.play_at(&"shade_breath", s.global_position + Vector3(0.0, 1.5, 0.0), 2.0)
		1:
			var s: Shade = r["shade"]
			var at := Vector2(s.global_position.x, s.global_position.z)
			var to := here - at
			if to.length() < float(cfg.get("touch_range", 1.05)):
				r["state"] = 2
				battle.others.erase(s)
				_cold = minf(_cold + float(cfg.get("touch", 0.24)), 1.0)
				feat_fail("untouched")
				_shake(0.5)
				Sfx.play(&"shade_cry", -3.0)
				s.scatter(0.5)
				return
			if him > along(_way, at) + 5.0:
				r["state"] = 2
				battle.others.erase(s)
				s.scatter(0.8)
				return
			at += to.normalized() * float(cfg.get("reach_speed", 2.3)) * delta * clampf(s.gather * 1.4 - 0.4, 0.0, 1.0)
			s.global_position = Vector3(at.x, ground_y(at.x, at.y), at.y)
			s.rotation.y = lerp_angle(s.rotation.y, atan2(-to.x, -to.y), minf(1.0, 6.0 * delta))
			s.figure.drive = lerpf(s.figure.drive, 1.0, minf(1.0, 3.0 * delta))


# ---- off ----

func _away() -> void:
	mark("away")
	player.combat_enabled = false
	await hud.fade(1.0, 0.45 if not autoplay else 0.05)
	Sfx.music(&"odyssey")
	for m in men:
		battle.soldiers.erase(m)
		m.queue_free()
	men.clear()
	ship.moored = false
	ship.place(BERTH + Vector3(0.0, 0.0, 9.0), PI)
	board(ship.helm, false)
	ship.max_speed = 6.0
	ship.autopilot_to = Vector3(0.0, 0.0, 900.0)
	# They stand along the edge of the water, and it stops them.
	for i in throng.size():
		var x := -17.0 + 34.0 * (i + 0.5) / throng.size()
		var z := 150.2 - 2.2 * fposmod(i * 0.618, 1.0) - 0.02 * x * x
		throng[i].stand(Vector3(x, maxf(ground_y(x, z), 0.05), z), 0.0)
		throng[i].face(Vector3(x * 0.4, 0.0, 190.0))
		throng[i].figure.stance = &"drift"
		throng[i].figure.drive = 0.85
		throng[i].appear(0.0)
	land.press(Vector3(0.0, 0.0, 150.0), 0.9, 7.0)
	hud.fade(0.0, 0.9 if not autoplay else 0.05)
	if not autoplay:
		scene_begin()
		# Past their shoulders: the ship going, and every arm held out to it.
		roll(Vector3(-5.5, 3.1, 143.5), Vector3(0.5, 2.6, 172.0), Vector3(-4.6, 3.6, 144.5), Vector3(0.0, 3.0, 195.0), 6.0, 42.0)
		var state := {"done": false}
		_speak_flag("row", state)
		await wait(5.8)
		if not _skipping:
			# He does look back, over his shoulder, and there they stand.
			var helmsman := hero_figure()
			helmsman.hear(&"sad", 7.0)
			player.look_toward(ship.to_global(Vector3(9.0, 2.0, 16.0)))
			var head := ship.to_local(helmsman.head_position())
			_next(func() -> void:
				roll(head + Vector3(1.5, 0.1, 0.12), head, head + Vector3(1.16, 0.05, 0.08), head, 3.6, 34.0, ship)
				cinema.light(helmsman))
			await wait(3.4)
		if not _skipping:
			_next(func() -> void: roll(Vector3(2.6, 3.9, 5.6), Vector3(1.2, 3.1, 12.0), Vector3(2.4, 3.8, 6.4), Vector3(1.3, 3.2, 12.0), 3.8, 30.0, ship))
			await wait(3.6)
		if not _skipping:
			sea_world.cross("erebus", "dusk", 0.75)
			land.gathered = 0.0
			_next(func() -> void: roll(Vector3(15.0, 5.0, -21.0), Vector3(0.0, 4.0, 2.0), Vector3(20.0, 7.5, -30.0), Vector3(0.0, 4.0, 4.0), 10.0, 42.0, ship))
			await wait(7.6)
		await hud.fade(1.0, 1.0 if not _skipping else 0.2)
		cut()
		scene_end()
	complete(text("end_title"), text("end_text"))


func _physics_process(delta: float) -> void:
	if ended:
		return
	if _voyage and not autoplay:
		_hour_wait -= delta
		if _hour_wait <= 0.0:
			_hour_wait = 0.4
			_hours()
	if _led:
		_lead_sheep(delta)
	if not _glimpses.is_empty():
		_glimpse()
	if watch != null and watch.on:
		hud.set_meter("THE BLOOD", watch.blood, Color(0.66, 0.12, 0.08), false)
		if watch.blood < _num("unspilled_at", 0.75):
			feat_fail("unspilled")
		var s := watch.most_pressing()
		_beacon.global_position = s.global_position + Vector3(0.0, 1.9, 0.0) if s != null else pit.global_position + Vector3(0.0, 0.5, 0.0)
	if _chasing:
		_chase(delta)
