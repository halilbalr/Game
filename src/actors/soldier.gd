class_name Soldier
extends CharacterBody3D
## A fighting man (or townsperson) under AI control. Seeks enemies, closes to
## the reach of his weapon, strikes with a visible wind-up, sometimes takes a
## blow on his shield, and dies where he falls. Watchmen start unaware and
## must see or hear the player first.

signal died(soldier: Soldier, killer: Node3D)
signal alerted(soldier: Soldier)
## A champion's rush has come to [param stage]: &"back", &"gather", &"rush",
## &"struck" or &"past" (see [member swoop_every]).
signal swooped(stage: StringName)
## A blow reached him, landed or taken on his shield: [param result] is what
## [method receive_hit] returned (a spear cast through his shield at the duel).
signal hit_taken(by: Node3D, result: Dictionary)

enum State { IDLE, MOVE, COMBAT, DEAD }

const GRAVITY := 19.0

var battle: Battlefield
var role_id: String = ""
var role: Dictionary = {}
var side: StringName = &"trojan"
var display_name: String = ""
var hero: bool = false
var civilian: bool = false
var max_health: float = 60.0
var health: float = 60.0
var skill: float = 0.4
var figure: Humanoid
var weapon_id: String = ""
var weapon: Dictionary = {}
var state: State = State.IDLE
var target: Node3D
## Aware soldiers hunt enemies. Unaware ones must first notice the player.
var aware: bool = true
var asleep: bool = false
## A watchman's suspicion, 0 to 1. At 1 he raises the alarm.
var detection: float = 0.0
var invulnerable: bool = false
## Holding soldiers keep their post and fight only what comes to them.
var hold: bool = false
## Carries him along the walls he walks into (see [Footing]).
var _footing := Footing.new()
## An oblivious man does not notice the player at all, however near he stands,
## until something else alerts him (a champion who has sworn the truce).
var oblivious: bool = false
var goal: Vector3 = Vector3.ZERO
var has_goal: bool = false
var goal_radius: float = 2.0
var leader: Node3D
var follow_offset: Vector3 = Vector3.ZERO
var patrol: Array[Vector3] = []
var idle_stance: StringName = &"guard"
var engage_range: float = 24.0
## True once he has had a man to fight in this battle. A man who has fought,
## steadied and found himself out of reach of it walks back to it (see
## _rejoin_fight): a battle is not left to idle men far off.
var has_fought: bool = false
## True while he walks back to a fight by his own choice (see _rejoin_fight):
## his goal is then re-chosen as the fight moves, and dropped when he is in it.
var _rejoining: bool = false
var damage_scale: float = 1.0
var throws_left: int = 0
var body_scale: float = 1.0
## His life cannot be brought lower than this (a man the story will end).
var least_health: float = 0.0
## His running pace on the way to a place, as a share of a common man's.
var haste: float = 1.0
## A champion's rush (Iliad 22.308, "he swooped like an eagle"): every so many
## seconds of the fight he falls back some paces, gathers himself, and comes
## in at a run with a heavy blow. 0, never. See "swoop" in tuning.json.
var swoop_every: float = 0.0
var _swoop: StringName = &""
var _swoop_t: float = 0.0
var _swoop_wait: float = 0.0
var _swoop_far: float = 0.0
var _swoop_dir := Vector3.FORWARD
var _swoop_landed: bool = false
## When true only the player's blows can finish this man (fated deaths).
var player_kill_only: bool = false
## True while he is being taken silently (see [method begin_takedown]): he
## neither thinks nor moves of his own accord.
var _taken: bool = false
## True while he is out of the fight (see [method yield_fight]): he neither
## thinks, strikes nor moves of his own accord, and takes no blow.
var yielded: bool = false
## How steady he is, 0 to 1 (see [method Tactics.nerve_drift]): low, he gives
## ground; lower, he runs. Heroes and the men the story needs keep theirs.
var nerve: float = 1.0
## How hard a man he is (role "grit"): 1 a soldier, less for men who are no
## soldiers, more for picked troops.
var grit: float = 1.0
## The man who leads his band (role "captain"): his fall shakes them.
var captain: bool = false
## &"steady", &"falter" or &"rout" (see [method Tactics.mood_for]), and the
## seconds it holds at least.
var _mood: StringName = &"steady"
var _mood_t: float = 0.0
## Waiting his turn at the player: the bearing (yaw, from the player) of his
## place in the ring round him.
var _ring_yaw: float = 0.0
var _ring_set: bool = false
## The rhythm of his footwork in the fight, and seconds left stepping back
## (after a blow of his own, or out of one wound up against him).
var _sway: float = 0.0
var _step_back: float = 0.0
## Seconds his shield stays up against a blow he saw coming.
var _guard_up: float = 0.0
var _windup_seen: bool = false
## Away from the enemies pressing him, weighed by nearness: the way he gives
## ground or runs.
var _away := Vector3.ZERO
## His own pace: no two men walk at quite the same speed.
var _pace: float = 1.0
## Following in formation (no place given by the mission), his place in it,
## and the way his leader is heading (not where he happens to look).
var _formation: bool = true
var _slot_i: int = 0
var _lead_yaw: float = 0.0

var _nav: NavigationAgent3D
var _think_t: float = 0.0
var _cooldown: float = 0.0
var _stun: float = 0.0
var _block_show: float = 0.0
var _attack_pending: bool = false
var _attack_timer: float = 0.0
## Time left on [member _attack_timer] when the swing becomes audible.
var _swing_at: float = -1.0
var _attack_heavy: bool = false
## The blow he is striking (an entry of "moves" in assets/data/combat_moves.json).
var _move: Dictionary = {}
## On a phone, men further than this from the hero (m) step every other
## physics step (see _step); the time owed, and which step this is.
const FAR_STEP := 30.0
var _owed: float = 0.0
## The one man he means to have, whoever else is near: Pandarus shoots at
## Diomedes. Set with the option "quarry".
var quarry: Node3D
## Seconds since an archer began to draw on his man, or -1.
var _draw_t: float = -1.0
var _odd_step: bool = false
## Standing still on the ground last step (no sweep needed this one).
var _stood: bool = false
## Seconds left off balance (parried, bashed, guard broken): he cannot
## block, and a blow that lands now is a riposte.
var _reel: float = 0.0
var _knock := Vector3.ZERO
## Thrown back by a kick (see [method shove]): how fast he is going (m/s,
## level), whoever threw him, and whether he has met anything yet.
var _thrown := Vector3.ZERO
var _thrown_by: Node3D = null
## Knocked off his feet (see [method knock_down]): seconds until he stands
## again, and the way he lies from where his feet are (world, level).
var _down_left: float = 0.0
var _down_dir := Vector3.FORWARD
var _step_t: float = 0.0
## Metres of water about his legs, 0 on dry land.
var wading: float = 0.0
var _attack_is_throw: bool = false
var _repath: float = 0.0
var _nav_dest: Vector3 = Vector3.INF
## The way he is on, and which of its points he makes for (see [method Footing.next_on]).
var _way: PackedVector3Array = PackedVector3Array()
var _way_at: int = 0
var _strafe: float = 1.0
var _patrol_i: int = 0
var _patrol_wait: float = 0.0
var _stuck_t: float = 0.0
## Whether a wall stands between him and the man he fights (see [method _tactics]).
var _walled: bool = false


## Applies role data. Call before adding to the tree.
func configure(id: String, data: Dictionary, variant: int) -> void:
	role_id = id
	role = data
	side = StringName(str(data.get("side", "trojan")))
	display_name = str(data.get("name", id))
	civilian = bool(data.get("civilian", false))
	max_health = float(data.get("health", 60.0))
	health = max_health
	skill = float(data.get("skill", 0.4))
	body_scale = float(data.get("scale", 1.0))
	hero = data.has("epithet")
	var weapons: Array = data.get("weapons", [])
	weapon_id = str(weapons[0]) if not weapons.is_empty() else ""
	weapon = Data.weapons.get(weapon_id, {})
	engage_range = float(Data.tune("ai.engage_range", 24.0))
	name = "%s_%d" % [id, variant]

	collision_layer = 4
	collision_mask = 1
	var shape := CapsuleShape3D.new()
	shape.radius = 0.32
	shape.height = 1.74
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = Vector3(0, 0.87, 0)
	add_child(cs)
	floor_snap_length = 0.5
	floor_max_angle = deg_to_rad(50.0)

	figure = Humanoid.new()
	figure.scale = Vector3.ONE * body_scale
	add_child(figure)
	var outfit_id := str(data.get("outfit", id))
	figure.setup(outfit_id, Data.characters.get("outfits", {}).get(outfit_id, {}), variant, weapon_id)
	figure.stance = &"idle" if civilian else &"guard"
	idle_stance = figure.stance

	_nav = NavigationAgent3D.new()
	_nav.path_desired_distance = 0.8
	_nav.target_desired_distance = 0.7
	_nav.avoidance_enabled = false
	_nav.path_max_distance = 3.0
	add_child(_nav)
	_strafe = 1.0 if variant % 2 == 0 else -1.0
	grit = float(data.get("grit", 1.0))
	captain = bool(data.get("captain", false))
	_pace = 0.92 + 0.16 * fposmod(variant * 0.618, 1.0)
	_sway = variant * 1.7
	if weapon_id == "spear" and not hero and variant % 3 == 0:
		throws_left = 1


