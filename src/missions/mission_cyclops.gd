extends SeaMission
## The Cyclops. Odysseus lands on the shore of the Cyclopes, is shut in the
## cave of Polyphemus, blinds him, escapes under the rams, and rows away
## under the rocks he hurls.
## Source: Odyssey 9.105-566.

const BEACH := Vector2(10.0, 197.0)
const CAVE := Vector2(40.0, 108.0)
const CAVE_FLOOR := 14.0
## How far (m) from the foot of the mountain's face the yard is level.
const YARD := 18.5
const HILLTOP := Vector2(-95.0, 168.0)
const GOAT_ISLAND := Vector2(-420.0, 640.0)
const START := Vector3(70.0, 0.0, 520.0)
## The stake is driven in by turning the stick side to side this many times.
const TWIST_TURNS := 6
## The stick turned past this (from -1 to 1) counts as a turn to that side.
const TWIST_DEAD := 0.6
## The way out for the flock, in the cave's own space: from where the rams
## stand, past the giant on his knees beside the door, into the daylight.
const WAY_OUT := [Vector3(-2.2, 0.0, 7.15), Vector3(-1.05, 0.0, 8.6), Vector3(-0.85, 0.0, 10.4), Vector3(-0.8, 0.0, 13.0), Vector3(-0.6, 0.0, 19.0)]
## Where he kneels: near enough to that way to feel the back of all that passes.
const GIANT_BY_DOOR := Vector3(-2.95, 0.0, 10.4)
## How far behind the middle of the beast a man's hips are who hangs under it (m).
const HUNG := 0.46
## A rider in a lane clear of a hand must be this far to its far side (-1 to 1).
const RAM_CLEAR := 0.5
## His hands grope in from one side: [metres the ram has yet to go to come
## before his knees (less than 0: past them), side (-1 the rider's left, 1 his right)].
const RAM_GROPES := [[1.9, -1], [1.05, 1], [-0.2, -1], [-1.0, 1]]
## Seconds a hand takes to sweep in, and the stop when it catches him.
const RAM_SWEEP := 0.9
const RAM_STALL := 1.2
## Where the five at the stake are when he has woken, from his bed (m).
const FLUNG: Array[Vector3] = [Vector3(3.5, 0.0, -2.3), Vector3(2.4, 0.0, -4.4), Vector3(4.4, 0.0, -4.6), Vector3(2.0, 0.0, 4.9), Vector3(3.4, 0.0, 5.6)]

var cave: Cave
var giant: Humanoid
var men: Array[Soldier] = []
var sheep: Array[Sheep] = []
var stake: MeshInstance3D
var _rock_hit: bool = false
## The great ram, and the way it walks.
var _ram: Sheep
var _way: Curve3D
## Where on the ram the giant's right hand is, and which side of it (see _feel).
var _feeling := Vector3(0.0, -0.3, 1.0)
## Those who go out before: a sheep, how far ahead (m), how far aside, and the
## man lashed under it (or null).
var _going: Array[Dictionary] = []
## Odysseus as the others see him, from the stake to his silent laugh; else null.
var _odysseus: Humanoid
## True while the stake is being turned in the eye (read by the harness bot).
var twisting: bool = false


func _init() -> void:
	super()
	id = "cyclops"
	preset = "day"
	music = [&"sea", &"night", &"odyssey", &"lament"]
	ambience = [&"sea", &"cave"]
	outfits = ["odysseus", "odysseus_bare", "achaean", "oarsman", "polyphemus", "cyclops"]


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
	# The cave goes into the mountain: only its yard is dug out of the slope.
	land.flats.append([CAVE + Vector2(0.0, Cave.FACE_Z - 0.9), YARD, CAVE_FLOOR, Vector2(0.0, 1.0)])
	land.hills.append([HILLTOP, 42.0, 34.0])
	# The way his flocks have worn from the strand up to his door.
	land.track.assign([Vector2(11.0, 194.0), Vector2(15.0, 184.0), Vector2(20.0, 174.0), Vector2(24.0, 165.0), Vector2(30.0, 154.0), Vector2(35.0, 143.0),
		Vector2(39.0, 134.0), Vector2(41.0, 128.0), Vector2(37.5, 123.6), Vector2(43.0, 123.6), Vector2(40.0, 112.0)])
	land.bare.append([CAVE, Cave.R + 1.4])
	sea_world.add_island(land)
	land.turf(sea_world)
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
	if Mats.photo_wanted():
		Mats.apply_photo(rock, Mats.ISLAND_PHOTO)
	cave.build(rock)
	Cave.face(sea_world, land, CAVE, CAVE_FLOOR)
	Cave.yard(sea_world, land, CAVE, CAVE_FLOOR)
	# Walkable ground is found without the door stone, which moves.
	cave.remove_child(cave.stone)
	sea_world.bake_navigation(AABB(Vector3(-20.0, -4.0, 85.0), Vector3(100.0, 40.0, 140.0)))
	cave.add_child(cave.stone)


func _cave_point(local: Vector3) -> Vector3:
	return cave.to_global(local)


## In the cave and in its mouth the mountain is over the lens, not under it.
func lens_floor(x: float, z: float) -> float:
	var at := Vector2(x, z) - CAVE
	if at.length() < Cave.R + 1.4 or (absf(at.x) < Cave.MOUTH_HALF + 1.5 and at.y > 0.0 and at.y < Cave.FACE_Z + 1.5):
		return CAVE_FLOOR
	return super(x, z)


func prepare() -> void:
	ship.place(START, yaw_to(START, Vector3(BEACH.x, 0.0, BEACH.y)))
	board(ship.helm, true)
	cave.set_door(false, 0.0)
	# The fire, the giant (out with his flocks until evening).
	var fire := cave.fireplace.burn(0.62, true, true)
	# The only light in a shut cave: let it reach the walls and the giant, and
	# not burn away the men who stand by it.
	fire.light.omni_range = 22.0
	fire.light.omni_attenuation = 0.8
	fire.give(0.75)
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


