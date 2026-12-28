class_name MissionShips
extends SeaMission
## The fight at the ships. Apollo has kicked the Achaeans' wall down, the
## Trojans pour through the breach, and Hector means to burn the fleet. Ajax
## son of Telamon holds them on the sand, then climbs to the decks and fights
## from ship to ship with a sea pike, driving off every man who comes with
## fire; twelve he wounds at the ships. At the last Hector shears the head off
## the pike, and the fire goes up.
## Source: Iliad 15.405-746 and 16.101-129.

const LAND := Vector2(0.0, -60.0)
## The three ships fought from: how far apart they lie, and where (z) their
## middles are; their sterns are to the land (-Z).
const APART := 5.6
const SHIP_Z := 108.0
## How far aft of her middle a ship's sternpost stands at a man's height (m).
const STERNPOST := Ship.LENGTH * 0.5 + 0.03
## The wall across the plain, and the breach in it.
const WALL_Z := 40.0
const BREACH := Vector2(-8.0, 8.0)
## Where the Trojans gather before they come on.
const PLAIN := Vector2(0.0, 18.0)
## Where Ajax stands at first, before the sterns.
const STAND := Vector2(0.0, 86.0)
## The lane from the breach to the ships is kept clear of huts so wide (m).
const LANE := 13.0
## Where a man with a brand stops to throw it: beside the sterns (x).
const SPOTS: Array[float] = [-8.6, -2.8, 2.8, 8.6]
const SPOT_Z := 98.6
## How steep the planks go up to the outer decks (radians).
const STEEP := 0.447
## The ships of the Myrmidons, at the end of the line.
const MYRMIDONS := Vector2(-96.0, 88.0)
const TROY := Vector2(120.0, -230.0)

var fleet: Array[FightingShip] = []
var teucer: Soldier
var hector: Soldier
## The Achaeans who fight beside him.
var men: Array[Soldier] = []
## Men on their way with fire: {"man", "spot" (index), "ship" (index), "t"}.
var _brands: Array[Dictionary] = []
## How many who came with fire are down, of how many.
var _stopped: int = 0
var _thrown: int = 0
var _count: int = 0
## The ships' fire is being fought: it grows, and can take one of them.
var _burning: bool = false
var _ropes: Array[Interactable] = []
## Where he is to go to be clear of the ship that burns.
var _clear: Vector3 = Vector3.INF
var _pike: Node3D
var _water: Array[Interactable] = []
var _jars: Array[Node3D] = []


func _init() -> void:
	super()
	id = "ships"
	hero = "ajax_ships"
	preset = "evening"
	music = [&"battle", &"lament", &"theme"]
	ambience = [&"battle", &"sea"]
	outfits = ["ajax_ships", "teucer", "achaean", "trojan", "trojan_archer", "hector", "achilles", "patroclus"]


## Ground under (x, z) plus [param lift].
func _g(x: float, z: float, lift: float = 0.1) -> Vector3:
	return Vector3(x, ground_y(x, z) + lift, z)


## A place on the deck of ship [param i]: [param x] metres off her middle and
## [param along] metres toward the stern from amidships.
func deck(i: int, x: float, along: float, lift: float = 0.05) -> Vector3:
	return fleet[i].to_global(Vector3(-x, FightingShip.DECK_Y + lift, along))


## The plain of Troy where it comes down to the sea.
static func land() -> Island:
	var isle := Island.new(LAND, Vector2(420.0, 200.0), 9.0, 41)
	isle.ridges = 0.1
	isle.coves = 0.25
	isle.walked = true
	isle.hills.append([TROY, 130.0, 26.0])
	isle.hills.append([Vector2(-190.0, -190.0), 150.0, 30.0])
	for x: float in [-128.0, -96.0, -64.0, -32.0, 0.0, 32.0, 64.0, 96.0]:
		isle.flats.append([Vector2(x, 102.0), 21.0, 0.9])
	for x: float in [-60.0, -30.0, 0.0, 30.0, 60.0]:
		isle.flats.append([Vector2(x, 72.0), 18.0, 2.0])
		isle.flats.append([Vector2(x, WALL_Z), 18.0, 3.0])
	isle.flats.append([PLAIN, 22.0, 3.8])
	isle.flats.append([Vector2(0.0, -10.0), 24.0, 4.6])
	return isle


func build_islands() -> void:
	var isle := land()
	isle.track.assign([Vector2(9.0, 108.0), Vector2(5.0, 92.0), Vector2(1.0, 78.0), Vector2(-2.0, 62.0), Vector2(1.0, 46.0), Vector2(-1.0, 32.0),
		Vector2(2.0, 14.0), Vector2(10.0, -14.0), Vector2(30.0, -60.0), Vector2(60.0, -120.0), Vector2(100.0, -180.0)])
	isle.bare.append([Vector2(0.0, WALL_Z), 10.0])
	sea_world.add_island(isle)
	isle.turf(sea_world, 1.5)
	Camp.rampart(sea_world, WALL_Z, -112.0, 112.0, BREACH, sea_world.ground_height)
	_draw_up_ships()
	_pitch_camp()
	var troy_town := MeshInstance3D.new()
	troy_town.mesh = Camp.far_city()
	sea_world.add_child(troy_town)
	troy_town.global_position = _g(TROY.x, TROY.y, -1.0)
	# (No higher step than a man can take: else they are led against the sides
	# of the planks, and stand there.)
	sea_world.bake_navigation(AABB(Vector3(-46.0, -2.0, -6.0), Vector3(92.0, 14.0, 128.0)), 0.25)


## The three ships with their decks and what is laid between them, and the
## rest of the fleet to either side, row behind row (14.30-36).
func _draw_up_ships() -> void:
	for i in 3:
		var one := FightingShip.new(i == 1)
		one.name = "Ship%d" % i
		sea_world.add_child(one)
		one.position = _g((i - 1) * APART, SHIP_Z, 0.0)
		one.rotation.y = PI
		fleet.append(one)
	var y := fleet[1].position.y + FightingShip.DECK_Y
	for x: float in [-APART * 0.5, APART * 0.5]:
		for along: float in [0.7, 5.0]:
			_lay_plank(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, y + 0.04, SHIP_Z - along)), 2.7, 1.9, false, 0.0)
	for side: float in [-1.0, 1.0]:
		_lay_plank(Transform3D(Basis(Vector3.UP, side * PI * 0.5) * Basis(Vector3.RIGHT, STEEP),
			Vector3(side * (APART + 4.15), y - FightingShip.DECK_Y * 0.5 + 0.03, SHIP_Z - 3.0)), 5.4, 2.2, true, STEEP)
	var black: Array[Transform3D] = []
	var red: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 685
	for row in 2:
		for i in 13:
			for side: float in [-1.0, 1.0]:
				var x := side * (21.0 + i * 8.6 + row * 4.0 + rng.randf_range(-0.6, 0.6))
				if row == 1 or (absf(x) > 118.0) or Vector2(x, 100.0).distance_to(MYRMIDONS) < 15.0:
					continue
				var z := SHIP_Z + 2.0 + rng.randf_range(-1.5, 2.5)
				var basis := Basis(Vector3.UP, PI + rng.randf_range(-0.05, 0.05)) * Basis(Vector3(0, 0, 1), rng.randf_range(-0.04, 0.04))
				(red if rng.randf() < 0.25 else black).append(Transform3D(basis, _g(x, z, -0.1)))
	Props._multimesh(sea_world, Props.ship_mesh(false), black, "Fleet")
	Props._multimesh(sea_world, Props.ship_mesh(true), red, "FleetRedBowed")


