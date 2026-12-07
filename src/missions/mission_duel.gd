extends Mission
## The duel of Paris and Menelaus. Under a truce the two hosts sit down to
## watch, and Paris, who took Helen from Sparta, comes out before the wall
## to fight the man he wronged. They cast their spears: Paris's is turned on
## Menelaus's shield, and Menelaus, after a prayer to Zeus, drives his through
## Paris's shield and corselet, but Paris swerves aside. They fight with the
## sword until Menelaus's blade shatters on the ridge of Paris's helmet; then
## Menelaus takes him by the horsehair crest and drags him toward the
## Achaeans, the strap choking him, until Aphrodite breaks it, and he is left
## with the empty helmet. He flings it to his comrades and springs back with a
## spear, but the goddess snatches Paris away in thick mist.
## Source: Iliad 3.1-382 (the truce, the duel and the mist), 3.449-460.
##
## The duel's numbers are in assets/data/missions/duel.json "tuning" (see
## [method _tune] and design/game-brief.md, "The duel").

var paris: Soldier
var _gp := Vector3.ZERO
var _out := Vector3.FORWARD
var _inward := Vector3.BACK
var _side := Vector3.RIGHT
## The two hosts who watch, for their cheers.
var _achaeans: Array[Soldier] = []
var _trojans: Array[Soldier] = []
## True while one of the duel's lines spoken in the fight is being read.
var _barking: bool = false
## The taking (see [method _taken]): Menelaus seen from outside, the man he
## drags, and the helmet left in his hand.
var _men: Humanoid
var _dragging: bool = false
var _held_helmet: Node3D
## Whose fist the helmet hangs from: Menelaus's, then the Achaean who
## catches it (null while it flies).
var _helmet_hand: Humanoid


func _init() -> void:
	id = "duel"
	hero = "menelaus"
	preset = "day"
	music = [&"lament", &"battle"]
	ambience = [&"battle_far", &"battle"]
	outfits = ["menelaus", "paris_armed", "achaean", "trojan"]


func _g(p: Vector3, lift: float = 0.1) -> Vector3:
	return Vector3(p.x, TroyLayout.height(p.x, p.z) + lift, p.z)


## A number from the duel's "tuning" table, or [param fallback]:
## paris_health, paris_skill, paris_damage (his life, skill and share of
## damage in the duel); cast_windup, cast_damage, cast_speed (Paris's cast:
## seconds from the objective to the throw, damage, m/s); cast_wait (seconds
## the hero has to cast before the swords); cast_wound (the share of life a
## spear through the shield takes, self-playing); pressing_skill (what Paris
## adds to his skill when hard pressed); shatter_at (his share of life when
## the sword breaks); daze_seconds (how long he stays on his knees to be
## seized); rise_seconds (how long, risen, before his breath fails him
## again); strike_reach (how far from Paris Menelaus stands for the blow that
## breaks his sword); drag_metres, drag_hold (how far he is dragged, and how
## far Menelaus's feet are from his); cheer_seconds.
func _tune(key: String, fallback: float) -> float:
	return float((data.get("tuning", {}) as Dictionary).get(key, fallback))


## Spectators under the truce: they sit and watch, fight no one and are not
## fought (Iliad 3.84-94, the hosts sit down on either side).
func _spectators(roles: Array, count: int, centre: Vector3, spread: float, face: Vector3) -> Array[Soldier]:
	var group := spawn_group(roles, count, centre, spread, yaw_to(centre, face),
		{"aware": false, "hold": true, "invulnerable": true, "civilian": true, "stance": &"idle"})
	for s in group:
		s.figure.watching = true
	return group


func prepare() -> void:
	var gate := world.gate("scaean_gate")
	_gp = gate["pos"]
	_out = (gate["normal"] as Vector3).normalized()
	_inward = -_out
	_side = Vector3(_inward.z, 0, -_inward.x)
	# The duel is fought on the open plain before the wall: Menelaus out
	# there, Paris a little nearer, and the hosts sitting back to watch. Paris
	# is armed as the poem arms him (Iliad 3.330-338): greaves, his brother's
	# corselet, a great shield and a helmet with a horsehair crest.
	var at := _g(_gp + _out * 44.0)
	var duel_at := _g(_gp + _out * 26.0 + _side * 1.5)
	place_player(at, yaw_to(at, duel_at))
	paris = spawn("paris_armed", duel_at, yaw_to(duel_at, at),
		{"aware": false, "hold": true, "oblivious": true, "damage_scale": _tune("paris_damage", 0.55),
		"engage_range": 40.0, "health": _tune("paris_health", 520.0)})
	paris.skill = _tune("paris_skill", 0.72)
	_trojans = _spectators(["trojan_spearman", "trojan_swordsman"], 12, _g(_gp + _inward * 7.0), 8.0, _gp + _out * 30.0)
	_achaeans = _spectators(["achaean_spearman", "achaean_swordsman"], 12, _g(_gp + _out * 66.0), 11.0, _gp)


