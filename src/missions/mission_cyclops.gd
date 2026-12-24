extends SeaMission
## The Cyclops. Odysseus lands on the shore of the Cyclopes, is shut in the
## cave of Polyphemus, blinds him, escapes under the rams, and rows away
## under the rocks he hurls.
## Source: Odyssey 9.105-566.

const BEACH := Vector2(10.0, 197.0)
const CAVE := Vector2(40.0, 108.0)
const CAVE_FLOOR := 14.0
const HILLTOP := Vector2(-95.0, 168.0)
const GOAT_ISLAND := Vector2(-420.0, 640.0)
const START := Vector3(70.0, 0.0, 520.0)
## The stake is driven in by turning the stick side to side this many times.
const TWIST_TURNS := 6
## The stick turned past this (from -1 to 1) counts as a turn to that side.
const TWIST_DEAD := 0.6
## The walk out under the ram: its length in seconds, the rider's lane speed,
## and the half-width of his lane in metres.
const RAM_WALK := 6.0
const RAM_LANE_SPEED := 2.5
const RAM_LANE := 1.2
## A rider in a lane clear of a hand must be this far to its far side (-1 to 1).
const RAM_CLEAR := 0.5
## The giant's hands grope in from one side: [second of the walk, side (-1 left, 1 right)].
const RAM_GROPES := [[1.0, -1], [2.2, 1], [3.4, -1], [4.6, 1]]
## Seconds a hand takes to sweep in, and the stop when it catches him.
const RAM_SWEEP := 0.9
const RAM_STALL := 1.2

var cave: Cave
var giant: Humanoid
var men: Array[Soldier] = []
var sheep: Array[Sheep] = []
var stake: MeshInstance3D
var _rock_hit: bool = false
## True while the stake is being turned in the eye (read by the harness bot).
var twisting: bool = false


func _init() -> void:
	super()
	id = "cyclops"
	preset = "day"
	music = [&"sea", &"night", &"odyssey", &"lament"]
	ambience = [&"sea", &"cave"]
	outfits = ["odysseus", "achaean", "oarsman", "polyphemus"]


func build_islands() -> void:
	# The land of the Cyclopes: a high island of hills, with a beach below
	# a cave and a path climbing to it.
	var land := Island.new(Vector2(0.0, 0.0), Vector2(250.0, 195.0), 58.0, 11)
	land.cliffs = 0.3
	land.ridges = 0.7
	land.coves = 0.8
	land.walked = true
	# A mountain behind, ridged and gullied, where his flocks graze high up;
	# the shore below the cave stays low.
	land.hills.append([Vector2(-40.0, -70.0), 150.0, 85.0])
	# Rocks standing in the sea off the headlands, clear of the bay.
	land.stacks.append([Vector2(250.0, 60.0), 9.0, 22.0])
	land.stacks.append([Vector2(262.0, 38.0), 5.0, 12.0])
	land.stacks.append([Vector2(-262.0, 120.0), 7.0, 16.0])
	land.flats.append([BEACH, 20.0, 0.9])
	land.flats.append([Vector2(20.0, 176.0), 11.0, 4.2])
	land.flats.append([Vector2(29.0, 156.0), 11.0, 8.0])
	land.flats.append([Vector2(36.0, 137.0), 11.0, 11.6])
	land.flats.append([CAVE, 22.0, CAVE_FLOOR])
	land.hills.append([HILLTOP, 42.0, 34.0])
	sea_world.add_island(land)
	# Across the bay, the wooded goat island where the fleet waits.
	var goats := Island.new(GOAT_ISLAND, Vector2(120.0, 90.0), 30.0, 3)
	goats.ridges = 0.4
	goats.coves = 0.9
	sea_world.add_island(goats)
	cave = Cave.new()
	sea_world.add_child(cave)
	cave.position = Vector3(CAVE.x, CAVE_FLOOR, CAVE.y)
	var rock := ShaderMaterial.new()
	rock.shader = load("res://assets/shaders/island.gdshader")
	cave.build(rock)
	# Walkable ground is found without the door stone, which moves.
	cave.remove_child(cave.stone)
	sea_world.bake_navigation(AABB(Vector3(-20.0, -4.0, 85.0), Vector3(100.0, 40.0, 140.0)))
	cave.add_child(cave.stone)


