class_name Soldier
extends CharacterBody3D
## A fighting man (or townsperson) under AI control. Seeks enemies, closes to
## the reach of his weapon, strikes with a visible wind-up, sometimes takes a
## blow on his shield, and dies where he falls. Watchmen start unaware and
## must see or hear the player first.

signal died(soldier: Soldier, killer: Node3D)
signal alerted(soldier: Soldier)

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
var goal: Vector3 = Vector3.ZERO
var has_goal: bool = false
var goal_radius: float = 2.0
var leader: Node3D
var follow_offset: Vector3 = Vector3.ZERO
var patrol: Array[Vector3] = []
var idle_stance: StringName = &"guard"
var engage_range: float = 24.0
var damage_scale: float = 1.0
var throws_left: int = 0
var body_scale: float = 1.0
## When true only the player's blows can finish this man (fated deaths).
var player_kill_only: bool = false
## True while he is being taken silently (see [method begin_takedown]): he
## neither thinks nor moves of his own accord.
var _taken: bool = false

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
var _odd_step: bool = false
## Standing still on the ground last step (no sweep needed this one).
var _stood: bool = false
## Seconds left off balance (parried, bashed, guard broken): he cannot
## block, and a blow that lands now is a riposte.
var _reel: float = 0.0
var _knock := Vector3.ZERO
var _step_t: float = 0.0
var _attack_is_throw: bool = false
var _repath: float = 0.0
var _nav_dest: Vector3 = Vector3.INF
var _strafe: float = 1.0
var _patrol_i: int = 0
var _patrol_wait: float = 0.0
var _stuck_t: float = 0.0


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
	if weapon_id == "spear" and not hero and variant % 3 == 0:
		throws_left = 1


func _friendly() -> bool:
	var p: Node = battle.player if battle != null else null
	return p == null or side == p.get("side")


## Applies spawn options (see [method Battlefield.spawn]).
func apply_options(opts: Dictionary) -> void:
	if opts.has("name"):
		display_name = opts["name"]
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
	invulnerable = opts.get("invulnerable", false)
	if opts.has("health"):
		max_health = opts["health"]
		health = max_health
	if opts.has("patrol"):
		patrol.assign(opts["patrol"])
	if opts.has("goal"):
		set_goal(opts["goal"], opts.get("goal_radius", 2.0))
	if opts.has("leader"):
		leader = opts["leader"]
		follow_offset = opts.get("follow_offset", Vector3(randf_range(-2.5, 2.5), 0, randf_range(1.5, 4.0)))
	if opts.has("damage_scale"):
		damage_scale = opts["damage_scale"]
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


func _valid(t: Node3D) -> bool:
	return t != null and is_instance_valid(t) and t.has_method("is_alive") and t.is_alive()


func _forward() -> Vector3:
	return -global_transform.basis.z


func _face(dir: Vector3, delta: float, rate: float = 10.0) -> void:
	if dir.length_squared() < 1e-6:
		return
	rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-rate * delta))


func _path_dir(dest: Vector3, delta: float) -> Vector3:
	var direct := dest - global_position
	direct.y = 0.0
	if battle != null and battle.nav_ready and direct.length() > 2.5:
		_repath -= delta
		if _repath <= 0.0 or _nav_dest.distance_squared_to(dest) > 9.0:
			_nav.target_position = dest
			_nav_dest = dest
			_repath = float(Data.tune("ai.repath_seconds", 0.45)) + randf() * 0.2
		var next := _nav.get_next_path_position()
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
	# Keep a live target; otherwise look for the nearest enemy.
	var keep := _valid(target) and global_position.distance_to(target.global_position) < engage_range * 1.4
	if not keep:
		target = battle.nearest_enemy(global_position, side, engage_range)
	else:
		# Switch to something much closer if it turns up.
		var near := battle.nearest_enemy(global_position, side, 4.0)
		if near != null and near != target and global_position.distance_to(target.global_position) > 5.0:
			target = near
	if target != null:
		state = State.COMBAT
		figure.stance = &"guard"
		_maybe_throw()
	elif has_goal or leader != null or not patrol.is_empty():
		state = State.MOVE
	else:
		state = State.IDLE
		figure.stance = idle_stance