## Five men at the stake (9.380-394). The film shows them set the point over
## the sleeper; the player turns it, the stick side to side, again and again;
## then he wakes, tears it out and flings it away.
func _bore_out_his_eye() -> void:
	var face := giant.handhold(&"eye").global_position
	var aside := giant.global_basis.x.normalized()
	var crown := giant.global_basis.z.normalized()
	double.enabled = false
	_odysseus = Humanoid.new()
	add_child(_odysseus)
	var dress: Dictionary = (Data.characters["outfits"]["odysseus"] as Dictionary).duplicate()
	dress["shield"] = ["none"]
	_odysseus.setup("odysseus", dress, 0, "")
	var four: Array[Humanoid] = []
	for m in men:
		# (None follows the player about while the film has him elsewhere.)
		m.yield_fight(&"idle")
		m.velocity = Vector3.ZERO
		if four.size() < StakeCrew.PLACES.size():
			four.append(m.figure)
	var crew := StakeCrew.new()
	add_child(crew)
	crew.setup(face, aside + crown * 0.45, stake, _odysseus, four, _cave_point(Vector3.ZERO).y)
	for i in four.size():
		men[i].global_position = four[i].global_position
	# Himself out of the way, by the wall behind the camera.
	player.move_enabled = false
	place_player(_cave_point(cave.bed + Vector3(-1.5, 0.3, -7.0)), 0.0)
	var over_him := face - crown * 3.3 + aside * 1.2 + Vector3.UP * 1.05
	var at := face + aside * 0.85 + crown * 0.3 + Vector3.UP * 0.35
	scene_begin()
	crew.driven = 0.0
	# Over his sleeping face, the point coming.
	film([
		pic(face - crown * 0.75 - aside * 1.15 + Vector3.UP * 0.55, face + aside * 1.2 + crown * 0.5 + Vector3.UP * 0.5,
			face - crown * 0.55 - aside * 0.85 + Vector3.UP * 0.5, face + aside * 0.9 + crown * 0.4 + Vector3.UP * 0.4, 2.6, 50.0, {"focus": 2.2, "lit": _odysseus})])
	await wait(2.6)
	crew.driven = 0.3
	Sfx.play_at(&"hiss", face, 0.0)
	await wait(0.25)
	scene_end()

	crew.look_from(over_him, at)
	crew.camera.make_current()
	twisting = true
	var turns := 0
	var last_side := 0
	var eye_title := str((data.get("objectives", {}) as Dictionary).get("eye", ""))
	hud.set_objective(eye_title, null, "Turn it: 0 of %d" % TWIST_TURNS)
	while turns < TWIST_TURNS and not autoplay:
		var side := twist_side(Input.get_axis(&"move_left", &"move_right"))
		if side != 0 and side != last_side:
			crew.turned = float(side)
			if last_side != 0:
				turns += 1
				crew.driven = lerpf(0.3, 1.0, float(turns) / TWIST_TURNS)
				Sfx.play_at(&"rope", face, -4.0)
				Sfx.play_at(&"sizzle", face, 0.0)
				hud.set_objective(eye_title, null, "Turn it: %d of %d" % [turns, TWIST_TURNS])
			last_side = side
		await get_tree().process_frame
	twisting = false
	hud.set_objective("")
	crew.driven = 1.0

	# He wakes.
	giant.sleeping = false
	giant.blind()
	Sfx.play(&"hiss", 0.0)
	Sfx.play(&"roar", 0.0)
	giant.give_voice(7.0, &"pain")
	_shake(1.0)
	scene_begin()
	var turning := create_tween().set_loops()
	turning.tween_callback(func() -> void: crew.turned = -crew.turned if crew.turned != 0.0 else 1.0)
	turning.tween_interval(0.42)
	# The five of them over him; up along the shaft to the man who leans on it.
	var up_shaft := crew.global_basis.z
	var on_top := crew.global_basis.y
	film([
		pic(over_him + aside * 0.5, at, over_him - crown * 0.5, at + Vector3.UP * 0.1, 3.4, 46.0),
		pic(face + up_shaft * 0.35 + on_top * 0.5 - crown * 0.16, _odysseus.head_position() - Vector3.UP * 0.12,
			face + up_shaft * 0.75 + on_top * 0.46 - crown * 0.14, _odysseus.head_position() - Vector3.UP * 0.08, 3.2, 42.0, {"focus": 2.1, "lit": _odysseus}),
		pic(face - crown * 1.5 - aside * 0.5 + Vector3.UP * 1.0, face + aside * 0.35 + crown * 0.1 + Vector3.UP * 0.1,
			face - crown * 1.2 - aside * 0.45 + Vector3.UP * 0.8, face + aside * 0.3 + crown * 0.1 + Vector3.UP * 0.1, 2.4, 50.0, {"lit": giant})])
	var state := {"done": false}
	_filmed = true
	_speak_flag("blinded", state)
	await wait(8.4)
	turning.kill()
	# He tears it out, and they are flung back from him.
	crew.let_go()
	stake.reparent(self)
	giant.stance = &"spent"
	giant.global_position = _cave_point(cave.bed)
	giant.look_at(_cave_point(cave.bed + Vector3(4.0, 0.0, 0.7)))
	giant.settle()
	giant.give_voice(6.0, &"pain")
	for i in crew.crew.size():
		var man := crew.crew[i]
		man.global_position = _cave_point(cave.bed + FLUNG[i])
		man.rotation.y = yaw_to(man.global_position, giant.global_position)
		man.stance = &"beseech" if i % 2 == 1 else &"guard"
		man.mood = &"afraid"
		if i > 0:
			men[i - 1].global_position = man.global_position
	if not autoplay and not _skipping:
		giant.perform(&"tear_out", null, stake)
		var ahead := -giant.global_basis.z.normalized()
		var beside := giant.global_basis.x.normalized()
		var head := _cave_point(cave.bed) + Vector3.UP * 3.1
		film([pic(_cave_point(cave.bed + Vector3(6.3, 0.75, -0.9)), head, _cave_point(cave.bed + Vector3(5.5, 0.85, -0.7)), head + Vector3.UP * 0.2, 3.0, 50.0, {"lit": giant}),
			portrait(&"close", giant, 3.0, 1.0)])
		Sfx.play_at(&"roar", giant.head_position(), 3.0)
		await wait(Handwork.contact(&"tear_out"))
		_fling(stake, ahead * 5.0 - beside * 7.0 + Vector3.UP * 3.0)
		_shake(0.6)
		await wait(0.5)
		giant.perform(&"hold_eye", giant.handhold(&"eye"))
	while not state["done"] and not _skipping and not autoplay:
		await wait(0.1)
	_filmed = false
	if get_viewport().get_camera_3d() == crew.camera:
		player.camera.make_current()
	crew.queue_free()


## Sends [param thing] flying with [param by] m/s, end over end, until it lies.
func _fling(thing: Node3D, by: Vector3) -> void:
	var from := thing.global_position
	var ground := _cave_point(Vector3.ZERO).y + 0.1
	var turn := thing.global_basis
	var axis := by.cross(Vector3.UP).normalized()
	var lands := (by.y + sqrt(by.y * by.y + 2.0 * 9.8 * maxf(from.y - ground, 0.1))) / 9.8
	var tw := thing.create_tween()
	tw.tween_method(func(t: float) -> void:
		thing.global_transform = Transform3D(turn.rotated(axis, -4.0 * t), from + by * t + Vector3.DOWN * 4.9 * t * t), 0.0, lands, lands)
	tw.tween_callback(func() -> void:
		thing.global_transform = Transform3D(Basis(Vector3.UP, atan2(-by.z, by.x)).scaled(thing.global_basis.get_scale()), from + by * lands + Vector3.DOWN * 4.9 * lands * lands)
		Sfx.play_at(&"spear_stick", thing.global_position, 0.0))


## The Cyclopes who live round about come and stand before the cave
## (9.399-414). He answers them from behind his own door.
func _nobody_is_killing_me() -> void:
	var neighbours: Array[Humanoid] = []
	for i in 2:
		# (The second has a brand of pine to see by.)
		var one := Humanoid.new()
		add_child(one)
		one.setup("cyclops", Data.characters["outfits"]["cyclops"], i, "torch" if i == 1 else "")
		one.called = "Cyclops" if i == 0 else ""
		one.scale = Vector3.ONE * (3.1 - 0.25 * i)
		if one.torch() != null:
			# A giant's: it lights the yard.
			one.torch().light.visible = true
			one.torch().light.omni_range = 19.0
			one.torch().give(5.0)
		var spot := _cave_point(Vector3(-2.6 + 4.9 * i, 0.0, Cave.FACE_Z + 6.4 + 0.8 * i))
		spot.y = ground_y(spot.x, spot.z)
		one.global_position = spot
		one.look_at(_cave_point(Vector3(0.2, 0.0, Cave.FACE_Z)) * Vector3(1, 0, 1) + Vector3(0, spot.y, 0))
		neighbours.append(one)
	giant.perform(&"hold_eye", giant.handhold(&"eye"))
	giant.global_position = _cave_point(Vector3(-1.4, 0.0, Cave.R - 4.6))
	giant.look_at(_cave_point(Vector3(0.0, 0.0, Cave.FACE_Z)))
	giant.settle()
	var door := _cave_point(Vector3(0.0, 0.0, Cave.FACE_Z))
	var yard := ground_y(door.x, door.z + 7.0)
	await speak_over("others", [
		pic(Vector3(door.x + 6.5, yard + 1.2, door.z + 15.0), Vector3(door.x, yard + 3.4, door.z), Vector3(door.x + 5.2, yard + 1.4, door.z + 13.6), Vector3(door.x, yard + 3.4, door.z), 5.0, 48.0),
		portrait(&"medium", neighbours[0], 4.0, 1.0)])
	await speak_over("poly_nobody", [portrait(&"medium", giant, 4.0, -1.0), portrait(&"close", giant, 3.0, -1.0)])
	# From the foot of the stone, up at the two of them.
	await speak_over("others_2", [
		pic(Vector3(door.x + 0.9, yard + 1.0, door.z + 1.9), Vector3(door.x - 0.4, yard + 4.0, door.z + 7.0), Vector3(door.x + 0.7, yard + 1.1, door.z + 1.7), Vector3(door.x - 0.2, yard + 4.1, door.z + 7.0), 6.0, 62.0, {"lit": neighbours[0]})])
	# In the dark behind his ram he laughs, and makes no sound.
	_odysseus.global_position = _cave_point(cave.rams_spot + Vector3(1.4, 0.0, -2.2))
	_odysseus.stance = &"idle"
	_odysseus.mood = &"glad"
	_odysseus.look_point = giant.head_position()
	_odysseus.rotation.y = yaw_to(_odysseus.global_position, giant.global_position)
	_odysseus.settle()
	await speak_over("laugh", [portrait(&"close", _odysseus, 5.0, 1.0)])
	giant.end_deed()
	for one in neighbours:
		one.queue_free()
	for m in men:
		m.resume_fight()
	_odysseus.queue_free()
	_odysseus = null
	double.enabled = true


## As the story's camera sees him while he is at the stake: without his shield.
func hero_figure() -> Humanoid:
	return _odysseus if _odysseus != null else super()


## Walks the giant to [param to] over [param seconds], his legs keeping step.
func _giant_walk(to: Vector3, seconds: float) -> void:
	giant.look_at(Vector3(to.x, giant.global_position.y, to.z))
	giant.speed = 1.4
	var tw := create_tween()
	tw.tween_property(giant, "global_position", to, seconds if not autoplay else 0.05)
	await tw.finished
	giant.speed = 0.0