func _cave_point(local: Vector3) -> Vector3:
	return cave.to_global(local)


func prepare() -> void:
	ship.place(START, yaw_to(START, Vector3(BEACH.x, 0.0, BEACH.y)))
	board(ship.helm, true)
	cave.set_door(false, 0.0)
	# The fire, the giant (out with his flocks until evening).
	var fire := Fire.new(0.7, true, true)
	add_child(fire)
	# The only light in a shut cave: let it reach the walls and the giant.
	fire.light.omni_range = 18.0
	fire.light.light_energy *= 1.8
	fire.global_position = _cave_point(cave.hearth) + Vector3(0, 0.15, 0)
	giant = Humanoid.new()
	add_child(giant)
	giant.setup("polyphemus", Data.characters["outfits"]["polyphemus"], 0, "")
	giant.scale = Vector3.ONE * 3.2
	giant.visible = false
	# Lambs and kids in the folds.
	for i in 6:
		var a := PI + (i - 2.5) * 0.28
		var p := _cave_point(Vector3(sin(a), 0, cos(a)) * 8.0)
		sheep.append(Sheep.place(self, p, a, Sheep.Kind.LAMB))


## Walks the giant to [param to] over [param seconds], his legs keeping step.
func _giant_walk(to: Vector3, seconds: float) -> void:
	giant.look_at(Vector3(to.x, giant.global_position.y, to.z))
	giant.speed = 1.4
	var tw := create_tween()
	tw.tween_property(giant, "global_position", to, seconds if not autoplay else 0.05)
	await tw.finished
	giant.speed = 0.0


## Two more of the men are gone.
func _eaten() -> void:
	await hud.fade(1.0, 0.6 if not autoplay else 0.05)
	Sfx.play(&"death", -6.0)
	for i in 2:
		if men.is_empty():
			break
		var m: Soldier = men.pop_back()
		battle.soldiers.erase(m)
		m.queue_free()
	await wait(1.0)
	hud.fade(0.0, 0.8 if not autoplay else 0.05)


func _flock_inside() -> void:
	for i in 10:
		var a := -0.9 + i * 0.2
		var p := _cave_point(Vector3(sin(a) * 6.0, 0, cos(a) * 6.0 - 1.0))
		sheep.append(Sheep.place(self, p, a + PI, Sheep.Kind.RAM if i % 3 == 0 else Sheep.Kind.EWE))
		# Home for the night: the ewes lie down, the rams stand.
		if i % 3 == 1:
			sheep[-1].mood = Sheep.Mood.REST


## Which way the stick is turned, for the twist at the eye: -1 left, 1 right,
## 0 while it stands near the middle.
static func twist_side(axis: float) -> int:
	if axis <= -TWIST_DEAD:
		return -1
	if axis >= TWIST_DEAD:
		return 1
	return 0


## Whether a hand sweeping in from [param side] (-1 left, 1 right) catches a rider
## at [param lane] (-1 far left, 1 far right). He is clear only on its far side.
static func grope_hits(lane: float, side: int) -> bool:
	return lane * float(side) > -RAM_CLEAR


## A giant's hand sweeping in across the path under the ram from [param side],
## closing on the place where the rider hangs at [param at].
func _sweep_hand(side: int, at: Vector3, across: Vector3) -> void:
	var hand := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.8, 0.5, 1.4)
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.45, 0.36, 0.30)
	skin.roughness = 0.9
	box.material = skin
	hand.mesh = box
	add_child(hand)
	var high := Vector3(0.0, 1.1, 0.0)
	hand.global_position = at + across * float(side) * 3.0 + high
	var tw := create_tween()
	tw.tween_property(hand, "global_position", at + high, RAM_SWEEP)
	tw.tween_callback(hand.queue_free)


func _shake(amount: float) -> void:
	player._shake = maxf(player._shake, amount)