func _friendly() -> bool:
	var p: Node = battle.player if battle != null else null
	return p == null or side == p.get("side")


## Applies spawn options (see [method Battlefield.spawn]).
func apply_options(opts: Dictionary) -> void:
	if opts.has("name"):
		display_name = opts["name"]
		figure.called = display_name
	if opts.has("stance"):
		idle_stance = opts["stance"]
		figure.stance = idle_stance
	aware = opts.get("aware", true)
	asleep = opts.get("asleep", false)
	# Only friends and townsfolk turn their heads to watch the hero go by;
	# an enemy's gaze would tell the player what his senses do not.
	figure.watching = not asleep and _friendly()
	figure.sleeping = asleep
	hold = opts.get("hold", false)
	oblivious = opts.get("oblivious", false)
	invulnerable = opts.get("invulnerable", false)
	# A spectator (see Battlefield): he is in the field, but no one fights him
	# and he fights no one.
	if opts.has("civilian"):
		civilian = bool(opts["civilian"])
		figure.stance = &"idle" if civilian else &"guard"
	if opts.has("health"):
		max_health = opts["health"]
		health = max_health
	if opts.has("patrol"):
		patrol.assign(opts["patrol"])
	if opts.has("goal"):
		set_goal(opts["goal"], opts.get("goal_radius", 2.0))
	if opts.has("leader"):
		leader = opts["leader"]
		_formation = not opts.has("follow_offset")
		follow_offset = opts.get("follow_offset", Vector3(randf_range(-2.5, 2.5), 0, randf_range(1.5, 4.0)))
		_lead_yaw = (leader as Node3D).global_rotation.y if leader is Node3D else 0.0
	least_health = float(opts.get("least_health", 0.0))
	swoop_every = float(opts.get("swoop_every", role.get("swoop_every", 0.0)))
	if opts.has("damage_scale"):
		damage_scale = opts["damage_scale"]
	quarry = opts.get("quarry")
	if opts.has("engage_range"):
		engage_range = opts["engage_range"]
	if opts.has("throws"):
		throws_left = opts["throws"]


func is_alive() -> bool:
	return state != State.DEAD


## Sends the soldier to a point; he fights what he meets on the way.
func set_goal(point: Vector3, radius: float = 2.0) -> void:
	goal = point
	goal_radius = radius
	has_goal = true


func clear_goal() -> void:
	has_goal = false


## Height of the eyes above the feet (for line-of-sight checks).
func eye_position() -> Vector3:
	return global_position + Vector3(0, 1.55 * body_scale, 0)


## Untyped on purpose: a target the battlefield has freed (a corpse cleared
## past the corpse limit) must reach is_instance_valid, not fail the call's
## type check and log a script error.
func _valid(t) -> bool:
	return is_instance_valid(t) and t.has_method("is_alive") and t.is_alive()


func _forward() -> Vector3:
	return -global_transform.basis.z


func _face(dir: Vector3, delta: float, rate: float = 10.0) -> void:
	if dir.length_squared() < 1e-6:
		return
	rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-rate * delta))


func _path_dir(dest: Vector3, delta: float) -> Vector3:
	var direct := dest - global_position
	direct.y = 0.0
	if battle != null and battle.nav_ready and (direct.length() > 2.5 or _walled):
		_repath -= delta
		if _repath <= 0.0 or _nav_dest.distance_squared_to(dest) > 9.0:
			_nav.target_position = dest
			_nav_dest = dest
			_repath = float(Data.tune("ai.repath_seconds", 0.45)) + randf() * 0.2
			_way.clear()
		var next := _nav.get_next_path_position()
		if _way.is_empty():
			_way = _nav.get_current_navigation_path()
			_way_at = 0
		if not _way.is_empty():
			# (The agent itself counts a point as reached only within reach of
			# it in height too: see [method Footing.next_on].)
			_way_at = Footing.next_on(_way, _way_at, global_position, maxf(0.8, Vector2(velocity.x, velocity.z).length() * 0.14))
			next = _way[_way_at]
		var d := next - global_position
		d.y = 0.0
		if d.length() > 0.08:
			return d.normalized()
	return direct.normalized() if direct.length() > 0.05 else Vector3.ZERO


func _think(dt: float) -> void:
	if asleep or not aware:
		_perceive(dt)
		if not aware:
			return
	if civilian:
		state = State.MOVE if (has_goal or leader != null or not patrol.is_empty()) else State.IDLE
		return
	_choose_target()
	if leader != null and is_instance_valid(leader) and _formation:
		_slot_i = maxi(battle.followers_of(leader).find(self), 0)
	if target == null:
		# (With an enemy before him, [method _tactics] sees to it.)
		_fear_passes(dt)
	if target != null:
		state = State.COMBAT
		figure.stance = &"guard"
		has_fought = true
		_tactics(dt)
		_maybe_throw()
	elif _rejoin_fight():
		state = State.MOVE
	elif has_goal or leader != null or not patrol.is_empty():
		state = State.MOVE
	else:
		state = State.IDLE
		figure.stance = idle_stance


## A man who has fought, and has steadied out of reach of the fight, walks
## back to his nearest enemy, re-choosing it as the fight moves; once within
## reach he drops the walk, finds a target and fights. Men who have never
## fought (watchmen, posted men), and men sent somewhere by a mission, stay
## as they are.
func _rejoin_fight() -> bool:
	var fit := has_fought and not hero and not civilian and not asleep and _mood == &"steady"
	if not fit or (has_goal and not _rejoining):
		_stop_rejoining()
		return false
	var here := global_position
	var best: Node3D = null
	var best_d := INF
	for e in battle.enemies_of(side):
		var d := here.distance_to(e.global_position)
		if d < best_d:
			best_d = d
			best = e
	if best == null or best_d <= engage_range:
		_stop_rejoining()
		return false
	_rejoining = true
	set_goal(best.global_position, engage_range * 0.8)
	return true


## Drops a walk back to a fight, once he is in it or no longer fit for it.
func _stop_rejoining() -> void:
	if _rejoining:
		_rejoining = false
		clear_goal()


## Picks the enemy to go for: the nearest, unless several of his side are
## at that one already, or another is at his leader's throat (see
## [method Tactics.target_score]). He changes only for one clearly better.
func _choose_target() -> void:
	var cfg: Dictionary = Data.tuning.get("tactics", {})
	var here := global_position
	if _valid(quarry) and here.distance_to(quarry.global_position) < engage_range:
		_ring_set = _ring_set and target == quarry
		target = quarry
		return
	var keep := _valid(target) and here.distance_to(target.global_position) < engage_range * 1.4
	var best: Node3D = target if keep else null
	var best_score := INF
	var lead: Node3D = leader if leader != null and is_instance_valid(leader) else null
	var guard_r := float(cfg.get("guard_radius", 6.0))
	for e in battle.enemies_of(side):
		var d := here.distance_to(e.global_position)
		if d > engage_range:
			continue
		var others := battle.pressing(e) - (1 if e == target else 0)
		var threat := lead != null and e.global_position.distance_to(lead.global_position) < guard_r
		var sc := Tactics.target_score(d, others, threat, cfg)
		if e is Player:
			# The hero draws a little less, so allies get their share.
			sc += 0.6
		if e == target:
			sc -= float(cfg.get("stick", 1.5))
		if sc < best_score:
			best_score = sc
			best = e
	if best != target:
		_ring_set = false
	target = best