## Planks to walk on, at [param xf] (along its Z). One that rises has a rope
## on either side, and is gone up from its end.
func _lay_plank(xf: Transform3D, long: float, wide: float, cleats: bool, rise: float) -> void:
	var way := MeshInstance3D.new()
	way.mesh = Shipwright.gangplank(long, wide, cleats, rise)
	way.transform = xf
	sea_world.add_child(way)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	# (Longer than it looks at its foot, to come up on it from the sand; but not
	# at its head, where it would stand up over the deck as a sill, and he who
	# would go down by it be stopped there.)
	box.size = Vector3(wide, 0.14, long + (0.5 if rise == 0.0 else 0.25))
	cs.shape = box
	cs.position = Vector3(0.0, -0.07, 0.0 if rise == 0.0 else 0.125)
	body.add_child(cs)
	if rise != 0.0:
		for side: float in [-1.0, 1.0]:
			var rope := CollisionShape3D.new()
			var rail := BoxShape3D.new()
			rail.size = Vector3(0.08, 1.1, long)
			rope.shape = rail
			rope.position = Vector3(side * (wide * 0.5 + 0.04), 0.4, 0.0)
			body.add_child(rope)
	way.add_child(body)


## The huts of the camp on either side of the lane, their fires and jars.
func _pitch_camp() -> void:
	var huts: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 24448
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	sea_world.add_child(body)
	var pots: Array[Transform3D] = []
	for row in 3:
		for i in 11:
			for side: float in [-1.0, 1.0]:
				var x := side * (LANE + 5.0 + i * 9.5 + (row % 2) * 4.0 + rng.randf_range(-1.0, 1.0))
				var z := 58.0 + row * 11.0 + rng.randf_range(-1.6, 1.6)
				if Vector2(x, z).distance_to(MYRMIDONS) < 17.0:
					continue
				var yaw := rng.randf_range(-0.5, 0.5) + (PI if rng.randf() < 0.3 else 0.0)
				var xf := Transform3D(Basis(Vector3.UP, yaw), _g(x, z, -0.05))
				huts.append(xf)
				if absf(x) < 50.0:
					var cs := CollisionShape3D.new()
					var box := BoxShape3D.new()
					box.size = Vector3(Camp.HALF.x * 2.0 + 0.6, 3.0, Camp.HALF.y * 2.0 + 0.6)
					cs.shape = box
					cs.transform = xf.translated_local(Vector3(0, 1.5, 0))
					body.add_child(cs)
				if rng.randf() < 0.4:
					pots.append(xf * Transform3D(Basis.IDENTITY, Vector3(1.6 * (1.0 if rng.randf() < 0.5 else -1.0), 0.05, Camp.HALF.y + 0.5)))
	Props._multimesh(sea_world, Camp.hut(), huts, "Huts")
	Pottery.group(sea_world, pots, "Pots", 90.0)
	# What burns already: at the breach, and among the huts behind it.
	for at: Array in [[Vector2(-10.5, 41.0), 0.55], [Vector2(9.0, 46.0), 0.45], [Vector2(-24.0, 57.0), 0.8], [Vector2(33.0, 60.0), 0.7]]:
		var spot: Vector2 = at[0]
		var f := Fire.new(at[1], true, false)
		sea_world.add_child(f)
		f.global_position = _g(spot.x, spot.y, 0.3 if spot.y < 50.0 else 2.4)
		f.spread(1.0, 0.3, 1.6)


func prepare() -> void:
	ship.visible = false
	ship.process_mode = Node.PROCESS_MODE_DISABLED
	battle.edges = true
	place_player(_g(STAND.x, STAND.y), 0.0)


func run() -> void:
	hud.set_fade(1.0)
	Sfx.music(&"lament")
	Sfx.ambience(&"sea")
	mark("stage")
	_people()
	scene_begin()
	await wait(0.5)
	await card(16.0, false, [
		[_g(-34, 70, 16.0), _g(0, 100, 1.0), _g(-10, 64, 9.0), _g(0, 104, 2.0), 5.0, 46.0],
		[_g(9, 60, 3.2), _g(0, WALL_Z, 1.2), _g(4, 56, 1.8), _g(-1, WALL_Z - 6.0, 1.4), 5.0, 42.0],
		[_g(3.2, STAND.y - 5.0, 1.5), _g(0, STAND.y, 1.7), _g(1.6, STAND.y - 3.4, 1.5), _g(0, STAND.y, 1.75), 5.0, 34.0]])
	scene_end()
	hud.fade(0.0, 1.6 if not autoplay else 0.05)
	await _on_the_sand()
	await _up_on_the_decks()
	await _hector_at_the_stern()
	await _the_ship_lost()
	await _achilles_sees()
	complete(text("end_title"), text("end_text"))


## A number of the mission's own table.
func _num(key: String, otherwise: float = 1.0) -> float:
	return float((data.get("tuning", {}) as Dictionary).get(key, otherwise))


## Those who are there from the first: Teucer beside his brother, and eight
## men before the sterns.
func _people() -> void:
	teucer = spawn("teucer", _g(STAND.x - 2.4, STAND.y + 1.2), 0.0, {"least_health": 60.0, "hold": true})
	for i in 8:
		var x := (i - 3.5) * 2.6 + (3.0 if i > 3 else -3.0)
		var man := spawn("achaean_spearman" if i % 3 != 1 else "achaean_swordsman", _g(x, STAND.y + 0.8 * absf(i - 3.5) * 0.6), 0.0, {"health": 150.0})
		man.set_goal(man.global_position, 5.0)
		men.append(man)


# --- before the sterns ----------------------------------------------------------