func run() -> void:
	hud.set_fade(1.0)
	Sfx.music(&"sea")
	Sfx.ambience(&"sea")
	scene_begin()
	await wait(0.5)
	hud.fade(0.0, 2.0 if not autoplay else 0.1)
	await card(9.0, true)
	scene_end()
	objective("land", Vector3(BEACH.x, 0.0, BEACH.y + 18.0))
	hud.toast(text("hint_sail"), 9.0)
	mark("sailing")
	await sail_to(Vector3(BEACH.x, 0.0, BEACH.y + 18.0), 26.0)

	# Ashore with twelve men.
	await hud.fade(1.0, 0.8 if not autoplay else 0.05)
	ship.place(Vector3(BEACH.x, 0.0, BEACH.y + 15.0), PI)
	ship.moored = true
	var landing := Vector3(BEACH.x, ground_y(BEACH.x, BEACH.y - 2.0) + 0.3, BEACH.y - 2.0)
	go_ashore(landing, yaw_to(landing, _cave_point(Vector3.ZERO)))
	for s in spawn_group(["achaean_spearman", "achaean_swordsman"], 12, landing + Vector3(0, 0, 4), 3.0, 0.0,
			{"leader": player, "invulnerable": true, "engage_range": 0.0}, true):
		men.append(s)
	hud.fade(0.0, 0.8 if not autoplay else 0.05)
	# From the bay: the black ship drawn up, the men on the sand, and the cave
	# high above them in the hill.
	scene_begin()
	roll(Vector3(BEACH.x + 46.0, 7.0, BEACH.y + 62.0), Vector3(CAVE.x, CAVE_FLOOR + 4.0, CAVE.y),
		Vector3(BEACH.x + 22.0, 4.0, BEACH.y + 30.0), Vector3(CAVE.x - 6.0, CAVE_FLOOR + 6.0, CAVE.y), 9.0, 42.0)
	await speak("arrive")
	cut()
	scene_end()
	objective("cave", _cave_point(Vector3(0, 0, Cave.R + 6.0)))
	mark("ashore")
	await reach(_cave_point(Vector3(0, 0, Cave.R + 6.0)), 6.0)
	objective("explore", _cave_point(Vector3(0, 0, 2.0)))
	await reach(_cave_point(Vector3(0, 0, 2.0)), 5.0)
	hud.set_objective("")
	Sfx.ambience(&"cave")
	scene_begin()
	await speak("cave_in")
	await speak("companion_1")
	await speak("odysseus_wait")
	scene_end()

	# He comes home.
	await hud.fade(1.0, 1.2 if not autoplay else 0.05)
	sea_world.set_preset("night")
	Sfx.music(&"night")
	_flock_inside()
	cave.set_door(true, 0.0)
	giant.visible = true
	giant.global_position = _cave_point(cave.seat)
	giant.look_at(_cave_point(Vector3.ZERO))
	player.move_enabled = false
	place_player(_cave_point(Vector3(-2.5, 0.3, 1.5)), yaw_to(_cave_point(Vector3(-2.5, 0, 1.5)), giant.global_position))
	player.look_toward(giant.head_position())
	hud.fade(0.0, 1.0 if not autoplay else 0.05)
	mark("polyphemus")
	scene_begin()
	# From the floor of the cave, low beside the fire: the giant over it, as
	# tall as a wooded peak.
	roll(_cave_point(Vector3(3.4, 0.35, 0.8)), giant.head_position(), _cave_point(Vector3(2.4, 0.55, 3.2)),
		giant.head_position() + Vector3(0, -0.6, 0), 14.0, 52.0)
	await speak("return")
	await speak("poly_1")
	cut()
	await speak("odysseus_1")
	await speak("poly_2")
	scene_end()
	await _eaten()
	scene_begin()
	await speak("eats")
	await speak("plan")
	scene_end()
	await _eaten()
	scene_begin()
	await speak("morning")
	scene_end()
	giant.visible = false
	for s in sheep.slice(6):
		s.visible = false
	player.move_enabled = true

	# The stake.
	await speak("club")
	objective("stake", cave.club)
	var cut := add_interactable(cave.club.global_position + Vector3(0, 0.4, 0), "Cut a stake from the club", 2.0, 4.5, 0.0)
	cut.action = &"chop"
	await used(cut)
	cut.queue_free()
	Sfx.play(&"spear_stick", -4.0)
	stake = _stake_mesh()
	add_child(stake)
	stake.visible = false
	# The stake is in his hands from here to the fire.
	player.set_action(&"fire")
	mark("carry")
	objective("fire", _cave_point(cave.hearth))
	var harden := add_interactable(_cave_point(cave.hearth) + Vector3(0, 0.3, 0), "Harden the point in the fire", 3.0, 3.5, 0.0)
	harden.action = &"fire"
	await used(harden)
	harden.queue_free()
	Sfx.play(&"fire", -4.0)
	scene_begin()
	await speak("hardened")
	scene_end()
	# Hidden under the dung that lay thick about the cave.
	player.set_action(&"")

	# Evening: the wine.
	await hud.fade(1.0, 1.0 if not autoplay else 0.05)
	for s in sheep:
		s.visible = true
	giant.visible = true
	giant.global_position = _cave_point(cave.seat + Vector3(0, 0, -2.0))
	giant.stance = &"sit"
	hud.fade(0.0, 1.0 if not autoplay else 0.05)
	scene_begin()
	await speak("evening")
	scene_end()
	await _eaten()
	var at_giant := giant.global_position + (_cave_point(Vector3.ZERO) - giant.global_position).normalized() * 3.0
	for i in 3:
		# The marker shows where to stand and hold up the bowl, before his knees.
		objective("wine", at_giant)
		var bowl := add_interactable(at_giant + Vector3(0, 0.3, 0), "Give him the wine", 0.0, 5.0, 2.0)
		await used(bowl)
		bowl.queue_free()
		hud.set_objective("")
		# The bowl held up to him while he drinks.
		player.set_action(&"bowl")
		Sfx.play(&"pour", -6.0)
		mark("bowl")
		scene_begin()
		match i:
			0:
				await speak("wine_1")
				Sfx.play_at(&"gulp", giant.head_position(), 2.0)
				await speak("poly_wine")
			1:
				await speak("wine_2")
				Sfx.play_at(&"gulp", giant.head_position(), 2.0)
				await speak("poly_wine")
			2:
				await speak("name")
				await speak("poly_gift")
		scene_end()
		player.set_action(&"")
	giant.stance = &"lie"
	giant.sleeping = true
	giant.global_position = _cave_point(cave.bed)
	scene_begin()
	await speak("sleep")
	scene_end()

	# The eye.
	# The stake out of hiding, its point heated in the embers again.
	player.set_action(&"stake")
	objective("eye", giant.head_position())
	mark("eye")
	var eye := add_interactable(giant.head_position(), "Drive the stake into his eye", 0.8, 4.5, 0.0)
	eye.action = &"stake"
	await used(eye)
	eye.queue_free()
	# Driving it in is a turn of the wrist: the stick side to side, again and again.
	player.move_enabled = false
	twisting = true
	var turns := 0
	var last_side := 0
	var eye_title := str((data.get("objectives", {}) as Dictionary).get("eye", ""))
	hud.set_objective(eye_title, giant.head_position(), "Turn it: 0 of %d" % TWIST_TURNS)
	while turns < TWIST_TURNS and not autoplay:
		var side := twist_side(Input.get_axis(&"move_left", &"move_right"))
		if side != 0 and side != last_side:
			if last_side != 0:
				turns += 1
				player.viewmodel.progress = float(turns) / TWIST_TURNS
				Sfx.play(&"rope", -6.0)
				hud.set_objective(eye_title, giant.head_position(), "Turn it: %d of %d" % [turns, TWIST_TURNS])
			last_side = side
		await get_tree().process_frame
	twisting = false
	player.move_enabled = true
	hud.set_objective("")
	giant.sleeping = false
	giant.blind()
	Sfx.play(&"hiss", 0.0)
	Sfx.play(&"roar", 0.0)
	_shake(1.0)
	giant.stance = &"cheer"
	giant.global_position = _cave_point(cave.bed + Vector3(0, 0, 1.5))
	scene_begin()
	# Twisting it in, as a shipwright bores a ship's timber, then letting go.
	player.viewmodel.progress = 1.0
	await wait(1.2)
	player.set_action(&"")
	await speak("blinded")
	await speak("others")
	await speak("poly_nobody")
	await speak("others_2")
	await speak("laugh")
	await hud.fade(1.0, 1.2 if not autoplay else 0.05)
	sea_world.set_preset("day")
	cave.set_door(false, 0.0)
	giant.stance = &"sit"
	giant.global_position = _cave_point(Vector3(0, 0, Cave.R - 1.5))
	giant.look_at(_cave_point(Vector3(0, 0, -10)))
	hud.fade(0.0, 1.0 if not autoplay else 0.05)
	# With the dawn they are on their feet, and want out to the grass.
	for s in sheep:
		s.mood = Sheep.Mood.STAND
	await speak("dawn")
	scene_end()

	# Out under the rams.
	var ram := sheep[6]
	ram.global_position = _cave_point(cave.rams_spot)
	objective("ram", ram)
	var cling := add_interactable(ram.global_position + Vector3(0, 0.5, 0), "Cling under the ram", 1.5, 3.5, 0.0)
	cling.action = &"cling"
	await used(cling)
	cling.queue_free()
	# Under the ram's belly, fists in the fleece, carried past the blind giant's hands.
	player.set_action(&"cling")
	player.stoop = true
	mark("under_ram")
	# The ram walks out to the door with him beneath it, past the giant's
	# groping hands.
	player.move_enabled = false
	var from := ram.global_position
	var door := _cave_point(Vector3(0.6, 0.0, Cave.R - 1.0))
	# Across the path under the belly: he slides his lane with the stick, and
	# a hand that sweeps in from one side catches him only if he is still there.
	var across := (door - from).normalized().cross(Vector3.UP).normalized()
	var lane := 0.0
	var elapsed := 0.0
	var stall := 0.0
	var next_grope := 0
	var pending_side := 0
	var pending_at := 0.0
	hud.toast(text("hint_grope"), 6.0)
	while elapsed < RAM_WALK and not autoplay:
		var dt := get_process_delta_time()
		lane = clampf(lane + Input.get_axis(&"move_left", &"move_right") * RAM_LANE_SPEED * dt, -1.0, 1.0)
		if stall > 0.0:
			stall -= dt
		else:
			elapsed += dt
		if next_grope < RAM_GROPES.size() and elapsed >= float(RAM_GROPES[next_grope][0]):
			pending_side = int(RAM_GROPES[next_grope][1])
			pending_at = elapsed + RAM_SWEEP
			next_grope += 1
			_sweep_hand(pending_side, ram.global_position, across)
		if pending_side != 0 and elapsed >= pending_at:
			if grope_hits(lane, pending_side):
				stall = RAM_STALL
				feat_fail("unfelt")
				_shake(0.7)
				hud.toast(text("grope_hit"), 2.0)
			pending_side = 0
		ram.global_position = from.lerp(door, minf(elapsed / RAM_WALK, 1.0))
		player.global_position = ram.global_position + across * lane * RAM_LANE + Vector3(0.0, 0.1, 0.0)
		ram.look_at(door + (door - from), Vector3.UP)
		await get_tree().process_frame
	player.move_enabled = true
	await hud.fade(1.0, 1.0 if not autoplay else 0.05)
	player.set_action(&"")
	player.stoop = false
	Sfx.play(&"step", -4.0)
	var yard := _cave_point(Vector3(0, 0.3, Cave.R + 8.0))
	place_player(yard, yaw_to(yard, Vector3(BEACH.x, 0, BEACH.y)))
	ram.global_position = yard + Vector3(1.5, -0.3, 0.5)
	for i in men.size():
		men[i].global_position = yard + Vector3(-2.0 + (i % 3) * 1.5, 0.0, 2.0 + int(i / 3) * 1.5)
	hud.fade(0.0, 0.8 if not autoplay else 0.05)
	scene_begin()
	await speak("ram_line")
	scene_end()
	Sfx.music(&"odyssey")
	await speak("run")
	objective("ship", ship.global_position)
	mark("run")
	await reach(Vector3(BEACH.x, ground_y(BEACH.x, BEACH.y), BEACH.y), 8.0)

	# Away, under his rocks.
	await hud.fade(1.0, 0.6 if not autoplay else 0.05)
	for m in men:
		battle.soldiers.erase(m)
		m.queue_free()
	men.clear()
	ship.place(Vector3(BEACH.x, 0.0, BEACH.y + 24.0), PI)
	board(ship.helm, true)
	giant.stance = &"idle"
	giant.global_position = Vector3(HILLTOP.x, ground_y(HILLTOP.x, HILLTOP.y), HILLTOP.y)
	hud.fade(0.0, 0.6 if not autoplay else 0.05)
	var out := Vector3(60.0, 0.0, 330.0)
	objective("row", out)
	hud.toast(text("hint_dodge"), 8.0)
	mark("escape")
	await sail_to(out, 30.0)
	# Over the giant's shoulder on the headland: the ship small on the water below.
	scene_begin()
	var g := giant.global_position
	var to_ship := (ship.global_position - g).normalized()
	roll(g + Vector3(0, 9.0, 0) - to_ship * 6.0 + to_ship.cross(Vector3.UP) * 3.0, ship.global_position,
		g + Vector3(0, 7.5, 0) - to_ship * 3.0 + to_ship.cross(Vector3.UP) * 4.0, ship.global_position, 7.0, 40.0)
	await speak("taunt")
	cut()
	scene_end()
	await _throw_rock(1.0)
	await speak("crew_1")
	var home := Vector3(GOAT_ISLAND.x + 60.0, 0.0, GOAT_ISLAND.y - 110.0)
	objective("open", home)
	await wait(3.0)
	await _throw_rock(1.0)
	await speak("boast")
	mark("curse")
	# The curse that costs him ten years: the giant against the sky with his
	# hands up to his father, then the blind face that asks for it.
	scene_begin()
	g = giant.global_position
	to_ship = (ship.global_position - g).normalized()
	var beside := to_ship.cross(Vector3.UP)
	giant.look_at(Vector3(ship.global_position.x, g.y, ship.global_position.z))
	giant.stance = &"pray"
	var spoken := _line_seconds("prayer", 9.0)
	roll(g + to_ship * 8.0 + beside * 3.0 + Vector3(0, 1.8, 0), g + Vector3(0, 5.0, 0),
		g + to_ship * 7.0 + beside * 1.6 + Vector3(0, 1.4, 0), g + Vector3(0, 5.4, 0), spoken * 0.4, 58.0)
	var said := {"done": false}
	_speak_flag("prayer", said)
	await wait(spoken * 0.4)
	var face := giant.head_position()
	roll(face + to_ship * 3.4 - beside * 1.6 + Vector3(0, -0.9, 0), face,
		face + to_ship * 2.5 - beside * 1.0 + Vector3(0, -0.6, 0), face + Vector3(0, 0.05, 0), spoken * 0.6, 40.0)
	while not said["done"]:
		await wait(0.1)
	giant.stance = &"idle"
	cut()
	scene_end()
	await _throw_rock(1.6)
	await sail_to(home, 40.0)
	Sfx.music(&"lament")
	await hud.fade(1.0, 2.5)
	complete(text("end_title"), text("end_text"))