## The thinking of a man in the fight, five times a second: his nerve, the
## place he waits his turn in, which way he circles, and a blow he sees
## being wound up against him.
func _tactics(dt: float) -> void:
	var cfg: Dictionary = Data.tuning.get("tactics", {})
	_guard_up -= dt
	_walled = target.global_position.distance_squared_to(global_position) < 25.0 and (_out_of_reach_up() or not battle.wall_between(self, target).is_empty())
	if _walled:
		# (He holds no other man's place at the hero while he goes round.)
		battle.leave_player_slot(self)
	if randf() < float(cfg.get("strafe_switch", 0.12)):
		_strafe = -_strafe
	if not hero and not invulnerable and not player_kill_only:
		var near := float(cfg.get("odds_radius", 8.0))
		var allies := battle.count_near(side, global_position, near) - 1
		var p := battle.player
		if p != null and p.side == side and p.is_alive() and p.global_position.distance_to(global_position) < near:
			allies += 2
		var enemies := 0
		_away = Vector3.ZERO
		for e in battle.enemies_of(side):
			var off := global_position - e.global_position
			off.y = 0.0
			var d2 := off.length_squared()
			if d2 < near * near:
				enemies += 1
				_away += off / maxf(d2, 0.25)
		nerve = Tactics.nerve_drift(nerve, allies, enemies, health / maxf(max_health, 1.0), grit, dt, cfg)
		if _mood_t > 0.0:
			_fear_passes(dt)
		else:
			var mood := Tactics.mood_for(nerve, cfg)
			if mood != _mood:
				_mood = mood
				if mood == &"falter":
					_mood_t = randf_range(2.5, 4.5)
				elif mood == &"rout":
					_mood_t = randf_range(3.5, 5.5)
					Sfx.play_at(&"shout", global_position + Vector3(0, 1.5, 0), -4.0)
	if not (target is Player):
		return
	var p := target as Player
	# Waiting his turn: his place in the ring of men round the hero.
	if not battle.has_player_slot(self):
		var waiters := battle.waiting_for(p)
		var round_yaw := Tactics.yaw_of(p.global_transform.basis.z)
		var bearings := PackedFloat32Array()
		for w in waiters:
			bearings.append(Tactics.yaw_of(w.global_position - p.global_position))
		var mine := Tactics.yaw_of(global_position - p.global_position)
		var angles := Tactics.ring_angles(waiters.size(), round_yaw, float(cfg.get("ring_step", 0.75)),
			float(cfg.get("ring_arc", 2.2)))
		if not angles.is_empty():
			var want := angles[clampi(Tactics.ring_index(mine, bearings, round_yaw), 0, angles.size() - 1)]
			_ring_yaw = want if not _ring_set else lerp_angle(_ring_yaw, want, 0.35)
			_ring_set = true
	# A blow wound up against him: a practised man reads it.
	var close := global_position.distance_to(p.global_position) < float(weapon.get("reach", 1.7)) + 1.2
	if close and p.winding_up():
		if not _windup_seen:
			_windup_seen = true
			match Tactics.answer_to_windup(skill, figure.has_shield(), randf(), cfg):
				&"step_back":
					_step_back = float(cfg.get("step_back_time", 0.5))
				&"guard":
					_guard_up = 0.7
					_block_show = 0.7
	else:
		_windup_seen = false


## A mood lasts its time, whether he still has an enemy before him or has run
## out of reach of them all: then he steadies, enough to come back.
func _fear_passes(dt: float) -> void:
	if _mood_t <= 0.0:
		return
	_mood_t -= dt
	if _mood_t <= 0.0 and _mood != &"steady":
		var cfg: Dictionary = Data.tuning.get("tactics", {})
		nerve = maxf(nerve, float(cfg.get("rally_to", 0.45)))
		_mood = &"steady"
		_mood_t = float(cfg.get("rally_hold", 3.0))


## Mission scripts: his nerve breaks outright, and he runs for
## [param seconds] before he can steady (Athena's aegis, Odyssey 22.297).
func panic(seconds: float) -> void:
	if state == State.DEAD or hero:
		return
	nerve = 0.0
	_mood = &"rout"
	_mood_t = seconds


## The hero, in his aristeia, is near (see Player): his nerve gives by
## [param amount]. A hero-named man of the story is not moved by it.
func shaken(amount: float) -> void:
	if state == State.DEAD or hero or invulnerable or civilian:
		return
	nerve = maxf(nerve - amount, 0.0)


## The hero, in his aristeia, is near (see Player): his men's nerve steadies
## by [param amount].
func rally(amount: float) -> void:
	if state == State.DEAD or civilian:
		return
	nerve = minf(nerve + amount, 1.0)


## A comrade has fallen near him (see Battlefield): his nerve takes the blow.
func comrade_down(was_captain: bool) -> void:
	if hero or invulnerable or player_kill_only or civilian:
		return
	nerve = maxf(nerve - Tactics.nerve_shock(was_captain, grit, Data.tuning.get("tactics", {})), 0.0)


## &"steady", &"falter" or &"rout".
func mood() -> StringName:
	return _mood


func _perceive(dt: float) -> void:
	var p := battle.player
	if p == null or not p.is_alive() or p.side == side or oblivious:
		return
	var eye := eye_position()
	var to := p.eye_position() - eye
	var dist := to.length()
	var cfg: Dictionary = Data.tuning.get("stealth", {})
	var gain := 0.0
	if dist < 30.0:
		var flat := Vector3(to.x, 0, to.z)
		var angle := rad_to_deg(_forward().angle_to(flat)) if flat.length() > 0.01 else 0.0
		var los := false
		if dist < float(cfg.get("view_range", 21.0)) + 1.0 and not asleep:
			var q := PhysicsRayQueryParameters3D.create(eye, p.eye_position(), 1)
			los = get_world_3d().direct_space_state.intersect_ray(q).is_empty()
		gain = Combat.detection_gain(dist, angle, p.crouching, p.move_speed(), los, asleep, cfg)
	if gain > 0.0:
		detection += gain * dt
	else:
		detection -= float(cfg.get("forget_rate", 0.3)) * dt
	detection = clampf(detection, 0.0, 1.0)
	if detection >= 1.0:
		alert(p)
	elif detection > 0.45 and not asleep:
		# Suspicious: turn toward the sound.
		_face(Vector3(to.x, 0, to.z), dt, 2.0)


## Makes a watchman aware of [param source] and raises the cry.
func alert(source: Node3D) -> void:
	if state == State.DEAD or _taken or (aware and not asleep):
		return
	aware = true
	asleep = false
	figure.sleeping = false
	detection = 1.0
	hold = false
	figure.stance = &"guard"
	if civilian:
		return
	target = source
	_stun = 0.5
	Sfx.play_at(&"shout", global_position + Vector3(0, 1.5, 0))
	alerted.emit(self)


func _maybe_throw() -> void:
	if throws_left <= 0 or _attack_pending or _cooldown > 0.0 or not _valid(target):
		return
	var dist := global_position.distance_to(target.global_position)
	if dist < 8.0 or dist > 19.0 or randf() > 0.22:
		return
	var q := PhysicsRayQueryParameters3D.create(eye_position(), target.global_position + Vector3(0, 1.2, 0), 1)
	if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():
		return
	throws_left -= 1
	figure.attack(&"throw", 0.5, 0.12, 0.5)
	_attack_pending = true
	_attack_is_throw = true
	_attack_timer = 0.56
	_cooldown = 2.4


func _begin_attack() -> void:
	var slow := 1.0 + (1.0 - skill) * 0.4
	var windup := maxf(float(weapon.get("windup", 0.3)) * slow + 0.14, float(Data.tune("ai.least_windup", 0.45)))
	# Now and then a practised man winds up a heavy blow: slow enough to
	# see coming, hard enough to drive through a held shield.
	_attack_heavy = randf() < float(Data.tune("combat.ai_heavy_chance", 0.22)) * skill * 1.6 and not civilian
	if _attack_heavy:
		windup += float(Data.tune("combat.ai_heavy_windup", 0.42))
	var strike := float(weapon.get("strike", 0.12))
	var recover := float(weapon.get("recover", 0.5))
	# Not the same blow every time: one of his weapon's chain, or its heavy.
	var set: Dictionary = (Data.moves.get("sets", {}) as Dictionary).get(weapon_id, {})
	var chain: Array = set.get("chain", [])
	var move_id := str(set.get("heavy", "")) if _attack_heavy else (str(chain[randi() % chain.size()]) if not chain.is_empty() else "")
	_move = (Data.moves.get("moves", {}) as Dictionary).get(move_id, {})
	figure.attack(StringName(str(_move.get("anim", weapon.get("kind", "thrust")))), windup, strike, recover)
	_attack_pending = true
	_attack_is_throw = false
	_attack_timer = windup + strike * 0.6
	_swing_at = strike * 0.6 + 0.07
	var lo := float(Data.tune("ai.attack_cooldown_min", 0.9))
	var hi := float(Data.tune("ai.attack_cooldown_max", 2.0))
	_cooldown = windup + strike + recover + randf_range(lo, hi) * (1.3 - skill * 0.7)