## He comes home with a load of dry wood, flings it down so that they fly into
## the corners of the cave, and sets the stone in the doorway (9.233-243).
func _comes_home() -> void:
	set_hour("dusk")
	cave.set_door(false, 0.0)
	if autoplay or _skipping:
		hud.fade(0.0, 0.05)
		await speak("return")
		return
	giant.stance = &"idle"
	giant.global_position = _cave_point(Vector3(0.6, 0.0, Cave.R + 6.5))
	giant.look_at(_cave_point(Vector3(0.6, 0.0, 0.0)))
	giant.settle()
	var load_ := MeshInstance3D.new()
	load_.mesh = _wood_mesh(9)
	add_child(load_)
	giant.perform(&"bear_wood", null, load_)
	# Four of them stand between the fire and the door.
	var four := men.slice(0, 4)
	for i in four.size():
		var man: Soldier = four[i]
		man.yield_fight(&"guard")
		man.set_physics_process(false)
		man.global_position = _cave_point(STAND_HOME[i])
		man.rotation.y = yaw_to(man.global_position, giant.global_position)
		man.figure.mood = &"afraid"
	# The flock comes in with him, and stands to either side of his way.
	for i in range(6, sheep.size()):
		var k := i - 6
		var side := 1.0 if k % 2 == 0 else -1.0
		sheep[i].global_position = _cave_point(Vector3(side * (4.6 + 0.9 * (k % 3)), 0.0, 4.6 + 1.1 * (k / 2)))
		sheep[i].rotation.y = PI + side * 0.6
	hud.fade(0.0, 0.8)
	film([
		pic(_cave_point(Vector3(2.4, 0.7, 1.9)), _cave_point(Vector3(0.6, 4.0, Cave.R + 1.0)), _cave_point(Vector3(2.0, 0.8, 2.6)), _cave_point(Vector3(0.6, 4.2, Cave.R - 2.0)), 3.8, 58.0, {"lit": giant}),
		pic(_cave_point(Vector3(-3.1, 1.9, 0.2)), _cave_point(Vector3(0.5, 3.4, 9.2)), _cave_point(Vector3(-2.8, 1.7, 0.0)), _cave_point(Vector3(0.4, 1.9, 7.4)), 2.7, 58.0, {"lit": giant}),
		pic(_cave_point(Vector3(0.9, 1.1, -5.4)), _cave_point(Vector3(-1.0, 2.0, 6.0)), _cave_point(Vector3(0.7, 1.2, -6.2)), _cave_point(Vector3(-1.2, 1.9, 6.0)), 1.9, 50.0),
		pic(_cave_point(Vector3(-1.2, 1.5, 3.4)), _cave_point(Vector3(0.9, 4.2, Cave.R + 1.0)), _cave_point(Vector3(-0.8, 1.6, 4.0)), _cave_point(Vector3(-0.6, 4.1, Cave.R + 1.0)), 5.6, 62.0, {"lit": giant})])
	var said := {"done": false}
	_filmed = true
	_speak_flag("return", said)
	# In at the door, stooping under nothing: the mouth was made to his height.
	giant.speed = 0.95
	var walk := create_tween()
	walk.tween_property(giant, "global_position", _cave_point(Vector3(0.6, 0.0, 9.4)), 3.7)
	await wait(3.7)
	giant.speed = 0.0
	giant.perform(&"fling_wood", null, load_)
	Sfx.play_at(&"effort", giant.head_position(), 3.0)
	await wait(Handwork.contact(&"fling_wood"))
	var logs := _spill_wood(_cave_point(Vector3(0.6, 0.0, 6.9)))
	load_.queue_free()
	Sfx.play_at(&"crack", _cave_point(Vector3(0.6, 0.5, 6.9)), 4.0)
	Sfx.play_at(&"timber", _cave_point(Vector3(0.6, 0.5, 6.4)), 2.0)
	Sfx.play_at(&"block", _cave_point(Vector3(0.0, 0.5, 6.9)), 2.0)
	_shake(0.7)
	for i in 3:
		Impact.dust(self, _cave_point(Vector3(-0.4 + i, 0.15, 6.8)), 2.2)
	await wait(0.2)
	# They fly into the corners.
	for i in four.size():
		var man: Soldier = four[i]
		var to := _cave_point(FLY_HOME[i])
		var far := man.global_position.distance_to(to)
		man.rotation.y = yaw_to(man.global_position, to)
		man.figure.stance = &"idle"
		man.figure.speed = 5.2
		var run := create_tween()
		run.tween_interval(0.07 * i)
		run.tween_property(man, "global_position", to, far / 5.2)
		run.tween_callback(func() -> void:
			man.figure.speed = 0.0
			man.figure.stance = &"beseech" if i % 2 == 0 else &"guard"
			man.rotation.y = yaw_to(man.global_position, _cave_point(cave.seat)))
	Sfx.play(&"fall", -4.0)
	await wait(3.1)
	# The stone: both hands to it from within, and the evening goes out.
	await _haul_stone(5.6, 0.0, 4.4)
	await wait(0.4)
	hud.fade(1.0, 0.25)
	await until(func() -> bool: return said["done"], 0.05)
	await wait(0.2)
	giant.end_deed()
	_filmed = false
	cut()
	for man: Soldier in four:
		man.set_physics_process(true)
	_firewood = logs


## The giant within, both hands on the stone, drags it from [param from] to
## [param to] (m aside of the doorway's middle) in [param lasted] seconds, heave
## upon heave, and goes with it. His hands are still on it when it lies.
func _haul_stone(from: float, to: float, lasted: float) -> void:
	const HEAVES := 2
	var start := Vector3(from, cave.stone.position.y, cave.shut_at().z - 0.9)
	cave.stone.position = start
	cave.stone.rotation = Vector3.ZERO
	var hold := Node3D.new()
	cave.stone.add_child(hold)
	hold.position = Vector3(-2.7, 4.35, -1.25)
	giant.look_at(giant.global_position + Vector3(0, 0, 10))
	giant.perform(&"haul_stone", hold)
	# (He faces out: what goes to the cave's left goes to his right.)
	giant.stride = Vector2(1.0 if to < from else -1.0, 0.0)
	var pace := absf(to - from) / lasted / giant.scale.x
	var t := 0.0
	var beat := -1
	while t < lasted and not _skipping:
		var k := clampf(t / lasted, 0.0, 1.0) * HEAVES
		var one := int(minf(k, HEAVES - 0.001))
		var part := smoothstep(0.18, 0.95, k - one)
		if one != beat:
			beat = one
			Sfx.play_at(&"effort", giant.head_position(), 3.0)
			Sfx.play_at(&"gate", hold.global_position, 2.0)
		giant.speed = 2.0 * pace * sin(part * PI)
		# (It rides up a hand's breadth with each heave, and settles.)
		cave.stone.position = Vector3(lerpf(from, to, (one + part) / HEAVES), start.y + 0.16 * sin(part * PI), start.z)
		cave.stone.rotation.z = 0.02 * sin(part * PI)
		giant.global_position = Vector3(hold.global_position.x, _cave_point(Vector3.ZERO).y, hold.global_position.z - Handwork.number(&"haul_stone", "near") * giant.scale.x)
		await get_tree().process_frame
		t += get_process_delta_time()
	_shake(0.8)
	Sfx.play_at(&"block", hold.global_position, 4.0)
	Impact.dust(self, _cave_point(Vector3(to, 0.2, Cave.R + 1.0)), 3.0)
	giant.speed = 0.0
	giant.stride = Vector2(0.0, 1.0)
	get_tree().create_timer(3.0).timeout.connect(hold.queue_free)


