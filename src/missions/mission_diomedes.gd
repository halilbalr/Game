extends Mission
## Diomedes' day. Athena takes the mist from his eyes, so that he can tell a
## god from a man, and fills him with her strength: the men on the plain give
## way before him. Pandarus has hit him from the Trojan line with an arrow,
## which Sthenelus drew, and goes on shooting till he is killed. Aeneas comes
## out to stand over the body; Diomedes throws a stone at him that no two men
## could lift, and Aphrodite spreads her robe over her son and carries him out
## of the fight in a cloud of mist. Athena bids Diomedes not to fight the gods,
## and he goes back to his own lines.
## Sources: Iliad 5.1-8 (Athena's gift), 5.95-113 (the arrow), 5.121-132 (the
## mist taken from his eyes), 5.290-310 (Pandarus, Aeneas, the stone), 5.311-432
## (Aphrodite, the warning against the gods).

## The meter Athena fills at the start: half of a day's glory.
const ATHENA_GIFT := 0.5
## Aeneas is lifted away in the mist when he is this far spent.
const SPENT_AT := 0.35
## How far off (m) Aeneas stands from the man who throws the stone, and how
## long (s) it is in the air.
const STONE_THROW := 5.2
const STONE_FLIES := 0.42
## Nobody stands nearer (m) than this to the line between them.
const LANE := 3.4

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
	outfits = ["diomedes", "achaean", "trojan", "pandarus", "aeneas", "aphrodite"]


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
		{"hold": true, "engage_range": 60.0, "quarry": player})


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
	await _the_arrow()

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
	await _the_bow_that_failed()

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
	hud.set_boss(null)
	hud.set_objective("")
	if aeneas.is_alive():
		aeneas.health = minf(aeneas.health, aeneas.max_health * SPENT_AT)
		await _the_stone()
		await _the_goddess()

	# Back to the lines: the day is his, and the gods are not for him to fight.
	mark("withdraw")
	objective("withdraw", _home)
	await reach(_home, 8.0)
	hud.set_objective("")
	await hud.fade(1.0, 2.5)
	complete(text("end_title"), text("end_text"))


# --- the arrow -------------------------------------------------------------------

## Level, from [param a] toward [param b].
static func _toward(a: Vector3, b: Vector3) -> Vector3:
	return Vector3(b.x - a.x, 0.0, b.z - a.z).normalized()


## Pandarus draws his bow on the son of Tydeus and hits him by the right
## shoulder; "Sthenelus leapt to the ground, and stood beside him, and drew the
## swift arrow clean through his shoulder" (Iliad 5.95-113).
func _the_arrow() -> void:
	mark("arrow")
	var up := Vector3.UP
	var archer := pandarus.figure
	var at := pandarus.global_position
	var to := player.global_position
	var line := _toward(at, to)
	var aside := line.cross(up)
	pandarus.rotation.y = yaw_to(at, to)
	pandarus.yield_fight(&"guard")
	player.rotation.y = yaw_to(to, at)
	scene_begin()
	var me := hero_figure()
	if autoplay or me == null or archer.bow == null:
		scene_end()
		pandarus.resume_fight()
		return
	double.stand()
	archer.bow.lower()
	var chest := to + up * 1.35
	archer.mood = &"scornful"
	await speak_over("pandarus_1", [
		pic(at + line * 2.1 - aside * 1.5 + up * 1.2, at + up * 1.3, at + line * 1.7 - aside * 1.0 + up * 1.45, at + up * 1.45, 1.1, 34.0),
		pic(at - line * 1.2 + aside * 0.6 + up * 1.85, chest, at - line * 1.0 + aside * 0.55 + up * 1.8, chest, 0.9, 28.0),
	])
	# The bow comes up, and the string back to his breast (4.122-124).
	archer.bow.aim_at(chest)
	film([pic(at + line * 1.25 - aside * 1.35 + up * 1.4, at + line * 0.1 + up * 1.45, at + line * 0.95 - aside * 1.05 + up * 1.48, at + line * 0.05 + up * 1.5, 2.4, 34.0)])
	Sfx.play_at(&"bow_draw", at + up * 1.4)
	var draw := create_tween()
	draw.tween_interval(0.5)
	draw.tween_property(archer.bow, "drawn", 1.0, 1.35).set_trans(Tween.TRANS_SINE)
	await wait(2.25)
	var wound := me.body_point(Vector3(0.15, 0.40, -0.12))
	var from := archer.bow.loose()
	archer.bow.lower()
	Sfx.play_at(&"bow_loose", from, 2.0)
	var way := (wound - from).normalized()
	var arrow := _shaft()
	arrow.global_transform = Transform3D(Basis.looking_at(way), from)
	cut()
	# It goes like a wasp, and the picture with it.
	film([pic(from - way * 1.3 + up * 0.22 + aside * 0.16, from + way * 3.0, from - way * 1.0 + up * 0.2 + aside * 0.14, from + way * 3.0, 0.75, 54.0, {"follow": arrow, "carry": arrow, "tight": true})])
	var fly := create_tween()
	fly.tween_property(arrow, "global_position", wound - way * (ARROW_HALF - 0.09), 0.7)
	await fly.finished
	cut()
	Sfx.play_at(&"stab", wound)
	arrow.reparent(me.handhold(&"shoulder"))
	me.flinch(1.4, 0.7, &"body")
	me.mood = &"pain"
	me.bloody(wound, 0.13)
	Blood.spray(battle, wound, -way * 0.5 + up * 0.25, 1.0)
	film([pic(to - line * 1.9 + aside * 0.9 + up * 1.5, to + up * 1.4, to - line * 1.6 + aside * 0.8 + up * 1.5, to + up * 1.38, 1.6, 32.0)])
	await wait(1.5)
	archer.mood = &"glad"
	await speak_over("pandarus_2", [portrait(&"medium", archer, 1.0, -1.0)])
	await _drawn_out(me, arrow, way)
	scene_end()
	pandarus.resume_fight()