## True when his man stands so far above or below him (a deck, a bank) that
## no blow of either goes home: he must go up to him.
func _out_of_reach_up() -> bool:
	return absf(target.global_position.y - global_position.y) > float(Data.tune("combat.reach_up", 1.4))


func _resolve_attack() -> void:
	if not _valid(target) or _stun > 0.0:
		return
	if _attack_is_throw:
		var from := eye_position() + _forward() * 0.5
		var aim := target.global_position + Vector3(0, 1.15, 0)
		if "velocity" in target:
			aim += (target.velocity as Vector3) * 0.35
		var dvec := aim - from
		var speed := float(Data.weapons.get("spear", {}).get("throw_speed", 25.0))
		var t := dvec.length() / speed
		var vel := dvec / maxf(t, 0.05) + Vector3(0, 4.9 * t, 0)
		vel += Vector3(randf_range(-1, 1), randf_range(-0.6, 0.6), randf_range(-1, 1)) * (1.4 - skill)
		battle.throw_spear(self, side, from, vel, float(Data.weapons.get("spear", {}).get("throw_damage", 80.0)) * 0.55 * damage_scale)
		return
	if _out_of_reach_up():
		return
	var to := target.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	var reach := float(weapon.get("reach", 1.7))
	var arc := deg_to_rad(float(weapon.get("arc_deg", 40.0))) * 0.5 + 0.35
	if dist > reach + 0.5 or (dist > 0.4 and _forward().angle_to(to) > arc):
		if target.has_method("dodged_clear"):
			target.dodged_clear(self)
		return
	var wall := battle.wall_between(self, target)
	if not wall.is_empty():
		# Bronze on stone.
		Sfx.play_at(&"clang", wall["position"], -6.0)
		Impact.sparks(battle, wall["position"], wall["normal"], 0.5)
		return
	# Where the blow lands: mostly the body; a blow aimed high often the head.
	var roll := randf()
	var height := 1.15
	if roll < 0.12 + skill * 0.08 + (0.3 if str(_move.get("aim", "body")) == "head" else 0.0):
		height = 1.58
	elif roll > 0.86:
		height = 0.5
	var base := float(weapon.get("damage", 30.0)) * (0.7 + 0.5 * skill) * damage_scale
	if target is Soldier:
		# Men of the line wear each other down slowly; the player decides the fight.
		base *= float(Data.tune("combat.ai_vs_ai_damage_scale", 0.5))
	if _attack_heavy:
		base *= float(Data.tune("combat.ai_heavy_damage", 1.5))
	if _swoop == &"struck" or _swoop == &"past":
		base *= float(Data.tune("swoop.damage", 1.5))
	var result: Dictionary = target.receive_hit(self, base, height, to.normalized(), weapon_id, _attack_heavy)
	_swoop_landed = not result.is_empty() and not result.get("blocked", false)
	Sfx.strike(target.global_position + Vector3(0, 1.2, 0), weapon_id, result)
	if result.get("blocked", false) and battle != null:
		# Bronze on the shield's rim, between the two of them.
		var back := (global_position - target.global_position).normalized()
		Impact.sparks(battle, target.global_position + back * 0.45 + Vector3(0, 1.15, 0), back + Vector3(0, 0.3, 0),
			1.4 if result.get("broken", false) else 1.0)
	if result.get("broken", false) and target.has_method("stagger"):
		target.stagger(float(Data.tune("combat.guard_break_stagger", 0.9)))
	if result.get("blocked", false):
		_stun = 0.25


## True while he is off balance and open to a riposte.
func is_reeling() -> bool:
	return _reel > 0.0 and state != State.DEAD


## A blow drives him back [param metres] along [param dir], half of it if he
## is a hero: one jolt, which his feet then take up.
func knock(dir: Vector3, metres: float) -> void:
	if hold or state == State.DEAD:
		return
	# The speed from which he stops in that many metres.
	var speed := sqrt(2.0 * _braking() * metres * (0.5 if hero else 1.0))
	_knock = Vector3(dir.x, 0.0, dir.z).normalized() * speed


## How fast his feet get him going (m/s^2), quicker in a fight.
func _accel() -> float:
	return float(Data.tune("tactics.combat_accel", 16.0) if state == State.COMBAT else Data.tune("tactics.accel", 9.0))


## And how fast they stop him.
func _braking() -> float:
	return _accel() * 1.5


## The line of his body, from his feet to the crown of his head (world): up
## when he stands, along the ground when he has been knocked down.
func body_line() -> PackedVector3Array:
	var feet := global_position
	if is_down():
		return PackedVector3Array([feet + Vector3(0, 0.25, 0), feet + _down_dir * 1.6 * body_scale + Vector3(0, 0.25, 0)])
	return PackedVector3Array([feet + Vector3(0, 0.1, 0), feet + Vector3(0, 1.75, 0)])


## True while he lies on the ground, knocked off his feet.
func is_down() -> bool:
	return _down_left > float(Data.tune("flow.rise_seconds", 0.9)) * 0.45 and state != State.DEAD


## Takes a kick from [param by] along [param dir]. Returns {} when it does
## nothing to him, else {"guard": it broke his guard, "down": it felled him,
## "damage"}. It never kills by itself. A [param hard] one (struck running or
## from the air) knocks a common man off his feet; a hero only gives ground.
func kicked(by: Node3D, dir: Vector3, hard: bool) -> Dictionary:
	if state == State.DEAD or invulnerable or _taken or yielded or body_scale > 1.4:
		return {}
	if not aware or asleep:
		alert(by)
	var flow: Dictionary = Data.tuning.get("flow", {})
	var guarded := _block_show > 0.0 or _guard_up > 0.0
	var hurt := minf(float(flow.get("kick_damage", 6.0)), maxf(health - 1.0, 0.0))
	health -= hurt
	_guard_up = 0.0
	_block_show = 0.0
	Sfx.play_at(&"grunt", global_position + Vector3(0, 1.3, 0), -5.0)
	if _valid(by) and not civilian:
		target = by
	var result := {"guard": guarded, "down": false, "damage": hurt}
	if hard and knock_down(dir * float(flow.get("kick_shove_running", 9.0)) * 0.4, by):
		result["down"] = true
	else:
		# Winded and thrown back; his guard is open, but he is on his feet.
		_stun = maxf(_stun, float(flow.get("kick_stagger", 0.85)) * (0.5 if hero else 1.0))
		_attack_pending = false
		figure.flinch(1.2, 0.0, &"body")
		shove(dir, float(flow.get("kick_shove", 7.0)), by)
	hit_taken.emit(by, {"kick": true, "blocked": false, "killed": false, "damage": hurt, "zone": &"body"})
	return result


## Throws him back along [param dir] at [param speed] m/s. Against a wall he
## is stunned and hurt; into another man they both stumble (see
## [method Combat.slam]). [param by] is told of it.
func shove(dir: Vector3, speed: float, by: Node3D = null) -> void:
	if hold or state == State.DEAD:
		return
	_thrown = Vector3(dir.x, 0.0, dir.z).normalized() * speed * (0.5 if hero else 1.0)
	_thrown_by = by


## Knocks him off his feet, falling along [param push] (m/s): he lies a while,
## open to a finishing blow, and gets up. False when he keeps his feet: a
## hero, a giant, a man the story needs standing, or one already down.
func knock_down(push: Vector3, by: Node3D = null) -> bool:
	if state == State.DEAD or invulnerable or _taken or yielded or hero or player_kill_only or body_scale > 1.4 or _down_left > 0.0:
		return false
	if not aware or asleep:
		alert(by)
	var flow: Dictionary = Data.tuning.get("flow", {})
	var lie := float(flow.get("down_seconds", 1.9))
	var rise := float(flow.get("rise_seconds", 0.9))
	_down_left = lie + rise
	_attack_pending = false
	_guard_up = 0.0
	_block_show = 0.0
	_step_back = 0.0
	_stun = maxf(_stun, _down_left)
	_reel = maxf(_reel, lie + rise * 0.55)
	_down_dir = Vector3(push.x, 0.0, push.z).normalized() if Vector2(push.x, push.z).length() > 0.05 else -_forward()
	_thrown = Vector3(push.x, 0.0, push.z) * (0.0 if hold else 1.0)
	_thrown_by = by
	figure.knock_down(push, lie, rise)
	var pos := global_position
	if is_inside_tree():
		get_tree().create_timer(0.55, true, true).timeout.connect(func() -> void:
			Sfx.play_at(&"fall", pos, -3.0)
			if is_instance_valid(battle):
				Impact.dust(battle, pos + _down_dir * 0.8 + Vector3(0, 0.05, 0), 0.9))
	return true


