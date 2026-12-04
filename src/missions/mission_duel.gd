extends Mission
## The duel of Paris and Menelaus. Under a truce the two hosts sit down to
## watch, and Paris, who took Helen from Sparta, comes out before the wall
## to fight the man he wronged. Menelaus wears him down; when Paris is spent,
## Menelaus takes him by the helmet strap, and Aphrodite breaks the strap and
## carries him off in a cloud of mist, as easily as a mother lifts a child
## from its play.
## Source: Iliad 3.1-382 (the truce, the duel and the mist), 3.440-448.

## Paris's share of life at which he is spent, and how long he lies so before
## he rises again, having got back a little breath (and a little life).
const SPENT_AT := 0.4
const SPENT_SECONDS := 6.0
const RISE_HEAL := 0.12

var paris: Soldier
var _gp := Vector3.ZERO
var _out := Vector3.FORWARD
var _inward := Vector3.BACK
var _side := Vector3.RIGHT


func _init() -> void:
	id = "duel"
	hero = "menelaus"
	preset = "day"
	music = [&"lament", &"battle"]
	ambience = [&"battle_far", &"battle"]
	outfits = ["menelaus", "paris", "achaean", "trojan"]


func _g(p: Vector3, lift: float = 0.1) -> Vector3:
	return Vector3(p.x, TroyLayout.height(p.x, p.z) + lift, p.z)


## Spectators under the truce: they sit and watch, fight no one and are not
## fought (Iliad 3.84-94, the hosts sit down on either side).
func _spectators(roles: Array, count: int, centre: Vector3, spread: float, face: Vector3) -> void:
	var group := spawn_group(roles, count, centre, spread, yaw_to(centre, face),
		{"aware": false, "hold": true, "invulnerable": true, "civilian": true, "stance": &"idle"})
	for s in group:
		s.figure.watching = true


func prepare() -> void:
	var gate := world.gate("scaean_gate")
	_gp = gate["pos"]
	_out = (gate["normal"] as Vector3).normalized()
	_inward = -_out
	_side = Vector3(_inward.z, 0, -_inward.x)
	# The duel is fought on the open plain before the wall: Menelaus out
	# there, Paris a little nearer, and the hosts sitting back to watch.
	var at := _g(_gp + _out * 44.0)
	var duel_at := _g(_gp + _out * 26.0 + _side * 1.5)
	place_player(at, yaw_to(at, duel_at))
	paris = spawn("paris", duel_at, yaw_to(duel_at, at),
		{"aware": false, "hold": true, "oblivious": true, "damage_scale": 0.55, "engage_range": 40.0})
	_spectators(["trojan_spearman", "trojan_swordsman"], 12, _g(_gp + _inward * 7.0), 8.0, _gp + _out * 30.0)
	_spectators(["achaean_spearman", "achaean_swordsman"], 12, _g(_gp + _out * 66.0), 11.0, _gp)


## The wide shot that holds the truce: from the Achaean side, low over the
## plain, with the two men on open ground and the wall across the frame behind
## them. It runs until [method cut]; while it holds, the hero's HUD is hidden
## and his look is not his own.
func _truce_shot() -> void:
	var mid := _gp + _out * 30.0
	roll(_g(_gp + _out * 50.0 + _side * 4.0, 8.0), _g(mid, 2.0),
		_g(_gp + _out * 50.0 - _side * 8.0, 8.0), _g(mid, 2.0), 60.0, 52.0)


## Cuts to black and brings up [param picture], a shot that starts with
## [method roll], so the hero's own view never shows between two shots.
func _next(picture: Callable) -> void:
	hud.set_fade(1.0)
	cut()
	picture.call()
	hud.fade(0.0, 0.6)


## The hero has no body to film: when he speaks, the camera is his own eyes,
## held on the man he challenges.
func _hero_eyes_on_paris(seconds: float) -> void:
	var eye := player.camera.global_position
	var head := paris.figure.head_position()
	roll(eye, head, eye + _side * 0.4, head, seconds, 42.0)


## A close-up of Paris as he answers, from the hero's side of him, so the face
## he turns to the hero is the one filmed.
func _close_on_paris(seconds: float) -> void:
	var head := paris.figure.head_position()
	var toward := player.camera.global_position - head
	toward.y = 0.0
	toward = toward.normalized()
	var aside := Vector3(-toward.z, 0.0, toward.x)
	roll(head + toward * 2.2 + aside * 0.2, head, head + toward * 1.9 + aside * 0.25, head, seconds, 36.0)