## The first of it, on the sand (15.405-590): two onsets over the broken wall,
## Caletor with his brand between them, and Teucer's bowstring.
func _on_the_sand() -> void:
	mark("sand")
	Sfx.music(&"battle")
	Sfx.ambience(&"battle")
	var wave := _onset(7)
	scene_begin()
	await speak("be_men")
	scene_end()
	objective("sand")
	await all_dead(wave)

	# Caletor, with fire (15.415-421).
	player.heal(40.0)
	hector = spawn("hector_ships", _g(0.0, WALL_Z + 3.0), PI, {"hold": true, "invulnerable": true, "engage_range": 0.0, "swoop_every": 0.0})
	var guard := _onset(4)
	for man in guard:
		man.hold = true
	var man := _bring_brand("caletor", 1, 1, _g(-2.4, WALL_Z - 4.0))
	man.player_kill_only = true
	# (He waits for the word at Hector's right, clear of the lens.)
	man.set_goal(man.global_position, 0.5)
	mark("caletor")
	scene_begin()
	var h := hector.global_position
	await speak_over("bring", [
		pic(h + Vector3(2.4, 0.9, 5.2), h + Vector3(0, 1.4, 0), h + Vector3(1.6, 1.1, 3.6), h + Vector3(0, 1.55, 0), 3.0, 38.0),
		portrait(&"close", hector.figure, 2.6, 1.0)])
	man.set_goal(_g(SPOTS[1], SPOT_Z), 0.7)
	var run_from := man.global_position
	await speak_over("caletor_cry", [
		# (From his right, where the fire is and not the shield.)
		pic(run_from + Vector3(-3.0, 0.8, 3.0), run_from + Vector3(-0.2, 1.25, 0), run_from + Vector3(-2.3, 1.1, 2.4), run_from + Vector3(-0.2, 1.4, 0), 2.2, 36.0,
			{"follow": man, "carry": man}),
		pic(run_from + Vector3(-1.1, 1.9, -2.6), run_from + Vector3(0.3, 1.5, 3.0), run_from + Vector3(-0.8, 2.0, -2.2), run_from + Vector3(0.3, 1.5, 4.0), 3.0, 40.0,
			{"follow": man, "carry": man})])
	scene_end()
	_withdraw_hector()
	for g in guard:
		g.hold = false
	_burning = true
	objective("caletor", man)
	if autoplay:
		man.kill()
	await until(func() -> bool: return not man.is_alive())
	Sfx.play_at(&"shout", _g(0.0, WALL_Z, 1.5), 2.0)
	await speak("clytius")
	objective("sand2")
	await all_dead(guard)
	_burning = false
	_brands.clear()

	# The string (15.458-483).
	player.heal(40.0)
	mark("teucer")
	await _the_string()
	var second := _onset(6)
	second.append_array(_archers([Vector2(-7.0, 66.0), Vector2(8.0, 64.0)]))
	objective("sand2")
	hud.toast(text("hint_brands"), 0.1)
	await all_dead(second)


## Hector goes back among his men, out of the hero's reach until his hour.
func _withdraw_hector() -> void:
	hector.visible = false
	hector.global_position = _g(0.0, PLAIN.y - 22.0)
	hector.process_mode = Node.PROCESS_MODE_DISABLED


func _show_hector(at: Vector3) -> void:
	hector.process_mode = Node.PROCESS_MODE_INHERIT
	hector.global_position = at
	hector.rotation.y = PI
	hector.visible = true


## [param n] Trojans over the broken wall, going for the men before the ships.
func _onset(n: int) -> Array[Soldier]:
	var out := spawn_group(["trojan_spearman", "trojan_swordsman", "trojan_spearman"], n, _g(PLAIN.x, WALL_Z - 6.0), 5.0, PI)
	for s in out:
		s.set_goal(_g(randf_range(-7.0, 7.0), STAND.y - 3.0), 5.0)
	Sfx.play(&"shout", -2.0)
	return out


func _archers(at: Array) -> Array[Soldier]:
	var out: Array[Soldier] = []
	for p: Vector2 in at:
		var s := spawn("trojan_archer", _g(p.x * 0.4, WALL_Z - 3.0), PI)
		s.set_goal(_g(p.x, p.y), 1.5)
		out.append(s)
	return out


## Teucer draws on Hector, and the string breaks in his hand; he takes a spear.
func _the_string() -> void:
	_show_hector(_g(0.0, WALL_Z + 3.0))
	var at := _g(STAND.x - 2.4, STAND.y + 1.2, 0.02)
	teucer.global_position = at
	teucer.rotation.y = 0.0
	teucer.yield_fight(&"guard")
	var him := teucer.figure
	him.set_weapon("bow")
	scene_begin()
	place_player(_g(STAND.x + 0.4, STAND.y + 1.6), 0.3)
	var ahead := Vector3.FORWARD
	var side := Vector3.RIGHT
	var up := Vector3.UP
	if not autoplay and him.bow != null:
		var mark_at := hector.eye_position()
		film([pic(at + ahead * 1.5 - side * 1.3 + up * 1.35, at + up * 1.45, at + ahead * 1.15 - side * 1.1 + up * 1.45, at + up * 1.5, 2.6, 34.0),
			pic(at - ahead * 0.8 + side * 0.5 + up * 1.75, mark_at, at - ahead * 0.7 + side * 0.42 + up * 1.72, mark_at, 1.4, 26.0)])
		him.bow.aim_at(mark_at)
		Sfx.play_at(&"bow_draw", at + up * 1.4)
		var tw := create_tween()
		tw.tween_property(him.bow, "drawn", 1.0, 1.6).set_trans(Tween.TRANS_SINE)
		await wait(3.2)
		cut()
		film([pic(at + ahead * 0.9 - side * 0.7 + up * 1.4, at + ahead * 0.3 + up * 1.45, at + ahead * 0.85 - side * 0.75 + up * 1.36, at + ahead * 0.3 + up * 1.42, 3.0, 32.0)])
		await wait(0.55)
		him.bow.snap()
		Sfx.play_at(&"bow_loose", at + up * 1.4, 3.0)
		Sfx.play_at(&"wood", at + up * 1.4, 0.0)
		him.flinch(0.8, 0.6, &"hands")
		him.mood = &"surprised"
		await wait(1.3)
		him.bow.lower()
		create_tween().tween_property(teucer, "rotation:y", yaw_to(at, player.global_position) + 0.35, 0.7).set_trans(Tween.TRANS_SINE)
		await wait(0.7)
	else:
		teucer.rotation.y = yaw_to(at, player.global_position)
	him.mood = &"neutral"
	await speak("string")
	if autoplay:
		await speak("let_lie")
	else:
		_lay_the_bow(him, at, side, ahead)
		await speak_over("let_lie", [
			portrait(&"close", hero_figure(), 4.2, 1.0, him),
			pic(at + ahead * 2.7 - side * 1.0 + up * 1.2, at + up * 0.85, at + ahead * 2.3 - side * 0.7 + up * 1.3, at + up * 1.1, 5.4, 40.0),
			portrait(&"over", hero_figure(), 4.0, 1.0, him),
			portrait(&"close", hero_figure(), 3.0, 1.0, him)])
	if him.deed != &"":
		him.end_deed()
	him.reach_r = null
	teucer.arm("spear")
	var h := hector.global_position
	await speak_over("zeus_plain", [
		pic(h + Vector3(-1.6, 1.2, 3.4), h + Vector3(0, 1.5, 0), h + Vector3(-1.0, 1.4, 2.4), h + Vector3(0, 1.6, 0), 3.0, 36.0)])
	scene_end()
	_withdraw_hector()
	teucer.resume_fight()
	teucer.hold = false