## Moves him while he is thrown back, and looks for what he meets.
func _carry_thrown(delta: float) -> void:
	var speed := _thrown.length()
	if speed < 0.2:
		_thrown = Vector3.ZERO
		return
	velocity.x = _thrown.x
	velocity.z = _thrown.z
	_thrown = _thrown.move_toward(Vector3.ZERO, float(Data.tune("flow.shove_drag", 13.0)) * delta)


## After the step: did he, thrown back, run into a wall or another man?
func _meet_thrown() -> void:
	if _thrown == Vector3.ZERO:
		return
	var flow: Dictionary = Data.tuning.get("flow", {})
	var speed := _thrown.length()
	var way := _thrown.normalized()
	for i in get_slide_collision_count():
		var n := get_slide_collision(i).get_normal()
		if absf(n.y) < 0.5 and n.dot(way) < -0.6:
			_slam(Combat.slam(speed, true, flow), get_slide_collision(i).get_position())
			return
	if battle == null:
		return
	for s in battle.living(side):
		if s == self or s.is_down() or s.yielded:
			continue
		var to := s.global_position - global_position
		if absf(to.y) > 1.0:
			continue
		to.y = 0.0
		if to.length() < 0.85 and to.dot(way) > 0.0:
			var met := Combat.slam(speed, false, flow)
			if met.is_empty():
				return
			s.stagger(float(met["stagger"]))
			s.shove(way, speed * 0.55, null)
			_slam(met, global_position + to * 0.5 + Vector3(0, 1.0, 0), false)
			return


func _slam(met: Dictionary, at: Vector3, wall: bool = true) -> void:
	if met.is_empty():
		return
	_thrown = Vector3.ZERO
	var by := _thrown_by
	_thrown_by = null
	if _down_left <= 0.0:
		stagger(float(met["stagger"]))
	health -= float(met["damage"])
	if player_kill_only and not (by is Player):
		health = maxf(health, 1.0)
	health = maxf(health, least_health)
	Sfx.play_at(&"fall" if wall else &"gear_step", at, -1.0)
	if wall and battle != null:
		Impact.dust(battle, at, 0.8)
	var killed := health <= 0.0
	if killed:
		_die(by, -_forward(), false)
	if _valid_thrower(by):
		by.on_slam(self, wall, killed)


func _valid_thrower(by) -> bool:
	return is_instance_valid(by) and (by as Node).has_method("on_slam")


## Takes a blow. Returns {"blocked", "killed", "damage", "zone", "stealth"},
## with "broken" when a [param heavy] blow beat his shield aside.
func receive_hit(attacker: Node3D, base_damage: float, height: float, dir: Vector3, _weapon: String = "",
		heavy: bool = false, blow: Dictionary = {}) -> Dictionary:
	var result := _take_hit(attacker, base_damage, height, dir, heavy, blow)
	if not result.is_empty():
		hit_taken.emit(attacker, result)
	return result


func _take_hit(attacker: Node3D, base_damage: float, height: float, dir: Vector3, heavy: bool,
		blow: Dictionary) -> Dictionary:
	if state == State.DEAD or invulnerable or _taken or yielded:
		return {}
	# A finishing blow (see Player) is not turned aside and always kills; a
	# critical one hits harder (the attacker has already counted that). Either,
	# if it kills with a cutting blow, may take a head or an arm.
	var finisher := bool(blow.get("finisher", false)) and can_be_finished()
	var crit := bool(blow.get("crit", false))
	var to_att := attacker.global_position - global_position if attacker != null else -dir
	var behind := Combat.is_behind(_forward(), to_att)
	var by_player := attacker is Player
	# An unaware or sleeping man dies without a sound.
	if by_player and (not aware or asleep):
		health = 0.0
		Blood.spray(battle, global_position + Vector3(0, 1.3, 0), dir + Vector3(0, 0.4, 0), 1.2)
		_die(attacker, dir, true)
		return {"blocked": false, "killed": true, "damage": max_health, "zone": &"body", "stealth": true}
	var cfg: Dictionary = Data.tuning.get("combat", {})
	if figure.has_shield() and not behind and _stun <= 0.0 and _reel <= 0.0 and not civilian and not finisher:
		var chance := 0.08 + 0.42 * skill
		if _guard_up > 0.0 or _mood == &"falter":
			# His shield already up against a blow he saw coming, or giving ground behind it.
			chance = maxf(chance, 0.85)
		if _attack_pending:
			chance *= 0.35
		if randf() < chance:
			_block_show = 0.5
			_face(to_att, 1.0, 100.0)
			if not heavy:
				return {"blocked": true, "killed": false, "damage": 0.0, "zone": &"body"}
			# A heavy blow beats the shield aside and lands, weakened.
			stagger(float(cfg.get("guard_break_stagger", 0.9)))
			health -= base_damage * float(cfg.get("guard_break_leak", 0.4))
			if player_kill_only and not by_player:
				health = maxf(health, 1.0)
			health = maxf(health, least_health)
			if health <= 0.0:
				_die(attacker, dir, false)
				return {"blocked": true, "broken": true, "killed": true, "damage": base_damage, "zone": &"body"}
			return {"blocked": true, "broken": true, "killed": false, "damage": base_damage, "zone": &"body"}
	var zone := Combat.hit_zone(height, body_scale, figure.crouching)
	var dmg := Combat.damage(base_damage, zone, Combat.armor_value(str(figure.look.get("armor", "none"))), behind, randf(), cfg)
	if finisher:
		dmg = maxf(dmg, health + 1.0)
	health -= dmg
	if player_kill_only and not by_player:
		health = maxf(health, 1.0)
	health = maxf(health, least_health)
	Blood.spray(battle, global_position + Vector3(0, clampf(height, 0.3, 1.65), 0), -dir + Vector3(0, 0.5, 0),
		1.4 if zone == &"head" else 1.0)
	figure.bloody(global_position + Vector3(0, clampf(height, 0.9, 1.45) * body_scale, 0) + (attacker.global_position - global_position).normalized() * 0.14
		if attacker != null else global_position + Vector3(0, 1.2, 0), float(Data.tune("blood.on_wound", 0.15)) * (1.5 if blow.get("crit", false) or blow.get("finisher", false) else 1.0))
	# Knocked round the way the blow went: a forehand from the striker's
	# right meets this man's left and turns him to his right, and so on.
	var from := str(blow.get("from", ""))
	if not is_down():
		figure.flinch(1.0, -1.0 if from == "right" else (1.0 if from == "left" else 0.0), zone)
	_stun = float(cfg.get("hit_stun", 0.38)) * (0.5 if hero else 1.0)
	if _attack_pending and not hero:
		_attack_pending = false
	if not aware or asleep:
		alert(attacker)
	if _valid(attacker) and not civilian:
		target = attacker
	if health <= 0.0:
		var part := StringName(str(blow.get("sever", ""))) if Game.settings.get("blood", true) else &""
		var spear_through := finisher and str(blow.get("move", "")) == "impale"
		_die(attacker, dir, false, part, 2.0 if spear_through else 1.0)
		return {"blocked": false, "killed": true, "damage": dmg, "zone": zone, "crit": crit or finisher,
			"finisher": finisher, "severed": part if figure.is_severed(part) else &""}
	Sfx.play_at(&"grunt", global_position + Vector3(0, 1.4, 0), -4.0)
	if crit and not hero:
		# A critical blow that does not kill leaves him reeling: open to the next.
		stagger(float(cfg.get("crit_stagger", 0.7)))
	return {"blocked": false, "killed": false, "damage": dmg, "zone": zone, "crit": crit}


## True when he is open to a finishing blow (see [method Combat.can_finish]):
## an aware man in the fight, not one the story needs alive.
func can_be_finished() -> bool:
	if state == State.DEAD or invulnerable or _taken or yielded or hero or player_kill_only or not aware or asleep:
		return false
	return Combat.can_finish(health, max_health, is_reeling(), Data.tuning.get("combat", {}))