## The giant hurls a rock at the ship: a shadow shows where it will fall.
## [param size] scales the rock and its wave.
func _throw_rock(size: float) -> void:
	if ended:
		await _never
	giant.look_at(Vector3(ship.global_position.x, giant.global_position.y, ship.global_position.z))
	giant.stance = &"cheer"
	Sfx.play_at(&"roar", giant.global_position + Vector3(0, 5, 0), 4.0)
	var flight := 2.8
	# Where the ship will be, give or take.
	var lead := ship.global_position + ship.forward() * ship.speed * flight
	var target := Vector3(lead.x + randf_range(-4.0, 4.0), 0.0, lead.z + randf_range(-4.0, 4.0))
	var ring := _ring_mesh(6.0 * size)
	add_child(ring)
	ring.global_position = target + Vector3(0, 0.3, 0)
	var rock := MeshInstance3D.new()
	rock.mesh = Clutter.stone_mesh()
	# A photoscanned boulder (Scans) where the photographed materials are drawn.
	var boulders := Scans.sets("boulder") if Scans.wanted() else ([] as Array[String])
	if not boulders.is_empty():
		var pick := Scans.pick(boulders, target)
		rock.mesh = Scans.mesh(pick)
		rock.material_override = Scans.material(pick, Scans.ISLAND)
	rock.scale = Vector3.ONE * 7.0 * size
	add_child(rock)
	var from := giant.head_position() + Vector3(0, 3, 0)
	var t := 0.0
	while t < flight:
		await get_tree().physics_frame
		if ended:
			await _never
		t += get_physics_process_delta_time() * (20.0 if autoplay else 1.0)
		var k := minf(t / flight, 1.0)
		rock.global_position = from.lerp(target, k) + Vector3(0, sin(k * PI) * 60.0, 0)
		rock.rotation += Vector3(0.03, 0.05, 0.02)
		ring.scale = Vector3.ONE * (0.4 + 0.6 * k)
	rock.queue_free()
	ring.queue_free()
	giant.stance = &"idle"
	Sfx.play_at(&"splash", target, 6.0)
	_splash(target, size)
	_shake(0.6 * size)
	var d := Vector2(ship.global_position.x - target.x, ship.global_position.z - target.z)
	# Close by, the sea it throws up comes down over the ship.
	if d.length() < 50.0:
		lens.splash(clampf(1.25 - d.length() / 40.0, 0.25, 1.0))
	if d.length() < 8.0 * size and not autoplay and not Game.args.has("god"):
		fail(text("wreck_title"), text("wreck_text"), "text_wreck_text")
		await _never
	# The wave it raises throws the ship about.
	ship.drift += Vector3(d.x, 0.0, d.y).normalized() * 4.0 * size / maxf(d.length() / 20.0, 1.0)