func run() -> void:
	hud.set_fade(1.0)
	Sfx.music(&"lament")
	# Under the truce nobody strikes and no one walks out until the herald's
	# call: the speeches must not be cut short by a blow (Iliad 3, the oaths of the truce).
	player.move_enabled = false
	player.combat_enabled = false
	# The opening is one scene: the letterbox holds and Skip ends all of it. The
	# plain is seen only through the film's camera, and the truce is peaceful.
	scene_begin()
	Sfx.ambience(&"day")
	_truce_shot()
	await wait(0.5)
	await card(10.0)
	hud.fade(0.0, 2.5 if not autoplay else 0.1)
	mark("truce")
	# The hosts sit under the wall as the picture comes up.
	await wait(3.0)
	mark("challenge")
	# Menelaus challenges Paris, from his own eyes.
	_next(_hero_eyes_on_paris.bind(20.0))
	await speak("menelaus_1")
	# Paris answers, shot close as he speaks.
	_next(_close_on_paris.bind(20.0))
	mark("reply")
	await speak("paris_1")
	# Both men before the wall, the hosts watching, before the first blow.
	_next(_truce_shot)
	await wait(4.0)
	cut()
	scene_end()
	objective("challenge", paris)
	await wait(1.5)

	# The truce holds: only the two of them fight, and the hosts watch.
	mark("duel")
	Sfx.ambience(&"battle_far")
	objective("fight", paris)
	hud.set_boss(paris)
	paris.hold = false
	paris.aware = true
	player.move_enabled = true
	player.combat_enabled = true
	paris.engage_range = 40.0
	await until(func() -> bool:
		return not paris.is_alive() or paris.health <= paris.max_health * SPENT_AT or autoplay)
	if not paris.is_alive():
		# Paris is struck dead before he is spent. The poem does not give this
		# (Aphrodite saves him), so the scene ends on his death before the wall.
		hud.set_boss(null)
		objective("")
		scene_begin()
		await speak("menelaus_2")
		scene_end()
		await hud.fade(1.0, 2.0)
		complete(text("slain_title"), text("slain_text"), "text_slain_text")
		return

	# Spent: Paris cannot rise from the ground by his own strength, unless
	# Menelaus lets him up.
	paris.health = minf(paris.health, paris.max_health * SPENT_AT)
	var it := add_interactable(paris.global_position, "Take him by the helmet", 0.9, 3.2, 1.0)
	it.aim_cone = 1.3
	var seized := {"done": false}
	it.used.connect(func(_p: Node3D) -> void: seized["done"] = true)
	objective("seize", paris)
	var rounds := 0
	while not seized["done"]:
		rounds += 1
		paris.invulnerable = true
		paris.stagger(SPENT_SECONDS + 0.5)
		if rounds == 1:
			await speak("paris_2")
		if autoplay:
			it.interact(player)
		var t := 0.0
		while not seized["done"] and t < SPENT_SECONDS and paris.is_alive():
			it.global_position = paris.global_position + Vector3(0.0, 0.6, 0.0)
			await wait(0.1)
			t += 0.1
		if seized["done"]:
			break
		# He is not taken: he rises, breathing again, and the fight goes on.
		paris.invulnerable = false
		paris.health = minf(paris.max_health, paris.health + paris.max_health * RISE_HEAL)
		paris.stagger(0.0)
		objective("fight", paris)
		await until(func() -> bool:
			return not paris.is_alive() or paris.health <= paris.max_health * SPENT_AT or autoplay)
		if not paris.is_alive():
			break
		paris.health = minf(paris.health, paris.max_health * SPENT_AT)
		objective("seize", paris)
	it.queue_free()
	if not paris.is_alive():
		hud.set_boss(null)
		objective("")
		await hud.fade(1.0, 2.0)
		complete(text("slain_title"), text("slain_text"), "text_slain_text")
		return

	# Menelaus takes him by the helmet strap; the strap breaks, and the mist
	# takes Paris away (Iliad 3.369-382).
	paris.invulnerable = true
	paris.figure.remove_helmet()
	# The taking is a scene now: the hero cannot walk off or strike through the speeches.
	player.move_enabled = false
	player.combat_enabled = false
	hud.set_boss(null)
	objective("")
	scene_begin()
	await speak("menelaus_2")
	var env := world.atmosphere.env
	var base_fog := env.fog_density
	Sfx.play(&"thunder", -4.0)
	var mist := create_tween()
	mist.tween_property(env, "fog_density", 0.05, 1.0)
	await wait(0.8)
	paris.vanish()
	await speak("aphrodite_1")
	await speak("menelaus_3")
	scene_end()
	var clear := create_tween()
	clear.tween_property(env, "fog_density", base_fog, 3.0)
	await hud.fade(1.0, 2.5)
	complete(text("end_title"), text("end_text"))