## The wide shot that holds the truce: from the Achaean side, low over the
## plain, with the two men on open ground and the wall across the frame behind
## them. It runs until [method cut]; while it holds, the hero's HUD is hidden
## and his look is not his own.
func _truce_shot() -> void:
	var mid := _gp + _out * 30.0
	roll(_g(_gp + _out * 50.0 + _side * 4.0, 8.0), _g(mid, 2.0),
		_g(_gp + _out * 50.0 - _side * 8.0, 8.0), _g(mid, 2.0), 60.0, 52.0)


## How long the line [param key] holds the screen: its recording's length
## with the pause after it, or [param fallback] seconds without one. A shot
## over a line lasts this long, or the view drops back to the hero's eyes
## while the line is still being read.
func _line_seconds(key: String, fallback: float) -> float:
	var path := "res://assets/audio/voice/%s/%s.wav" % [id, key]
	if not ResourceLoader.exists(path):
		return fallback
	var stream := load(path) as AudioStream
	return stream.get_length() + 0.7 if stream != null else fallback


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


## The blow that breaks the sword, seen from beside the two men: Menelaus
## (standing at [param striker]) on the right of the picture with his sword
## arm toward us, Paris on the left, and the view following Paris down onto
## his knee over [param seconds].
func _blow_on_helmet(striker: Vector3, seconds: float) -> void:
	var head := paris.figure.head_position()
	var toward := striker - paris.global_position
	toward.y = 0.0
	toward = toward.normalized()
	var side := Vector3(-toward.z, 0.0, toward.x)
	var mid := head + toward * 0.5
	roll(mid - side * 3.4 + Vector3(0, -0.15, 0), mid + Vector3(0, -0.1, 0),
		mid - side * 3.0 + Vector3(0, -0.4, 0), head + toward * 0.3 + Vector3(0, -0.55, 0), seconds, 42.0)


## A scene inside the duel: the hero cannot walk or strike, and Paris strikes
## no blow and does not move of his own accord, whatever he was doing (he
## takes [param stance] meanwhile; see [method Soldier.yield_fight]).
func _duel_scene_begin(stance: StringName) -> void:
	player.move_enabled = false
	player.combat_enabled = false
	paris.yield_fight(stance)
	scene_begin()


## Ends a scene begun by [method _duel_scene_begin]. With [param fight_on]
## Paris comes on again; without, he stays as the scene left him.
func _duel_scene_end(fight_on: bool) -> void:
	cut()
	scene_end()
	player.move_enabled = true
	player.combat_enabled = true
	if fight_on:
		paris.resume_fight()


## One host on its feet for its man, arms raised, and their shout.
func _cheer(host: Array[Soldier]) -> void:
	if host.is_empty():
		return
	for s in host:
		if is_instance_valid(s) and s.is_alive():
			s.figure.stance = &"cheer"
	Sfx.play_at(&"shout", host[0].global_position + Vector3(0, 1.5, 0), -2.0)
	await wait(_tune("cheer_seconds", 2.6))
	for s in host:
		if is_instance_valid(s) and s.is_alive():
			s.figure.stance = &"idle"


## A line spoken in the fight, which goes on meanwhile (see [member _barking]).
func _bark(key: String) -> void:
	_barking = true
	await speak(key)
	_barking = false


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

	await _spears()
	if not await _swords():
		return
	await _sword_breaks()
	await _seize()
	await _taken()