func _perceive(dt: float) -> void:
	var p := battle.player
	if p == null or not p.is_alive() or p.side == side:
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
	var windup := float(weapon.get("windup", 0.3)) * slow + 0.14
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
	var to := target.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	var reach := float(weapon.get("reach", 1.7))
	if dist > reach + 0.5:
		return
	var arc := deg_to_rad(float(weapon.get("arc_deg", 40.0))) * 0.5 + 0.35
	if dist > 0.4 and _forward().angle_to(to) > arc:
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
	var result: Dictionary = target.receive_hit(self, base, height, to.normalized(), weapon_id, _attack_heavy)
	Sfx.strike(target.global_position + Vector3(0, 1.2, 0), weapon_id, result)
	if result.get("broken", false) and target.has_method("stagger"):
		target.stagger(float(Data.tune("combat.guard_break_stagger", 0.9)))
	if result.get("blocked", false):
		_stun = 0.25


## True while he is off balance and open to a riposte.
func is_reeling() -> bool:
	return _reel > 0.0 and state != State.DEAD


## Shoves him [param speed] m/s along [param dir]; it dies away in a moment.
func knock(dir: Vector3, speed: float) -> void:
	if hold or state == State.DEAD:
		return
	_knock = Vector3(dir.x, 0.0, dir.z).normalized() * speed * (0.5 if hero else 1.0)


## Takes a blow. Returns {"blocked", "killed", "damage", "zone", "stealth"},
## with "broken" when a [param heavy] blow beat his shield aside.
func receive_hit(attacker: Node3D, base_damage: float, height: float, dir: Vector3, _weapon: String = "",
		heavy: bool = false, blow: Dictionary = {}) -> Dictionary:
	if state == State.DEAD or invulnerable or _taken:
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
	Blood.spray(battle, global_position + Vector3(0, clampf(height, 0.3, 1.65), 0), -dir + Vector3(0, 0.5, 0),
		1.4 if zone == &"head" else 1.0)
	# Knocked round the way the blow went: a forehand from the striker's
	# right meets this man's left and turns him to his right, and so on.
	var from := str(blow.get("from", ""))
	figure.flinch(1.0, -1.0 if from == "right" else (1.0 if from == "left" else 0.0))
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
	if state == State.DEAD or invulnerable or _taken or hero or player_kill_only or not aware or asleep:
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
	figure.die(fall_forward, dir.normalized() * (3.0 if quiet else 4.5) * push + _knock * 0.5)
	if sever != &"":
		figure.sever(sever, dir.normalized() * 4.0)
		Sfx.play_at(&"chop", global_position + Vector3(0, 1.4, 0), -2.0)
	if not quiet:
		Sfx.play_at(&"death", global_position + Vector3(0, 1.4, 0))
	var pos := global_position
	var tree := get_tree()
	if tree != null:
		# He reaches the ground about 0.8 s into the fall (Humanoid.die).
		tree.create_timer(0.8).timeout.connect(func() -> void: Sfx.play_at(&"fall", pos, -4.0 if quiet else 0.0))
		tree.create_timer(0.9).timeout.connect(func() -> void:
			if is_instance_valid(battle):
				Blood.pool(battle, pos))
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
func stagger(seconds: float) -> void:
	_stun = maxf(_stun, seconds)
	_reel = maxf(_reel, seconds)
	_attack_pending = false
	figure.flinch(1.5)


## Kills the soldier outright (used by missions for scripted deaths).
func kill(dir: Vector3 = Vector3.FORWARD) -> void:
	if state != State.DEAD:
		_die(null, dir, false)