## [param sever] is a part cut off by the blow (see [method Humanoid.sever]);
## [param push] scales how hard the blow throws him (a spear driven through).
func _die(killer: Node3D, dir: Vector3, quiet: bool, sever: StringName = &"", push: float = 1.0) -> void:
	state = State.DEAD
	health = 0.0
	collision_layer = 0
	collision_mask = 0
	velocity = Vector3.ZERO
	# Struck from the front a man goes over backward; from behind, on his face.
	var fall_forward := _forward().dot(dir) > 0.0
	_thrown = Vector3.ZERO
	_down_left = 0.0
	figure.die(fall_forward, dir.normalized() * (3.0 if quiet else 4.5) * push)
	if sever != &"":
		figure.sever(sever, dir.normalized() * 4.0)
		Sfx.play_at(&"chop", global_position + Vector3(0, 1.4, 0), -2.0)
	if not quiet:
		Sfx.play_at(&"death", global_position + Vector3(0, 1.4, 0))
	var pos := global_position
	var tree := get_tree()
	if tree != null:
		# He reaches the ground about 0.8 s into the fall (Humanoid.die).
		tree.create_timer(0.8).timeout.connect(func() -> void:
			Sfx.play_at(&"fall", pos, -4.0 if quiet else 0.0)
			if wading > 0.0 and is_instance_valid(battle):
				Impact.splash(battle, pos, 1.2))
		tree.create_timer(0.9).timeout.connect(func() -> void:
			if is_instance_valid(battle):
				# Under him where he came to lie, which a body thrown by the
				# blow may be a stride from where he stood.
				var at := pos
				if is_instance_valid(figure):
					var hips := figure.body_point(Vector3.ZERO)
					at = Vector3(hips.x, pos.y, hips.z)
				Blood.pool(battle, at))
	var picked := false
	if weapon_id == "spear" and battle != null and randf() < 0.45:
		battle.drop_spear(pos + Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.8, 0.8)))
		picked = true
	# What he held flies from his hands (a spear left to pick up stays a pickup).
	figure.drop_gear(dir.normalized() * 2.5, not picked)
	died.emit(self, killer)
	set_physics_process(false)


## True when this man could be taken silently: alive, mortal, a common
## soldier, and either unaware of the hero or asleep (see [Takedown]).
func can_be_taken() -> bool:
	return state != State.DEAD and not _taken and not invulnerable and not hero and not player_kill_only \
		and (not aware or asleep)


## True from when a silent takedown of him begins.
func is_taken() -> bool:
	return _taken


## Begins a silent takedown by [param by]: he stops where he is and his
## figure plays its part. Returns the kind of act (see [Takedown]).
func begin_takedown(by: Node3D) -> StringName:
	var kind := Takedown.kind_for(asleep)
	_taken = true
	velocity = Vector3.ZERO
	has_goal = false
	_attack_pending = false
	detection = 0.0
	target = by
	figure.taken(kind)
	return kind


## The hand goes over his mouth: what he held falls to the ground.
func takedown_seized() -> void:
	if weapon_id == "spear" and battle != null:
		battle.drop_spear(global_position + _forward() * 0.6 + Vector3(randf_range(-0.3, 0.3), 0.0, 0.0))
	Sfx.play_at(&"knock", global_position + Vector3(0, 0.3, 0), -14.0)


## The blade goes in, at [param at], driven along [param dir].
func takedown_stabbed(at: Vector3, dir: Vector3) -> void:
	if battle != null:
		Blood.spray(battle, at, -dir + Vector3(0, 0.3, 0), 0.7)


## Ends a takedown by [param by]: he is dead where he was laid, without a sound.
func finish_takedown(by: Node3D) -> void:
	if state == State.DEAD:
		return
	state = State.DEAD
	health = 0.0
	collision_layer = 0
	collision_mask = 0
	velocity = Vector3.ZERO
	if battle != null:
		Blood.pool(battle, global_position, 1.0)
	died.emit(self, by)
	set_physics_process(false)


## Leaves the soldier reeling for [param seconds], unable to act.
## Taken out of the field by a god, without a wound (Iliad 3.380-382, Aphrodite
## takes Paris in mist; 5.311-317, Aeneas carried off). He is not dead: no
## fall, no kill counted, no nerve lost by the men about him. He is gone.
func vanish() -> void:
	if state == State.DEAD:
		return
	state = State.DEAD
	health = 0.0
	collision_layer = 0
	collision_mask = 0
	velocity = Vector3.ZERO
	visible = false


func stagger(seconds: float) -> void:
	_stun = maxf(_stun, seconds)
	_reel = maxf(_reel, seconds)
	_attack_pending = false
	if not is_down():
		figure.flinch(1.5)


## Takes [param id] in hand in place of what he held (Paris draws his sword
## once his spear is cast, Iliad 3.361).
func arm(id: String) -> void:
	weapon_id = id
	weapon = Data.weapons.get(id, {})
	throws_left = 0
	figure.set_weapon(id)


## Takes him out of the fight (a beaten man the story now handles: Paris
## spent before Menelaus, then dragged off by the helmet). A blow he has wound
## up is dropped; he strikes no more, takes no blow and no longer moves of his
## own accord, however long the scene runs, and his figure takes
## [param stance]. The mission poses and moves him meanwhile (see
## [member yielded]). [method resume_fight] gives him back to the fight.
func yield_fight(stance: StringName = &"spent") -> void:
	if state == State.DEAD:
		return
	yielded = true
	_attack_pending = false
	_swing_at = -1.0
	_step_back = 0.0
	_knock = Vector3.ZERO
	_thrown = Vector3.ZERO
	if _down_left > 0.0:
		_down_left = 0.0
		figure.stand_up()
	velocity = Vector3.ZERO
	has_goal = false
	figure.speed = 0.0
	figure.blocking = false
	figure.stance = stance


## Gives a man taken out by [method yield_fight] back to the fight: he gets to
## his feet and comes on again.
func resume_fight() -> void:
	if not yielded:
		return
	yielded = false
	_stun = 0.0
	_reel = 0.0
	_cooldown = maxf(_cooldown, 0.6)
	figure.stance = &"guard"


## Kills the soldier outright (used by missions for scripted deaths).
func kill(dir: Vector3 = Vector3.FORWARD) -> void:
	if state != State.DEAD:
		_die(null, dir, false)


func _combat_velocity(delta: float) -> Vector3:
	if not _valid(target):
		target = null
		state = State.IDLE
		return Vector3.ZERO
	var cfg: Dictionary = Data.tuning.get("tactics", {})
	var to := target.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	var dir := to / maxf(dist, 0.001)
	var across := dir.cross(Vector3.UP)
	var reach := float(weapon.get("reach", 1.7))
	var run := float(Data.tune("ai.run_speed", 4.4)) * (0.92 + 0.16 * skill) * _pace
	# Broken, he runs from the enemy; faltering, he gives ground facing him
	# with his shield up.
	var from_them := _away.normalized() if _away.length_squared() > 1e-4 else -dir
	if _mood == &"rout":
		var away := _path_dir(global_position + from_them * 12.0, delta)
		_face(away, delta, 8.0)
		return away * run
	if weapon_id == "bow":
		return _archer_velocity(delta, dir, dist)
	if weapon_id == "sword" and dist > float(Data.tune("archer.bow_beyond", 9.0)) and "bow" in (role.get("weapons", []) as Array) and not _attack_pending:
		arm("bow")
	if swoop_every > 0.0 and not hold:
		var rush := _swoop_velocity(delta, dir, dist, reach)
		if rush != Vector3.INF:
			return rush
	_face(dir, delta)
	if _mood == &"falter":
		_block_show = 0.3
		return from_them * float(cfg.get("give_ground_speed", 1.3)) + across * _strafe * 0.3
	var slot := true
	if target is Player:
		if battle.staging:
			# The hero is in a scene: they stand off from him, shields up.
			_attack_pending = false
			_block_show = 0.2
			_cooldown = maxf(_cooldown, 0.4)
			return -dir * 1.4 if dist < 3.2 else Vector3.ZERO
		slot = battle.take_player_slot(self)
	if _walled and not hold:
		# A corner between them: no blow reaches past it, so round it he goes.
		return _path_dir(target.global_position, delta) * run * 0.7
	var move := Vector3.ZERO
	if hold and dist > reach * 2.4:
		move = Vector3.ZERO
	elif not slot:
		# Waiting his turn: a place in the ring round the hero a few steps
		# off, at his flank or his back, ready to step in.
		var menace := float(cfg.get("menace_distance", 4.2))
		var spot := target.global_position + Tactics.dir_of(_ring_yaw) * menace
		var to_spot := spot - global_position
		to_spot.y = 0.0
		if hold:
			move = Vector3.ZERO
		elif dist > menace + 5.0:
			move = _path_dir(spot, delta) * run
		elif to_spot.length() > 0.6:
			move = to_spot.normalized() * minf(run * 0.6, 0.6 + to_spot.length() * 1.4)
		else:
			# In his place: he stands and watches, ready.
			move = Vector3.ZERO
	else:
		# His turn: in to the distance his weapon wants and swaying there,
		# circling, stepping in to strike and back out after.
		_sway += delta * (1.4 + skill)
		var keep := Tactics.strike_distance(reach, weapon_id == "spear", _sway)
		if _step_back > 0.0:
			move = -dir * float(cfg.get("step_back_speed", 2.6)) + across * _strafe * 0.5
		elif _attack_pending and not _attack_is_throw and not hold and _attack_timer < 0.26 and dist > reach * 0.55:
			# Into his own blow: a stride, not a blow from the spot.
			move = dir * float(Data.tune("flow.ai_step_in", 2.6))
		elif dist > keep + 1.6:
			move = _path_dir(target.global_position, delta) * (run if dist > keep + 3.0 else run * 0.6)
		elif dist > keep + 0.25:
			move = dir * run * 0.4 + across * _strafe * 0.5
		elif dist < keep - 0.45:
			move = -dir * 1.5 + across * _strafe * 0.3
		else:
			move = across * _strafe * float(cfg.get("circle_speed", 0.9))
		if dist <= reach * 0.97 and _cooldown <= 0.0 and _stun <= 0.0 and not _attack_pending \
				and not civilian and not weapon.is_empty() and _step_back <= 0.0 and not _walled:
			_begin_attack()
	return move