## The spears (Iliad 3.340-360). Paris casts first, and the hero must take
## it on his shield; then Menelaus prays to Zeus and casts, and his spear
## goes through Paris's shield and corselet, but Paris swerves aside.
func _spears() -> void:
	mark("duel")
	Sfx.ambience(&"battle_far")
	hud.set_boss(paris)
	# Paris keeps his ground to cast, and fights only what comes to him.
	paris.oblivious = false
	paris.aware = true
	paris.hold = true
	paris.engage_range = 40.0
	player.move_enabled = true
	player.combat_enabled = true
	objective("parry", paris)
	await _paris_casts()

	# Menelaus prays as he weighs his spear, his eyes on the man.
	_duel_scene_begin(&"guard")
	_next(_hero_eyes_on_paris.bind(16.0))
	await speak("menelaus_3")
	_duel_scene_end(true)

	mark("cast")
	objective("cast", paris)
	var struck := {"done": false}
	var on_hit := func(by: Node3D, _result: Dictionary) -> void:
		if by == player:
			struck["done"] = true
	paris.hit_taken.connect(on_hit)
	var clock := {"t": 0.0, "out": -1.0}
	var limit := _tune("cast_wait", 30.0)
	await until(func() -> bool:
		clock["t"] += 0.15
		if player.spears <= 0 and clock["out"] < 0.0:
			clock["out"] = clock["t"]
		# Out of spears: a moment for the last to land.
		var spent: bool = clock["out"] >= 0.0 and clock["t"] - clock["out"] > 2.5
		return struck["done"] or autoplay or clock["t"] > limit or spent)
	paris.hit_taken.disconnect(on_hit)
	# Through the shield and the corselet, he swerves aside and escapes black
	# death: whatever the spears did, he comes to the swords with no more than
	# that wound (cast_wound) taken from him.
	paris.health = maxf(paris.health, paris.max_health * (1.0 - _tune("cast_wound", 0.08)))
	if struck["done"] or autoplay:
		if autoplay:
			paris.health = paris.max_health * (1.0 - _tune("cast_wound", 0.08))
		_duel_scene_begin(&"guard")
		_next(_close_on_paris.bind(_line_seconds("menelaus_cast", 11.0) + 0.3))
		# He twists away from the bronze, his shield pierced.
		paris.figure.flinch(1.5, 1.0)
		Sfx.play_at(&"hit_pierce", paris.global_position + Vector3(0, 1.2, 0))
		_cheer(_achaeans)
		await speak("menelaus_cast")
		_duel_scene_end(true)
	else:
		await speak("menelaus_miss")


## Paris draws back his spear and casts it at the hero, who has a moment to
## raise his shield; the line that follows tells what it did.
func _paris_casts() -> void:
	var windup := _tune("cast_windup", 2.4)
	await wait(windup * 0.55)
	if not paris.is_alive():
		return
	paris.figure.attack(&"throw", windup * 0.45, 0.12, 0.6)
	await wait(windup * 0.45)
	var outcome := {"hit": false, "blocked": false}
	var on_hurt := func(_amount: float, blocked: bool) -> void:
		outcome["hit"] = true
		outcome["blocked"] = blocked
	player.damaged.connect(on_hurt)
	if autoplay:
		outcome["hit"] = true
		outcome["blocked"] = true
	else:
		var ahead := player.global_position - paris.global_position
		ahead.y = 0.0
		ahead = ahead.normalized()
		var from := paris.eye_position() + ahead * 0.5 + ahead.cross(Vector3.UP) * -0.2
		var aim := player.global_position + Vector3(0, 1.15, 0)
		var dvec := aim - from
		var t := dvec.length() / _tune("cast_speed", 24.0)
		battle.throw_spear(paris, paris.side, from, dvec / maxf(t, 0.05) + Vector3(0, 4.9 * t, 0),
			_tune("cast_damage", 70.0) * paris.damage_scale)
		Sfx.play_at(&"whoosh_throw", from, -2.0)
		await wait(t + 0.5)
	player.damaged.disconnect(on_hurt)
	if outcome["blocked"]:
		_cheer(_trojans)
		await speak("paris_cast")
	elif outcome["hit"]:
		await speak("paris_cast_hit")
	else:
		await speak("paris_cast_miss")


## The swords (Iliad 3.361): both draw, and they fight until Paris has had
## the worst of it. Lines from the poem are spoken as the fight turns, and
## the hosts cheer their men. False when Paris was killed.
func _swords() -> bool:
	mark("swords")
	player.weapons.assign(["sword"])
	player.spears = 0
	player.equip("sword")
	paris.arm("sword")
	paris.hold = false
	objective("fight", paris)
	_bark("paris_2")
	var beats: Array = (data.get("tuning", {}) as Dictionary).get("beats", [])
	var next := 0
	var shatter := paris.max_health * _tune("shatter_at", 0.45)
	while paris.is_alive() and not autoplay:
		# Each line is spoken once he is worn down to its mark; all of them
		# (their marks lie above the shatter mark) before the sword breaks.
		if next < beats.size() and not _barking and paris.health <= paris.max_health * float(beats[next][0]):
			var key := str(beats[next][1])
			_bark(key)
			if key.begins_with("paris"):
				# Hard pressed, he fights the harder.
				paris.skill = minf(paris.skill + _tune("pressing_skill", 0.1), 0.95)
				_cheer(_trojans)
			else:
				_cheer(_achaeans)
			next += 1
		if _swords_done(shatter):
			break
		await wait(0.15)
	if not paris.is_alive():
		# Paris is struck dead before the sword breaks. The poem does not give
		# this (Aphrodite saves him), so the scene ends on his death before the wall.
		hud.set_boss(null)
		objective("")
		scene_begin()
		await speak("menelaus_2")
		scene_end()
		await hud.fade(1.0, 2.0)
		complete(text("slain_title"), text("slain_text"), "text_slain_text")
		return false
	return true


