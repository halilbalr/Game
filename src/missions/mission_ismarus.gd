extends SeaMission
## Ismarus, the city of the Cicones. After the sack, Odysseus's men will not
## leave the shore; they drink and feast by the ships through the night. At
## dawn the Cicones of the inland come down on them. Odysseus rouses his men,
## holds the line before the ships through the morning, and as the sun goes
## down falls back to the ship and puts to sea.
## Source: Odyssey 9.39-66.

const LAND := Vector2(0.0, -60.0)
## The strand where the fleet is drawn up, and the camp above it.
const STRAND_Z := 104.0
const CAMP := Vector2(0.0, 86.0)
## Where the line is held, before the ships.
const LINE := Vector2(0.0, 54.0)
## The fires the men drank by.
const FIRES: Array[Vector2] = [CAMP + Vector2(-7.0, 2.0), CAMP + Vector2(6.0, -1.0), CAMP + Vector2(0.0, 7.0)]
## The hills inland, whence the Cicones come.
const HILLS := Vector2(0.0, -22.0)
## Ways down on either side of the line, for the Cicones who come round it.
const FLANK_W := Vector2(-44.0, 22.0)
const FLANK_E := Vector2(44.0, 26.0)
## The sacked town on its hill, still smoking.
const TOWN := Vector2(-185.0, -20.0)
## Odysseus's own ship, afloat off the strand.
const SHIP_AT := Vector3(32.0, 0.0, 150.0)
const BOARD := Vector2(30.0, 110.0)
const OUT := Vector3(60.0, 0.0, 380.0)
## Men to rouse, and where each stands in the line.
const SLEEPERS := 6
## The men awake by the ships at the start: with the sleepers, the whole crew.
const CREW := 4
## How long the men last: they must hold through a morning, and most of
## them still be standing to fall back at evening.
const MAN_HEALTH := 170.0

var _sleepers: Array[Soldier] = []
## What lies on the ground beside each of them: his spear or sword and shield.
var _by_them: Dictionary = {}
var _men: Array[Soldier] = []
## The objective the count of men is shown under, kept up to date while it stands.
var _men_text := ""
var _men_marker: Variant = null
var _men_t := 0.0
var _roused: int = 0


func _init() -> void:
	super()
	id = "ismarus"
	preset = "dawn"
	music = [&"sea", &"battle", &"odyssey", &"lament"]
	ambience = [&"sea", &"battle"]
	outfits = ["odysseus", "achaean", "oarsman", "cicone"]


## Ground under (x, z) plus [param lift].
func _g(x: float, z: float, lift: float = 0.1) -> Vector3:
	return Vector3(x, ground_y(x, z) + lift, z)


## The coast of Thrace: a strand drawn up with the fleet, a camp above it,
## the ground rising to hills inland, and the sacked town on its own hill.
static func land() -> Island:
	# A low coastal plain, rising gently from the strand to the hills inland.
	var isle := Island.new(LAND, Vector2(330.0, 200.0), 12.0, 23)
	isle.ridges = 0.2
	isle.coves = 0.45
	isle.walked = true
	# The town's hill, and the mountains behind the plain.
	isle.hills.append([TOWN, 70.0, 22.0])
	isle.hills.append([Vector2(30.0, -150.0), 130.0, 34.0])
	# The strand, in a row of levelled places along the shore.
	for x: float in [-100.0, -70.0, -40.0, -10.0, 20.0, 50.0, 80.0, 110.0]:
		isle.flats.append([Vector2(x, STRAND_Z), 19.0, 0.8])
	# The camp, the rise where the line is held, and the hilltop the host
	# gathers on: each levelled at about the plain's own height.
	isle.flats.append([CAMP, 18.0, 3.2])
	isle.flats.append([LINE, 16.0, 5.4])
	isle.flats.append([HILLS, 20.0, 10.2])
	return isle