## Teucer sets the useless bow down on the sand, and takes up the spear that
## stands beside him (15.478-482). [param at] is where he stands.
func _lay_the_bow(him: Humanoid, at: Vector3, side: Vector3, ahead: Vector3) -> void:
	var spear := MeshInstance3D.new()
	spear.mesh = Gear.weapon_mesh("spear", Mats.all())
	battle.add_child(spear)
	# (Its butt in the sand, a little aslant.)
	spear.global_transform = Transform3D(Basis(side, PI * 0.5) * Basis(Vector3.RIGHT, 0.0), Vector3.ZERO)
	var low := spear.global_transform * spear.mesh.get_aabb()
	spear.global_position = at + side * 0.62 + ahead * 0.05 - Vector3(0.0, low.position.y + 0.12, 0.0)
	await wait(3.9)
	if not _scene or ended:
		spear.queue_free()
		return
	var bow := Node3D.new()
	battle.add_child(bow)
	var mi := MeshInstance3D.new()
	mi.mesh = Gear.weapon_mesh("bow", Mats.all())
	bow.add_child(mi)
	bow.global_transform = Transform3D(Basis(Vector3.UP, teucer.rotation.y), at + ahead * 0.35 + Vector3(0, 0.95, 0))
	var spot := Node3D.new()
	battle.add_child(spot)
	spot.global_position = at - Vector3(sin(teucer.rotation.y), 0.0, cos(teucer.rotation.y)) * 0.6
	him.set_weapon("")
	await act_out(him, &"set_down", spot, bow)
	him.end_deed()
	# The spear, out of the sand.
	var grip := Node3D.new()
	battle.add_child(grip)
	grip.global_position = Vector3(spear.global_position.x, at.y + 1.25, spear.global_position.z)
	him.reach_r = grip
	var tw := create_tween()
	tw.tween_property(him, "reach_weight", 1.0, 0.4).from(0.0)
	await tw.finished
	Sfx.play_at(&"cloth", grip.global_position)
	spear.queue_free()
	him.reach_r = null
	him.set_weapon("spear")
	grip.queue_free()
	spot.queue_free()


# --- on the decks -----------------------------------------------------------------

## Up on the ships with the long pike, and the men who come with fire
## (15.673-746).
func _up_on_the_decks() -> void:
	player.heal(60.0)
	mark("climb")
	scene_begin()
	await speak("shame")
	scene_end()
	# His men go up before him and take their places along the breastwork.
	var posts := [deck(0, -0.9, 3.6), deck(2, 0.9, 3.6), deck(0, 0.8, 0.4), deck(2, -0.8, 0.4), deck(1, -0.9, -0.4)]
	var i := 0
	for man in men:
		if is_instance_valid(man) and man.is_alive() and i < posts.size() - 1:
			_post(man, posts[i])
			i += 1
	_post(teucer, posts[4])
	_lay_pike()
	_man_ropes()
	var foot := _foot(1.0)
	objective("climb", foot)
	await until(func() -> bool:
		if player.global_position.distance_to(foot) < 3.0:
			# At its foot: up it, to what lies on the deck.
			hud.point_to(_pike)
		if autoplay:
			place_player(deck(1, 0.4, 1.0), 0.0)
		return aboard() and player.is_on_floor())
	objective("pike", _pike)
	var take := add_interactable(_pike.global_position, text("take_pike"), 0.0, 2.8, 0.0, &"take_pike", _pike)
	take.used.connect(func(_p: Node3D) -> void: _pike.visible = false)
	await used(take)
	take.queue_free()
	await until(func() -> bool: return player.deed == &"")
	player.weapons.assign(["pike", "sword"])
	player.equip("pike")
	scene_begin()
	var on := deck(1, 0.0, 3.0)
	player.global_position = on
	player.look_toward(on + Vector3(0, 1.6, -20.0))
	await speak_over("decks", [
		pic(on + Vector3(6.5, 1.8, -4.5), on + Vector3(0, 0.9, 0), on + Vector3(5.0, 2.4, -6.0), on + Vector3(0, 1.0, -0.5), 5.0, 40.0),
		pic(on + Vector3(-1.4, 1.0, -3.2), on + Vector3(0, 1.4, 0), on + Vector3(-1.0, 1.3, -2.8), on + Vector3(0, 1.5, 0), 4.0, 36.0),
		pic(on + Vector3(0.9, 2.3, 2.6), on + Vector3(0, 0.4, -9.0), on + Vector3(0.7, 2.1, 1.9), on + Vector3(0, 0.0, -12.0), 4.0, 46.0)])
	scene_end()
	mark("decks")
	_set_water()
	for one in fleet:
		one.burnt_out.connect(_burnt)
	_burning = true
	hud.toast(text("hint_reach"), 8.0)
	_stopped = 0
	_count = 12
	await _brand_wave([0, 3, 1], 3, [])
	hud.toast(text("hint_water"), 8.0)
	speak("more_fire")
	await _brand_wave([2, 0, 3, 1], 3, [Vector2(-4.0, 84.0), Vector2(6.0, 82.0)])
	player.heal(40.0)
	await _brand_wave([3, 0, 1, 2, 0], 3, [Vector2(-6.0, 85.0), Vector2(4.0, 84.0)])
	_burning = false
	for one in fleet:
		one.douse(1.0)
	hud.set_objective("")


## By the ropes over their sides he who has fallen between two ships climbs up.
func _man_ropes() -> void:
	for ship in fleet:
		for side: float in [-1.0, 1.0]:
			# (The planks go up on the outer sides.)
			if absf(ship.rope(side).x) > APART:
				continue
			var brink := Node3D.new()
			sea_world.add_child(brink)
			brink.global_position = ship.rope(side)
			var it := add_interactable(_g(brink.global_position.x, brink.global_position.z, 1.35), text("aboard"), 0.0, 2.1, 0.0, &"climb_rope", brink)
			it.aim_cone = 0.5
			it.wanted_by = func(_p: Node3D) -> bool: return not aboard()
			it.begun.connect(func(_p: Node3D) -> void: _over_the_side(ship, brink.global_position))
			_ropes.append(it)


## Up the rope at [param brink] and over onto the deck of [param ship].
func _over_the_side(ship: FightingShip, brink: Vector3) -> void:
	var from := player.global_position
	var out := signf(brink.x - ship.global_position.x)
	var sand := ground_y(brink.x + out * 0.46, brink.z) + 0.02
	player.hoist(func(t: float) -> Vector3: return climbing(brink, from, sand, out, t))


## Where his feet are [param t] seconds into the deed "climb_rope", as its hands
## go: from [param from] to the foot of the rope that hangs over [param brink],
## the sand [param sand] high there, up it, and over the edge. The ship's side
## looks toward [param out] along X.
static func climbing(brink: Vector3, from: Vector3, sand: float, out: float, t: float) -> Vector3:
	var at := from.lerp(Vector3(brink.x + out * 0.46, sand, brink.z), smoothstep(0.0, 0.35, t))
	at.y += (brink.y + 0.03 - sand) * (0.27 * smoothstep(0.42, 0.95, t) + 0.28 * smoothstep(1.0, 1.45, t) + 0.45 * smoothstep(1.4, 2.0, t))
	at.x -= out * 1.25 * smoothstep(1.45, 2.1, t)
	return at


## The foot of the plank up to the decks on one side or the other.
func _foot(side: float) -> Vector3:
	return _g(side * (APART + 6.6), SHIP_Z - 3.0, 0.4)


## True when the hero is up on the ships.
func aboard() -> bool:
	var at := player.global_position
	return absf(at.x) < APART + 2.4 and at.z > SHIP_Z - 12.0 and at.y > fleet[1].global_position.y + FightingShip.DECK_Y - 0.4