## Whether the sword fight has run its course: Paris worn down to [param shatter]
## and no line still being spoken over the fight. While one is, he fights on
## but is held at the mark, so the line is heard to its end before the sword
## breaks on his helmet.
func _swords_done(shatter: float) -> bool:
	if paris.health > shatter:
		return false
	if _barking:
		paris.health = shatter
		return false
	return true


## The sword shatters on the ridge of Paris's helmet, and the blow leaves him
## dazed on his knees; Menelaus cries out against Zeus (Iliad 3.361-368).
func _sword_breaks() -> void:
	mark("shatter")
	paris.health = minf(paris.health, paris.max_health * _tune("shatter_at", 0.45))
	_duel_scene_begin(&"guard")
	# Menelaus seen from outside, where the hero stands (or near enough for
	# the blade to reach), his sword raised over the helmet's ridge.
	var toward := player.global_position - paris.global_position
	toward.y = 0.0
	toward = toward.normalized() if toward.length() > 0.1 else -paris.global_basis.z
	var at := _g(paris.global_position + toward * _tune("strike_reach", 1.15), 0.02)
	player.global_position = at + Vector3(0, 0.1, 0)
	paris.rotation.y = yaw_to(paris.global_position, at)
	var striker := _stand_in(at, paris.global_position)
	striker.set_weapon("sword")
	_next(_blow_on_helmet.bind(at, _line_seconds("sword_breaks", 9.0) + 1.0))
	# He rises and brings it down on the ridge of the helmet (3.361-362).
	striker.attack(&"chop", 0.45, 0.12, 0.6)
	await wait(0.55)
	# The blow rings on the ridge: Paris reels down onto his knee, and the
	# blade flies about him in pieces, nothing left in the hand that held it.
	paris.figure.stance = &"spent"
	paris.figure.flinch(1.5, 0.6)
	striker.set_weapon("")
	var crest := paris.figure.head_position() + Vector3(0, 0.24, 0)
	Sfx.play_at(&"clang", crest, 2.0)
	Sfx.play_at(&"helmet", crest)
	Impact.sparks(battle, crest, Vector3.UP + (player.global_position - crest).normalized(), 2.0)
	_shards(crest)
	# The blade is gone from the hero's hand: nothing is left him but his shield.
	player.weapons.clear()
	player.viewmodel.set_weapon("")
	player.weapon_changed.emit("")
	await speak("sword_breaks")
	# He cries out to the sky, from his own eyes, the broken hilt gone.
	striker.get_parent().queue_free()
	cut()
	await speak("menelaus_5")
	_duel_scene_end(false)


## Pieces of the broken blade, thrown off the helmet to fall about him.
func _shards(at: Vector3) -> void:
	var mat := Mats.get_mat(&"bronze")
	for i in 4:
		var rb := RigidBody3D.new()
		rb.collision_layer = 0
		rb.collision_mask = 1
		rb.mass = 0.3
		var size := Vector3(0.04, 0.008, 0.07 + 0.045 * i)
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		cs.shape = box
		rb.add_child(cs)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		bm.material = mat
		mi.mesh = bm
		rb.add_child(mi)
		add_child(rb)
		var a := TAU * i / 4.0 + 0.4
		rb.global_position = at + Vector3(cos(a), 0.0, sin(a)) * 0.1
		rb.linear_velocity = Vector3(cos(a) * 2.0, 2.4 + 0.4 * i, sin(a) * 2.0)
		rb.angular_velocity = Vector3(9.0, 5.0, -7.0) * (1.0 if i % 2 == 0 else -1.0)
		get_tree().create_timer(40.0).timeout.connect(rb.queue_free)