func build_islands() -> void:
	var isle := land()
	# The way the men have trodden from the ships through the camp and inland.
	isle.track.assign([Vector2(6.0, 118.0), Vector2(3.0, 104.0), Vector2(-2.0, 92.0), Vector2(1.0, 78.0), Vector2(-1.5, 64.0), Vector2(1.0, 46.0),
		Vector2(-3.0, 24.0), Vector2(2.0, 4.0), Vector2(0.0, -18.0)])
	for at: Vector2 in FIRES:
		isle.bare.append([at, 1.3])
	sea_world.add_island(isle)
	isle.turf(sea_world, 1.7)
	_dress_shore()
	sea_world.bake_navigation(AABB(Vector3(-120.0, -4.0, -50.0), Vector3(240.0, 40.0, 185.0)))


## The fleet drawn up stern to land, the camp's fires and wine jars, and
## smoke over the town.
func _dress_shore() -> void:
	var black: Array[Transform3D] = []
	var red: Array[Transform3D] = []
	for i in 6:
		var x := -95.0 + i * 34.0
		if absf(x - SHIP_AT.x) < 14.0:
			continue
		var z := STRAND_Z + 9.0 + (i % 2) * 3.0
		# Bows to the sea, a little canted on the sand.
		var basis := Basis(Vector3.UP, PI + (i - 2.5) * 0.04) * Basis(Vector3(0, 0, 1), 0.08 * (1.0 if i % 2 == 0 else -1.0))
		var xf := Transform3D(basis, Vector3(x, ground_y(x, z) - 0.3, z))
		if i % 3 == 1:
			red.append(xf)
		else:
			black.append(xf)
	Props._multimesh(sea_world, Props.ship_mesh(false), black, "Fleet")
	Props._multimesh(sea_world, Props.ship_mesh(true), red, "FleetRedBowed")
	# Wine jars from the sack, standing and fallen about the fires.
	var jars: Array[Transform3D] = []
	var lying: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 939
	for i in 14:
		var a := rng.randf() * TAU
		var r := rng.randf_range(4.0, 14.0)
		var x := CAMP.x + cos(a) * r
		var z := CAMP.y + sin(a) * r * 0.6
		if rng.randf() < 0.45:
			lying.append(Pottery.fallen("amphora", _g(x, z, 0.0), rng.randf() * TAU))
		else:
			jars.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), _g(x, z, 0.0)))
	Pottery.stand(sea_world, lying, ["amphora"], "JarsLying")
	Pottery.stand(sea_world, jars, ["amphora", "hydria", "stirrup"], "Jars")
	# The houses of the town on its hill.
	var huts: Array[Transform3D] = []
	for i in 7:
		var a := i * 0.9
		var p := TOWN + Vector2(cos(a), sin(a)) * (8.0 + (i % 3) * 7.0)
		huts.append(Transform3D(Basis(Vector3.UP, a), _g(p.x, p.y, -0.2)))
	Props._multimesh(sea_world, Props.hut_mesh(), huts, "Town")