## The point turned in the fire till it is hard, and the stake hidden in the
## litter of the floor (9.327-330).
func _harden_and_hide() -> void:
	if autoplay or _skipping:
		await speak("hardened")
		return
	var fire := _cave_point(cave.hearth)
	var turner := Node3D.new()
	add_child(turner)
	var shaft := _stake_mesh()
	turner.add_child(shaft)
	shaft.rotation.y = -PI * 0.5
	var from := (_cave_point(Vector3(-0.6, 0.0, 2.7)) - fire) * Vector3(1, 0, 1)
	var at := fire + from.normalized() * 1.72
	at.y = _cave_point(Vector3.ZERO).y
	place_player(at, yaw_to(at, fire))
	double.stand()
	double.figure.perform(&"harden", null, turner)
	double.figure.mood = &"grim"
	var turn := create_tween().set_loops(8)
	turn.tween_property(shaft, "rotation:x", 1.1, 0.7).set_trans(Tween.TRANS_SINE)
	turn.tween_property(shaft, "rotation:x", -0.6, 0.6).set_trans(Tween.TRANS_SINE)
	var said := {"done": false}
	_filmed = true
	var side := from.normalized().cross(Vector3.UP)
	# (The fire he stands at lights him.)
	lamp_share = 0.35
	film([pic(fire + side * 2.4 + from.normalized() * 0.5 + Vector3.UP * 0.85, fire + from.normalized() * 1.0 + Vector3.UP * 1.08, fire + side * 2.1 + from.normalized() * 0.3 + Vector3.UP * 0.8, fire + from.normalized() * 0.95 + Vector3.UP * 1.06, 4.0, 47.0, {"lit": double.figure}),
		pic(_cave_point(HIDDEN + Vector3(1.9, 1.1, 2.0)), _cave_point(HIDDEN + Vector3(0.0, 0.5, 0.0)), _cave_point(HIDDEN + Vector3(1.5, 0.95, 1.8)), _cave_point(HIDDEN + Vector3(0.0, 0.4, 0.0)), 4.6, 46.0, {"lit": double.figure})])
	_speak_flag("hardened", said)
	for i in 3:
		Sfx.play_at(&"sizzle", fire, -4.0)
		await wait(1.3)
	turn.kill()
	double.figure.end_deed()
	lamp_share = 1.0
	# On the floor by the wall, and the litter swept over it.
	turner.global_position = _cave_point(HIDDEN + Vector3(0.0, 0.13, 0.0))
	turner.rotation = Vector3(0.0, PI * 0.5, 0.0)
	var litter := MeshInstance3D.new()
	litter.mesh = Tools.mesh(&"heap")
	add_child(litter)
	litter.global_position = _cave_point(HIDDEN)
	litter.scale = Vector3(1.25, 0.25, 0.7)
	var spot := Node3D.new()
	add_child(spot)
	spot.global_position = _cave_point(HIDDEN + Vector3(0.0, 0.12, 0.0))
	at = _cave_point(HIDDEN + Vector3(0.0, 0.0, Handwork.number(&"gather", "near")))
	place_player(at, yaw_to(at, spot.global_position))
	double.stand()
	var armful := MeshInstance3D.new()
	armful.mesh = Tools.mesh(&"leaves")
	add_child(armful)
	for i in 2:
		double.figure.perform(&"gather", spot, armful)
		var heaped := create_tween()
		heaped.tween_property(litter, "scale", Vector3(1.4, 0.55 + 0.3 * i, 0.8 + 0.1 * i), 0.5).set_delay(1.4)
		await wait(Handwork.seconds(&"gather") - (0.5 if i == 0 else 0.0))
	await until(func() -> bool: return said["done"], 0.05)
	_filmed = false
	await hud.fade(1.0, 0.4)
	double.figure.end_deed()
	for gone: Node3D in [turner, armful, spot, litter]:
		gone.queue_free()
	cut()


## Where the stake lies hidden, from the cave's middle (m).
const HIDDEN := Vector3(-6.4, 0.0, -3.4)


## At dawn he drags the stone from the door and sits down in it, both arms
## spread wide, to catch whoever goes out among the sheep (9.415-418).
func _sits_in_the_door() -> void:
	if autoplay or _skipping:
		hud.fade(0.0, 0.05)
		await speak("dawn")
		return
	giant.stance = &"idle"
	giant.global_position = _cave_point(Vector3(-2.7, 0.0, Cave.R - 1.0))
	hud.fade(0.0, 0.8)
	film([
		pic(_cave_point(Vector3(-1.4, 1.7, -0.6)), _cave_point(Vector3(0.0, 4.0, Cave.R)), _cave_point(Vector3(-0.9, 1.8, 0.8)), _cave_point(Vector3(0.6, 3.9, Cave.R)), 4.2, 56.0),
		pic(_cave_point(Vector3(0.7, 2.3, 3.6)), _cave_point(Vector3(0.0, 2.2, Cave.R - 2.0)), _cave_point(Vector3(0.4, 2.2, 4.6)), _cave_point(Vector3(0.0, 2.2, Cave.R - 2.0)), 5.0, 60.0, {"lit": giant})])
	var said := {"done": false}
	_filmed = true
	_speak_flag("dawn", said)
	await _haul_stone(0.0, 5.6, 4.1)
	giant.end_deed()
	giant.global_position = _cave_point(Vector3(0.0, 0.0, Cave.R - 1.8))
	giant.look_at(_cave_point(Vector3.ZERO))
	giant.stance = &"grope"
	var size := giant.scale.x
	var middle := giant.global_position
	var beside := giant.global_basis.x.normalized()
	var ahead := -giant.global_basis.z.normalized()
	var t := 0.0
	while not said["done"] and not _skipping:
		# Wide, and never still: he listens, and feels to either side of him.
		for arm: float in [-1.0, 1.0]:
			var to := middle + beside * arm * size * (0.62 + 0.05 * sin(t * 1.7 + arm)) + ahead * size * (0.3 + 0.1 * sin(t * 1.1 + arm * 2.0)) + Vector3.UP * size * (0.5 + 0.12 * sin(t * 1.4 + arm))
			if arm < 0.0:
				giant.reach_l = to
			else:
				giant.reach_r = to
		await get_tree().process_frame
		t += get_process_delta_time()
	_filmed = false
	await hud.fade(1.0, 0.4)
	giant.reach_l = null
	giant.reach_r = null
	cut()


## Where four of them stand when he comes in, and the corners they fly to,
## from the cave's middle (m).
const STAND_HOME: Array[Vector3] = [Vector3(-1.9, 0.0, 2.9), Vector3(-0.6, 0.0, 4.1), Vector3(3.9, 0.0, 3.4), Vector3(-3.2, 0.0, 3.7)]
const FLY_HOME: Array[Vector3] = [Vector3(-6.2, 0.0, -3.6), Vector3(-2.6, 0.0, -5.6), Vector3(5.6, 0.0, -2.0), Vector3(-7.6, 0.0, -0.6)]
## The wood he flung down, till it is burnt.
var _firewood: Node3D = null


## At dawn he drives the flock out before him and sets the stone behind them
## (9.307-314): the light of the morning goes down to nothing on the floor.
func _goes_out() -> void:
	if _firewood != null:
		_firewood.queue_free()
		_firewood = null
	if autoplay or _skipping:
		await speak("morning")
		return
	set_hour("dawn")
	cave.set_door(false, 0.0)
	giant.stance = &"idle"
	giant.end_deed()
	giant.global_position = _cave_point(Vector3(-0.4, 0.0, 6.2))
	giant.look_at(_cave_point(Vector3(0.2, 0.0, 20.0)))
	giant.settle()
	# The rams and ewes go out before his feet.
	var flock := sheep.slice(6)
	for i in flock.size():
		var one: Sheep = flock[i]
		one.global_position = _cave_point(Vector3(-1.9 + 1.25 * (i % 4), 0.0, 8.4 + 1.5 * int(i / 4.0) + 0.4 * (i % 2)))
		one.rotation.y = yaw_to(one.global_position, _cave_point(Vector3(0.2, 0.0, 30.0)))
		one.mood = Sheep.Mood.STAND
		var go := create_tween()
		go.tween_property(one, "global_position", one.global_position + Vector3(0.0, 0.0, 11.5), 7.2)
	film([
		pic(_cave_point(Vector3(-2.6, 0.7, -1.4)), _cave_point(Vector3(0.0, 3.4, Cave.R)), _cave_point(Vector3(-1.9, 0.7, 0.6)), _cave_point(Vector3(0.0, 3.6, Cave.R)), 7.6, 54.0),
		pic(_cave_point(Vector3(-1.4, 1.7, -3.4)), _cave_point(Vector3(0.0, 2.6, Cave.R)), _cave_point(Vector3(-1.2, 1.7, -2.6)), _cave_point(Vector3(0.0, 2.6, Cave.R)), 6.0, 46.0, {"focus": 5.0})])
	double.figure.mood = &"grim"
	var said := {"done": false}
	_filmed = true
	_speak_flag("morning", said)
	giant.speed = 0.85
	var walk := create_tween()
	walk.tween_property(giant, "global_position", _cave_point(Vector3(0.2, 0.0, Cave.R + 5.2)), 6.4)
	await wait(0.6)
	Sfx.play_at(&"bleat", _cave_point(Vector3(0, 1, 9)), 0.0)
	await wait(5.8)
	giant.speed = 0.0
	giant.look_at(_cave_point(Vector3(0.2, 0.0, 0.0)))
	await wait(0.8)
	# From without, as a man sets the lid on a quiver.
	Sfx.play_at(&"gate", _cave_point(Vector3(3, 2, Cave.R)), 3.0)
	cave.set_door(true, 3.0)
	await wait(2.9)
	_shake(0.5)
	Sfx.play_at(&"block", _cave_point(Vector3(0, 2, Cave.R)), 3.0)
	await until(func() -> bool: return said["done"], 0.05)
	_filmed = false
	await hud.fade(1.0, 0.4)
	set_hour("night")
	cut()
	hud.fade(0.0, 0.6)