## Dazed on his knees, Paris is to be seized by the crest before he rises. If
## he rises he comes on with the sword at the hero, who has none: a parry or a
## blow of the shield staggers him, or his breath fails him in a while, and he
## is down again.
func _seize() -> void:
	mark("seize")
	var it := add_interactable(paris.global_position, "Seize him by the crest", 0.9, 3.2, 0.9)
	it.aim_cone = 1.3
	var seized := {"done": false}
	it.used.connect(func(_p: Node3D) -> void: seized["done"] = true)
	var rebuffed := {"n": 0}
	var on_hurt := func(_amount: float, blocked: bool) -> void:
		if blocked:
			rebuffed["n"] += 1
	player.damaged.connect(on_hurt)
	while not seized["done"]:
		paris.yield_fight(&"spent")
		it.enabled = true
		objective("seize", paris)
		if autoplay:
			it.interact(player)
		var t := 0.0
		var daze := _tune("daze_seconds", 8.0)
		while not seized["done"] and t < daze and paris.is_alive():
			it.global_position = paris.global_position + Vector3(0.0, 0.6, 0.0)
			await wait(0.1)
			t += 0.1
		if seized["done"]:
			break
		# He gets his feet under him and comes on again.
		it.enabled = false
		paris.resume_fight()
		objective("stagger", paris)
		rebuffed["n"] = 0
		var risen := {"t": 0.0}
		var rise := _tune("rise_seconds", 14.0)
		await until(func() -> bool:
			risen["t"] += 0.15
			return paris.is_reeling() or rebuffed["n"] > 0 or risen["t"] > rise or autoplay)
		paris.figure.flinch(1.2)
	player.damaged.disconnect(on_hurt)
	it.queue_free()


## Menelaus himself, seen from outside for the taking (the hero has no body
## of his own to film), at [param at] facing [param face].
func _stand_in(at: Vector3, face: Vector3) -> Humanoid:
	var holder := Node3D.new()
	add_child(holder)
	holder.global_position = at
	holder.rotation.y = yaw_to(at, face)
	var role: Dictionary = Data.characters["roles"]["menelaus"]
	var h := Humanoid.new()
	h.scale = Vector3.ONE * float(role.get("scale", 1.0))
	holder.add_child(h)
	h.setup("menelaus", Data.characters["outfits"]["menelaus"], 0, "")
	h.stance = &"guard"
	return h


## The point of Paris's crest, where Menelaus's hand holds it.
func _crest() -> Vector3:
	return paris.figure.head_position() + Vector3(0, 0.22, 0)


func _process(_delta: float) -> void:
	if _men == null or not is_instance_valid(_men):
		return
	var holder := _men.get_parent() as Node3D
	if _dragging and paris.is_alive():
		# Paris hangs from the hand on his crest, on his knees before the man
		# who drags him, both hands at the strap that chokes him.
		var fwd := -holder.global_basis.z
		fwd.y = 0.0
		fwd = fwd.normalized()
		var at := holder.global_position + fwd * _tune("drag_hold", 0.62)
		paris.global_position = _g(at, 0.02)
		paris.rotation.y = yaw_to(paris.global_position, holder.global_position)
		var head := paris.figure.head_position()
		var p_fwd := -paris.global_basis.z
		var p_side := p_fwd.cross(Vector3.UP)
		var throat := head - Vector3(0, 0.17, 0) + p_fwd * 0.07
		paris.figure.reach_l = throat - p_side * 0.05
		paris.figure.reach_r = throat + p_side * 0.05
		_men.reach_r = _crest()
		_men.reach_weight = 1.0
	if _held_helmet != null and is_instance_valid(_held_helmet) and _helmet_hand != null and is_instance_valid(_helmet_hand):
		# The empty helmet hangs from a fist by its crest.
		_held_helmet.global_position = _helmet_hand.hand_transform().origin - Vector3(0, 0.2, 0)