func prepare() -> void:
	ship.place(SHIP_AT, PI)
	ship.moored = true
	ship.set_sail(false)
	var start := _g(CAMP.x + 3.0, CAMP.y + 9.0, 0.3)
	go_ashore(start, yaw_to(start, _g(LINE.x, LINE.y)))
	player.combat_enabled = true
	# The fires the men drank by all night, burned low.
	for at: Vector2 in FIRES:
		var fire := Fire.new(0.35, true, false)
		add_child(fire)
		fire.global_position = _g(at.x, at.y, 0.05)
	var town := Fire.new(1.4, true, false)
	add_child(town)
	town.global_position = _g(TOWN.x, TOWN.y, 0.0)
	# The sheep and cattle they slaughtered on the shore, and the flock still penned.
	for i in 5:
		var p := _g(CAMP.x + 16.0 + i * 1.6, CAMP.y - 6.0 + (i % 2) * 1.4, -0.05)
		var ewe := Sheep.place(self, p, i * 1.3, Sheep.Kind.RAM if i == 2 else Sheep.Kind.EWE)
		ewe.grazes = i % 2 == 0
		if i == 3:
			ewe.mood = Sheep.Mood.REST
	# Six drunk asleep round the fires, the rest of the crew awake by the ships.
	for i in SLEEPERS:
		var a := TAU * i / SLEEPERS + 0.4
		var at := CAMP + Vector2(cos(a) * 6.5, sin(a) * 4.5)
		var s := spawn("achaean_swordsman" if i % 2 == 0 else "achaean_spearman", _g(at.x, at.y, 0.05), a + PI,
			{"asleep": true, "aware": false, "stance": &"lie", "hold": true, "invulnerable": true, "variant": i * 3 + 1})
		_sleepers.append(s)
		var beside := s.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.75, 0.0, 0.2))
		beside.origin = _g(beside.origin.x, beside.origin.z, 0.0)
		_by_them[s] = s.figure.lay_by_arms(self, beside, true)
	for i in CREW:
		var p := _g(LINE.x - 9.0 + i * 6.0, LINE.y + 14.0, 0.1)
		_men.append(spawn("achaean_spearman" if i % 2 == 0 else "achaean_swordsman", p, PI,
			{"hold": true, "damage_scale": 0.8, "engage_range": 12.0, "stance": &"guard", "health": MAN_HEALTH}))


## A place in the line for the [param i]th man of [param n].
func _line_spot(i: int, n: int) -> Vector3:
	var x := LINE.x + (i - (n - 1) * 0.5) * 2.6
	return _g(x, LINE.y + 1.5 + (i % 2) * 1.2, 0.1)


## Shaken by the shoulder he rolls with the hand, and comes to.
func _shaken(s: Soldier) -> void:
	for at: float in [0.65, 1.05]:
		get_tree().create_timer(HANDS_UP + at).timeout.connect(func() -> void:
			if is_instance_valid(s) and s.asleep:
				s.figure.flinch(0.3, 0.6))


## Wakes a sleeper: he gets up, takes his weapon and goes to the line.
func _rouse(s: Soldier) -> void:
	s.asleep = false
	if _by_them.has(s):
		s.figure.take_up_arms(_by_them[s])
		_by_them.erase(s)
	s.aware = true
	s.figure.sleeping = false
	s.idle_stance = &"guard"
	s.figure.stance = &"guard"
	s.figure.watching = true
	s.invulnerable = false
	s.max_health = MAN_HEALTH
	s.health = MAN_HEALTH
	s.damage_scale = 0.8
	s.engage_range = 12.0
	_men.append(s)
	s.set_goal(_line_spot(_men.size() - 1, _men.size() + SLEEPERS), 1.5)
	_roused += 1


## Sends the living men to their places in the line, their wounds bound.
func _form_line() -> void:
	var living: Array[Soldier] = []
	for m in _men:
		if is_instance_valid(m) and m.is_alive():
			living.append(m)
			m.health = maxf(m.health, m.max_health * 0.7)
	for i in living.size():
		living[i].hold = false
		living[i].set_goal(_line_spot(i, living.size()), 1.5)


## The men of the crew still on their feet.
func _standing() -> int:
	var n := 0
	for m in _men:
		if is_instance_valid(m) and m.is_alive():
			n += 1
	return n


## Shows an objective with the men still standing under it, and keeps that count
## up to date while the objective stands.
func _men_objective(key: String, marker: Variant = null) -> void:
	var objectives: Dictionary = data.get("objectives", {})
	_men_text = str(objectives.get(key, key))
	_men_marker = marker
	_men_t = 0.0
	hud.set_objective(_men_text, marker, _men_sub())


func _men_sub() -> String:
	return text("men_standing") % [_standing(), CREW + SLEEPERS]


func _process(delta: float) -> void:
	# Only while our objective is the one on screen: the script moves on by itself.
	if ended or _men_text == "" or hud.objective_text() != _men_text:
		return
	_men_t -= delta
	if _men_t <= 0.0:
		_men_t = 0.5
		hud.set_objective(_men_text, _men_marker, _men_sub())