func _splash(at: Vector3, size: float) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = 90
	p.lifetime = 2.2
	p.explosiveness = 0.95
	p.direction = Vector3.UP
	p.spread = 25.0
	p.initial_velocity_min = 10.0 * size
	p.initial_velocity_max = 22.0 * size
	p.gravity = Vector3(0, -9.8, 0)
	p.scale_amount_min = 0.6 * size
	p.scale_amount_max = 1.6 * size
	var drop := SphereMesh.new()
	drop.radius = 0.35
	drop.height = 0.7
	drop.radial_segments = 6
	drop.rings = 3
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.88, 0.93, 0.95)
	m.roughness = 0.3
	drop.material = m
	p.mesh = drop
	add_child(p)
	p.global_position = at
	p.emitting = true
	get_tree().create_timer(3.0).timeout.connect(p.queue_free)


func _ring_mesh(radius: float) -> MeshInstance3D:
	var torus := TorusMesh.new()
	torus.inner_radius = radius * 0.85
	torus.outer_radius = radius
	torus.rings = 24
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.05, 0.08, 0.1, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	torus.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = torus
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## A fathom of olive wood, its point glowing from the fire.
func _stake_mesh() -> MeshInstance3D:
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	var along := Basis(Vector3(0, 0, 1), PI * 0.5)
	Sculpt.lathe(gb, &"hide", Transform3D(along, Vector3.ZERO), PackedVector2Array([Vector2(0.0, -1.0), Vector2(0.12, -0.95),
		Vector2(0.11, 0.6), Vector2(0.05, 0.95)]), 8, Color(0.42, 0.36, 0.24), 1.0, 2)
	Sculpt.lathe(gb, &"ember", Transform3D(along, Vector3.ZERO), PackedVector2Array([Vector2(0.05, 0.94), Vector2(0.0, 1.05)]), 8, Color.WHITE, 1.0, 1)
	var mi := MeshInstance3D.new()
	mi.mesh = gb.build_mesh(Mats.all())
	return mi