## Sets [param man] to a place on the decks, to hold it.
func _post(man: Soldier, at: Vector3) -> void:
	man.clear_goal()
	man.global_position = at
	man.rotation.y = 0.0
	man.hold = true
	man.engage_range = 5.0


func _lay_pike() -> void:
	_pike = Node3D.new()
	sea_world.add_child(_pike)
	# Along the deck by the rail, its point toward the stern.
	_pike.global_position = deck(1, -0.75, 2.2, 0.05)
	var mi := MeshInstance3D.new()
	mi.mesh = Gear.weapon_mesh("pike", Mats.all())
	_pike.add_child(mi)


## Jars of water by each stern, and Use by them while she burns.
func _set_water() -> void:
	for i in fleet.size():
		var stand := Node3D.new()
		sea_world.add_child(stand)
		_jars.append(stand)
		for k in 3:
			var jar := MeshInstance3D.new()
			jar.mesh = Pottery.jar("hydria")
			stand.add_child(jar)
			jar.global_position = deck(i, (-1.0 if i == 0 else 1.0) * (1.05 + 0.06 * k), 5.3 + 0.42 * k, 0.0)
			jar.rotation.y = k * 1.3
		var seat := Node3D.new()
		sea_world.add_child(seat)
		seat.global_position = fleet[i].seat()
		var it := add_interactable(seat.global_position + Vector3(0, 0.2, 0), text("douse"), 0.0, 3.4, 0.0, &"douse", seat)
		it.enabled = false
		it.begun.connect(func(_p: Node3D) -> void:
			var first := stand.get_child(0) as Node3D
			first.visible = false
			get_tree().create_timer(_num("refill", 3.0)).timeout.connect(func() -> void:
				if is_instance_valid(first):
					first.visible = true))
		it.used.connect(func(_p: Node3D) -> void: _water_on(i))
		_water.append(it)


func _water_on(i: int) -> void:
	var from := player.camera.global_position - player.camera.global_basis.z * 0.7 - Vector3(0, 0.25, 0)
	Impact.douse(battle, from, fleet[i].seat())
	fleet[i].douse(_num("douse", 0.5))
	Sfx.play_at(&"hiss", fleet[i].seat(), 2.0)


func _burnt() -> void:
	if not _burning or ended:
		return
	fail(text("burnt_title"), text("burnt_text"))


## Men with fire for the places [param spots] (indices of [constant SPOTS]),
## one behind another, [param boarders] men to go up the planks, and archers at
## [param bows]. Goes on when every man with fire is down.
func _brand_wave(spots: Array, boarders: int, bows: Array) -> void:
	Sfx.play(&"horn", -6.0)
	var others := spawn_group(["trojan_spearman", "trojan_swordsman"], boarders, _g(0.0, WALL_Z - 7.0), 4.0, PI, {}, true)
	for s in others:
		s.engage_range = 40.0
	others.append_array(_archers(bows))
	var before := _stopped
	for i in spots.size():
		var spot: int = spots[i]
		# Between two ships, the one that burns less is the other man's.
		var which: int = [0, randi() % 2, 1 + randi() % 2, 2][spot]
		_bring_brand("trojan_torch", spot, which, _g(randf_range(-5.0, 5.0), WALL_Z - 5.0))
		await wait(2.6)
	await until(func() -> bool:
		if autoplay:
			for b in _brands:
				if is_instance_valid(b["man"]) and (b["man"] as Soldier).is_alive():
					(b["man"] as Soldier).kill()
		return _stopped - before >= spots.size())
	for s in others:
		if is_instance_valid(s) and s.is_alive():
			if autoplay:
				s.kill()
			else:
				# Those who are left lose heart when the fire has failed.
				s.panic(6.0)


## A man of the role [param role] with a brand, sent from [param from] to
## throw it from spot [param spot] into ship [param which].
func _bring_brand(role: String, spot: int, which: int, from: Vector3) -> Soldier:
	var man := spawn(role, from, PI, {"engage_range": 0.0})
	man.set_goal(_g(SPOTS[spot] + randf_range(-0.2, 0.2), SPOT_Z), 0.7)
	var brand := {"man": man, "spot": spot, "ship": which, "t": -1.0, "thrown": false}
	_brands.append(brand)
	man.died.connect(func(_s: Soldier, _killer: Node) -> void: _stopped += 1)
	return man


func _physics_process(delta: float) -> void:
	if ended or fleet.is_empty():
		return
	for b in _brands:
		_carry_brand(b, delta)
	if _burning and not _scene:
		for i in fleet.size():
			if fleet[i].heat > 0.0:
				fleet[i].kindle(_num("grow", 0.01) * delta)
				if fleet[i].heat > 0.5 and _count > 0:
					feat_fail("half")
	for i in _water.size():
		_water[i].enabled = _burning and fleet[i].heat > 0.03
	if _count > 0 and _burning and Engine.get_physics_frames() % 15 == 0:
		_show_brands()


## Harness: where a man who fights by the book stands on the decks now: at the
## fire that burns worst, else over the man with a brand who is nearest.
func bot_post() -> Vector3:
	if _clear != Vector3.INF:
		return _clear
	if not _burning or _count == 0:
		return Vector3.INF
	if not aboard():
		if absf(player.global_position.x) < APART:
			# Fallen between two hulls: up the nearest rope.
			var by := Vector3.INF
			for it in _ropes:
				if it.global_position.distance_to(player.global_position) < by.distance_to(player.global_position):
					by = it.global_position
			return _g(by.x, by.z)
		return by_the_plank(player.global_position)
	for i in fleet.size():
		if fleet[i].heat > 0.2:
			return deck(i, 0.0, 7.0)
	var best := Vector3.INF
	var near := INF
	for b in _brands:
		if not is_instance_valid(b["man"]) or not (b["man"] as Soldier).is_alive():
			continue
		var far := absf((b["man"] as Soldier).global_position.z - SPOT_Z)
		if far < near:
			near = far
			var i: int = b["ship"]
			best = deck(i, clampf(SPOTS[b["spot"]] - fleet[i].global_position.x, -1.1, 1.1), 7.6)
	return best


## Where to go next from [param at], on the sand outside the ships, to come up
## on the decks: to the foot of the nearer plank, and up it.
func by_the_plank(at: Vector3) -> Vector3:
	var side := 1.0 if at.x > 0.0 else -1.0
	var foot := _foot(side)
	var off := at - foot
	var out := off.x * side
	# (Already a step up it, where it is a hand over the sand: foot is given a
	# little above that.)
	if absf(off.z) < 0.8 and out > -5.5 and out < 2.4 and (out > -0.5 or off.y > -0.22):
		return deck(1 + int(side), 0.0, 3.0)
	if out < 0.9 and absf(off.z) < 2.6:
		# Under the plank, or close beside it: out along the ship's side first,
		# since it comes down to the sand before him.
		var clear := signf(off.z) if off.z != 0.0 else -1.0
		if absf(off.z) < 1.7:
			return Vector3(at.x, foot.y, foot.z + clear * 2.4)
		return foot + Vector3(side * 1.6, 0.0, clear * 2.2)
	return foot + Vector3(side * 1.4, 0.0, 0.0)


