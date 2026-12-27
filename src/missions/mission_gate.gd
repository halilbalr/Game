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
const STRIP_OFF := 2.2
const BODY_FIGHT := 4

var andromache: Soldier
var nurse: Soldier
var astyanax: Humanoid
## Patroclus as he lies on the ground, in the armour of Achilles.
var _slain: Humanoid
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
	# The boy, "fair as a star" (Iliad 6.401), on his nurse's arm.
	astyanax = Humanoid.new()
	add_child(astyanax)
	astyanax.setup("astyanax", Data.characters["outfits"]["astyanax"], 0, "")
	astyanax.stance = &"in_arms"
	astyanax.drive = 0.6
	astyanax.global_position = nurse.global_position + Vector3(0.0, 0.8, 0.0)
	nurse.figure.hold_small(astyanax)
	# The watch on the gate and people of the town looking on.
	for sgn: float in [-1.0, 1.0]:
		spawn("trojan_spearman", _g(_gp + _inward * 3.5 + _side * sgn * 4.4), yaw_to(_gp, _gp + _inward), {"stance": &"sentry", "hold": true, "engage_range": 6.0})
	for i in 5:
		var p := _way(22.0 + i * 6.0, 2.9 if i % 2 == 0 else -2.9)
		spawn("townsman" if i % 2 == 0 else "townswoman", p, yaw_to(p, _way(22.0 + i * 6.0)), {"stance": &"idle", "invulnerable": true})
	# The Trojan line at the oak.
	_allies = spawn_group(["trojan_spearman", "trojan_swordsman", "trojan_spearman"], 10, _g(_oak + _inward * 6.0), 6.0,
		yaw_to(_gp, _oak), {"damage_scale": 0.7, "hold": true, "engage_range": 10.0})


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
## Open ground near [param from], with room on every side for the men of a
## scene and a camera: clear of the oak, of walls, and of the ranks.
func _open_ground(from: Vector3) -> Vector3:
	var space := get_world_3d().direct_space_state
	var best := _g(from, 0.02)
	var best_room := 0.0
	for r: float in [0.0, 5.0, 9.0, 13.0, 18.0]:
		for i in (1 if r == 0.0 else 8):
			var at := _g(from + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0) * r, 0.02)
			if at.distance_to(_oak) < 11.0:
				continue
			var clear := true
			for j in 8:
				var to := at + Vector3.FORWARD.rotated(Vector3.UP, TAU * j / 8.0) * 6.5
				to.y = TroyLayout.height(to.x, to.z)
				var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 1.0, 0), to + Vector3(0, 1.0, 0), 1)
				if absf(to.y - at.y) > 1.2 or not space.intersect_ray(q).is_empty():
					clear = false
					break
			if not clear:
				continue
			# How near the nearest man stands; six metres is all the room needed.
			var room := 6.0
			for s in battle.soldiers:
				if is_instance_valid(s) and s != patroclus and s.is_alive():
					room = minf(room, s.global_position.distance_to(at))
			if room >= 6.0:
				return at
			if room > best_room:
				best_room = room
				best = at
	return best


## Apollo's blow (Iliad 16.786-817). Out of the mist something strikes
## Patroclus between the shoulders: he is thrown to his knee, and the helmet
## of Achilles leaps from his head and rolls in the dust. Euphorbus runs in,
## drives a spear into his back and runs for the ranks; Patroclus gets up and
## staggers toward his own men, and Hector is before him.
func _struck_by_apollo() -> void:
	mark("apollo")
	var him := patroclus.figure
	Sfx.play(&"thunder")
	patroclus.skill = 0.3
	if autoplay:
		him.remove_helmet()
	else:
		patroclus.yield_fight(&"guard")
		patroclus.invulnerable = true
		var layer := patroclus.collision_layer
		patroclus.collision_layer = 0
		scene_begin()
		var moves: Array[Tween] = []
		var env := world.atmosphere.env
		var base_fog := env.fog_density
		var mist := create_tween()
		mist.tween_property(env, "fog_density", 0.03, 1.2)
		mist.tween_interval(9.0)
		mist.tween_property(env, "fog_density", base_fog, 5.0)
		await _the_blow(him, moves)
		await _euphorbus(him, moves)
		for tw in moves:
			tw.kill()
		# Face to face with Hector, and no way round him.
		cut()
		him.speed = 0.0
		him.stance = &"guard"
		stage_hero(patroclus, 2.8)
		patroclus.rotation.y = yaw_to(patroclus.global_position, player.global_position)
		_film_last = him
		patroclus.collision_layer = layer
		patroclus.invulnerable = false
	patroclus.health = minf(patroclus.health, patroclus.max_health * 0.26)
	objective("patroclus", patroclus)
	await speak("hector_4")
	patroclus.resume_fight()
	scene_end()
	player.look_toward(him.head_position())