## An archer's part in the fight: he keeps his distance, raises the bow at his
## man, draws, holds a moment on the mark and looses; with a man upon him he
## takes his sword, if he has one, and the bow again when he is clear of him.
## The numbers are tuning.json "archer".
func _archer_velocity(delta: float, dir: Vector3, dist: float) -> Vector3:
	var cfg: Dictionary = Data.tuning.get("archer", {})
	var bow := figure.bow
	var own: Array = role.get("weapons", [])
	if dist < float(cfg.get("sword_within", 3.4)) and "sword" in own:
		_draw_t = -1.0
		arm("sword")
		_cooldown = maxf(_cooldown, 0.5)
		return Vector3.ZERO
	_face(dir, delta, 7.0)
	var staged: bool = target is Player and battle.staging
	var run := float(Data.tune("ai.run_speed", 4.4)) * _pace
	var near := float(cfg.get("nearest", 6.0))
	var far := minf(float(role.get("farthest", cfg.get("farthest", 34.0))), maxf(engage_range, 8.0))
	if bow == null or bow.broken or staged or _mood == &"rout":
		_draw_t = -1.0
		if bow != null:
			bow.lower()
		return -dir * run * 0.8 if _mood == &"rout" else Vector3.ZERO
	var chest := target.global_position + Vector3(0.0, 1.2, 0.0)
	if _draw_t < 0.0:
		bow.nocked = _cooldown < 0.7
		if _cooldown <= 0.0 and _stun <= 0.0 and dist < far and _clear_shot(chest):
			_draw_t = 0.0
		elif _cooldown < 0.8 and dist < far:
			bow.aim_at(chest)
		else:
			bow.lower()
		if hold:
			return Vector3.ZERO
		if dist > far * 0.9 or (_cooldown <= 0.0 and dist > near):
			# Out of reach, or something between them: nearer.
			return _path_dir(target.global_position, delta) * run * 0.8
		return -dir * 1.6 if dist < near else Vector3.ZERO
	if _stun > 0.0:
		_draw_t = -1.0
		return Vector3.ZERO
	var draw := float(cfg.get("draw", 0.95))
	_draw_t += delta
	bow.aim_at(chest + (target.get("velocity") as Vector3 if "velocity" in target else Vector3.ZERO) * 0.3)
	if _draw_t > 0.3 and bow.drawn <= 0.0:
		Sfx.play_at(&"bow_draw", eye_position(), -8.0)
	bow.drawn = smoothstep(0.3, 0.3 + draw, _draw_t)
	if _draw_t >= 0.3 + draw + float(cfg.get("hold", 0.35)):
		_let_fly(chest, cfg)
	return Vector3.ZERO