## The nearest way back to the decks: a rope over a side, or a plank's foot.
func _way_up() -> Vector3:
	var here := player.global_position
	var best := _foot(1.0 if here.x > 0.0 else -1.0)
	for it in _ropes:
		if it.global_position.distance_to(here) < best.distance_to(here):
			best = it.global_position
	return best


## The count of them, and the marker on what is most pressing: a ship well
## alight, or the man with fire who is nearest the sterns.
func _show_brands() -> void:
	var marker: Variant = null
	var sub := text("brands") % [_stopped, _count]
	var worst := 0
	for i in fleet.size():
		if fleet[i].heat > fleet[worst].heat:
			worst = i
	var near := INF
	for b in _brands:
		if is_instance_valid(b["man"]) and (b["man"] as Soldier).is_alive():
			var far := absf((b["man"] as Soldier).global_position.z - SPOT_Z)
			if far < near:
				near = far
				marker = b["man"]
	if fleet[worst].heat > 0.03 and (fleet[worst].heat > 0.35 or near > 25.0):
		marker = fleet[worst].seat()
		sub = text(["ship_left", "ship_middle", "ship_right"][2 - worst]) + "  ·  " + sub
		if not aboard():
			# Fallen from the decks: the nearer plank is the way to the fire.
			marker = _way_up()
			sub = str((data["objectives"] as Dictionary)["climb"]) + "  ·  " + sub
	hud.set_objective(str((data["objectives"] as Dictionary)["brands"]), marker, sub)


## A step of a man with a brand: once at his place he turns to the ship, draws
## back his arm and throws; then he takes his sword and goes for whoever is
## nearest.
func _carry_brand(b: Dictionary, delta: float) -> void:
	if b["thrown"] or not is_instance_valid(b["man"]):
		return
	var man: Soldier = b["man"]
	if not man.is_alive() or battle.staging:
		return
	var mark_at := fleet[b["ship"]].seat()
	var off := _g(SPOTS[b["spot"]], SPOT_Z) - man.global_position
	off.y = 0.0
	if float(b["t"]) < 0.0:
		if off.length() < 1.3:
			b["t"] = 0.0
			man.hold = true
			man.figure.attack(&"throw", _num("windup", 2.0), 0.14, 0.6)
			Sfx.play_at(&"shout", man.eye_position(), -2.0)
		return
	b["t"] = float(b["t"]) + delta
	man.rotation.y = lerp_angle(man.rotation.y, yaw_to(man.global_position, mark_at), 1.0 - exp(-6.0 * delta))
	if float(b["t"]) >= _num("windup", 2.0) + 0.1:
		b["thrown"] = true
		_throw_brand(man, b["ship"])
		man.hold = false
		man.clear_goal()
		man.arm("sword")
		man.engage_range = 40.0


## The brand goes over the rail, turning, into the stern of ship [param which].
func _throw_brand(man: Soldier, which: int) -> void:
	var brand := Node3D.new()
	battle.add_child(brand)
	var mi := MeshInstance3D.new()
	mi.mesh = Gear.weapon_mesh("torch", Mats.all())
	brand.add_child(mi)
	var flame := Fire.new(0.12, false)
	flame.carry()
	flame.position = Vector3(0, 0, -Gear.TORCH_FLAME)
	brand.add_child(flame)
	var from := man.eye_position() + Vector3(0, 0.35, 0)
	var to := fleet[which].seat()
	Sfx.play_at(&"whoosh_throw", from)
	var fly := func(k: float) -> void:
		brand.global_position = from.lerp(to, k) + Vector3.UP * 4.0 * k * (1.0 - k) * 1.1
		brand.rotation = Vector3(-k * 7.5, yaw_to(from, to), 0.0)
	fly.call(0.0)
	var tw := brand.create_tween()
	tw.tween_method(fly, 0.0, 1.0, 0.85)
	tw.tween_callback(func() -> void:
		_thrown += 1
		feat_fail("no_brand")
		fleet[which].kindle(_num("brand", 0.22))
		Sfx.play_at(&"wood", to)
		Impact.sparks(battle, to, Vector3.UP, 1.4)
		brand.queue_free())


# --- Hector ---------------------------------------------------------------------------

## He takes hold of the stern and calls for fire (15.704-746); then he comes
## aboard, and they fight on the decks.
func _hector_at_the_stern() -> void:
	player.heal(80.0)
	mark("hector")
	# Her sternpost, at the ground; he stands close up to it.
	var post := _g(0.0, SHIP_Z - STERNPOST, 0.0)
	_show_hector(_g(0.02, post.z - 0.52, 0.02))
	hector.rotation.y = PI - 0.4
	# (His shield is on his back: he has both hands about the post.)
	hector.yield_fight(&"idle")
	var him := hector.figure
	him.set_weapon("")
	him.slung = true
	var hold := Node3D.new()
	sea_world.add_child(hold)
	hold.global_position = post + Vector3(0.0, 1.6, 0.0)
	him.perform(&"hold_post", hold)
	him.look_point = post + Vector3(-5.0, 1.8, -2.2)
	var followers := spawn_group(["trojan_spearman", "trojan_swordsman"], 6, _g(0.0, SHIP_Z - 20.5), 3.2, PI, {"hold": true, "civilian": true}, true)
	var waiting := _clear_the_stern()
	scene_begin()
	await speak_over("stern", [
		pic(post + Vector3(-4.6, 0.9, -5.0), post + Vector3(0, 2.4, 0), post + Vector3(-3.3, 1.2, -3.4), post + Vector3(0, 1.9, -0.2), 4.6, 42.0),
		pic(post + Vector3(-1.9, 1.75, 0.35), post + Vector3(0.05, 1.62, -0.35), post + Vector3(-1.5, 1.72, 0.2), post + Vector3(0.05, 1.68, -0.4), 4.4, 34.0)])
	# He turns to his men, one hand on her still at an arm's length, and with
	# the other calls them.
	hector.global_position = _g(-0.12, post.z - 0.84, 0.02)
	hector.rotation.y = PI * 0.5 - 0.45
	him.end_deed()
	him.perform(&"keep_post", hold)
	him.look_point = null
	Sfx.play_at(&"shout", post + Vector3.UP * 1.6, 2.0)
	await speak_over("bring_fire", [
		pic(post + Vector3(-1.8, 1.45, -2.0), post + Vector3(0.05, 1.66, -0.5), post + Vector3(-1.4, 1.56, -1.6), post + Vector3(0.05, 1.7, -0.5), 4.2, 34.0),
		pic(post + Vector3(-1.6, 0.55, -4.8), post + Vector3(0, 2.3, 0), post + Vector3(-1.2, 0.7, -4.2), post + Vector3(0, 2.5, 0), 4.0, 46.0)])
	place_player(deck(1, 0.0, 5.4), 0.0)
	await speak("might")
	# Up the planks with him, sword and spear, to where Ajax stands.
	cut()
	him.end_deed()
	hold.queue_free()
	him.slung = false
	him.set_weapon("spear")
	var at := deck(0, -0.6, 2.4)
	hector.global_position = at
	place_player(deck(1, 0.0, 2.2), yaw_to(deck(1, 0.0, 2.2), at))
	hector.rotation.y = yaw_to(at, player.global_position)
	await speak("you")
	await speak("me")
	for s in followers:
		if is_instance_valid(s):
			battle.soldiers.erase(s)
			s.queue_free()
	for s in waiting:
		if is_instance_valid(s) and s.is_alive():
			s.resume_fight()
	hector.arm("spear")
	hector.invulnerable = false
	hector.hold = false
	hector.engage_range = 30.0
	# (It is Ajax he has come for: he does not go down to the sand after another.)
	hector.quarry = player
	hector.least_health = hector.max_health * _num("hector_until", 0.45)
	hector.resume_fight()
	scene_end()
	mark("duel")
	objective("hector", hector)
	hud.set_boss(hector)
	await until(func() -> bool:
		if autoplay:
			hector.health = hector.least_health
		return hector.health <= hector.least_health + 1.0)
	hud.set_boss(null)