## The first part of [method _struck_by_apollo]: he comes on through the
## mist, is struck, and the helmet rolls.
func _the_blow(him: Humanoid, moves: Array[Tween]) -> void:
	var at := _open_ground(patroclus.global_position)
	var ahead := _inward
	var aside := ahead.cross(Vector3.UP)
	var up := Vector3.UP
	var line := maxf(_line_seconds("apollo_strike", 12.0), 11.0)
	patroclus.global_position = _g(at - ahead * 1.9, 0.02)
	patroclus.rotation.y = yaw_to(at, at + ahead)
	him.speed = 1.3
	him.stride = Vector2(0.0, 1.0)
	var on := create_tween()
	moves.append(on)
	on.tween_property(patroclus, "global_position", at, 3.4 + 0.7)
	_next(func() -> void: roll(at + ahead * 5.6 + aside * 1.5 + up * 0.5, at + up * 1.35,
		at + ahead * 4.2 + aside * 1.2 + up * 0.6, at + up * 1.45, 3.6, 40.0))
	var said := {"done": false}
	_speak_flag("apollo_strike", said)
	await wait(3.4)
	# From the side, and then the blow.
	cut()
	roll(at + aside * 3.7 + ahead * 1.2 + up * 1.1, at + ahead * 0.5 + up * 1.15,
		at + aside * 3.3 + ahead * 1.5 + up * 0.8, at + ahead * 0.9 + up * 0.8, 3.6, 42.0)
	await wait(0.7)
	him.speed = 0.0
	him.mood = &"pain"
	him.flinch(1.5, 0.3, &"body")
	Sfx.play_at(&"helmet", at + up * 1.6)
	Sfx.play_at(&"thunder", at, 2.0)
	Impact.dust(battle, at - ahead * 0.4 + up * 1.2, 1.3)
	var down := _g(at + ahead * 1.0, 0.02)
	var thrown := create_tween()
	moves.append(thrown)
	thrown.tween_property(patroclus, "global_position", down, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var helmet := _roll_helmet(him, ahead)
	# The strap breaks, and the shield falls from his shoulders (16.802-803).
	him.drop_shield(-ahead * 1.0 - aside * 1.4)
	await wait(0.2)
	him.stance = &"spent"
	await wait(0.25)
	Impact.dust(battle, down + up * 0.1, 1.1)
	Sfx.play_at(&"fall", down)
	await wait(2.0)
	if helmet != null and is_instance_valid(helmet):
		# Low by the helmet in the dust, and him on his knee behind it.
		var h := _g(helmet.global_position, 0.0)
		var back := (down - h).normalized()
		cut()
		roll(h - back * 1.9 + back.cross(up) * 0.5 + up * 0.62, h + back * 0.9 + up * 0.36,
			h - back * 1.6 + back.cross(up) * 0.35 + up * 0.55, h + back * 0.9 + up * 0.42, 2.8, 36.0)
		await wait(2.6)
	# His face: the eyes swim.
	cut()
	var head := him.head_position()
	roll(head + ahead * 1.25 + aside * 0.4 - up * 0.42, head - up * 0.03, head + ahead * 1.05 + aside * 0.25 - up * 0.4, head - up * 0.02,
		maxf(line - 8.0, 3.0), 30.0)
	await until(func() -> bool: return said["done"], 0.05)


## The helmet of Achilles struck from his head: it flies on before him, and
## bounces and rolls until the dust stops it.
func _roll_helmet(him: Humanoid, ahead: Vector3) -> RigidBody3D:
	var worn := him.take_helmet(self)
	if worn == null:
		return null
	var rb := RigidBody3D.new()
	rb.collision_layer = 0
	rb.collision_mask = 1
	rb.mass = 1.5
	rb.angular_damp = 1.2
	rb.linear_damp = 0.25
	var cs := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.15
	cs.shape = ball
	rb.add_child(cs)
	add_child(rb)
	var fit := worn.global_transform
	rb.global_transform = Transform3D(fit.basis.orthonormalized(), him.head_position())
	# The shape's middle is the helmet's, not the neck it was modelled on.
	worn.reparent(rb)
	worn.position -= rb.to_local(worn.to_global(worn.mesh.get_aabb().get_center()))
	rb.linear_velocity = ahead * 3.4 + Vector3.UP * 2.0
	rb.angular_velocity = ahead.cross(Vector3.UP) * -9.0 + Vector3.UP * 2.0
	get_tree().create_timer(120.0).timeout.connect(rb.queue_free)
	return rb


## The second part: Euphorbus, son of Panthous, a spear in the back and away.
func _euphorbus(him: Humanoid, moves: Array[Tween]) -> void:
	var at := patroclus.global_position
	var ahead := _inward
	var aside := ahead.cross(Vector3.UP)
	var up := Vector3.UP
	var line := maxf(_line_seconds("euphorbus", 8.0), 7.5)
	var holder := Node3D.new()
	add_child(holder)
	var from := _g(at - ahead * 9.0 + aside * 1.2, 0.0)
	var strike := _g(at - ahead * 1.65 + aside * 0.12, 0.0)
	holder.global_position = from
	holder.rotation.y = yaw_to(from, at)
	var man := Humanoid.new()
	holder.add_child(man)
	man.setup("trojan", Data.characters["outfits"]["trojan"], 5, "spear")
	man.stance = &"guard"
	man.speed = 5.2
	man.stride = Vector2(0.0, 1.0)
	var run := create_tween()
	moves.append(run)
	run.tween_property(holder, "global_position", strike, 1.7)
	# Low before Patroclus on his knee, and the man coming up behind him.
	cut()
	roll(at + ahead * 2.5 - aside * 1.7 + up * 0.75, at - ahead * 0.7 + up * 1.0,
		at + ahead * 2.1 - aside * 1.5 + up * 0.8, at - ahead * 0.4 + up * 1.0, 3.9, 44.0)
	var said := {"done": false}
	_speak_flag("euphorbus", said)
	await wait(1.7)
	man.speed = 0.0
	man.attack(&"thrust", 0.22, 0.12, 0.5)
	await wait(0.3)
	var wound := at - ahead * 0.12 + up * 0.95
	him.flinch(1.5, 0.0, &"body")
	him.bloody(wound, 0.3)
	Blood.spray(battle, wound, -ahead + up * 0.3, 1.5)
	Sfx.play_at(&"stab", wound)
	man.bloody_weapon(0.4)
	await wait(0.55)
	# He pulls it out and runs.
	var off := _g(at - ahead * 16.0 - aside * 5.0, 0.0)
	var away := create_tween()
	moves.append(away)
	away.tween_property(holder, "rotation:y", holder.rotation.y + wrapf(yaw_to(strike, off) - holder.rotation.y, -PI, PI), 0.3)
	away.tween_callback(func() -> void: man.speed = 5.6)
	away.tween_property(holder, "global_position", off, 2.9)
	get_tree().create_timer(6.0).timeout.connect(holder.queue_free)
	await wait(1.1)
	# Up again, and one foot before the other toward his own men.
	cut()
	him.stance = &"wounded"
	him.stride = Vector2(0.0, 1.0)
	him.speed = 0.75
	var home := _g(at + _out * 3.0 + aside * 0.6, 0.02)
	patroclus.rotation.y = yaw_to(at, home)
	var stagger := create_tween()
	moves.append(stagger)
	stagger.tween_property(patroclus, "global_position", home, 4.2)
	roll(home + _out * 3.0 + aside * 0.9 + up * 1.15, at + _out * 0.8 + up * 1.35,
		home + _out * 1.9 + aside * 0.6 + up * 1.3, home + up * 1.5, maxf(line - 3.6, 3.8), 36.0)
	for i in 3:
		await wait(1.05)
		him.flinch(0.45, 0.4 if i % 2 == 0 else -0.4, &"legs")
	await until(func() -> bool: return said["done"], 0.05)


## Patroclus dying at Hector's feet (Iliad 16.843-861): raised on an elbow, he
## says who killed him and who will come for Hector.
func _last_words() -> void:
	mark("last_words")
	if autoplay:
		for key: String in ["patroclus_2", "patroclus_3", "hector_5"]:
			await speak(key)
		return
	# He falls, and the picture goes with him.
	await wait(1.6)
	hud.set_fade(1.0)
	scene_begin()
	var at := _open_ground(patroclus.global_position)
	var holder := Node3D.new()
	add_child(holder)
	holder.global_position = _g(at, 0.0)
	var toward := player.global_position - at
	toward.y = 0.0
	toward = toward.normalized() if toward.length() > 0.5 else _inward
	# On his back, his feet to the man he looks up at.
	holder.rotation.y = yaw_to(at, at + toward)
	var look: Dictionary = (Data.characters["outfits"]["patroclus"] as Dictionary).duplicate(true)
	look["helmet"] = "none"
	look["shield"] = "none"
	var him := Humanoid.new()
	him.scale = patroclus.figure.scale
	holder.add_child(him)
	him.setup("patroclus", look, 0, "")
	him.stance = &"dying"
	_slain = him
	patroclus.global_position = at
	patroclus.visible = false
	place_player(_g(at + toward * 1.9, 0.05), yaw_to(at + toward * 1.9, at))
	await wait(0.15)
	him.bloody(him.body_point(Vector3(0.05, 0.16, -0.13)), 0.26)
	Blood.pool(battle, holder.global_position)
	hud.fade(0.0, 0.8)
	await speak("patroclus_2")
	await speak("patroclus_3")
	# The head sinks back, and the eyes close.
	var head := him.head_position()
	cut()
	roll(head + toward * 0.5 + toward.cross(Vector3.UP) * 1.5 + Vector3(0, 0.75, 0), head,
		head + toward * 0.4 + toward.cross(Vector3.UP) * 1.9 + Vector3(0, 1.5, 0), head, 3.4, 34.0)
	await wait(0.7)
	him.stance = &"lie"
	him.sleeping = true
	await wait(2.3)
	cut()
	him.lie_dead(false)
	await speak("hector_5")
	scene_end()


## What Hector does with his bare head (6.466-484), before everyone's eyes:
## the helmet set shining on the ground, the boy taken, kissed and swung up in
## his arms, the prayer over him, and the child laid in his mother's arms.
func _with_his_son() -> void:
	var up := Vector3.UP
	var hector := hero_figure()
	var crest := ""
	var helmet: Node3D = null
	var ground := Marker3D.new()
	add_child(ground)
	stage_hero(nurse, 1.5)
	var here := player.global_position
	var ahead := (nurse.global_position - here).normalized()
	var right := ahead.cross(up)
	ground.global_position = _g(here + ahead * 0.5 + right * 0.42)
	var arms: Node3D = null
	if hector != null:
		crest = str(hector.look.get("helmet", "none"))
		helmet = hector.take_helmet(self)
		# His hands are free: the spear stands in the earth, the shield against it.
		arms = hector.lay_by_arms(self, Transform3D(Basis(up, player.rotation.y - 0.5), _g(here - ahead * 0.55 + right * 0.95)))
	var her := nurse.global_position
	var mother := andromache.global_position
	# He sets it down; the boy looks round at the bare face he knows.
	astyanax.mood = &"glad"
	create_tween().tween_property(astyanax, "drive", 1.0, 1.4 if not autoplay else 0.01)
	andromache.figure.hear(&"glad", 6.0)
	nurse.figure.hear(&"glad", 6.0)
	var told := {"done": false}
	_say_over_film("laugh", [
		pic(here + ahead * 1.5 + right * 1.9 + up * 1.0, here + ahead * 0.45 + up * 0.95,
			here + ahead * 1.3 + right * 1.7 + up * 0.75, ground.global_position + up * 0.35, 2.6, 40.0),
		pic(here + ahead * 0.25 - right * 0.35 + up * 1.62, her + up * 1.32, here + ahead * 0.45 - right * 0.3 + up * 1.58, her + up * 1.36, 2.2, 30.0),
		pic(here + ahead * 0.9 - right * 2.6 + up * 1.5, her - ahead * 0.35 + up * 1.35,
			here + ahead * 1.0 - right * 2.2 + up * 1.55, her - ahead * 0.35 + up * 1.4, 3.0, 36.0),
	], told)
	await act_out(hector, &"set_down", ground, helmet)
	if helmet != null:
		helmet.global_transform = Transform3D(Basis(up, player.rotation.y + 0.5).scaled(helmet.global_basis.get_scale()), ground.global_position + up * 0.02)
	await wait(0.4)
	# To his son, and the boy is lifted off her arm.
	stage_hero(nurse, 0.86)
	if not autoplay and not _skipping:
		get_tree().create_timer(Handwork.contact(&"take_child")).timeout.connect(nurse.figure.hold_small.bind(null))
	await act_out(hector, &"take_child", nurse.figure.handhold(&"breast"), astyanax)
	nurse.figure.stance = &"idle"
	await act_out(hector, &"dandle", null, astyanax)
	await until(func() -> bool: return told["done"] or autoplay)
	# The prayer, the boy held up before the gods.
	if hector != null and not autoplay and not _skipping:
		hector.perform(&"uphold", null, astyanax)
	here = player.global_position
	await speak_over("prayer", [
		pic(here + ahead * 1.7 - right * 1.2 + up * 1.1, here + ahead * 0.25 + up * 1.85, here + ahead * 1.4 - right * 1.5 + up * 0.9, here + ahead * 0.25 + up * 1.95, 5.0, 36.0),
		pic(here - ahead * 0.55 + right * 0.75 + up * 1.75, here + ahead * 0.45 + up * 1.9, here - ahead * 0.5 + right * 0.6 + up * 1.7, here + ahead * 0.45 + up * 1.95, 4.0, 34.0),
		portrait(&"close", andromache.figure, 2.5, 1.0),
	])
	# "He laid his child in his dear wife's arms" (6.482).
	stage_hero(andromache, 0.86)
	andromache.figure.stance = &"hold_child"
	here = player.global_position
	ahead = (mother - here).normalized()
	right = ahead.cross(up)
	if not autoplay and not _skipping:
		film([pic(here + ahead * 0.5 + right * 2.5 + up * 1.5, here + ahead * 0.43 + up * 1.35, here + ahead * 0.5 + right * 2.1 + up * 1.5, here + ahead * 0.43 + up * 1.4, 4.0, 34.0)])
		get_tree().create_timer(Handwork.contact(&"give_child")).timeout.connect(andromache.figure.hold_small.bind(astyanax))
	await act_out(hector, &"give_child", andromache.figure.handhold(&"breast"), astyanax)
	if andromache.figure.small_child() == null:
		nurse.figure.hold_small(null)
		andromache.figure.hold_small(astyanax)
	andromache.figure.stance = &"hold_child"
	nurse.figure.stance = &"idle"
	astyanax.drive = 0.7
	# (Laughing through her tears, 6.484.)
	andromache.figure.hear(&"warm", 4.0)
	stage_hero(andromache, 1.5)
	await speak("fate")
	if hector != null:
		hector.end_deed()
		# He takes up the helmet again, and is Hector of the shining helm.
		if not autoplay and not _skipping:
			film([pic(here + ahead * 0.9 + right * 1.6 + up * 1.35, here + up * 1.5, here + ahead * 1.1 + right * 1.2 + up * 1.5, here + up * 1.6, 2.0, 32.0)])
		await act_out(hector, &"don", null, helmet)
		hector.wear_helmet(crest, helmet)
		hector.take_up_arms(arms)
	elif helmet != null:
		helmet.queue_free()
	ground.queue_free()


## Speaks [param key] over [param pictures] while the story goes on;
## [param state]["done"] turns true when it has been said.
func _say_over_film(key: String, pictures: Array, state: Dictionary) -> void:
	await speak_over(key, pictures)
	state["done"] = true


func _strip_armour() -> void:
	var body := patroclus.global_position if is_instance_valid(patroclus) else _g(_oak)
	var strip := add_interactable(body + Vector3(0, 0.3, 0), text("strip_prompt"), 0.0, 3.0, 0.0, &"strip")
	var spoil: Dictionary = {}
	if is_instance_valid(_slain):
		strip.hands_at = _slain.handhold(&"breast")
		spoil = _slain.look
		player.viewmodel.spoils = spoil
		# The same man without it, lying as he lies, for when it is lifted off.
		var look: Dictionary = (Data.characters["outfits"]["patroclus"] as Dictionary).duplicate(true)
		for piece: String in ["helmet", "shield", "armor"]:
			look[piece] = ["none"]
		look["greaves"] = [false]
		var bare := Humanoid.new()
		bare.scale = _slain.scale
		_slain.get_parent().add_child(bare)
		bare.setup("patroclus", look, 0, "")
		bare.lie_dead(false)
		bare.visible = false
		strip.begun.connect(func(_p: Node3D) -> void:
			get_tree().create_timer(HANDS_UP + STRIP_OFF).timeout.connect(func() -> void:
				bare.visible = true
				_slain.visible = false))
	objective("strip", strip)
	await used(strip)
	strip.queue_free()
	hud.set_objective("")
	await wait(Handwork.seconds(&"strip") - Handwork.contact(&"strip"))
	if not spoil.is_empty():
		# The armour of Achilles, laid by on the ground.
		var laid := MeshInstance3D.new()
		laid.mesh = FigureMesh.torso(spoil, Mats.all())
		add_child(laid)
		var by := player.global_position + player.global_basis.x * 0.62 - player.global_basis.z * 0.25
		laid.global_transform = Transform3D(Basis(Vector3.UP, player.rotation.y + 0.4) * Basis(Vector3.RIGHT, -PI * 0.5 + 0.12), _g(by, 0.15))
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
	stage_hero(nurse, 1.5)
	# "He shrank back crying against the bosom of his nurse" (6.467).
	astyanax.mood = &"afraid"
	create_tween().tween_property(astyanax, "drive", 0.0, 0.5 if not autoplay else 0.01)
	await speak("child")
	scene_end()
	player.look_toward(nurse.global_position + Vector3(0, 1.3, 0))
	var helm := add_interactable(nurse.global_position, text("helmet_prompt"), 0.0, 6.0, 1.2, &"doff")
	objective("helmet", nurse)
	mark("helmet")
	await used(helm)
	helm.queue_free()
	hud.set_objective("")
	scene_begin()
	await _with_his_son()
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
		await _struck_by_apollo()
	await all_dead([patroclus])
	hud.set_boss(null)
	hud.set_objective("")
	Sfx.music(&"lament")
	await _last_words()
	await _strip_armour()
	await hud.fade(1.0, 2.5)
	complete(text("end_title"), text("end_text"))