## A load of [param n] dry boughs, barked, laid across him (along X), tied by
## nothing: his arms hold it.
func _wood_mesh(n: int) -> ArrayMesh:
	var w := Shipwright.new()
	for i in n:
		_bough_into(w, i, Vector3(0.0, 0.42 * cos(i * 2.4) * sqrt(float(i) / n), 0.42 * sin(i * 2.4) * sqrt(float(i) / n)))
	return w.mesh()


## One dry bough of the load, number [param i], its middle at [param at].
func _bough_into(w: Shipwright, i: int, at: Vector3) -> void:
	var half := 1.35 + 0.4 * Sculpt.noise(i, 3.0)
	var thick := 0.10 + 0.05 * Sculpt.noise(i, 7.0)
	var path := PackedVector3Array()
	for j in 7:
		var x := lerpf(-half, half, j / 6.0)
		path.append(at + Vector3(x, 0.07 * sin(x * 2.3 + i), 0.06 * cos(x * 1.9 + i * 2.0)))
	var tone := Color(0.40, 0.33, 0.26, 0.0).lerp(Color(0.29, 0.23, 0.18, 0.0), Sculpt.noise(i, 11.0))
	w.rod(path, PackedFloat32Array([thick * 0.8, thick, thick * 0.92, thick * 0.6]), 9, tone)
	# The stub of a branch.
	var root := path[2 + i % 3]
	var out_ := Vector3(0.45, cos(i * 2.1), sin(i * 2.1)).normalized()
	w.rod(PackedVector3Array([root, root + out_ * 0.22, root + out_ * 0.4]), PackedFloat32Array([thick * 0.5, thick * 0.42, thick * 0.3]), 7, tone)