func _clear_shot(at: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(eye_position(), at, 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Looses the arrow at [param chest], leading a man who runs, wide by his own
## want of skill.
func _let_fly(chest: Vector3, cfg: Dictionary) -> void:
	_draw_t = -1.0
	_cooldown = randf_range(float(cfg.get("rest_min", 2.2)), float(cfg.get("rest_max", 4.2)))
	var from := figure.bow.loose()
	var speed := float(cfg.get("speed", 42.0))
	var t := from.distance_to(chest) / speed
	var aim := chest
	if "velocity" in target:
		aim += (target.get("velocity") as Vector3) * t * 0.8
	var wide := float(cfg.get("miss", 1.1)) * (1.0 - skill) * from.distance_to(chest) / 20.0
	aim += Vector3(randf_range(-wide, wide), randf_range(-wide, wide) * 0.6, randf_range(-wide, wide))
	var v := (aim - from) / maxf(t, 0.05) + Vector3(0.0, 4.9 * t, 0.0)
	battle.shoot_arrow(self, side, from + v.normalized() * 0.3, v, float(role.get("arrow_damage", cfg.get("damage", 30.0))) * damage_scale)
	Sfx.play_at(&"bow_loose", from, -2.0)


## One step of a champion's rush (see [member swoop_every]), or INF while he
## fights on as any man does.
func _swoop_velocity(delta: float, dir: Vector3, dist: float, reach: float) -> Vector3:
	var cfg: Dictionary = Data.tuning.get("swoop", {})
	var staged := target is Player and battle.staging
	if _swoop == &"":
		_swoop_wait += delta
		if _swoop_wait < swoop_every or staged or _stun > 0.0 or _attack_pending or _walled or dist > 7.0:
			return Vector3.INF
		_swoop_to(&"back")
	elif _stun > 0.0 or staged:
		# Struck hard enough to stop him, or the story steps in.
		_swoop_to(&"")
		return Vector3.INF
	_swoop_t += delta
	match _swoop:
		&"back":
			_face(dir, delta)
			_block_show = 0.3
			_guard_up = 0.3
			if dist >= float(cfg.get("back_to", 8.0)) or _swoop_t > float(cfg.get("back_seconds", 1.7)):
				_swoop_to(&"gather")
			return -dir * float(cfg.get("back_speed", 4.6))
		&"gather":
			# Behind his shield, low, his eyes on his man: the warning.
			_face(dir, delta, 16.0)
			_block_show = 0.3
			_guard_up = 0.3
			figure.crouching = true
			if _swoop_t > float(cfg.get("gather", 0.8)):
				_swoop_dir = dir
				_swoop_far = maxf(dist, 1.0)
				_swoop_to(&"rush")
				Sfx.play_at(&"shout", global_position + Vector3(0, 1.5, 0), 0.0)
			return Vector3.ZERO
		&"rush":
			if dist > _swoop_far * (1.0 - float(cfg.get("track_share", 0.5))):
				_swoop_dir = dir
			_face(_swoop_dir, delta, 14.0)
			var speed := float(cfg.get("rush_speed", 9.0))
			if not _attack_pending and dist < reach * 0.8 + speed * 0.24:
				_begin_attack()
				_attack_heavy = true
				_attack_timer = 0.24
				figure.attack(&"thrust" if weapon_id == "spear" else &"slash", 0.2, 0.1, 0.45)
				_swoop_to(&"struck")
			elif _swoop_t > _swoop_far / speed + 0.5:
				_swoop_to(&"past")
			return _swoop_dir * speed
		&"struck":
			if _swoop_t > 0.34:
				_swoop_to(&"past")
			return _swoop_dir * float(cfg.get("rush_speed", 9.0)) * (1.0 if dist > 0.9 else 0.0)
		&"past":
			# His weight carries him by, and for a moment he is open.
			if _swoop_t > 0.25:
				_swoop_to(&"")
				if not _swoop_landed:
					stagger(float(cfg.get("open_seconds", 1.3)))
			return _swoop_dir * 3.0
	return Vector3.INF


func _swoop_to(stage: StringName) -> void:
	if stage != &"gather":
		figure.crouching = false
	if stage == &"":
		_swoop_wait = 0.0
	if stage == &"rush":
		_swoop_landed = false
	_swoop = stage
	_swoop_t = 0.0
	if stage != &"":
		swooped.emit(stage)


## How near a blow of his at [param who] is to falling: 0 when he aims none,
## then rising to 1 as it lands.
func aiming_at(who: Node3D) -> float:
	if target != who or not is_alive() or _stun > 0.0:
		return 0.0
	if _swoop in [&"gather", &"rush"]:
		return 0.8
	if not _attack_pending:
		return 0.0
	return clampf(1.0 - _attack_timer / 0.6, 0.15, 1.0)


## Which part of a rush he is in, &"" when none (see [member swoop_every]).
func swoop_stage() -> StringName:
	return _swoop


func _travel_velocity(delta: float) -> Vector3:
	var walk := float(Data.tune("ai.walk_speed", 1.5)) * _pace
	var run := float(Data.tune("ai.run_speed", 4.4)) * _pace * haste
	var dest := Vector3.ZERO
	var speed := run
	var stop_at := goal_radius
	var face_when_there := Vector3.ZERO
	if has_goal:
		dest = goal
	elif leader != null and is_instance_valid(leader):
		if hold:
			return Vector3.ZERO
		# Beside and behind him, the way he is going (not the way he looks),
		# at his pace: faster only to catch up.
		var lv: Vector3 = leader.get("velocity") if "velocity" in leader else Vector3.ZERO
		lv.y = 0.0
		var lspeed := lv.length()
		if lspeed > 0.8:
			_lead_yaw = lerp_angle(_lead_yaw, Tactics.yaw_of(lv), 1.0 - exp(-2.5 * delta))
		var offset := follow_offset
		if _formation:
			offset = Tactics.formation_slot(_slot_i, float(Data.tune("tactics.formation_spacing", 1.7)))
		dest = leader.global_position + Basis(Vector3.UP, _lead_yaw) * offset
		stop_at = 0.9
		var gap := Vector2(dest.x - global_position.x, dest.z - global_position.z).length()
		speed = clampf(lspeed + gap * 0.9, 0.0, run)
		if lspeed < 0.5 and gap < 3.0:
			speed = minf(speed, walk * 1.4)
		# Halted, each man watches the side he walks on.
		face_when_there = Tactics.dir_of(_lead_yaw - signf(offset.x) * 0.6)
	elif not patrol.is_empty():
		if _patrol_wait > 0.0:
			_patrol_wait -= delta
			figure.stance = &"sentry"
			return Vector3.ZERO
		dest = patrol[_patrol_i]
		speed = walk
		stop_at = 0.7
	else:
		return Vector3.ZERO
	var to := dest - global_position
	to.y = 0.0
	if to.length() <= stop_at:
		if not patrol.is_empty() and not has_goal and leader == null:
			_patrol_i = (_patrol_i + 1) % patrol.size()
			_patrol_wait = randf_range(2.0, 5.0)
		if face_when_there != Vector3.ZERO:
			_face(face_when_there, delta, 3.0)
		figure.stance = idle_stance
		return Vector3.ZERO
	figure.stance = &"guard" if not civilian else &"idle"
	var dir := _path_dir(dest, delta)
	_face(dir, delta, 6.0)
	# Coming up to the place, he slows into it rather than stopping dead.
	return dir * minf(speed, 0.5 + to.length() * 1.3)


func _physics_process(delta: float) -> void:
	if not Humanoid.profiling:
		_step(delta)
		return
	var t0 := Time.get_ticks_usec()
	_step(delta)
	Humanoid.prof["soldiers"] += Time.get_ticks_usec() - t0


## [param going] without what of it would take him over an edge: along it, or
## no step at all.
func _from_the_edge(going: Vector3) -> Vector3:
	var flat := Vector3(going.x, 0.0, going.z)
	if flat.length_squared() < 0.04:
		return going
	var here := global_position
	var drop := float(Data.tune("combat.reach_up", 1.4))
	for turn: float in [0.0, 0.8, -0.8]:
		var way := flat.rotated(Vector3.UP, turn)
		if here.y - battle.underfoot(here + way.normalized() * 0.55) < drop:
			return way * (1.0 if turn == 0.0 else 0.7)
	return Vector3.ZERO


func _step(delta: float) -> void:
	if state == State.DEAD or _taken or yielded:
		return
	# On a phone a man far from the hero thinks and moves every other step,
	# taking both steps' time when he does.
	if Game.lite and battle != null and battle.player != null \
			and global_position.distance_squared_to(battle.player.global_position) > FAR_STEP * FAR_STEP:
		_odd_step = not _odd_step
		if _odd_step:
			_owed += delta
			return
	delta += _owed
	var stretch := delta / maxf(get_physics_process_delta_time(), 1e-4)
	_owed = 0.0
	_cooldown -= delta
	_stun -= delta
	_reel -= delta
	_block_show -= delta
	_step_back = maxf(_step_back - delta, 0.0)
	_think_t -= delta
	if _think_t <= 0.0:
		_think_t = 0.2 + randf() * 0.08
		_think(0.24)
	var desired := Vector3.ZERO
	if not asleep and aware:
		match state:
			State.COMBAT:
				desired = _combat_velocity(delta)
			State.MOVE:
				desired = _travel_velocity(delta)
			_:
				pass
	elif not asleep and not patrol.is_empty():
		desired = _travel_velocity(delta)
	if _stun > 0.0:
		desired = Vector3.ZERO
	wading = Water.depth_at(global_position)
	if wading > 0.0:
		desired *= Combat.wade(wading, float(Data.tune("water.slowest", 0.42)), Data.tuning.get("water", {}))
	if _down_left > 0.0:
		_down_left -= delta
		if _down_left <= 0.0:
			_cooldown = maxf(_cooldown, 0.5)
	elif not asleep:
		desired += battle.separation(self, float(Data.tune("ai.separation", 0.95)))
	if battle != null and battle.edges and _mood != &"rout":
		desired = _from_the_edge(desired)
	# A body takes a moment to get going and a little less to stop; in the
	# fight his feet are quicker.
	var accel := _accel()
	var want := Vector2(desired.x, desired.z)
	var going := Vector2(velocity.x, velocity.z)
	if want.length_squared() < going.length_squared() or want.dot(going) < 0.0:
		accel = _braking()
	velocity.x = move_toward(velocity.x, desired.x, accel * delta)
	velocity.z = move_toward(velocity.z, desired.z, accel * delta)
	velocity += _knock
	_knock = Vector3.ZERO
	_carry_thrown(delta)
	if is_on_floor():
		velocity.y = -1.0
	else:
		velocity.y -= GRAVITY * delta
	# A man standing still on the ground need not be swept against the world.
	var still := desired.length_squared() < 0.0025 and absf(velocity.x) < 0.05 and absf(velocity.z) < 0.05 \
		and is_on_floor()
	if still and _stood:
		velocity.x = 0.0
		velocity.z = 0.0
	else:
		# move_and_slide moves by one physics step: a step taken for two goes twice as far.
		velocity *= stretch
		if _thrown == Vector3.ZERO:
			_footing.step(self, delta)
		else:
			move_and_slide()
		velocity /= stretch
		_meet_thrown()
		if state == State.DEAD:
			return
	_stood = still
	var flat := Vector2(velocity.x, velocity.z).length()
	figure.speed = flat
	if flat > 0.2:
		# Which way his legs carry him, against the way he faces: forward,
		# a step to the side, or giving ground.
		var local := global_transform.basis.inverse() * Vector3(velocity.x, 0.0, velocity.z)
		figure.stride = Vector2(local.x, -local.z).normalized()
	# Footfalls and the rattle of his gear, for men near enough to hear.
	if flat > 0.8 and is_on_floor() and not civilian and battle != null and battle.player != null:
		_step_t -= delta * flat
		if _step_t <= 0.0:
			var wet := wading > float(Data.tune("water.splash_from", 0.08))
			_step_t = 1.3 if wet else 1.9
			var near := global_position.distance_squared_to(battle.player.global_position)
			if wet and near < 26.0 * 26.0:
				Impact.splash(battle, global_position, 0.22 if flat < 2.5 else 0.38)
				if near < 18.0 * 18.0:
					Sfx.play_at(&"wade", global_position, -12.0)
			elif near < 18.0 * 18.0:
				Sfx.play_at(&"gear_step", global_position, -12.0 if flat < 3.0 else -8.0)
	figure.blocking = _block_show > 0.0
	# Unstick: if we want to move but are not, sidestep.
	if desired.length() > 1.0 and get_real_velocity().length() < 0.2:
		_stuck_t += delta
		if _stuck_t > 0.8:
			_strafe = -_strafe
			_repath = 0.0
			velocity += global_transform.basis.x * _strafe * 2.5
			_stuck_t = 0.0
	else:
		_stuck_t = 0.0
	if _attack_pending:
		_attack_timer -= delta
		if _swing_at >= 0.0 and _attack_timer <= _swing_at and not _attack_is_throw:
			_swing_at = -1.0
			Sfx.play_at(Sfx.swing_sound(weapon), global_position + Vector3(0, 1.3, 0), -6.0)
			# A man puts his breath behind a heavy blow, and often a light one.
			if _attack_heavy or randf() < 0.3:
				Sfx.play_at(&"effort", global_position + Vector3(0, 1.5, 0), -2.0 if _attack_heavy else -6.0)
		if _attack_timer <= 0.0:
			_attack_pending = false
			_resolve_attack()
			# A practised man steps back out of reach after his blow.
			if not _attack_is_throw and randf() < 0.25 + 0.55 * skill:
				_step_back = float(Data.tune("tactics.step_back_time", 0.5)) * randf_range(0.7, 1.2)