const ARROW_HALF := 0.36


func _shaft() -> MeshInstance3D:
	var arrow := MeshInstance3D.new()
	arrow.mesh = Gear.weapon_mesh("arrow", Mats.all())
	add_child(arrow)
	return arrow


## Sthenelus at his side draws the arrow out of him.
func _drawn_out(me: Humanoid, arrow: Node3D, way: Vector3) -> void:
	var up := Vector3.UP
	var to := player.global_position
	var line := Vector3(way.x, 0.0, way.z).normalized()
	var aside := line.cross(up)
	var friend := _line[0]
	var by := _g(to - line * 0.42 - aside * 0.62, 0.0)
	friend.yield_fight(&"idle")
	friend.figure.called = "Sthenelus"
	friend.global_position = by
	friend.rotation.y = yaw_to(by, to + aside * 0.1)
	friend.figure.slung = true
	friend.figure.set_weapon("")
	friend.figure.look_point = me.body_point(Vector3(0.15, 0.40, -0.12))
	friend.figure.mood = &"stern"
	await speak_over("sthenelus", [portrait(&"close", me, 1.0, 1.0)])
	var tail := Marker3D.new()
	arrow.add_child(tail)
	tail.position = Vector3(0.0, 0.0, ARROW_HALF * 0.55)
	friend.figure.reach_r = tail
	friend.figure.reach_weight = 1.0
	var wound := me.body_point(Vector3(0.15, 0.40, -0.12))
	film([pic(wound - line * 1.15 + aside * 0.75 + up * 0.18, wound, wound - line * 0.95 + aside * 0.6 + up * 0.12, wound, 3.0, 30.0)])
	await wait(1.1)
	Sfx.play_at(&"effort", wound, -4.0)
	arrow.reparent(self)
	var out := create_tween()
	out.tween_property(arrow, "global_position", arrow.global_position - way * 0.42 - up * 0.06, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await wait(0.32)
	me.flinch(0.9, 0.4, &"body")
	Sfx.play_at(&"stab", wound, -6.0)
	Blood.spray(battle, wound, -way * 0.4 + up * 0.3, 1.2)
	me.bloody(wound, 0.16)
	await wait(0.9)
	friend.figure.reach_r = null
	friend.figure.reach_weight = 0.0
	var falls := create_tween()
	falls.tween_property(arrow, "global_position", _g(arrow.global_position, 0.03), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await wait(0.4)
	me.mood = &"stern"
	friend.figure.look_point = null
	friend.figure.slung = false
	friend.arm("spear")
	friend.resume_fight()


## Pandarus lies where his bow has brought him (5.290-296).
func _the_bow_that_failed() -> void:
	scene_begin()
	var up := Vector3.UP
	var a := _g(pandarus.global_position, 0.0)
	var line := _toward(a, player.global_position)
	var aside := line.cross(up)
	if player.global_position.distance_to(a) < 7.0:
		var at := _g(a + line * 2.3)
		place_player(at, yaw_to(at, a))
	var me := hero_figure()
	if me == null:
		await speak("diomedes_2")
	else:
		await speak_over("diomedes_2", [
			pic(a - line * 2.4 + aside * 1.1 + up * 0.35, a + line * 1.4 + up * 1.0, a - line * 2.2 + aside * 0.9 + up * 0.5, a + line * 1.6 + up * 1.2, 1.0, 40.0),
			portrait(&"close", me, 1.0, 1.0),
		])
	scene_end()


# --- the stone -------------------------------------------------------------------

## "The son of Tydeus took up a stone in his hand, a great deed, which no two
## men could carry, such as men are now; and he swung it easily, and alone. With
## it he struck Aeneas on the hip" (5.302-310).
func _the_stone() -> void:
	mark("stone")
	var up := Vector3.UP
	aeneas.yield_fight(&"guard")
	aeneas.invulnerable = true
	scene_begin()
	stage_hero(aeneas, STONE_THROW)
	var a := aeneas.global_position
	var at := player.global_position
	var line := _toward(at, a)
	var aside := line.cross(up)
	aeneas.rotation.y = yaw_to(a, at)
	_clear_the_lane(at - line * 2.0, a + line * 2.0)
	var him := aeneas.figure
	var stone := MeshInstance3D.new()
	stone.mesh = Tools.mesh(&"stone")
	add_child(stone)
	stone.global_transform = Transform3D(Basis(up, yaw_to(at, a)), _g(at + line * 0.72, 0.16))
	var s := stone.global_position
	# The stone, the man who sees it, and the one it is for. What the poet says
	# of it is said while he does it.
	film([
		pic(s + line * 1.5 - aside * 0.8 + up * 0.10, s + up * 0.22, s + line * 1.9 - aside * 1.0 + up * 0.35, at + up * 1.3, 2.0, 52.0),
		pic(at - line * 1.5 + aside * 0.9 + up * 1.7, a + up * 1.1, at - line * 1.2 + aside * 0.75 + up * 1.6, a + up * 1.1, 1.5, 36.0),
	])
	await wait(3.5 if not autoplay else 0.05)
	scene_end()
	# (Nobody comes between while he stoops for it.)
	battle.staging = true
	player.move_enabled = false
	player.combat_enabled = false
	player.look_toward(s)
	var take := add_interactable(s, text("stone_prompt"), 0.0, 3.2, 0.0, &"hurl_stone", stone)
	# (From here on the stone is the one in his hands.)
	take.begun.connect(func(_p: Node3D) -> void: stone.visible = false)
	# His eyes go to the man when he has it up.
	take.begun.connect(func(_p: Node3D) -> void: player.eyes_go(a + up * 0.9, 1.55))
	var told := {"done": false}
	take.begun.connect(func(_p: Node3D) -> void: _speak_flag("stone", told))
	objective("stone", take)
	await used(take)
	# Out of his hands.
	take.queue_free()
	hud.set_objective("")
	var from := player.eye_position() + line * 0.75 + up * 0.05
	var hip := him.body_point(Vector3(0.12, -0.12, -0.12))
	stone.visible = true
	stone.global_position = from
	Sfx.play_at(&"whoosh_throw", from)
	player.look_toward(a + up * 0.9)
	var flies := create_tween()
	flies.tween_method(func(k: float) -> void:
		stone.global_position = from.lerp(hip, k) + up * 0.35 * sin(PI * k)
		stone.rotate_object_local(Vector3.RIGHT, 0.12), 0.0, 1.0, STONE_FLIES if not autoplay else 0.02)
	await flies.finished
	Sfx.play_at(&"hit_head", hip, 2.0)
	Sfx.play_at(&"grunt", hip)
	Impact.dust(battle, hip, 0.9)
	player.jar(0.2)
	him.flinch(1.5, 0.8, &"legs")
	him.mood = &"pain"
	him.bloody(hip, 0.14)
	var ground := _g(a + line * 0.35 + aside * 0.5, 0.15)
	var drops := create_tween()
	drops.tween_property(stone, "global_position", ground, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	drops.tween_callback(func() -> void: Sfx.play_at(&"knock", ground, 2.0))
	# "And he fell on his knees, and stayed so, and leaned on the earth with
	# his strong hand; and dark night covered his eyes" (5.309-310).
	await wait(0.25)
	him.drop_shield(line * 1.2 - aside * 1.6)
	him.stance = &"spent"
	Sfx.play_at(&"fall", a, -3.0)
	Impact.dust(battle, a + up * 0.1, 0.8)
	await wait(0.9)
	# The rest of what is told of it is heard over the man on his knees. (The
	# scene goes on into the next.)
	scene_begin()
	film([pic(a - line * 2.7 + aside * 1.3 + up * 0.55, a + up * 0.8, a - line * 2.0 + aside * 0.95 + up * 0.7, a + up * 0.85, 7.0, 36.0, {"lit": him})])
	await until(func() -> bool: return told["done"], 0.05)


## Those who fight between [param a] and [param b] go to the sides of it.
func _clear_the_lane(a: Vector3, b: Vector3) -> void:
	var line := _toward(a, b)
	var aside := line.cross(Vector3.UP)
	for s: Soldier in battle.soldiers:
		if s == aeneas or not s.is_alive() or s.civilian:
			continue
		var way := s.global_position - a
		var along := clampf(way.dot(line), 0.0, a.distance_to(b))
		var off := way.dot(aside)
		if absf(way.dot(line) - along) > 1.5 or absf(off) > LANE:
			continue
		s.global_position = _g(a + line * along + aside * (LANE + 0.6 + fmod(along, 1.3)) * (1.0 if off >= 0.0 else -1.0))


## "And now Aeneas would have died there, if his mother had not marked it,
## Aphrodite, daughter of Zeus. About her dear son she threw her white arms, and
## before him she spread a fold of her shining robe" (5.311-317).
func _the_goddess() -> void:
	mark("goddess")
	var up := Vector3.UP
	var him := aeneas.figure
	var a := aeneas.global_position
	var at := player.global_position
	var line := _toward(at, a)
	var aside := line.cross(up)
	scene_begin()
	var env := world.atmosphere.env
	var base_fog := env.fog_density
	var mother := Node3D.new()
	add_child(mother)
	var goddess := Humanoid.new()
	goddess.scale = Vector3.ONE * 1.04
	mother.add_child(goddess)
	goddess.setup("aphrodite", Data.characters["outfits"]["aphrodite"], 0, "")
	goddess.called = "Aphrodite"
	goddess.watching = false
	goddess.mood = &"sad"
	var stand := _g(a + line * 0.62 + aside * 0.08, 0.0)
	mother.rotation.y = yaw_to(stand, at)
	mother.global_position = stand + line * 2.6 + up * 2.0
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.86, 0.74)
	glow.light_energy = 1.4
	glow.omni_range = 6.0
	glow.shadow_enabled = false
	mother.add_child(glow)
	glow.position = Vector3(0.0, 1.9, 0.5)
	var robe := MeshInstance3D.new()
	robe.mesh = Tools.mesh(&"robe")
	robe.visible = false
	add_child(robe)
	Sfx.play(&"thunder", -8.0)
	var quick := 0.05 if autoplay else 1.0
	var mist := create_tween()
	mist.tween_property(env, "fog_density", 0.045, 2.2 * quick)
	# Down out of the air to him.
	var comes := create_tween()
	comes.tween_property(mother, "global_position", stand, 2.4 * quick).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	# Borne on the air, both hands going out to him, until her feet are on the earth.
	goddess.stance = &"drift"
	goddess.drive = 0.55
	comes.tween_callback(func() -> void:
		if is_instance_valid(goddess):
			goddess.stance = &"idle"
			goddess.drive = 0.0)
	goddess.look_point = a + up * 0.8
	var spreads := func() -> void:
		await wait(2.5)
		if _skipping or not is_instance_valid(goddess):
			return
		robe.visible = true
		goddess.perform(&"spread_robe", null, robe)
		Sfx.play_at(&"cloth", stand + up)
		await wait(3.2)
		if _skipping or not is_instance_valid(goddess):
			return
		var thick := create_tween()
		thick.tween_property(env, "fog_density", 0.6, 2.4)
	if not autoplay:
		spreads.call()
	await speak_over("aphrodite_1", [
		pic(a - line * 2.6 - aside * 1.5 + up * 0.9, a + line * 0.8 + up * 1.5, a - line * 2.2 - aside * 1.2 + up * 0.95, a + line * 0.4 + up * 1.15, 1.0, 40.0),
		pic(a - line * 1.5 + aside * 1.0 + up * 1.25, a + line * 0.45 + up * 1.15, a - line * 1.35 + aside * 0.8 + up * 1.2, a + line * 0.4 + up * 1.1, 1.0, 38.0),
		pic(at - line * 1.6 - aside * 0.8 + up * 1.75, a + up * 1.0, at - line * 1.9 - aside * 0.9 + up * 1.8, a + up * 1.0, 1.0, 38.0),
	])
	# Gone, both of them, when it lifts.
	aeneas.vanish()
	mother.queue_free()
	robe.queue_free()
	mist.kill()
	env.fog_density = 0.3
	var clear := create_tween()
	clear.tween_property(env, "fog_density", base_fog, 3.0 * quick)
	await speak("athena_2")
	await speak("diomedes_3")
	scene_end()
	battle.staging = false
	player.move_enabled = true
	player.combat_enabled = true