## The load burst on the floor round [param at]: every bough flies its own way,
## strikes, and rolls to where it lies.
func _spill_wood(at: Vector3) -> Node3D:
	var heap := Node3D.new()
	add_child(heap)
	heap.global_position = at
	for i in 9:
		var w := Shipwright.new()
		_bough_into(w, i, Vector3.ZERO)
		var one := MeshInstance3D.new()
		one.mesh = w.mesh()
		heap.add_child(one)
		var a := i * 2.4
		var from := Vector3(0.0, 1.5 + 0.5 * cos(a), 0.9 + 0.4 * sin(a))
		var to := Vector3(cos(a) * (0.5 + 0.18 * i), 0.13 + (0.2 if i % 4 == 3 else 0.0), sin(a) * (0.4 + 0.15 * i))
		var turned := Vector3(a, 0.5 * sin(a * 3.0) + (1.1 if i % 3 == 0 else 0.0), 0.0)
		one.position = from
		var tw := create_tween().set_parallel()
		var down := 0.24 + 0.03 * (i % 4)
		tw.tween_property(one, "position:x", to.x, 0.95).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(one, "position:z", to.z, 0.95).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(one, "position:y", to.y, down * 3.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BOUNCE)
		tw.tween_property(one, "rotation", turned, 1.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	return heap


## He springs up and seizes two of them (9.288-291): caught up in his hands
## before the eyes of the rest. What came after, the film leaves in the dark.
func _seizes_two() -> void:
	if men.size() < 2 or autoplay or _skipping:
		if autoplay:
			await _eaten()
			await speak("eats")
		return
	var floor_y := _cave_point(Vector3.ZERO).y
	var two: Array[Soldier] = [men.pop_back(), men.pop_back()]
	giant.stance = &"idle"
	giant.global_position = _cave_point(cave.seat + Vector3(0.0, 0.0, -1.6))
	giant.look_at(_cave_point(Vector3(0.0, 0.0, -2.0)))
	giant.settle()
	var ahead := -giant.global_basis.z.normalized()
	var beside := giant.global_basis.x.normalized()
	var size := giant.scale.x
	var grip := Node3D.new()
	add_child(grip)
	grip.global_basis = giant.global_basis.orthonormalized()
	grip.global_position = giant.global_position + ahead * Handwork.number(&"snatch", "near") * size
	grip.global_position.y = floor_y + 1.05
	for i in 2:
		var man := two[i]
		man.yield_fight(&"beseech" if i == 0 else &"guard")
		battle.soldiers.erase(man)
		man.set_physics_process(false)
		var side := (0.29 if i == 0 else -0.29) * size
		man.global_position = Vector3(grip.global_position.x, floor_y, grip.global_position.z) + beside * side
		man.rotation.y = yaw_to(man.global_position, giant.global_position)
		man.figure.mood = &"afraid"
		man.figure.drop_shield(ahead)
	var mid := grip.global_position
	# From the floor behind the two of them; from beneath, as they go up; and
	# the face of the one who has to look on.
	film([
		pic(mid + ahead * 4.4 - beside * 1.9 - Vector3.UP * 0.35, mid + Vector3.UP * 1.5, mid + ahead * 3.9 - beside * 1.6 - Vector3.UP * 0.45, mid + Vector3.UP * 1.9, 1.75, 56.0, {"lit": giant}),
		pic(mid + ahead * 2.6 + beside * 1.7 - Vector3.UP * 0.6, giant.head_position() - Vector3.UP * 0.8, mid + ahead * 2.5 + beside * 1.5 - Vector3.UP * 0.5, giant.head_position() - Vector3.UP * 0.4, 2.1, 58.0, {"lit": giant}),
		portrait(&"close", double.figure, 6.0, 1.0)])
	giant.give_voice(3.0, &"fierce")
	Sfx.play_at(&"roar", giant.head_position(), 2.0)
	giant.perform(&"snatch", grip, grip)
	double.figure.mood = &"afraid"
	var said := {"done": false}
	_filmed = true
	_speak_flag("eats", said)
	var t := 0.0
	var caught := Handwork.contact(&"snatch")
	var held := false
	while t < 3.8 and not _skipping:
		if t >= caught:
			for i in 2:
				var h := two[i]
				if not held:
					h.figure.stance = &"sprawled"
					h.figure.give_voice(2.6, &"afraid")
				# Held about the waist, kicking, his head toward the thumb.
				var lies := Basis(Vector3.UP, 0.5 * (1.0 if i == 0 else -1.0)) * Basis(Vector3.RIGHT, -PI * 0.5 + 0.35)
				var hand := grip.global_transform.orthonormalized() * Transform3D(lies, Vector3((0.29 if i == 0 else -0.29) * size, 0.0, 0.0))
				h.global_transform = Transform3D(hand.basis, hand.origin - hand.basis * (Vector3(0.0, 0.2, 0.0)))
			held = true
		await get_tree().process_frame
		t += get_process_delta_time()
	# The rest is his face, and what he hears.
	for man in two:
		man.queue_free()
	Sfx.play(&"death", -4.0)
	giant.end_deed()
	giant.stance = &"sit"
	giant.global_position = _cave_point(cave.seat)
	giant.settle()
	grip.queue_free()
	await until(func() -> bool: return said["done"], 0.05)
	_filmed = false
	await hud.fade(1.0, 0.6)
	await wait(0.5)
	hud.fade(0.0, 0.8)


## Two more of the men are gone.
## How near the giant's seat he stands to hand him the bowl (m).
const WINE_REACH := 2.45


## The bowl is held up to him while Odysseus says [param line]; then the great
## hand comes down and takes it out of his, and it is emptied at a draught.
func _he_drinks(line: String) -> void:
	if autoplay or _skipping:
		await speak(line)
		return
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	Viewmodel.carve_bowl(gb)
	var bowl := MeshInstance3D.new()
	bowl.mesh = gb.build_mesh(Mats.all())
	add_child(bowl)
	var g := giant.global_position
	place_player(g + ((player.global_position - g) * Vector3(1, 0, 1)).normalized() * WINE_REACH + Vector3.UP * (player.global_position.y - g.y), yaw_to(player.global_position, g))
	double.stand()
	var a := double.figure.global_position
	var off := ((a - g) * Vector3(1, 0, 1)).normalized()
	var side := off.cross(Vector3.UP)
	double.figure.perform(&"hold_bowl", null, bowl)
	double.figure.look_point = giant.head_position()
	# Over his shoulder, up at the giant; and from the giant's knee, over the
	# wine at the man who looks up and hopes for so much from it.
	var over := pic(a + off * 1.7 + side * 1.3 + Vector3.UP * 0.9, g + Vector3.UP * 2.7, a + off * 1.4 + side * 1.1 + Vector3.UP * 1.0, g + Vector3.UP * 2.8, 3.6, 54.0)
	var at_him := pic(a - off * 1.45 - side * 0.8 + Vector3.UP * 1.72, a + Vector3.UP * 1.58, a - off * 1.25 - side * 0.7 + Vector3.UP * 1.66, a + Vector3.UP * 1.61, 4.0, 34.0, {"lit": double.figure, "focus": 1.65})
	await speak_over(line, [over, at_him] if _line_seconds(line, 8.0) > 4.0 else [at_him])
	film([pic(a + side * 2.9 + off * 0.5 + Vector3.UP * 1.3, g + off * 0.6 + Vector3.UP * 2.3, a + side * 2.7 + off * 0.5 + Vector3.UP * 1.3, g + Vector3.UP * 2.8, 2.0, 58.0),
		portrait(&"close", giant, 3.4, 1.0)])
	_filmed = true
	giant.perform(&"quaff", null, bowl)
	await wait(Handwork.contact(&"quaff"))
	double.figure.end_deed()
	await wait(1.4)
	for n in 3:
		Sfx.play_at(&"gulp", giant.head_position(), 2.0)
		await wait(0.5)
	await wait(1.0)
	_filmed = false
	double.figure.look_point = null
	double.figure.end_deed()
	giant.end_deed()
	bowl.queue_free()
	cut()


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


func _tune(key: String, fallback: float) -> float:
	return float((data.get("tuning", {}) as Dictionary).get(key, fallback))


## Sets [param s] down [param along] metres on the way out and [param aside] of it.
func _set_on_way(s: Sheep, along: float, aside: float) -> void:
	var at := _way.sample_baked(along, true)
	var on := (_way.sample_baked(along + 0.3, true) - at).normalized()
	if on.length() > 0.5:
		s.global_rotation.y = atan2(-on.x, -on.z)
	s.global_position = _cave_point(at + on.cross(Vector3.UP) * aside)


## The whole company [param along] metres on its way: the ram, the hero under
## it at [param lane] (-1 its left, 1 its right), and what goes before.
func _walk_out(along: float, lane: float, delta: float) -> void:
	var was := _ram.rotation.y
	_set_on_way(_ram, along, 0.0)
	for g in _going:
		var s: Sheep = g["sheep"]
		_set_on_way(s, along + float(g["ahead"]), float(g["aside"]))
		var man: Humanoid = g["man"]
		if man != null:
			_hang(man, s)
	if double != null and double.stance == &"cling":
		# Filmed: on his back, his head to the ram's breast.
		player.global_position = _ram.global_position + _ram.global_basis.z.normalized() * HUNG
		player.rotation.y = _ram.rotation.y + PI
		_hold_wool(double.figure, _ram)
	else:
		player.global_position = _ram.global_position + _ram.global_basis.x.normalized() * lane * _tune("ram_lane", 0.26) + Vector3(0.0, 0.05, 0.0)
		player.rotation.y += wrapf(_ram.rotation.y - was, -PI, PI)
	player.velocity = Vector3.ZERO
	_feel(delta)


## Hangs [param man] under [param s].
func _hang(man: Humanoid, s: Sheep) -> void:
	man.global_position = s.global_position + s.global_basis.z.normalized() * HUNG
	man.global_rotation.y = s.global_rotation.y + PI
	_hold_wool(man, s)


## Hands in the fleece on either side.
func _hold_wool(man: Humanoid, s: Sheep) -> void:
	# (He lies on his back: his left is the ram's right.)
	man.reach_l = s.flank(1.0, 0.0, 0.64)
	man.reach_r = s.flank(-1.0, 0.0, 0.64)


## The blind giant's hands on the ram: the left lies on its back, the right
## goes where [member _feeling] says (side, along and up; see [method Sheep.flank]).
func _feel(delta: float) -> void:
	var to := _ram.global_position - giant.global_position
	var straight := _cave_point(GIANT_BY_DOOR + Vector3(3.0, 0.0, 0.0)) - giant.global_position
	var yaw := atan2(-straight.x, -straight.z)
	var turn := clampf(wrapf(atan2(-to.x, -to.z) - yaw, -PI, PI), -0.5, 0.5)
	giant.rotation.y = lerp_angle(giant.rotation.y, yaw + turn, 1.0 - exp(-3.0 * delta))
	giant.reach_l = _ram.flank(0.15, 0.28, 1.02)
	giant.reach_r = _ram.flank(_feeling.x, _feeling.y, _feeling.z)


func _shake(amount: float) -> void:
	player._shake = maxf(player._shake, amount)


## The great ram where the rams stand, two men lashed under those that go
## first, and the hero's figure without cloak and shield.
func _ready_the_rams() -> void:
	_way = Curve3D.new()
	for i in WAY_OUT.size():
		var before: Vector3 = WAY_OUT[maxi(i - 1, 0)]
		var after: Vector3 = WAY_OUT[mini(i + 1, WAY_OUT.size() - 1)]
		_way.add_point(WAY_OUT[i], (before - after) * 0.16, (after - before) * 0.16)
	_ram = sheep[6]
	_ram.scale = Vector3.ONE * _tune("ram_scale", 1.3)
	_set_on_way(_ram, 0.0, 0.0)
	double.dress("odysseus_bare")
	for m in men:
		m.visible = false
	# Three abreast, a man under the middle one (9.429); two such threes.
	for i in 6:
		var s := sheep[7 + i]
		var man: Humanoid = null
		if i % 3 == 1:
			s.scale = Vector3.ONE * 1.25
			man = Humanoid.new()
			add_child(man)
			man.setup("oarsman", Data.characters["outfits"]["oarsman"], i, "")
			man.stance = &"cling"
			man.watching = false
		_going.append({"sheep": s, "ahead": 2.7 + 4.4 * int(i / 3) + 0.2 * (i % 2), "aside": (i % 3 - 1) * 1.0, "man": man})
	_walk_out(0.0, 0.0, 0.1)


## Walks the flock on for [param seconds] of film from [param along] metres.
## Returns how far it has come.
func _walk_filmed(along: float, seconds: float) -> float:
	var t := 0.0
	while t < seconds and not autoplay and not _skipping:
		var dt := get_process_delta_time()
		t += dt
		along += _tune("ram_pace", 0.65) * 0.55 * dt
		_walk_out(along, 0.0, dt)
		await get_tree().process_frame
	return along


## The ride under the ram from [param along] metres until it is out in the
## daylight, with the giant's speech to it when it stands before his knees.
func _past_the_hands(along: float) -> void:
	var knees := _way.get_closest_offset(Vector3(WAY_OUT[2]))
	var lane := 0.0
	var stall := 0.0
	var next := 0
	var side := 0
	var sweep := 0.0
	var spoken := false
	while along < knees + 5.2 and not autoplay:
		var dt := get_process_delta_time()
		lane = clampf(lane + Input.get_axis(&"move_left", &"move_right") * _tune("ram_lane_speed", 2.5) * dt, -1.0, 1.0)
		if stall > 0.0:
			stall -= dt
		else:
			var clear := smoothstep(1.4, 2.2, along - knees)
			along += lerpf(_tune("ram_pace", 0.65), _tune("ram_pace_out", 1.15), clear) * dt
		if not spoken and along >= knees:
			spoken = true
			await _why_last(along)
			dt = get_process_delta_time()
		if side == 0 and next < RAM_GROPES.size() and knees - along <= float(RAM_GROPES[next][0]):
			side = int(RAM_GROPES[next][1])
			sweep = 0.0
			next += 1
		if side != 0:
			# Over the back, and down that flank with the fingers spread.
			sweep += dt / RAM_SWEEP
			var k := smoothstep(0.0, 1.0, sweep)
			_feeling = Vector3(side * lerpf(0.4, 1.12, k), -0.34, lerpf(1.2, 0.5, k * k))
			if sweep >= 1.0:
				if grope_hits(lane, side):
					stall = RAM_STALL
					feat_fail("unfelt")
					_shake(0.7)
					hud.toast(text("grope_hit"), 2.0)
				side = 0
		elif stall <= 0.0:
			_feeling = _feeling.lerp(Vector3(0.1, -0.3, 1.08), 1.0 - exp(-4.0 * dt))
		_walk_out(along, lane, dt)
		await get_tree().process_frame


## A frame of the whole company standing [param along] metres on its way.
func _stand_by_him(along: float) -> void:
	_walk_out(along, 0.0, get_process_delta_time())


## The ram stands before him with [param along] metres behind it, and he
## speaks to it, his hands on its back (9.446).
func _why_last(along: float) -> void:
	scene_begin()
	player.set_action(&"")
	double.stance = &"cling"
	_feeling = Vector3(0.35, -0.42, 1.0)
	_walk_out(along, 0.0, 0.1)
	var at := _way.sample_baked(along)
	var face := giant.head_position()
	# All three in one picture; the blind face; and the man who hears it.
	var middle := _ram.global_position.lerp(giant.global_position, 0.25)
	middle.y = lerpf(_ram.global_position.y, face.y, 0.54)
	var out := _cave_point(at + Vector3(4.5, 0.9, 1.0))
	double.stand()
	double.figure.settle()
	var his := double.figure.head_position()
	var near := his + Vector3(0.78, 0.04, 0.1)
	get_tree().process_frame.connect(_stand_by_him.bind(along))
	# As he speaks his hand goes over its back and down that side, to where
	# the hero's face is.
	var feeling := create_tween()
	feeling.tween_interval(9.5)
	feeling.tween_property(self, "_feeling", Vector3(1.08, -0.42, 0.62), 3.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await speak_over("ram_line", [
		pic(out, middle, _cave_point(at + Vector3(4.0, 0.75, 0.7)), middle, 5.0, 52.0, {"lit": giant}),
		portrait(&"close", giant, 5.5, 1.0),
		pic(near, his, near + (his - near) * 0.12, his, 4.0, 34.0, {"lit": double.figure})])
	feeling.kill()
	get_tree().process_frame.disconnect(_stand_by_him)
	scene_end()
	double.stance = &"idle"
	player.set_action(&"cling")
	player.stoop = true
	player.move_enabled = false
	player.rotation.y = _ram.rotation.y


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
	# From the bay, over the black ship drawn up and the men on the sand, up the
	# way that climbs to the cave. Then him, telling them off.
	scene_begin()
	var pictures: Array = [pic(Vector3(BEACH.x - 19.0, 9.0, BEACH.y + 50.0), Vector3(BEACH.x + 6.0, 5.0, BEACH.y),
		Vector3(BEACH.x - 13.0, 13.0, BEACH.y + 46.0), Vector3(CAVE.x - 9.0, CAVE_FLOOR - 3.0, CAVE.y + 24.0), 7.0, 46.0, {"fov_to": 36.0})]
	if hero_figure() != null:
		pictures.append(portrait(&"medium", hero_figure(), 5.0, 1.0))
	await speak_over("arrive", pictures)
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
	Sfx.music(&"night")
	_flock_inside()
	giant.visible = true
	player.move_enabled = false
	place_player(_cave_point(Vector3(-2.5, 0.3, 1.5)), yaw_to(_cave_point(Vector3(-2.5, 0, 1.5)), _cave_point(cave.seat)))
	mark("home")
	scene_begin()
	await _comes_home()
	set_hour("night")
	cave.set_door(true, 0.0)
	giant.global_position = _cave_point(cave.seat)
	giant.look_at(_cave_point(Vector3.ZERO))
	player.look_toward(giant.head_position())
	hud.fade(0.0, 0.3 if not autoplay else 0.05)
	mark("polyphemus")
	scene_begin()
	# From the floor of the cave, low beside the fire: the giant over it, as
	# tall as a wooded peak.
	roll(_cave_point(Vector3(3.4, 0.35, 0.8)), giant.head_position(), _cave_point(Vector3(2.4, 0.55, 3.2)),
		giant.head_position() + Vector3(0, -0.6, 0), 14.0, 52.0)
	await speak("poly_1")
	cut()
	await speak("odysseus_1")
	await speak("poly_2")
	await _seizes_two()
	scene_end()
	scene_begin()
	await speak("plan")
	scene_end()
	await _eaten()
	mark("morning")
	scene_begin()
	await _goes_out()
	scene_end()
	giant.visible = false
	for s in sheep.slice(6):
		s.visible = false
	player.move_enabled = true
	player.look_toward(cave.club.global_position)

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
	player.set_action(&"")
	mark("hardened")
	scene_begin()
	await _harden_and_hide()
	scene_end()

	# Evening: the wine.
	await hud.fade(1.0, 1.0 if not autoplay else 0.05)
	for s in sheep:
		s.visible = true
	giant.visible = true
	giant.global_position = _cave_point(cave.seat + Vector3(0, 0, -2.0))
	giant.stance = &"sit"
	place_player(_cave_point(Vector3(-2.5, 0.3, 1.5)), yaw_to(_cave_point(Vector3(-2.5, 0, 1.5)), giant.global_position))
	double.stand()
	hud.fade(0.0, 1.0 if not autoplay else 0.05)
	scene_begin()
	var by_him := _cave_point(cave.seat + Vector3(0, 0, -2.0))
	await speak_over("evening", [
		pic(_cave_point(Vector3(-0.5, 1.6, -0.6)), by_him + Vector3(0.0, 2.3, 0.0), _cave_point(Vector3(-0.2, 1.7, 0.6)), by_him + Vector3(0.0, 2.6, 0.0), 6.2, 52.0),
		portrait(&"close", double.figure, 3.2, -1.0)])
	scene_end()
	await _eaten()
	var at_giant := giant.global_position + (_cave_point(Vector3.ZERO) - giant.global_position).normalized() * WINE_REACH
	for i in 3:
		# The marker shows where to stand and hold up the bowl, before his knees.
		objective("wine", at_giant)
		var bowl := add_interactable(at_giant + Vector3(0, 0.3, 0), "Give him the wine", 0.0, 5.0, 2.0, &"give_bowl", giant.mouth_anchor())
		await used(bowl)
		bowl.queue_free()
		hud.set_objective("")
		mark("bowl")
		scene_begin()
		await _he_drinks(["wine_1", "wine_2", "name"][i])
		await speak(["poly_wine", "poly_wine", "poly_gift"][i])
		scene_end()
	# On his back, his thick neck bent aside.
	giant.stance = &"sprawled"
	giant.sleeping = true
	giant.global_position = _cave_point(cave.bed)
	giant.look_at(_cave_point(cave.bed + Vector3(0.0, 0.0, -4.0)))
	giant.settle()
	scene_begin()
	var his_eye := giant.handhold(&"eye").global_position
	await speak_over("sleep", [
		pic(his_eye + Vector3(3.4, 1.5, -5.4), his_eye + Vector3(0.2, -0.1, -1.0), his_eye + Vector3(2.9, 1.0, -3.6), his_eye, 6.0, 46.0),
		pic(his_eye + Vector3(1.7, 0.5, 0.5), his_eye + Vector3(-0.1, -0.1, 0.0), his_eye + Vector3(1.45, 0.4, 0.3), his_eye + Vector3(-0.1, -0.1, 0.0), 4.0, 38.0)])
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
	player.set_action(&"")
	mark("drill")
	await _bore_out_his_eye()
	mark("nobody")
	await _nobody_is_killing_me()
	await hud.fade(1.0, 1.2 if not autoplay else 0.05)
	set_hour("day")
	giant.watching = false
	# With the dawn they are on their feet, and want out to the grass.
	for s in sheep:
		s.mood = Sheep.Mood.STAND
	mark("dawn")
	await _sits_in_the_door()
	cave.set_door(false, 0.0)
	giant.stance = &"grope"
	giant.global_position = _cave_point(GIANT_BY_DOOR)
	giant.look_at(_cave_point(GIANT_BY_DOOR + Vector3(3.0, 0.0, 0.0)))
	_ready_the_rams()
	hud.fade(0.0, 0.8 if not autoplay else 0.05)
	scene_end()

	# Out under the rams.
	objective("ram", _ram)
	var cling := add_interactable(_ram.global_position + Vector3(0, 0.7, 0), "Cling under the ram", 1.5, 3.5, 0.0)
	cling.action = &"cling"
	await used(cling)
	cling.queue_free()
	mark("under_ram")
	player.move_enabled = false
	# As others would have seen it, had anybody there had eyes: the sheep go
	# out three abreast with a man under each middle one, and he comes last.
	scene_begin()
	double.stance = &"cling"
	double.empty_handed = true
	_walk_out(0.0, 0.0, 0.1)
	var on := func(metres: float, aside: float, up: float) -> Vector3:
		return _cave_point(_way.sample_baked(metres) + Vector3(aside, up, 0.0))
	film([pic(on.call(5.3, 0.25, 0.5), on.call(3.0, 0.0, 0.62), on.call(5.7, 0.2, 0.45), on.call(3.8, 0.0, 0.62), 3.4, 40.0, {"lit": _going[1]["man"]}),
		pic(on.call(2.75, 1.55, 0.5), on.call(0.4, 0.1, 0.6), on.call(3.1, 1.5, 0.42), on.call(1.9, 0.1, 0.58), 4.0, 42.0, {"lit": double.figure})])
	var along := await _walk_filmed(0.0, 7.4)
	scene_end()
	double.stance = &"idle"
	# Then through his own: under the ram's belly, fists in the fleece, past
	# the blind giant's hands. He slides his lane with the stick, and a hand
	# that comes down on one side catches him only if he is still there.
	player.set_action(&"cling")
	player.stoop = true
	_walk_out(along, 0.0, 0.1)
	player.rotation.y = _ram.rotation.y
	player.look_toward(player.eye_position() - _ram.global_basis.z * 2.0 + Vector3(0.0, 0.2, 0.0))
	# The daylight is where he is going.
	objective("ram", _cave_point(Vector3(WAY_OUT[-1]) + Vector3(0.0, 0.5, 0.0)))
	hud.toast(text("hint_grope"), 6.0)
	await _past_the_hands(along)
	player.move_enabled = true
	await hud.fade(1.0, 1.0 if not autoplay else 0.05)
	player.set_action(&"")
	player.stoop = false
	double.empty_handed = false
	double.dress("odysseus")
	for g in _going:
		if g["man"] != null:
			(g["man"] as Humanoid).queue_free()
	_going.clear()
	Sfx.play(&"step", -4.0)
	var yard := _cave_point(Vector3(0, 0.3, Cave.R + 8.0))
	place_player(yard, yaw_to(yard, Vector3(BEACH.x, 0, BEACH.y)))
	_ram.global_position = yard + Vector3(1.5, -0.3, 0.5)
	for i in men.size():
		men[i].visible = true
		men[i].global_position = yard + Vector3(-2.0 + (i % 3) * 1.5, 0.0, 2.0 + int(i / 3) * 1.5)
	hud.fade(0.0, 0.8 if not autoplay else 0.05)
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
	giant.reach_l = null
	giant.reach_r = null
	giant.reach_weight = 0.0
	giant.global_position = Vector3(HILLTOP.x, ground_y(HILLTOP.x, HILLTOP.y), HILLTOP.y)
	hud.fade(0.0, 0.6 if not autoplay else 0.05)
	var out := Vector3(60.0, 0.0, 330.0)
	objective("row", out)
	hud.toast(text("hint_dodge"), 8.0)
	mark("escape")
	await sail_to(out, 30.0)
	mark("taunt")
	# He cannot leave it at that: he turns at the tiller and shouts to the giant,
	# who hears him, and turns the blind face to where the voice is.
	scene_begin()
	var g := giant.global_position
	var to_ship := (ship.global_position - g).slide(Vector3.UP).normalized()
	giant.look_at(Vector3(GOAT_ISLAND.x, g.y, GOAT_ISLAND.y))
	helm_view.calls_to = g + Vector3(0, 5.0, 0)
	await wait(0.2)
	await speak_over("taunt", [
		portrait(&"medium", helm_view.figure, 3.4),
		pic(_headland(9.0, 5.2, 1.7), g + Vector3(0, 3.6, 0), _headland(7.6, 4.0, 1.5), g + Vector3(0, 4.4, 0), 2.4, 46.0),
		portrait(&"close", helm_view.figure, 4.0)])
	helm_view.calls_to = null
	giant.look_at(g + to_ship)
	giant.mood = &"angry"
	await _throw_rock(1.0, true)
	await speak("missed")
	await speak("crew_1")
	var home := Vector3(GOAT_ISLAND.x + 60.0, 0.0, GOAT_ISLAND.y - 110.0)
	objective("open", home)
	await wait(3.0)
	await _throw_rock(1.0)
	scene_begin()
	helm_view.calls_to = giant.global_position + Vector3(0, 5.0, 0)
	await wait(0.2)
	await speak_over("boast", [portrait(&"close", helm_view.figure, 5.0), portrait(&"medium", helm_view.figure, 5.0)])
	helm_view.calls_to = null
	mark("curse")
	# The curse that costs him ten years: the giant against the sky with his
	# hands up to his father, then the blind face that asks for it.
	scene_begin()
	g = giant.global_position
	to_ship = (ship.global_position - g).slide(Vector3.UP).normalized()
	giant.look_at(g + to_ship)
	giant.end_deed()
	giant.stance = &"pray"
	giant.settle()
	var face := giant.head_position()
	var beside := to_ship.cross(Vector3.UP)
	await speak_over("prayer", [
		pic(_headland(8.4, 3.4, 1.0), g + Vector3(0, 4.0, 0), _headland(7.4, 2.0, 0.9), g + Vector3(0, 4.5, 0), 6.0, 48.0),
		pic(face + to_ship * 3.6 - beside * 1.7 + Vector3(0, -0.9, 0), face, face + to_ship * 2.6 - beside * 1.1 + Vector3(0, -0.6, 0), face + Vector3(0, 0.05, 0), 9.0, 38.0)])
	giant.stance = &"idle"
	await _throw_rock(1.6, true)
	await sail_to(home, 40.0)
	Sfx.music(&"lament")
	await hud.fade(1.0, 2.5)
	complete(text("end_title"), text("end_text"))


## A place on the giant's headland: [param out] metres before him toward the
## ship, [param aside] to the side, [param up] over the ground there.
func _headland(out: float, aside: float, up: float) -> Vector3:
	var g := giant.global_position
	var to_ship := (ship.global_position - g).slide(Vector3.UP).normalized()
	var at := g + to_ship * out + to_ship.cross(Vector3.UP) * aside
	return Vector3(at.x, ground_y(at.x, at.z) + up, at.z)


## How wide the crag is that the giant gets his arms about (m), and how much of
## its flight he is still seen for, when he is shown throwing it (s).
const CRAG := 2.05
const WATCHED := 0.8


## The giant tears up a crag and hurls it at the ship (9.481-486, 9.537-542): a
## shadow shows where it will fall. [param size] scales it as it falls, and its
## wave; with [param shown] it is seen from the headland, and the helm is given
## back while it is in the air.
func _throw_rock(size: float, shown: bool = false) -> void:
	if ended:
		await _never
	giant.look_at(Vector3(ship.global_position.x, giant.global_position.y, ship.global_position.z))
	giant.stance = &"idle"
	var g := giant.global_position
	var to_ship := (ship.global_position - g).slide(Vector3.UP).normalized()
	var beside := to_ship.cross(Vector3.UP)
	var rock := _crag(g)
	var at := g + to_ship * Handwork.number(&"hurl_crag", "near") * giant.scale.x
	at.y = ground_y(at.x, at.z) + CRAG * 0.3
	var in_hand := rock.scale
	rock.global_transform = Transform3D(Basis(Vector3.UP, giant.rotation.y).scaled_local(in_hand), at)
	giant.perform(&"hurl_crag", rock, rock)
	Sfx.play_at(&"roar", g + Vector3(0, 5, 0), 4.0)
	var heaves := Handwork.contact(&"hurl_crag")
	if shown:
		scene_begin()
		roll(_headland(7.4, 4.0, 1.4), g + to_ship * 1.4 + Vector3(0, 2.2, 0), _headland(6.6, 2.8, 1.2), g + to_ship + Vector3(0, 5.2, 0), heaves - 0.35, 54.0)
		await wait(heaves - 0.35)
		# From behind him, out over the water, with the crag.
		var far := g + to_ship * 60.0
		roll(g - to_ship * 8.0 - beside * 2.6 + Vector3(0, 6.4, 0), far + Vector3(0, -2.0, 0),
			g - to_ship * 7.4 - beside * 2.4 + Vector3(0, 6.2, 0), far + Vector3(0, -6.0, 0), 0.35 + WATCHED, 50.0)
		await wait(0.35)
	else:
		await wait(heaves)
	if ended:
		await _never
	var flight := 2.8 + (WATCHED if shown else 0.0)
	# Where the ship will be, give or take.
	var lead := ship.global_position + ship.forward() * ship.speed * flight
	var target := Vector3(lead.x + randf_range(-4.0, 4.0), 0.0, lead.z + randf_range(-4.0, 4.0))
	var ring := _ring_mesh(6.0 * size)
	add_child(ring)
	ring.global_position = target + Vector3(0, 0.3, 0)
	var from := rock.global_position
	var t := 0.0
	var seen := shown
	while t < flight:
		await get_tree().physics_frame
		if ended:
			await _never
		var step := get_physics_process_delta_time()
		t += step * (20.0 if autoplay else 1.0)
		if seen and t > WATCHED:
			seen = false
			cut()
			scene_end()
		var k := minf(t / flight, 1.0)
		rock.global_position = from.lerp(target, k) + Vector3(0, sin(k * PI) * 60.0, 0)
		# (He tore it from the headland; by the time it is over them it fills the sky.)
		rock.rotate_x(1.8 * step)
		rock.rotate_y(3.0 * step)
		rock.scale = in_hand * lerpf(1.0, 2.0 * size, k)
		ring.scale = Vector3.ONE * (0.4 + 0.6 * k)
	rock.queue_free()
	ring.queue_free()
	Sfx.play_at(&"splash", target, 6.0)
	Impact.plume(self, target, size)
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


## A piece of the headland, as wide as his arms go round.
func _crag(near: Vector3) -> MeshInstance3D:
	var rock := MeshInstance3D.new()
	# (Closed all round: it is seen from beneath as he holds it over his head.)
	rock.mesh = Boulder.mesh(int(absf(near.x + near.z)) % 5)
	rock.material_override = Mats.get_mat(&"loose_rock")
	# (Whatever its shape was: a block, not a slab.)
	rock.scale = Vector3(1.0, 0.8, 0.8) * CRAG / rock.mesh.get_aabb().size.maxf(0.1)
	add_child(rock)
	return rock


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


## The stake cut from his club, its point at -X.
func _stake_mesh() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Tools.mesh(&"stake")
	return mi