## The taking (Iliad 3.369-382). Menelaus drags Paris by the crest toward the
## Achaeans, the strap choking him, until Aphrodite breaks it and the empty
## helmet comes away in his hand; he lifts it, whirls and flings it to his
## comrades, and springs back with a spear; but the goddess snatches Paris
## away in thick mist. Agamemnon claims the victory before both hosts.
func _taken() -> void:
	mark("taken")
	hud.set_boss(null)
	objective("")
	_duel_scene_begin(&"dragged")
	# His sword falls from his hand as he claws at the strap; he is moved
	# now by the hand that drags him, through whatever stands in the way.
	paris.arm("")
	paris.collision_layer = 0
	var host := _gp + _out * 66.0
	var start := paris.global_position
	var toward := host - start
	toward.y = 0.0
	toward = toward.normalized()
	var aside := toward.cross(Vector3.UP)
	# Both hands at the strap, his shield slips from his arm and falls behind him.
	paris.figure.drop_gear(-toward * 1.2 - aside * 0.6, false)
	# Menelaus between Paris and the Achaeans, facing him, his hand on the crest.
	var men_at := _g(start + toward * _tune("drag_hold", 0.62), 0.02)
	_men = _stand_in(men_at, start)
	_men.stance = &"haul"
	var holder := _men.get_parent() as Node3D
	player.global_position = men_at + Vector3(0, 0.1, 0)
	_dragging = true
	# He walks backward, hauling: the man on his knees comes after him.
	var drag_to := _g(start + toward * (_tune("drag_hold", 0.62) + _tune("drag_metres", 5.5)), 0.02)
	_men.speed = 1.1
	_men.stride = Vector2(0.0, -1.0)
	var haul := create_tween()
	haul.tween_property(holder, "global_position", drag_to, 9.0 if not autoplay else 0.1)
	var mid := start.lerp(drag_to, 0.5)
	if not autoplay:
		hud.set_fade(1.0)
		cut()
		# Low at their side, following them over the ground: on Menelaus's
		# right, where his hand is on the crest and his shield away from us.
		roll(start + toward * 0.5 - aside * 3.6 + Vector3(0, 0.6, 0), start + toward * 0.6 + Vector3(0, 0.9, 0),
			mid - aside * 3.0 + Vector3(0, 0.7, 0), mid + toward * 0.8 + Vector3(0, 0.9, 0), 6.0, 46.0)
		hud.fade(0.0, 0.5)
	paris.figure.mood = &"pain"
	var speaking := {"done": false}
	_speak_flag("drag", speaking)
	await wait(5.5)
	if not autoplay:
		# Close on his face: the strap under his chin, his hands at it. The
		# shot is held in his own frame, so it goes with him as he is dragged.
		cut()
		var head := paris.figure.head_position()
		var p_fwd := -paris.global_basis.z
		roll(paris.to_local(head + p_fwd * 1.2 - aside * 0.9 + Vector3(0, -0.15, 0)), paris.to_local(head),
			paris.to_local(head + p_fwd * 0.9 - aside * 0.7 + Vector3(0, -0.1, 0)), paris.to_local(head),
			maxf(6.0, _line_seconds("drag", 12.0) - 4.5), 38.0, paris)
	await until(func() -> bool: return speaking["done"], 0.05)
	if haul.is_running():
		await haul.finished
	_men.speed = 0.0

	# The strap breaks: the empty helmet in his fist, and Paris thrown down.
	_dragging = false
	paris.figure.reach_l = null
	paris.figure.reach_r = null
	_held_helmet = paris.figure.take_helmet(self)
	_helmet_hand = _men
	paris.figure.stance = &"sit"
	paris.figure.flinch(1.5)
	Sfx.play_at(&"rope", _crest(), -2.0)
	# He holds it up for both hosts to see.
	_men.reach_r = holder.global_position + Vector3(0, 2.25, 0) - holder.global_basis.z * 0.15
	_men.reach_weight = 1.0
	if not autoplay:
		cut()
		var eye := paris.global_position + (paris.global_position - holder.global_position).normalized() * 2.4 \
			+ aside * 1.2 + Vector3(0, 0.7, 0)
		roll(eye, holder.global_position + Vector3(0, 1.6, 0), eye + aside * 0.5, holder.global_position + Vector3(0, 1.7, 0),
			_line_seconds("aphrodite_1", 12.0), 44.0)
	await speak("aphrodite_1")

	# He whirls it about and flings it among the Achaeans; they catch it up.
	var turn := create_tween()
	turn.tween_property(holder, "rotation:y", yaw_to(holder.global_position, host), 0.5 if not autoplay else 0.05)
	_men.reach_r = null
	_men.reach_weight = 0.0
	_men.attack(&"throw", 0.45, 0.12, 0.5)
	var flung := {"done": false}
	_speak_flag("helmet_flung", flung)
	if not autoplay:
		cut()
		# Behind him as he whirls and casts it...
		roll(holder.global_position - toward * 3.5 + aside * 2.0 + Vector3(0, 1.4, 0), holder.global_position + Vector3(0, 1.6, 0),
			holder.global_position - toward * 4.0 + aside * 2.3 + Vector3(0, 1.8, 0), holder.global_position + toward * 3.0 + Vector3(0, 1.8, 0),
			3.0, 50.0)
	# The nearest of his comrades catches it.
	var catcher: Soldier = _achaeans[0]
	for a in _achaeans:
		if a.global_position.distance_to(holder.global_position) < catcher.global_position.distance_to(holder.global_position):
			catcher = a
	await wait(0.55)
	_throw_helmet(catcher)
	await wait(0.5)
	if not autoplay:
		# ...then to the man who catches it, as it comes down to him.
		cut()
		var c := catcher.global_position
		roll(c - toward * 5.0 + aside * 3.0 + Vector3(0, 2.0, 0), c + Vector3(0, 1.7, 0),
			c - toward * 4.0 + aside * 2.4 + Vector3(0, 1.8, 0), c + Vector3(0, 1.9, 0),
			_line_seconds("helmet_flung", 11.0) - 1.0, 44.0)
	await wait(1.1)
	_cheer(_achaeans)
	await until(func() -> bool: return flung["done"], 0.05)

	# He springs back at Paris with a spear; the goddess is quicker.
	_men.set_weapon("spear")
	var back := create_tween()
	back.tween_property(holder, "rotation:y", yaw_to(holder.global_position, paris.global_position), 0.3 if not autoplay else 0.05)
	var reach_at := paris.global_position + (holder.global_position - paris.global_position).normalized() * 1.6
	back.tween_property(holder, "global_position", _g(reach_at, 0.02), 1.1 if not autoplay else 0.05)
	_men.speed = 4.0
	_men.stride = Vector2(0.0, 1.0)
	var cloud := _mist(paris.global_position + Vector3(0, 0.6, 0))
	if not autoplay:
		cut()
		var at := paris.global_position
		# From outside the cloud, so the man in it is seen as it takes him.
		roll(at + aside * 7.0 - toward * 2.0 + Vector3(0, 1.4, 0), at + Vector3(0, 1.0, 0),
			at + aside * 6.0 - toward * 1.5 + Vector3(0, 1.5, 0), at + Vector3(0, 1.2, 0), _line_seconds("mist", 10.0) + 0.6, 40.0)
	var thicken := create_tween()
	thicken.tween_property(world.atmosphere.env, "fog_density", 0.012, 2.0)
	var base_fog := world.atmosphere.env.fog_density
	Sfx.play(&"thunder", -6.0)
	var lift := create_tween()
	lift.tween_property(paris, "global_position:y", paris.global_position.y + 0.5, 1.6 if not autoplay else 0.05)
	var mist_line := {"done": false}
	_speak_flag("mist", mist_line)
	await wait(1.2)
	_men.speed = 0.0
	_men.attack(&"thrust", 0.25, 0.12, 0.5)
	await wait(0.4)
	# The mist closes on him, and when it opens he is not there.
	_mist_close(cloud, paris.global_position + Vector3(0, 0.9, 0))
	await wait(0.5)
	paris.vanish()
	await wait(1.0)
	(cloud.get_child(0) as GPUParticles3D).emitting = false
	await until(func() -> bool: return mist_line["done"], 0.05)

	# He ranges through the throng for him, and Agamemnon claims the victory.
	var clear := create_tween()
	clear.tween_property(world.atmosphere.env, "fog_density", base_fog, 3.0)
	var look_about := create_tween().set_loops(2)
	look_about.tween_property(holder, "rotation:y", holder.rotation.y + 1.1, 1.4)
	look_about.tween_property(holder, "rotation:y", holder.rotation.y - 1.1, 1.8)
	if not autoplay:
		cut()
		roll(holder.global_position + aside * 7.0 + toward * 3.0 + Vector3(0, 2.2, 0), holder.global_position + Vector3(0, 1.2, 0),
			holder.global_position + aside * 9.0 + toward * 5.0 + Vector3(0, 3.0, 0), holder.global_position + Vector3(0, 1.2, 0),
			_line_seconds("seeks", 12.0), 46.0)
	await speak("seeks")
	look_about.kill()
	if not autoplay:
		cut()
		_truce_shot()
	await speak("agamemnon_1")
	if is_instance_valid(cloud):
		cloud.queue_free()
	scene_end()
	# The hero has his eyes back where his own body stood.
	place_player(holder.global_position + Vector3(0, 0.1, 0), holder.rotation.y)
	await hud.fade(1.0, 2.5)
	complete(text("end_title"), text("end_text"))