## The Achaeans on the sand have drawn back from the middle ship (15.655): none
## of them walks before the camera, or at Hector while he speaks. Returns those
## who stand and wait, to be sent on again.
func _clear_the_stern() -> Array[Soldier]:
	var waiting: Array[Soldier] = []
	for s: Soldier in battle.soldiers:
		if s == hector or not s.is_alive() or s.civilian or s.global_position.y > fleet[1].global_position.y + 1.2:
			continue
		if s.side == &"achaean" and absf(s.global_position.x) < APART + 4.0:
			var n := waiting.size()
			var x := (APART + 4.0 + 1.5 * (n % 3)) * (1.0 if n % 2 == 0 else -1.0)
			s.global_position = _g(x, SHIP_Z - 9.0 + 1.6 * (n % 4))
			s.rotation.y = 0.0
		s.yield_fight(&"guard")
		waiting.append(s)
	return waiting


## The pike sheared (16.102-124), and the fire.
func _the_ship_lost() -> void:
	mark("sheared")
	hector.invulnerable = true
	hector.yield_fight(&"guard")
	hector.arm("sword")
	# The length of the pike is between them.
	var a := deck(1, 0.1, -1.6)
	var h := deck(1, 0.1, 3.4)
	place_player(a, yaw_to(a, h))
	hector.global_position = h
	hector.rotation.y = yaw_to(h, a)
	var up := Vector3.UP
	var ahead := (h - a).normalized()
	var side := ahead.cross(up)
	scene_begin()
	_give_them_room(-side)
	if not autoplay and double != null:
		var ajax := hero_figure()
		double.stance = &"guard"
		double.stand()
		hud.set_fade(1.0)
		await wait(0.6)
		# Where the bronze is joined to the ash, Hector's blade comes down: he
		# stands over it, the shaft past his shield side.
		var held := ajax.shaft()
		var point := held[0] if held.size() == 2 else a + ahead * 4.0 + up * 1.3
		var joint := point - ahead * 0.62
		h = Vector3(joint.x, h.y, joint.z) + ahead * 0.92 - ahead.cross(up) * 0.2
		var back := h + ahead * 1.5
		hector.global_position = back
		hector.rotation.y = yaw_to(h, a)
		hud.fade(0.0, 0.4)
		var said := {"done": false}
		var mid := (a + h) * 0.5
		film([pic(mid + side * 4.6 + up * 1.35, mid + up * 1.2 + ahead * 0.4, mid + side * 4.1 + up * 1.3, mid + up * 1.2 + ahead * 0.7, 2.7, 46.0),
			pic(joint + side * 1.75 + up * 0.22 - ahead * 0.75, joint + up * 0.12 + ahead * 0.35, joint + side * 1.6 + up * 0.2 - ahead * 0.7, joint + up * 0.05 + ahead * 0.3, 1.7, 44.0)])
		_filmed = true
		_speak_flag("sheared", said)
		await wait(0.9)
		# He comes in under it, a step and a step, his sword arm drawing back.
		hector.figure.speed = 1.6
		var step := create_tween()
		step.tween_property(hector, "global_position", h, 1.05).set_trans(Tween.TRANS_SINE)
		await wait(1.05)
		hector.figure.speed = 0.0
		await wait(0.55)
		hector.figure.attack(&"chop", 0.95, 0.13, 0.9)
		await wait(1.0)
		_shear(ahead, joint)
		await wait(0.75)
		cut()
		# He swings what he holds, and looks at the end of it.
		double.stance = &"guard"
		double.stand()
		var stub := joint - ahead * 0.35
		film([pic(stub + side * 0.95 + up * 0.42 + ahead * 0.55, a + up * 1.62, stub + side * 0.75 + up * 0.4 + ahead * 0.4, a + up * 1.66, 2.6, 34.0,
				{"focus": stub.distance_to(stub + side * 0.8 + up * 0.4)}),
			portrait(&"close", ajax, 3.4, 1.0)])
		await until(func() -> bool: return said["done"], 0.05)
		_filmed = false
		double.stance = &"idle"
	else:
		_shear(ahead, h)
	await speak("knew")
	hector.global_position = _g(3.0, SHIP_Z - 16.0)
	hector.rotation.y = PI
	hector.invulnerable = true
	hector.figure.set_weapon("spear")
	# They throw the fire in, from both sides.
	var them: Array[Soldier] = []
	for x: float in [-3.0, 2.7, 3.4, -2.4, 0.6]:
		var s := spawn("trojan_torch", _g(x, SHIP_Z - 14.5 + absf(x) * 0.5), PI, {"civilian": true, "invulnerable": true})
		s.look_at(Vector3(0.0, s.global_position.y, SHIP_Z - 9.0))
		them.append(s)
	player.weapons.assign(["sword"])
	player.equip("sword")
	place_player(deck(1, 0.0, -0.6), 0.0)
	var stern := fleet[1].seat()
	var last := [0]
	for i in them.size():
		var s := them[i]
		if autoplay:
			break
		s.figure.attack(&"throw", 0.7 + i * 0.28, 0.14, 0.6)
		get_tree().create_timer(0.8 + i * 0.28).timeout.connect(func() -> void:
			if is_instance_valid(s) and not ended:
				_throw_brand(s, 1)
				s.figure.set_weapon("")
				last[0] += 1)
	get_tree().create_timer(0.05 if autoplay else 3.0).timeout.connect(func() -> void: fleet[1].blaze(9.0))
	await speak_over("took", [
		pic(stern + Vector3(6.5, 0.6, -6.5), stern + up * 0.3, stern + Vector3(5.6, 0.4, -6.0), stern + up * 0.5, 4.0, 44.0),
		pic(stern + Vector3(-4.2, 1.6, 2.4), stern + up * 0.4, stern + Vector3(-5.2, 2.2, 3.4), stern + up * 0.9, 4.0, 44.0)])
	await speak("off_cry")
	scene_end()
	mark("off")
	for s in them:
		if is_instance_valid(s):
			battle.soldiers.erase(s)
			s.queue_free()
	# (Hector looks at what he has lit, and lets the others come on.)
	hector.engage_range = 0.0
	hector.set_goal(_g(1.0, SHIP_Z - 22.0), 1.5)
	battle.soldiers.erase(hector)
	var clear := _g(APART + 12.0, SHIP_Z + 5.0)
	var foes := spawn_group(["trojan_swordsman", "trojan_spearman"], 3, _g(APART + 11.0, SHIP_Z - 11.0), 2.0, PI)
	for s in foes:
		s.engage_range = 20.0
	teucer.hold = false
	teucer.set_goal(clear, 3.0)
	objective("off", clear)
	_clear = clear
	await reach(clear, 5.0)
	_clear = Vector3.INF
	hud.set_objective("")