func _combat_velocity(delta: float) -> Vector3:
	if not _valid(target):
		target = null
		state = State.IDLE
		return Vector3.ZERO
	var to := target.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	var dir := to / maxf(dist, 0.001)
	_face(dir, delta)
	var reach := float(weapon.get("reach", 1.7))
	var want := reach * 0.8
	var run := float(Data.tune("ai.run_speed", 4.4)) * (0.92 + 0.16 * skill)
	var slot := true
	if target is Player:
		slot = battle.take_player_slot(self)
		if not slot:
			want = 4.2
	var move := Vector3.ZERO
	if hold and dist > reach * 2.4:
		move = Vector3.ZERO
	elif dist > want + 0.2:
		move = _path_dir(target.global_position, delta) * (run if dist > want + 1.2 else run * 0.5)
	elif dist < want * 0.55:
		move = -dir * 1.3
	else:
		move = dir.cross(Vector3.UP) * _strafe * 0.6
	if slot and dist <= reach * 0.97 and _cooldown <= 0.0 and _stun <= 0.0 and not _attack_pending \
			and not civilian and not weapon.is_empty():
		_begin_attack()
	return move


func _travel_velocity(delta: float) -> Vector3:
	var walk := float(Data.tune("ai.walk_speed", 1.5))
	var run := float(Data.tune("ai.run_speed", 4.4))
	var dest := Vector3.ZERO
	var speed := run
	var stop_at := goal_radius
	if has_goal:
		dest = goal
	elif leader != null and is_instance_valid(leader):
		dest = leader.global_position + leader.global_transform.basis * follow_offset
		stop_at = 1.6
		var gap := global_position.distance_to(dest)
		speed = run if gap > 6.0 else walk * 1.8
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
		if has_goal:
			# Arrived: hold here and face the way we came in.
			pass
		elif not patrol.is_empty():
			_patrol_i = (_patrol_i + 1) % patrol.size()
			_patrol_wait = randf_range(2.0, 5.0)
		figure.stance = idle_stance
		return Vector3.ZERO
	figure.stance = &"guard" if not civilian else &"idle"
	var dir := _path_dir(dest, delta)
	_face(dir, delta, 6.0)
	return dir * speed


func _physics_process(delta: float) -> void:
	if not Humanoid.profiling:
		_step(delta)
		return
	var t0 := Time.get_ticks_usec()
	_step(delta)
	Humanoid.prof["soldiers"] += Time.get_ticks_usec() - t0


func _step(delta: float) -> void:
	if state == State.DEAD or _taken:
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
	if not asleep:
		desired += battle.separation(self, float(Data.tune("ai.separation", 0.95)))
	velocity.x = move_toward(velocity.x, desired.x, 22.0 * delta)
	velocity.z = move_toward(velocity.z, desired.z, 22.0 * delta)
	if _knock.length_squared() > 0.01:
		velocity.x += _knock.x
		velocity.z += _knock.z
		_knock = _knock.move_toward(Vector3.ZERO, 30.0 * delta)
	if is_on_floor():
		velocity.y = -1.0
	else:
		velocity.y -= GRAVITY * delta
	# A man standing still on the ground need not be swept against the world.
	var still := desired.length_squared() < 0.0025 and absf(velocity.x) < 0.05 and absf(velocity.z) < 0.05 \
		and is_on_floor() and _knock.length_squared() < 0.01
	if still and _stood:
		velocity.x = 0.0
		velocity.z = 0.0
	else:
		# move_and_slide moves by one physics step: a step taken for two goes twice as far.
		velocity *= stretch
		move_and_slide()
		velocity /= stretch
	_stood = still
	var flat := Vector2(velocity.x, velocity.z).length()
	figure.speed = flat
	# Footfalls and the rattle of his gear, for men near enough to hear.
	if flat > 0.8 and is_on_floor() and not civilian and battle != null and battle.player != null:
		_step_t -= delta * flat
		if _step_t <= 0.0:
			_step_t = 1.9
			var near := global_position.distance_squared_to(battle.player.global_position)
			if near < 18.0 * 18.0:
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