## Speaks [param key] while the scene goes on: [param state]["done"] turns
## true once it has been read.
func _speak_flag(key: String, state: Dictionary) -> void:
	await speak(key)
	state["done"] = true


## The empty helmet flung to [param catcher], one of the Achaeans, turning in
## its flight; he catches it and holds it up for the host to see.
func _throw_helmet(catcher: Soldier) -> void:
	if _held_helmet == null or not is_instance_valid(_held_helmet):
		return
	var from := _held_helmet.global_position + Vector3(0, 0.6, 0)
	var toward_thrower := from - catcher.global_position
	toward_thrower.y = 0.0
	var land := catcher.global_position + toward_thrower.normalized() * 0.35 + Vector3(0, 1.9, 0)
	var t := 1.6
	var rb := RigidBody3D.new()
	rb.collision_layer = 0
	rb.collision_mask = 1
	rb.mass = 1.5
	var cs := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.16
	cs.shape = shape
	rb.add_child(cs)
	var mesh := (_held_helmet as MeshInstance3D).mesh
	var fit := _held_helmet.global_basis
	_held_helmet.queue_free()
	_held_helmet = null
	_helmet_hand = null
	var vis := MeshInstance3D.new()
	vis.mesh = mesh
	# A body is not scaled; the helmet's own shape is, on its mesh.
	vis.scale = fit.get_scale()
	rb.add_child(vis)
	add_child(rb)
	rb.global_transform = Transform3D(fit.orthonormalized(), from)
	rb.linear_velocity = (land - from) / t + Vector3(0, 4.9 * t, 0)
	rb.angular_velocity = Vector3(5.0, 3.0, -4.0)
	Sfx.play_at(&"whoosh_throw", from, -2.0)
	get_tree().create_timer(t).timeout.connect(func() -> void:
		if not is_instance_valid(rb) or not is_instance_valid(catcher):
			return
		# Caught up, and held high by its crest.
		rb.freeze = true
		rb.angular_velocity = Vector3.ZERO
		_held_helmet = rb
		_helmet_hand = catcher.figure
		catcher.figure.reach_r = catcher.figure.head_position() + Vector3(0, 0.75, 0) + toward_thrower.normalized() * 0.15
		catcher.figure.reach_weight = 1.0)
	get_tree().create_timer(60.0).timeout.connect(rb.queue_free)