## Teucer and the others give the two of them the deck: they stand to the
## [param aside] of it, where none comes between them or before the camera.
func _give_them_room(aside: Vector3) -> void:
	var n := 0
	for s: Soldier in battle.soldiers.duplicate():
		if s == hector or not is_instance_valid(s) or not s.is_alive() or s.side != side_of_hero():
			continue
		if s.global_position.y < fleet[1].global_position.y + FightingShip.DECK_Y - 0.6:
			continue
		var on := deck(1, 0.0, -4.2 - 1.5 * float(n / 2)) + aside * (APART + 0.9 * float(n % 2) - 0.6)
		on.y = deck(1, 0.0, 0.0).y
		_post(s, on)
		s.rotation.y = yaw_to(on, deck(1, 0.0, 1.0))
		n += 1


## The head of the pike struck off at [param at]: it goes ringing over the
## deck, and what he holds is a pole.
func _shear(ahead: Vector3, at: Vector3) -> void:
	player.weapons.assign(["pike_cut", "sword"])
	player.equip("pike_cut")
	Sfx.play_at(&"clang", at, 4.0)
	Sfx.play_at(&"wood", at, 3.0)
	if autoplay:
		return
	Impact.sparks(battle, at, Vector3.UP, 1.6)
	var from := Node3D.new()
	battle.add_child(from)
	from.global_position = at
	from.look_at(at + ahead)
	hector.figure.fling(from, Gear.weapon_mesh("pike_head", Mats.all()), ahead * 2.6 + ahead.cross(Vector3.UP) * 1.4 + Vector3.UP * 3.0, 0.8)
	from.queue_free()
	for i in 3:
		get_tree().create_timer(0.75 + i * 0.3).timeout.connect(func() -> void: Sfx.play_at(&"clang", at + ahead * (1.0 + i), -6.0 - 5.0 * i))


# --- the Myrmidons ------------------------------------------------------------------------

## Achilles sees the fire (16.124-129).
func _achilles_sees() -> void:
	mark("achilles")
	await hud.fade(1.0, 0.6 if not autoplay else 0.02)
	Sfx.music(&"theme")
	Sfx.ambience(&"sea")
	if double != null:
		double.enabled = false
	var at := _g(MYRMIDONS.x, MYRMIDONS.y, 0.02)
	place_player(at + Vector3(0, 0.1, 12.0), 0.0)
	player.move_enabled = false
	for s in battle.soldiers.duplicate():
		if is_instance_valid(s) and (s as Soldier).is_alive() and (s as Soldier).side != side_of_hero():
			battle.soldiers.erase(s)
			s.queue_free()
	var toward := (_g(0.0, 98.0) - at)
	toward.y = 0.0
	toward = toward.normalized()
	var side := toward.cross(Vector3.UP)
	var up := Vector3.UP
	var achilles := _stander("achilles_hut", 1.07, at, yaw_to(at, at + toward))
	var pa := at - side * 1.5 + toward * 0.35
	pa.y = ground_y(pa.x, pa.z) + 0.02
	var patroclus := _stander("patroclus", 1.0, pa, yaw_to(pa, at + toward * 0.3))
	patroclus.set_weapon("")
	patroclus.carry_shield(false)
	patroclus.mood = &"sad"
	# The fire he sees: larger than a ship's, for it is far.
	for i in 3:
		var f := Fire.new(1.9, i != 1, false)
		sea_world.add_child(f)
		f.global_position = _g(-2.0 + i * 2.4, 100.0 + i * 4.0, 2.6)
		f.spread(1.6, 0.8, 1.5)
	if not autoplay:
		await wait(0.5)
	scene_begin()
	hud.fade(0.0, 0.8 if not autoplay else 0.02)
	if not autoplay:
		var said := {"done": false}
		film([pic(at - toward * 3.4 + side * 1.5 + up * 1.9, at + toward * 40.0 + up * 3.0, at - toward * 2.7 + side * 1.1 + up * 1.85, at + toward * 40.0 + up * 3.2, 5.0, 38.0),
			pic(at + toward * 2.95 + side * 1.1 + up * 1.4, at + up * 1.36, at + toward * 2.6 + side * 0.9 + up * 1.45, at + up * 1.42, 3.6, 36.0)])
		_filmed = true
		_speak_flag("thigh", said)
		await wait(5.2)
		await _smite(achilles)
		await until(func() -> bool: return said["done"], 0.05)
		_filmed = false
	achilles.rotation.y = yaw_to(at, pa)
	await speak_over("up", [
		portrait(&"over", achilles, 4.0, 1.0, patroclus),
		portrait(&"close", achilles, 4.0, 1.0, patroclus),
		portrait(&"close", patroclus, 2.2, -1.0, achilles),
		# (The two of them before what they look at, down to the knee.)
		pic(at - toward * 4.4 - side * 0.7 + up * 1.75, at + toward * 40.0 + up * 1.2, at - toward * 7.4 - side * 0.7 + up * 2.5, at + toward * 40.0 + up * 1.4, 4.0, 40.0)])
	scene_end()
	await hud.fade(1.0, 1.6 if not autoplay else 0.02)


func side_of_hero() -> StringName:
	return player.side


## A man who only stands there, dressed in [param outfit].
func _stander(outfit: String, size: float, at: Vector3, yaw: float) -> Humanoid:
	var man := Humanoid.new()
	man.scale = Vector3.ONE * size
	add_child(man)
	man.setup(outfit, Data.characters["outfits"][outfit], 0, "")
	man.global_position = at
	man.rotation.y = yaw
	man.at_ease = true
	return man


## He strikes his thighs with both his hands (16.125).
func _smite(who: Humanoid) -> void:
	who.mood = &"fierce"
	var hands: Array[Node3D] = []
	for s: float in [-1.0, 1.0]:
		var n := Node3D.new()
		who.add_child(n)
		n.position = Vector3(s * 0.2, 1.12, -0.34)
		hands.append(n)
	who.reach_l = hands[0]
	who.reach_r = hands[1]
	for i in 2:
		var tw := create_tween().set_parallel()
		for k in 2:
			tw.tween_property(hands[k], "position", Vector3((k * 2.0 - 1.0) * 0.17, 0.74, -0.13), 0.13).set_delay(0.28).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			tw.tween_property(hands[k], "position", Vector3((k * 2.0 - 1.0) * 0.2, 1.05, -0.32), 0.35).set_delay(0.5)
		await wait(0.41)
		Sfx.play_at(&"cloth", who.global_position + Vector3(0, 0.8, 0), 6.0)
		Sfx.play_at(&"hit_head", who.global_position + Vector3(0, 0.8, 0), -14.0)
		await wait(0.5)
	who.reach_l = null
	who.reach_r = null
	for n in hands:
		n.queue_free()