## A body of Cicones coming down from the hills toward the line.
func _wave(roles: Array, count: int, from: Vector2, captain: bool = false) -> Array[Soldier]:
	var at := _g(from.x, from.y, 0.1)
	var wave := spawn_group(roles, count, at, 6.0, yaw_to(at, _g(LINE.x, LINE.y)))
	if captain:
		var c := spawn("cicone_captain", at + Vector3(0, 0, 3.0), yaw_to(at, _g(LINE.x, LINE.y)))
		if c != null:
			wave.append(c)
			hud.set_boss(c)
	for s in wave:
		s.set_goal(_g(LINE.x + randf_range(-10.0, 10.0), LINE.y + randf_range(-4.0, 6.0)), 4.0)
	Sfx.play(&"horn", -4.0)
	return wave


## Time passes behind a fade: the light of a new hour.
func _hour(next_preset: String) -> void:
	await hud.fade(1.0, 1.2 if not autoplay else 0.05)
	sea_world.set_preset(next_preset)
	await wait(0.4)
	hud.fade(0.0, 1.2 if not autoplay else 0.05)


func run() -> void:
	hud.set_fade(1.0)
	Sfx.music(&"sea")
	Sfx.ambience(&"sea")
	scene_begin()
	await wait(0.5)
	hud.fade(0.0, 2.0 if not autoplay else 0.1)
	await card(9.0, true)
	await speak("dawn")
	scene_end()
	mark("camp")

	# Horns on the hills: a host gathering on the ridge.
	var host := _wave(["cicone_spearman", "cicone_swordsman", "cicone_spearman"], 7, HILLS + Vector2(0.0, -8.0))
	for s in host:
		s.hold = true
		s.clear_goal()
	scene_begin()
	var eye := player.camera.global_position
	var ridge := _g(HILLS.x, HILLS.y, 1.6)
	roll(eye + Vector3(4.0, 1.5, 6.0), ridge, eye + Vector3(2.0, 2.0, -6.0), ridge, 8.0, 34.0)
	await speak("watch")
	cut()
	await speak("rouse_cry")
	scene_end()

	# Rouse the drunken men.
	var prompts := {}
	for s in _sleepers:
		var it := add_interactable(s.global_position + Vector3(0, 0.3, 0), "Rouse him", 0.0, 2.6, 0.0, &"rouse",
			s.figure.handhold(&"shoulder"))
		prompts[s] = it
		it.begun.connect(func(_by: Node3D) -> void: _shaken(s))
		it.used.connect(func(_by: Node3D) -> void:
			_rouse(s)
			it.queue_free())
	var nearest := func() -> Soldier:
		var best: Soldier = null
		for s in _sleepers:
			if s.asleep and (best == null or s.global_position.distance_to(player.global_position) < best.global_position.distance_to(player.global_position)):
				best = s
		return best
	mark("rouse")
	while _roused < SLEEPERS:
		var next: Soldier = nearest.call()
		hud.set_objective(str((data.get("objectives", {}) as Dictionary).get("rouse", "")), next,
			"%d of %d on their feet" % [_roused, SLEEPERS])
		if autoplay:
			_rouse(next)
			(prompts[next] as Node).queue_free()
			await wait(0.05)
			continue
		var was := _roused
		await until(func() -> bool: return _roused > was)
	hud.set_objective("")

	# The line before the ships.
	_form_line()
	_men_objective("line", _g(LINE.x, LINE.y))
	await reach(_g(LINE.x, LINE.y), 7.0)
	mark("line")
	Sfx.music(&"battle")
	Sfx.ambience(&"battle")
	await speak("line_cry")
	for s in host:
		s.hold = false
		s.set_goal(_g(LINE.x + randf_range(-10.0, 10.0), LINE.y + randf_range(-4.0, 6.0)), 4.0)
	_men_objective("hold")
	hud.toast(text("hint_line"), 8.0)
	await all_dead(host)

	# The morning wears on, and the line holds.
	player.heal(40.0)
	scene_begin()
	await speak("morning")
	scene_end()
	await _hour("day")
	_form_line()
	mark("morning")
	var wave := _wave(["cicone_swordsman", "cicone_spearman"], 6, FLANK_W)
	wave.append_array(_wave(["cicone_spearman", "cicone_swordsman"], 5, FLANK_E, true))
	_men_objective("hold2")
	await speak("more")
	await all_dead(wave)
	hud.set_boss(null)

	# Evening: they get the better of us.
	player.heal(40.0)
	await _hour("evening")
	_form_line()
	mark("evening")
	scene_begin()
	await speak("evening")
	scene_end()
	var last := _wave(["cicone_spearman", "cicone_swordsman", "cicone_spearman"], 9, HILLS, true)
	last.append_array(_wave(["cicone_swordsman", "cicone_spearman"], 6, FLANK_E))
	last.append_array(_wave(["cicone_spearman", "cicone_swordsman"], 4, FLANK_W))
	await speak("fall_back")
	for m in _men:
		if is_instance_valid(m) and m.is_alive():
			m.set_goal(_g(BOARD.x + randf_range(-8.0, 8.0), BOARD.y + randf_range(-3.0, 3.0)), 2.0)
	var board_at := _g(BOARD.x, BOARD.y, 0.1)
	_men_objective("ship", board_at)
	await reach(board_at, 6.0)
	hud.set_boss(null)

	# Away: the men who reached her at the oars.
	await hud.fade(1.0, 0.7 if not autoplay else 0.05)
	var home := _standing()
	if home < CREW + SLEEPERS:
		feat_fail("all_home")
	for m in _men:
		if is_instance_valid(m):
			battle.soldiers.erase(m)
			m.queue_free()
	_men.clear()
	for s in last:
		if is_instance_valid(s) and s.is_alive():
			# Down to the water's edge, and no further.
			s.hold = true
			s.engage_range = 0.0
			s.clear_goal()
			s.global_position = _g(BOARD.x + randf_range(-26.0, 26.0), BOARD.y + randf_range(-6.0, 0.0), 0.1)
			s.look_at(Vector3(SHIP_AT.x, s.global_position.y, SHIP_AT.z))
	ship.moored = false
	ship.place(SHIP_AT + Vector3(0.0, 0.0, 6.0), PI)
	board(ship.helm, true)
	hud.fade(0.0, 0.7 if not autoplay else 0.05)
	Sfx.music(&"odyssey")
	hud.set_objective(str((data.get("objectives", {}) as Dictionary).get("row", "")), OUT, text("men_home") % [home, CREW + SLEEPERS])
	hud.toast(text("hint_row"), 7.0)
	mark("launch")
	for v in 3:
		_volley(last)
		await wait(2.6)
	await sail_to(OUT, 50.0)
	hud.set_objective("")
	Sfx.music(&"lament")
	scene_begin()
	await speak("away")
	await speak("names")
	scene_end()
	await hud.fade(1.0, 2.5)
	complete(text("end_title"), text("end_text"))


## The Cicones on the strand throw their spears after the ship.
func _volley(from: Array[Soldier]) -> void:
	for s in from:
		if not is_instance_valid(s) or not s.is_alive() or randf() < 0.4:
			continue
		var origin := s.eye_position() + Vector3(0, 0.3, 0)
		var aim := ship.global_position + Vector3(randf_range(-5.0, 5.0), 1.4, randf_range(-8.0, 8.0))
		var d := aim - origin
		var t := d.length() / 25.0
		s.figure.attack(&"throw", 0.4, 0.12, 0.5)
		battle.throw_spear(s, s.side, origin, d / maxf(t, 0.05) + Vector3(0, 4.9 * t, 0), 30.0)