## Aphrodite's thick mist (Iliad 3.380-381): a thin veil rising round
## [param at], lit warm from within, for as long as the scene needs it. Its
## first child is the veil (stop it emitting and it thins away); see
## [method _mist_close] for where it closes on him.
func _mist(at: Vector3) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.global_position = at
	# Low and wide, as a bank of mist rolls over the ground: thin wisps that
	# overlap into a veil the eye still sees into.
	root.add_child(_mist_emitter(Vector3(1.2, 0.5, 1.2), Vector2(1.4, 2.8), 0.2, 36 if Game.lite else 80, 4.0, false))
	# The goddess's light in it, warm, come and gone.
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.84, 0.72)
	light.omni_range = 7.0
	light.light_energy = 0.0
	light.shadow_enabled = false
	light.position = Vector3(0, 0.8, 0)
	root.add_child(light)
	var glow := create_tween()
	glow.tween_property(light, "light_energy", 3.0, 1.2)
	glow.tween_interval(2.5)
	glow.tween_property(light, "light_energy", 0.0, 2.5)
	return root


## The mist closing thick round the man it takes, at [param at], for the
## moment he is gone: a burst, dense at its heart, that thins as it rises.
func _mist_close(cloud: Node3D, at: Vector3) -> void:
	var p := _mist_emitter(Vector3(0.3, 0.8, 0.3), Vector2(0.9, 1.9), 0.6, 18 if Game.lite else 40, 2.6, true)
	cloud.add_child(p)
	p.global_position = at


## Particles of mist from a box of half-size [param extents]: each wisp
## [param size] metres across (least, most), at most [param alpha] opaque,
## [param amount] of them living [param life] seconds, all at once when
## [param burst].
func _mist_emitter(extents: Vector3, size: Vector2, alpha: float, amount: int, life: float,
		burst: bool) -> GPUParticles3D:
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = extents
	pm.direction = Vector3.UP
	pm.spread = 180.0
	pm.initial_velocity_min = 0.05
	pm.initial_velocity_max = 0.3
	pm.radial_accel_min = 0.03
	pm.radial_accel_max = 0.12
	pm.gravity = Vector3(0, 0.15, 0)
	pm.damping_min = 0.2
	pm.damping_max = 0.5
	pm.scale_min = size.x
	pm.scale_max = size.y
	pm.angle_min = 0.0
	pm.angle_max = 360.0
	pm.angular_velocity_min = -12.0
	pm.angular_velocity_max = 12.0
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.95, 0.9, 0.0))
	g.set_color(1, Color(1.0, 0.95, 0.92, 0.0))
	g.add_point(0.2, Color(1.0, 0.94, 0.88, alpha))
	g.add_point(0.65, Color(0.98, 0.95, 0.94, alpha * 0.7))
	var ramp := GradientTexture1D.new()
	ramp.gradient = g
	pm.color_ramp = ramp
	var p := GPUParticles3D.new()
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = Impact.soft_texture()
	mat.disable_receive_shadows = true
	if not Game.lite:
		# Soft where a wisp meets the ground or a body, not a hard line.
		mat.proximity_fade_enabled = true
		mat.proximity_fade_distance = 0.8
	quad.material = mat
	p.draw_pass_1 = quad
	p.amount = amount
	p.lifetime = life
	p.one_shot = burst
	p.explosiveness = 0.85 if burst else 0.0
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-8, -3, -8), Vector3(16, 10, 16))
	p.emitting = true
	return p
