class_name Player
extends CharacterBody3D
## The hero under the player's control: first-person movement, spear, sword
## and dagger work, the shield, thrown spears, stealth and interaction.

signal died
signal damaged(amount: float, blocked: bool)
signal weapon_changed(weapon_id: String)
signal struck(target: Node3D, result: Dictionary)
## A feat of arms worth telling the player about: "parry", "guard_broken",
## "heavy", "combo", "riposte", "bash", "dodge", "evade", "kick", "felled",
## "swept", "slam".
signal feat(what: StringName)
signal focus_changed(item: Interactable)
## An arrow loosed from the bow, from [param origin] along [param direction].
signal loosed(origin: Vector3, direction: Vector3)

const GRAVITY := 19.0

var battle: Battlefield
var role_id: String = ""
var role: Dictionary = {}
var side: StringName = &"achaean"
var display_name: String = ""
var max_health: float = 100.0
var health: float = 100.0
var max_stamina: float = 100.0
var stamina: float = 100.0
var crouching: bool = false
## Set by a mission: the eye kept low whatever the player does (under a ram).
var stoop: bool = false
var blocking: bool = false
var weapons: Array[String] = []
var weapon_index: int = 0
var spears: int = 0
## When false the player cannot move, look or fight (cutscenes, menus).
var control_enabled: bool = true
## True while the story's camera is out (see [member Mission.cinematic]): he
## neither walks nor strikes, and no blow reaches him.
var staged: bool = false
## Scales the player's own turning (mouse, finger, stick): through a view
## narrowed to a few degrees, as through a glass, a turn moves the picture
## no faster than it would at the full field of view. 1.0 is unchanged.
var look_scale: float = 1.0
## How fast he goes, as a share of his own pace: a mission slows him (cold,
## a man in his arms).
var pace: float = 1.0
## Standing on a ship that carries him (see SeaMission.board): he does not
## walk, and the movement controls steer the ship instead.
var riding: bool = false
## When false movement is frozen but looking is still allowed.
var move_enabled: bool = true
## True while he sits, and must keep his seat: no deed takes a step to its thing.
var rooted: bool = false
var combat_enabled: bool = true
var invulnerable: bool = false
var camera: Camera3D
var viewmodel: Viewmodel
## Interactable currently looked at, or null.
var focus: Interactable
## What the hands are doing beyond fighting: &"helm", &"bound", ... (see
## [method Viewmodel.act]). Set by the mission; empty for weapon and shield.
var action: StringName = &""
## The node an action is held at (the tiller), if any.
var action_anchor: Node3D
## The strength of the action (the strain against the ropes, the turn of the tiller).
var action_drive: float = 0.0
var _action_t: float = 0.0
## 0 to 1 progress of a hold-to-use interaction.
var hold_progress: float = 0.0
## The deed his hands are doing (see [method perform]), or &"", how far into it
## they are (seconds), what they do it to, and what is used by it.
var deed: StringName = &""
var deed_t: float = 0.0
var _deed_at: Node3D
var _deed_use: Interactable
## How far into the deed he may go for now (s): he holds there, straining, until
## it is raised (the bending of the bow, a breath at a time).
var deed_till: float = INF
var _deed_told: bool = false
## Where the deed itself carries him (see [method hoist]).
var _hoisted: Callable = Callable()
## Where the deed itself turns his eyes, and from when (see [method eyes_go]).
var _eyes_goal := Vector3.INF
var _eyes_from: float = 0.0
var kills: int = 0
## His prowess, and his day of glory when the meter fills (see Prowess and
## tuning.json "prowess"). The HUD shows it; the rules live in Prowess.
var prowess := Prowess.new()
var _pcfg: Dictionary = {}
var _rally_wait: float = 0.0
## Days of glory begun this mission (for the debug results).
var aristeias: int = 0
## Harness only: holds the shield up without input.
var debug_block: bool = false
## Harness only: the bow held drawn this far (see Mission's --fp_draw), or -1.
var debug_draw: float = -1.0
## Harness only: accepts injected input without a captured mouse.
var bot_control: bool = false

var _cfg: Dictionary = {}
var _head: Node3D
var _shape: CapsuleShape3D
## Carries him along the walls he walks into (see [Footing]).
var _footing := Footing.new()
var _collider: CollisionShape3D
var _pitch: float = 0.0
var _look_delta := Vector2.ZERO
var _eye: float = 1.62
var _attack_t: float = -1.0
var _attack_hit_at: float = 0.0
var _attack_end: float = 0.0
var _attack_is_throw: bool = false
var _attack_resolved: bool = false
## When the weapon starts to move fast enough to be heard (into the attack).
var _attack_swing_at: float = 0.0
var _attack_swung: bool = false
var _attack_heavy: bool = false
var _attack_scale: float = 1.0
## The blow under way (an entry of "moves" in assets/data/combat_moves.json)
## and its key; and the man it was struck to finish, if any.
var _move: Dictionary = {}
var _move_id: String = ""
var _finish_on: Node3D = null
## A man close in front and open to a finishing blow (reeling, or nearly
## spent), or null: the next blow on him finishes him (see [Combat]).
var finish_target: Node3D = null
var _finish_wait: int = 0
## Sprinting this step: a blow struck running is the weapon's running blow.
var _sprinting: bool = false
## Seconds left of a lunge into a running blow (the body carried by it).
var _dash_left: float = 0.0
## Seconds Strike has been held, or -1 when it is not.
var _strike_held: float = -1.0
## Arrows left in the quiver.
var arrows: int = 0
## False while an arrow must go exactly where it is aimed (the axes).
var bow_assist: bool = true
## How far the bow is drawn (0 to 1), or -1 when it is not.
var _draw: float = -1.0
## Strike let go while drawing: the arrow flies once the string is half back.
var _draw_let_go: bool = false
## Seconds before another arrow can be nocked.
var _bow_recover: float = 0.0
var _combo: int = 0
var _combo_left: float = 0.0
## How long the shield has been up: a guard raised just in time is a parry.
var _block_age: float = 0.0
var _bash_wait: float = 0.0
## A blow asked for while another was under way (&"light", &"heavy",
## &"throw", &"kick"), struck as soon as the arm is free, and for how long it
## is still wanted (s).
var _next: StringName = &""
var _next_left: float = 0.0
## The blow before this one was stopped by a shield or a wall.
var _held_up: bool = false
## The name of the last blow of the chain, so it is not struck twice running.
var _last_move: String = ""
## The way his feet carried him as Strike was let go (x right, y back).
var _heading := Vector2.ZERO
## A kick under way: seconds into it (-1 for none), whether it has landed,
## and whether it was struck running or from the air.
var _kick_t: float = -1.0
var _kick_landed: bool = false
var _kick_hard: bool = false
## A slide under way: seconds left of it, its way, and the men it has felled.
var _slide_left: float = 0.0
var _slide_dir := Vector3.FORWARD
var _slid: Array[Node3D] = []
## This dodge has already let a blow go by (see [method _evaded]).
var _evade_paid: bool = false
## The view widens as he runs and slides: how far now (1 is the option's own).
var _fov_k: float = 1.0
var _dodge_left: float = 0.0
var _dodge_grace: float = 0.0
## Yaw still to turn toward the man a blow was aimed at (strike lock).
var _magnet_yaw: float = 0.0
## Whether the player is turning the view by hand this tick (the assist
## pulls hardest then, so the camera does not wander on its own).
var _looking: bool = false
var _regen_wait: float = 0.0
var _stamina_wait: float = 0.0
var _step_t: float = 0.0
var _dead: bool = false
var _shake: float = 0.0
## Seconds left on the ground, knocked off his feet (see [method bowl_over]).
var _bowled: float = 0.0
var _long_spear: bool = false
## Metres of water about his legs, 0 on dry land.
var wading: float = 0.0
## What carries him besides his own legs (m/s, level): the river's current.
var carried := Vector3.ZERO
var _focus_wait: int = 0
var _body_pose := Vector3.ZERO
var _body_yaw: float = 0.0
var _grace: float = 0.0
var _capture_check: float = 0.0
var _look_guard: float = 0.0
## Where the body stood before the latest physics step (see _process).
var _step_from := Vector3.ZERO
## The man a silent takedown would take now (an unaware man within reach,
## from behind, or a sleeper), or null. See [Takedown].
var takedown_target: Soldier
## The takedown under way: the man, its kind, seconds into it, where the
## hero and the man stood when it began, and which way the man faced.
var _td: Soldier
var _td_kind: StringName = &""
var _td_t: float = 0.0
var _td_from := Vector3.ZERO
var _td_at := Vector3.ZERO
var _td_fwd := Vector3.FORWARD
var _td_done: Dictionary = {}
## The man whose hands are on the hero's arms (see _grabbed_by_hands).
var _held_figure: Humanoid


## Applies a hero role. Call before adding to the tree.
func configure(id: String, data: Dictionary) -> void:
	role_id = id
	role = data
	side = StringName(str(data.get("side", "achaean")))
	display_name = str(data.get("name", id))
	_cfg = Data.tuning.get("player", {})
	_pcfg = Data.tuning.get("prowess", {})
	max_health = float(data.get("health", _cfg.get("max_health", 100.0)))
	health = max_health
	max_stamina = float(_cfg.get("max_stamina", 100.0))
	stamina = max_stamina
	weapons.assign(data.get("weapons", ["sword"]))
	_long_spear = bool(data.get("long_spear", false))
	spears = int(_cfg.get("spear_capacity", 2)) if "spear" in weapons else 0
	arrows = int(Data.weapons.get("bow", {}).get("quiver", 12)) if "bow" in weapons else 0
	_eye = float(_cfg.get("eye_height", 1.62))
	name = "Player"
	add_to_group(&"player")

	collision_layer = 2
	collision_mask = 1 | 4
	_shape = CapsuleShape3D.new()
	_shape.radius = 0.34
	_shape.height = 1.76
	_collider = CollisionShape3D.new()
	_collider.shape = _shape
	_collider.position = Vector3(0, 0.88, 0)
	add_child(_collider)
	floor_snap_length = 0.45
	floor_max_angle = deg_to_rad(50.0)

	_head = Node3D.new()
	_head.position = Vector3(0, _eye, 0)
	add_child(_head)
	camera = Camera3D.new()
	camera.near = 0.04
	camera.far = 9000.0
	camera.fov = float(Game.settings.get("fov", 75.0))
	_head.add_child(camera)
	viewmodel = Viewmodel.new()
	camera.add_child(viewmodel)
	var outfit_id := str(data.get("outfit", id))
	var look := Humanoid.resolve_look(outfit_id, Data.characters.get("outfits", {}).get(outfit_id, {}), 0)
	viewmodel.setup(look)
	viewmodel.beat.connect(_on_work_beat)
	viewmodel.set_weapon(current_weapon(), _long_spear)


func _ready() -> void:
	camera.make_current()
	Game.settings_changed.connect(func() -> void: camera.fov = float(Game.settings.get("fov", 75.0)))


func is_alive() -> bool:
	return not _dead


## World position of the eyes.
func eye_position() -> Vector3:
	return _head.global_position


## Horizontal speed in m/s (what watchmen hear).
func move_speed() -> float:
	return Vector2(velocity.x, velocity.z).length()


## Id of the weapon in hand ("" when unarmed).
func current_weapon() -> String:
	if weapons.is_empty():
		return ""
	return weapons[clampi(weapon_index, 0, weapons.size() - 1)]


## Turns the player to face a world point.
func look_toward(point: Vector3) -> void:
	var to := point - eye_position()
	rotation.y = atan2(-to.x, -to.z)
	if riding:
		# Turned within the ship that carries him.
		rotation.y -= get_parent_node_3d().global_rotation.y
	_pitch = clampf(atan2(to.y, Vector2(to.x, to.z).length()), -1.4, 1.4)
	_head.rotation.x = _pitch


## Turns the view by the given angles in radians (touch look).
func add_look(yaw: float, pitch: float) -> void:
	if not _dead and control_enabled:
		var k := _friction(Data.tune("aim_assist.friction_touch", 0.65))
		_turn(yaw * k, pitch * k)
		_looking = true


## True when the aim assist may act: the option is on, the player is in a
## fight under his own control (not the test harness's bot).
func _assist_on() -> bool:
	return bool(Game.settings.get("aim_assist", true)) and combat_enabled and control_enabled and not bot_control \
		and not _dead and battle != null


## Where the assist looks at a man: his chest.
func _assist_point(e: Node3D) -> Vector3:
	return e.global_position + Vector3(0, float(Data.tune("aim_assist.chest_height", 1.25)), 0)


## The enemy the assist favours within [param range] and [param cone]
## degrees of the crosshair, or null.
func _assist_target(max_range: float, cone: float) -> Node3D:
	var foes: Array = battle.enemies_of(side)
	var points: Array[Vector3] = []
	var men: Array[Node3D] = []
	for e: Node3D in foes:
		if e.has_method("is_alive") and not e.is_alive():
			continue
		men.append(e)
		points.append(_assist_point(e))
	var i := Combat.assist_pick(camera.global_position, -camera.global_transform.basis.z, points, max_range, cone)
	return men[i] if i >= 0 else null


## Yaw and pitch (radians) from the line of sight to [param point].
func _aim_error(point: Vector3) -> Vector2:
	var to := point - camera.global_position
	var fwd := -global_transform.basis.z
	var flat := Vector3(to.x, 0.0, to.z)
	var yaw_err := fwd.signed_angle_to(flat, Vector3.UP) if flat.length_squared() > 1e-4 else 0.0
	var pitch_to := atan2(to.y, flat.length())
	return Vector2(yaw_err, pitch_to - _pitch)


## Look slows a little while the crosshair rests on an enemy, so it stays there.
func _friction(scale: float) -> float:
	if not _assist_on():
		return 1.0
	var t := _assist_target(float(Data.tune("aim_assist.range", 7.0)), float(Data.tune("aim_assist.friction_deg", 7.0)) * 2.0)
	return scale if t != null else 1.0


## Eases the view toward the enemy nearest the crosshair: firmly while the
## player is turning or walking, barely when he is still.
func _aim_assist(delta: float, pad_look: bool) -> void:
	var looking := _looking
	_looking = false
	if _magnet_yaw != 0.0:
		var step := clampf(_magnet_yaw, -6.0 * delta, 6.0 * delta)
		_turn(step, 0.0)
		_magnet_yaw -= step
		if absf(_magnet_yaw) < 0.002:
			_magnet_yaw = 0.0
	if not _assist_on():
		return
	var t := _assist_target(float(Data.tune("aim_assist.range", 7.0)), float(Data.tune("aim_assist.cone_deg", 26.0)))
	if t == null:
		return
	var rate := float(Data.tune("aim_assist.pull_mouse", 0.9))
	if Game.mobile:
		rate = float(Data.tune("aim_assist.pull_touch", 2.4))
	elif pad_look:
		rate = float(Data.tune("aim_assist.pull_pad", 2.0))
	var moving := looking or Vector2(velocity.x, velocity.z).length() > 0.5
	if not moving:
		rate *= float(Data.tune("aim_assist.pull_idle", 0.3))
	var err := _aim_error(_assist_point(t))
	var turn := Combat.assist_turn(Vector2(err.x, err.y * 0.5), rate, float(Data.tune("aim_assist.max_turn", 1.1)), delta)
	_turn(turn.x, turn.y)


## A blow turns the last few degrees onto the man in front, if one stands
## within reach. Spread over the wind-up, so it reads as the body turning.
func _strike_lock(reach: float) -> void:
	if not _assist_on():
		return
	var t := _assist_target(reach + float(Data.tune("aim_assist.strike_reach_extra", 1.2)),
		float(Data.tune("aim_assist.strike_cone_deg", 30.0)))
	if t == null:
		return
	var limit := deg_to_rad(float(Data.tune("aim_assist.strike_turn_deg", 12.0)))
	_magnet_yaw = clampf(_aim_error(_assist_point(t)).x, -limit, limit)


## A thrown spear bends a few degrees toward a man near the crosshair.
func _throw_assist(origin: Vector3, aim: Vector3) -> Vector3:
	if not _assist_on():
		return aim
	var t := _assist_target(float(Data.tune("aim_assist.throw_range", 28.0)), float(Data.tune("aim_assist.throw_cone_deg", 7.0)))
	if t == null:
		return aim
	# Lead a running man a little, and keep the arc the throw already has.
	var at := _assist_point(t)
	if "velocity" in t:
		at += (t.velocity as Vector3) * (origin.distance_to(at) / 25.0)
	return (at - origin).normalized()


## Sets the up/down angle of the view in radians.
func set_pitch(pitch: float) -> void:
	_pitch = clampf(pitch, -1.45, 1.45)
	_head.rotation.x = _pitch


## Selects a weapon by id if the hero carries it.
func equip(id: String) -> void:
	var i := weapons.find(id)
	if i < 0 or (id == "spear" and spears <= 0):
		return
	weapon_index = i
	viewmodel.set_weapon(id, _long_spear)
	weapon_changed.emit(id)


func _cycle_weapon(step: int) -> void:
	if weapons.size() < 2:
		return
	for i in weapons.size():
		weapon_index = posmod(weapon_index + step, weapons.size())
		if current_weapon() != "spear" or spears > 0:
			break
	viewmodel.set_weapon(current_weapon(), _long_spear)
	weapon_changed.emit(current_weapon())


## True while a blow is being wound up: Strike held for a heavy one, a blow
## drawn back and not yet landed, or the bow being drawn. Practised men read
## it and step back or get their shields up (see [method Tactics.answer_to_windup]).
func winding_up() -> bool:
	return (_strike_held > 0.12 and _attack_t < 0.0) or (_attack_t >= 0.0 and _attack_t < _attack_hit_at) or _draw > 0.3


## Puts the bow in the hero's hands with [param count] arrows in the quiver.
func give_bow(count: int) -> void:
	if not "bow" in weapons:
		weapons.append("bow")
	arrows = count
	equip("bow")


## Whether he can carry another spear.
func has_spear_room() -> bool:
	return spears < int(_cfg.get("spear_capacity", 2))


## Adds a spear to those carried. Returns false when the hero can hold no more.
func add_spear() -> bool:
	if not "spear" in weapons:
		weapons.append("spear")
	if not has_spear_room():
		return false
	spears += 1
	Sfx.play(&"pickup")
	if spears == 1 and current_weapon() != "spear" and _attack_t < 0.0:
		equip("spear")
	else:
		weapon_changed.emit(current_weapon())
	return true


func _unhandled_input(event: InputEvent) -> void:
	if _dead or not control_enabled:
		return
	if Game.web and not Game.mobile and not Game.free_look and event is InputEventMouseButton \
			and (event as InputEventMouseButton).pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		# A browser hands over the pointer only on a click. If it refuses,
		# _physics_process falls back to turning with the free cursor.
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		_capture_check = 0.7
		_look_guard = 0.3
		return
	if event is InputEventMouseMotion and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or Game.free_look):
		# Some browsers report one huge movement at the moment the pointer is captured.
		if _look_guard > 0.0:
			return
		var sens := 0.0022 * float(Game.settings.get("mouse_sensitivity", 1.0)) * look_scale
		var rel: Vector2 = (event as InputEventMouseMotion).relative.limit_length(160.0)
		sens *= _friction(Data.tune("aim_assist.friction_mouse", 0.85))
		_turn(-rel.x * sens, -rel.y * sens * (-1.0 if Game.settings.get("invert_y", false) else 1.0))
		_looking = true
	elif event.is_action_pressed(&"weapon_1"):
		_select_slot(0)
	elif event.is_action_pressed(&"weapon_2"):
		_select_slot(1)
	elif event.is_action_pressed(&"weapon_3"):
		_select_slot(2)
	elif event.is_action_pressed(&"weapon_next"):
		_cycle_weapon(1)
	elif event.is_action_pressed(&"weapon_prev"):
		_cycle_weapon(-1)


func _select_slot(i: int) -> void:
	if i < weapons.size() and _attack_t < 0.0:
		equip(weapons[i])


func _turn(yaw: float, pitch: float) -> void:
	rotation.y += yaw
	_pitch = clampf(_pitch + pitch, -1.45, 1.45)
	_head.rotation.x = _pitch
	_look_delta += Vector2(yaw, pitch)


## Starts a blow. A [param heavy] one is slower and harder and breaks a
## guard; light blows that follow a hit chain into a combo.
func _start_attack(throw: bool, heavy: bool = false) -> void:
	var id := current_weapon()
	if id == "":
		return
	var w: Dictionary = Data.weapons.get(id, {})
	if throw and (id != "spear" or spears <= 0):
		return
	var cfg: Dictionary = Data.tuning.get("combat", {})
	var flow: Dictionary = Data.tuning.get("flow", {})
	var set: Dictionary = (Data.moves.get("sets", {}) as Dictionary).get(id, {})
	var chained := _combo_left > 0.0
	_combo = 0 if throw else Combat.combo_step(_combo, _combo_left, heavy, (set.get("chain", []) as Array).size())
	var blow := Combat.blow(_combo, heavy and not throw, false, cfg)
	# Which blow: the next of the chain, the heavy, the running blow, or the
	# finishing blow on a man open to it.
	var finishing := not throw and finish_target != null and is_instance_valid(finish_target)
	_finish_on = finish_target if finishing else null
	_move_id = "" if throw else Combat.move_for(set, _combo, heavy, _sprinting, finishing, _heading,
		_last_move if chained else "")
	if finishing and set.has("ground") and finish_target.has_method("is_down") and finish_target.is_down():
		# He lies on the ground: the point goes straight down into him.
		_move_id = str(set["ground"])
	_last_move = _move_id
	_move = (Data.moves.get("moves", {}) as Dictionary).get(_move_id, {})
	var cost := float(w.get("stamina", 10.0)) * (1.3 if throw else float(blow["stamina"]))
	# In an aristeia his blows cost him no breath.
	if prowess.stamina_free():
		cost = 0.0
	elif stamina < cost * 0.5:
		return
	stamina = maxf(stamina - cost, 0.0)
	_stamina_wait = float(_cfg.get("stamina_regen_delay", 0.9))
	_attack_heavy = heavy and not throw
	_attack_scale = float(blow["damage"])
	var windup := float(w.get("windup", 0.25)) * (1.5 if throw else float(blow["windup"])) * (1.15 if finishing else 1.0) \
		* prowess.windup_scale(_pcfg) * (float(flow.get("heavy_chain_windup", 0.78)) if heavy and chained else 1.0)
	var strike := float(w.get("strike", 0.12))
	var recover := float(w.get("recover", 0.4))
	_attack_t = 0.0
	_held_up = false
	_next = &""
	if not throw:
		_strike_lock(float(w.get("reach", 1.8)))
	_attack_hit_at = windup + strike * 0.55
	_attack_end = windup + strike + recover
	_attack_is_throw = throw
	_attack_resolved = false
	# The swing is heard as the weapon comes through, just before it lands;
	# a dagger makes no sound, and a thrown spear is heard as it flies.
	_attack_swing_at = maxf(windup - 0.07, 0.0)
	_attack_swung = throw or bool(w.get("silent", false))
	var anim := StringName(str(_move.get("anim", w.get("kind", "thrust"))))
	viewmodel.attack(&"throw" if throw else anim, windup, strike, recover, 1.5 if _attack_heavy or finishing else 1.0)
	if float(_move.get("dash", 0.0)) > 0.0 and is_on_floor():
		# A running blow carries the body on into it.
		var fwd := -global_transform.basis.z
		velocity.x = fwd.x * float(_move["dash"])
		velocity.z = fwd.z * float(_move["dash"])
		_dash_left = windup + strike * 0.5
	elif not throw and _heading.y < 0.5:
		_step_in(float(w.get("reach", 1.8)) * float(_move.get("reach", 1.0)), _attack_hit_at)


## Steps in at the man before him as he strikes, so a blow is not lost for
## want of a stride and he goes from one man to the next without stopping
## (see [method Combat.step_in]).
func _step_in(reach: float, seconds: float) -> void:
	if not is_on_floor() or riding or battle == null or not move_enabled:
		return
	var flow: Dictionary = Data.tuning.get("flow", {})
	var t := _assist_target(reach + float(flow.get("step_in_range", 1.7)) + 0.3, float(Data.tune("aim_assist.strike_cone_deg", 30.0)) * 1.4)
	if t == null:
		return
	var to := t.global_position - global_position
	to.y = 0.0
	var speed := Combat.step_in(to.length(), reach, seconds, flow)
	if speed <= move_speed():
		return
	var step := to.normalized() * speed
	velocity.x = step.x
	velocity.z = step.z
	_dash_left = seconds


## The bow (assets/data/weapons.json "bow"): Strike held draws the string
## back, and let go looses the arrow, the harder the further it was drawn; a
## tap looses it as soon as the string is half back.
func _bow(delta: float, can_shoot: bool) -> void:
	var w: Dictionary = Data.weapons.get("bow", {})
	if debug_draw >= 0.0:
		viewmodel.draw = debug_draw
		viewmodel.nocked = true
		return
	_bow_recover = maxf(_bow_recover - delta, 0.0)
	if not can_shoot:
		_draw = -1.0
	elif _draw < 0.0:
		if Input.is_action_just_pressed(&"attack") and arrows > 0 and _bow_recover <= 0.0 \
				and stamina >= float(w.get("stamina", 6.0)) * 0.5:
			_draw = 0.0
			_draw_let_go = false
			Sfx.play(&"bow_draw", -8.0)
	else:
		_draw = minf(_draw + delta / float(w.get("draw_time", 0.75)), 1.0)
		if not Input.is_action_pressed(&"attack"):
			_draw_let_go = true
		if _draw_let_go and _draw >= float(w.get("quick_draw", 0.5)):
			_loose(_draw, w)
			_draw = -1.0
	viewmodel.draw = maxf(_draw, 0.0)
	viewmodel.nocked = arrows > 0 and _bow_recover < float(w.get("recover", 0.4)) * 0.5


func _loose(power: float, w: Dictionary) -> void:
	arrows -= 1
	stamina = maxf(stamina - float(w.get("stamina", 6.0)), 0.0)
	_stamina_wait = float(_cfg.get("stamina_regen_delay", 0.9))
	_bow_recover = float(w.get("recover", 0.4))
	var origin := camera.global_position
	var aim := -camera.global_transform.basis.z
	if bow_assist:
		aim = _throw_assist(origin, aim)
	var speed := float(w.get("arrow_speed", 62.0)) * lerpf(0.7, 1.0, power)
	# A little lift, so that an arrow aimed at a man twenty metres off meets him.
	var lift := Vector3(0, 9.8 * 0.5 * 20.0 / speed, 0) if bow_assist else Vector3.ZERO
	battle.shoot_arrow(self, side, origin + aim * 0.5 - camera.global_transform.basis.y * 0.04,
		aim * speed + lift, float(w.get("arrow_damage", 110.0)) * lerpf(0.55, 1.0, power))
	Sfx.play(&"bow_loose", -3.0)
	viewmodel.loose()
	weapon_changed.emit(current_weapon())
	loosed.emit(origin, aim)
	if arrows <= 0:
		get_tree().create_timer(_bow_recover).timeout.connect(_out_of_arrows)


## The quiver is empty: the next weapon carried is taken up.
func _out_of_arrows() -> void:
	if current_weapon() == "bow" and arrows <= 0 and weapons.size() > 1:
		_cycle_weapon(1)


func _resolve_attack() -> void:
	var id := current_weapon()
	if id == "bow":
		# Changed to the bow mid-blow: the blow is lost.
		return
	var w: Dictionary = Data.weapons.get(id, {})
	var origin := camera.global_position
	var aim := -camera.global_transform.basis.z
	if _attack_is_throw:
		viewmodel.release_weapon()
		var speed := float(w.get("throw_speed", 25.0))
		aim = _throw_assist(origin, aim)
		battle.throw_spear(self, side, origin + aim * 0.6 + camera.global_transform.basis.x * 0.2,
			aim * speed + Vector3(0, 1.4, 0) + velocity * 0.5, float(w.get("throw_damage", 80.0)))
		spears -= 1
		if spears <= 0:
			_cycle_weapon(1)
		else:
			weapon_changed.emit(current_weapon())
		return
	var reach := float(w.get("reach", 1.8)) * float(_move.get("reach", 1.0))
	var half_arc := deg_to_rad(float(_move.get("arc_deg", w.get("arc_deg", 40.0)))) * 0.5
	var cfg: Dictionary = Data.tuning.get("combat", {})
	# Everyone the blow can reach, best placed first: a sweep of the spear or
	# a cleaving blow takes more than one man.
	var hits: Array = []
	for e in battle.enemies_of(side):
		var feet: Vector3 = e.global_position
		# Closest point on the man's body to the line of the blow: he stands
		# over his feet, or lies stretched out from them.
		var body: PackedVector3Array = e.body_line() if e.has_method("body_line") else \
			PackedVector3Array([feet + Vector3(0, 0.1, 0), feet + Vector3(0, 1.75, 0)])
		var pts := Geometry3D.get_closest_points_between_segments(origin, origin + aim * (reach + 0.4), body[0], body[1])
		var on_body: Vector3 = pts[1]
		var to := on_body - origin
		var dist := to.length()
		var finishing := e == _finish_on
		if dist > reach + 0.45 + (float(cfg.get("finish_reach_extra", 0.5)) if finishing else 0.0):
			continue
		var ang := aim.angle_to(to) if dist > 0.3 else 0.0
		if ang > half_arc + 0.16 + (0.4 if finishing else 0.0):
			continue
		var q := PhysicsRayQueryParameters3D.create(origin, on_body, 1)
		if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			continue
		hits.append([-1.0 if finishing else ang * 2.0 + dist * 0.2, e, on_body.y - feet.y])
	if hits.is_empty():
		# Bronze on stone.
		var q := PhysicsRayQueryParameters3D.create(origin, origin + aim * (reach * 0.8), 1)
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			Sfx.play_at(&"clang", hit["position"], -4.0)
			_held_up = true
			viewmodel.landed(&"wall")
			if battle != null:
				Impact.sparks(battle, hit["position"], hit["normal"], 0.5)
		return
	hits.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var first := true
	for h: Array in hits.slice(0, maxi(int(_move.get("targets", 1)), 1)):
		_land_blow(h[1], float(h[2]), aim, w, id, cfg, first)
		first = false


## Lands the blow on [param e], struck [param natural] metres above his feet
## by the line of it. The first man struck sets the chain and the feel; any
## others (a sweep) are struck too. Critical hits and finishing blows hit
## twice as hard, slow the world for a moment, and a cutting one may take a
## head or an arm (see [method Combat.sever_part]).
func _land_blow(e: Node3D, natural: float, aim: Vector3, w: Dictionary, id: String, cfg: Dictionary, first: bool) -> void:
	var scale_e := float(e.get("body_scale")) if "body_scale" in e else 1.0
	var height := Combat.aim_height(str(_move.get("aim", "body")), natural, scale_e)
	var riposte: bool = e.has_method("is_reeling") and e.is_reeling()
	var finisher: bool = e == _finish_on and e.has_method("can_be_finished") and e.can_be_finished()
	var to_me := global_position - e.global_position
	var behind := Combat.is_behind(-e.global_transform.basis.z, to_me)
	var zone := Combat.hit_zone(height, scale_e)
	var crit := finisher or randf() < Combat.crit_chance(riposte, _attack_heavy, behind, zone == &"head", cfg)
	var dmg := float(w.get("damage", 30.0)) * _attack_scale * float(_move.get("damage", 1.0)) \
		* (float(cfg.get("riposte_damage", 1.5)) if riposte else 1.0) * (float(cfg.get("crit_damage", 2.0)) if crit else 1.0) \
		* prowess.damage_scale(_pcfg)
	var blow := {"crit": crit, "finisher": finisher, "move": _move_id, "from": str(_move.get("from", "")),
		"sever": Combat.sever_part(_move, zone, finisher, crit, randf(), cfg)}
	var result: Dictionary = e.receive_hit(self, dmg, height, aim, id, _attack_heavy or finisher, blow)
	if result.is_empty():
		if first:
			_combo_left = 0.0
		return
	if result.get("mist", false):
		# Clean through one of the dead (see Shade): no wound, nothing on the
		# bronze, and the blow goes on into the next.
		if first:
			_shake = maxf(_shake, 0.12)
			_combo_left = float(cfg.get("combo_window", 0.75)) + _attack_end - _attack_t
		struck.emit(e, result)
		return
	Sfx.strike(e.global_position, current_weapon(), result)
	if result.get("blocked", false) and battle != null:
		# His shield takes it: sparks off the bronze, back toward the hero.
		var back := (global_position - e.global_position).normalized()
		Impact.sparks(battle, e.global_position + back * 0.45 + Vector3(0, 1.2, 0), back + Vector3(0, 0.3, 0),
			1.4 if result.get("broken", false) else 1.0)
	var landed: bool = not result.get("blocked", false) or result.get("broken", false)
	if first:
		_held_up = not landed
		viewmodel.landed(&"flesh" if landed else &"shield")
	if landed:
		viewmodel.bloody(0.55 if result.get("killed", false) else 0.3)
	if landed and e.has_method("knock"):
		e.knock(aim, Combat.knock_metres(_move, _attack_heavy, cfg))
	if landed and float(_move.get("stagger", 0.0)) > 0.0 and e.has_method("stagger") and not result.get("killed", false):
		e.stagger(float(_move["stagger"]))
	if result.get("killed", false):
		kills += 1
		_gain_prowess(&"kill")
	if first:
		_shake = 0.25 if result.get("blocked", false) else (0.3 if _attack_heavy else 0.18)
		if not landed:
			_combo_left = 0.0
		else:
			# The chain goes on if the next blow follows soon enough.
			_combo_left = float(cfg.get("combo_window", 0.75)) + _attack_end - _attack_t
			if result.get("finisher", false):
				_shake = 0.55
				_slow_mo(float(cfg.get("slow_mo_seconds", 0.45)))
				feat.emit(&"finisher")
				_gain_prowess(&"finisher")
			elif result.get("crit", false):
				_shake = 0.4
				_slow_mo(float(cfg.get("crit_slow_mo_seconds", 0.2)))
				feat.emit(&"critical")
				_gain_prowess(&"critical")
			else:
				_hit_stop(float(cfg.get("hit_stop", 0.06)) * (1.6 if _attack_heavy else 1.0))
				if result.get("broken", false):
					feat.emit(&"guard_broken")
					_gain_prowess(&"guard_broken")
				elif riposte:
					feat.emit(&"riposte")
					_gain_prowess(&"riposte")
				elif _combo > 0 and _combo == ((Data.moves["sets"][id] as Dictionary).get("chain", []) as Array).size() - 1:
					feat.emit(&"combo")
					_gain_prowess(&"combo")
	struck.emit(e, result)


## Slows the world for [param seconds] (of real time) after a critical or
## finishing blow, so the player sees it land.
func _slow_mo(seconds: float) -> void:
	if seconds <= 0.0 or Game.is_harness():
		return
	Engine.time_scale = float(Data.tune("combat.slow_mo_scale", 0.3))
	get_tree().create_timer(seconds, true, false, true).timeout.connect(func() -> void: Engine.time_scale = 1.0)


## Freezes the world for an instant when a blow lands, so it is felt.
func _hit_stop(seconds: float) -> void:
	if seconds <= 0.0 or Engine.time_scale < 1.0 or Game.is_harness():
		return
	Engine.time_scale = 0.08
	get_tree().create_timer(seconds, true, false, true).timeout.connect(func() -> void: Engine.time_scale = 1.0)


## Drives the shield into whoever stands in front: no wound, but he reels
## and is pushed back, open to the next blow.
func _bash() -> void:
	var cfg: Dictionary = Data.tuning.get("combat", {})
	var cost := float(cfg.get("bash_stamina", 18.0))
	if _bash_wait > 0.0 or stamina < cost:
		return
	stamina -= cost
	_stamina_wait = float(_cfg.get("stamina_regen_delay", 0.9))
	_bash_wait = float(cfg.get("bash_cooldown", 0.9))
	viewmodel.bash()
	Sfx.play(&"whoosh_thrust", -8.0)
	var fwd := -global_transform.basis.z
	var hit := false
	for e in battle.enemies_of(side):
		var to: Vector3 = e.global_position - global_position
		to.y = 0.0
		if to.length() > float(cfg.get("bash_range", 1.8)) or fwd.angle_to(to) > 0.75 or not e.has_method("stagger") \
				or not battle.wall_between(self, e).is_empty():
			continue
		e.stagger(float(cfg.get("bash_stagger", 0.9)))
		e.knock(to.normalized(), float(cfg.get("bash_push", 1.7)))
		if e.has_method("alert"):
			e.alert(self)
		hit = true
	if hit:
		Sfx.play_at(&"block", global_position + fwd + Vector3(0, 1.2, 0))
		_shake = 0.3
		feat.emit(&"bash")


## Drives his foot into whoever stands in front: it breaks a guard and throws
## him back, into whatever stands behind him; struck running, sliding in or
## from the air it knocks him off his feet. It takes little breath and may
## break off a blow still being drawn back.
func _kick() -> void:
	var flow: Dictionary = Data.tuning.get("flow", {})
	var cost := float(flow.get("kick_stamina", 12.0))
	if stamina < cost * 0.5 or riding:
		return
	stamina = maxf(stamina - cost, 0.0)
	_stamina_wait = float(_cfg.get("stamina_regen_delay", 0.9))
	_next = &""
	_attack_t = -1.0
	_strike_held = -1.0
	_kick_t = 0.0
	_kick_landed = false
	_kick_hard = _sprinting or not is_on_floor()
	viewmodel.kick(float(flow.get("kick_hit_at", 0.17)), float(flow.get("kick_seconds", 0.44)))
	Sfx.play(&"whoosh_thrust", -10.0)
	var reach := float(flow.get("kick_range", 1.95))
	_strike_lock(reach)
	_step_in(reach * 1.25, float(flow.get("kick_hit_at", 0.17)))


func _land_kick() -> void:
	var flow: Dictionary = Data.tuning.get("flow", {})
	var fwd := -global_transform.basis.z
	var best: Node3D = null
	var best_d := INF
	for e in battle.enemies_of(side):
		var to: Vector3 = e.global_position - global_position
		to.y = 0.0
		var d := to.length()
		if d > float(flow.get("kick_range", 1.95)) or (d > 0.3 and fwd.angle_to(to) > float(flow.get("kick_cone", 0.8))) \
				or not e.has_method("kicked") or not battle.wall_between(self, e).is_empty():
			continue
		if d < best_d:
			best_d = d
			best = e
	if best == null:
		return
	var way := best.global_position - global_position
	way.y = 0.0
	way = way.normalized() if way.length() > 0.05 else fwd
	var result: Dictionary = best.kicked(self, way.lerp(fwd, 0.5).normalized(), _kick_hard)
	if result.is_empty():
		return
	Sfx.play_at(&"block" if result.get("guard", false) else &"fall", best.global_position + Vector3(0, 1.0, 0), -1.0)
	_shake = maxf(_shake, 0.35 if _kick_hard else 0.26)
	_hit_stop(float(Data.tune("combat.hit_stop", 0.06)))
	# The next blow goes on from it as from a blow of the chain.
	_combo_left = maxf(_combo_left, float(Data.tune("combat.combo_window", 0.75)))
	feat.emit(&"felled" if result.get("down", false) else (&"guard_broken" if result.get("guard", false) else &"kick"))
	struck.emit(best, {"kick": true, "blocked": false, "killed": false, "damage": 0.0, "zone": &"body"})


## Called by a man he has thrown into a wall, or into another man
## ([param wall] tells which): see [method Soldier.shove].
func on_slam(who: Node3D, wall: bool, killed: bool) -> void:
	feat.emit(&"slam")
	_gain_prowess(&"slam")
	if killed:
		kills += 1
		_gain_prowess(&"kill")
		struck.emit(who, {"killed": true, "zone": &"body", "damage": 0.0, "slam": wall})


## Running, he throws himself along the ground, feet first, and takes the
## legs from under any man in his way.
func _begin_slide() -> void:
	var flow: Dictionary = Data.tuning.get("flow", {})
	stamina = maxf(stamina - float(flow.get("slide_stamina", 14.0)), 0.0)
	_stamina_wait = 0.6
	_slide_left = float(flow.get("slide_seconds", 0.75))
	var along := Vector3(velocity.x, 0.0, velocity.z)
	_slide_dir = along.normalized() if along.length() > 0.5 else -global_transform.basis.z
	_slid.clear()
	viewmodel.sliding = true
	Sfx.play(&"gear_step", -4.0)
	_dust_underfoot(0.9)
	feat.emit(&"slide")


## True while he runs flat out (Crouch is then a slide).
func is_sprinting() -> bool:
	return _sprinting


## One step of a slide.
func _run_slide(delta: float) -> void:
	var flow: Dictionary = Data.tuning.get("flow", {})
	var total := float(flow.get("slide_seconds", 0.75))
	_slide_left -= delta
	var k := clampf(_slide_left / total, 0.0, 1.0)
	var speed := lerpf(float(flow.get("slide_end_speed", 3.2)), float(flow.get("slide_speed", 9.0)), sqrt(k))
	velocity.x = _slide_dir.x * speed
	velocity.z = _slide_dir.z * speed
	if battle != null and combat_enabled:
		for e in battle.enemies_of(side):
			if e in _slid or not e.has_method("knock_down"):
				continue
			var to: Vector3 = e.global_position - global_position
			to.y = 0.0
			if to.length() > float(flow.get("slide_reach", 1.35)) or (to.length() > 0.4 and _slide_dir.angle_to(to) > 1.1) \
					or not battle.wall_between(self, e).is_empty():
				continue
			_slid.append(e)
			if e.knock_down(_slide_dir * 2.5 + to.normalized(), self):
				Sfx.play_at(&"fall", e.global_position + Vector3(0, 0.4, 0), -2.0)
				_shake = maxf(_shake, 0.3)
				feat.emit(&"swept")
	if _slide_left <= 0.0 or not is_on_floor() or is_on_wall():
		_slide_left = 0.0
	viewmodel.sliding = _slide_left > 0.0


## A blow went by him as he dodged: the man who struck it is thrown off his
## balance, the world slows for a moment, and he may answer.
func _evaded(attacker: Node3D) -> void:
	if _evade_paid or attacker == null:
		return
	_evade_paid = true
	if attacker.has_method("stagger"):
		attacker.stagger(float(Data.tune("flow.evade_stagger", 1.0)))
	Sfx.play(&"whoosh_slash", -4.0)
	feat.emit(&"evade")
	_gain_prowess(&"evade")
	_slow_mo(float(Data.tune("flow.evade_slow_mo_seconds", 0.4)))


## A man's blow found nothing where the hero stood: his dodge took him out of
## its reach (see [method Soldier._resolve_attack]).
func dodged_clear(attacker: Node3D) -> void:
	if _dodge_grace > 0.0 and not _dead:
		_evaded(attacker)


## Dust from under his feet, [param amount] of a man's fall.
func _dust_underfoot(amount: float) -> void:
	if battle != null and is_on_floor() and not riding:
		Impact.dust(battle, global_position + Vector3(velocity.x, 0.0, velocity.z) * 0.08 + Vector3(0, 0.06, 0), amount)


## Takes the hero off his feet (a wave of the Scamander): he is down for
## [param seconds], thrown along [param push] (m/s), and loses
## [param hurt] of his life. He gets up by himself.
func bowl_over(push: Vector3, seconds: float, hurt: float) -> void:
	if _dead:
		return
	_bowled = seconds
	_attack_t = -1.0
	viewmodel.break_off()
	velocity = Vector3(push.x, velocity.y, push.z)
	_shake = maxf(_shake, 0.8)
	if hurt > 0.0:
		_apply_damage(hurt, false)


## Jars the view, as a blow taken on the shield does: [param amount] 0 to 1.
func jar(amount: float) -> void:
	_shake = maxf(_shake, amount)
	viewmodel.flinch()


## True while he is off his feet (see [method bowl_over]).
func is_bowled() -> bool:
	return _bowled > 0.0


## Takes a blow. Returns {"blocked", "killed", "damage"}, with "parried"
## when the shield came up just in time and "broken" when a [param heavy]
## blow drove through it. Empty when the blow missed (a dodge).
func receive_hit(attacker: Node3D, base_damage: float, height: float, dir: Vector3, _weapon: String = "",
		heavy: bool = false, _blow: Dictionary = {}) -> Dictionary:
	if _dodge_grace > 0.0 and not _dead:
		_evaded(attacker)
		return {}
	if _dead or invulnerable or staged:
		return {}
	var cfg: Dictionary = Data.tuning.get("combat", {})
	# Two men striking in the same instant count as one blow.
	if _grace > 0.0:
		return {}
	_grace = float(cfg.get("player_hit_grace", 0.7))
	var to_att := attacker.global_position - global_position if attacker != null else -dir
	var fwd := -global_transform.basis.z
	var can_block := blocking and viewmodel.wards() \
		and Combat.in_block_arc(fwd, to_att, float(_cfg.get("block_arc_deg", 115.0)))
	if can_block:
		var guard := Combat.guard(_block_age, heavy, cfg)
		if guard == &"parry":
			# Turned aside at the last moment: he is thrown off balance.
			if attacker != null and attacker.has_method("stagger"):
				attacker.stagger(float(cfg.get("parry_stagger", 1.3)))
			viewmodel.flinch()
			_shake = 0.2
			Sfx.play(&"parry", -2.0)
			_shield_sparks(to_att, 1.6)
			feat.emit(&"parry")
			_gain_prowess(&"parry")
			return {"blocked": true, "parried": true, "killed": false, "damage": 0.0}
		var broken := guard == &"broken"
		stamina = maxf(stamina - float(cfg.get("guard_break_stamina", 40.0) if broken else _cfg.get("block_hit_cost", 16.0)), 0.0)
		_stamina_wait = float(_cfg.get("stamina_regen_delay", 0.9))
		var leak := base_damage * float(cfg.get("guard_break_leak", 0.4) if broken else _cfg.get("block_damage_leak", 0.08))
		if broken:
			feat.emit(&"guard_broken")
		# A blow that lands on an exhausted arm drives through.
		if stamina <= 0.0:
			leak = base_damage * 0.5
		_apply_damage(leak * float(cfg.get("player_damage_taken_scale", 0.4)) * Game.damage_taken_scale(), true)
		viewmodel.flinch()
		_shake = 0.3
		_shield_sparks(to_att, 1.3 if broken else 0.8)
		return {"blocked": true, "killed": _dead, "damage": leak}
	var zone := Combat.hit_zone(height, 1.0, crouching)
	var outfit: Dictionary = Data.characters.get("outfits", {}).get(str(role.get("outfit", role_id)), {})
	var armor_id := str((outfit.get("armor", ["none"]) as Array)[0])
	var dmg := Combat.damage(base_damage, zone, Combat.armor_value(armor_id), Combat.is_behind(fwd, to_att), randf(), cfg)
	dmg *= float(cfg.get("player_damage_taken_scale", 0.4)) * Game.damage_taken_scale()
	_apply_damage(dmg, false)
	viewmodel.flinch()
	_shake = 0.5
	return {"blocked": false, "killed": _dead, "damage": dmg, "zone": zone}


func _apply_damage(amount: float, blocked: bool) -> void:
	health -= amount
	_regen_wait = float(_cfg.get("regen_delay", 6.0))
	if not blocked and amount > 0.0:
		# A wound costs prowess (or, in an aristeia, time): see Prowess.hurt.
		prowess.hurt(amount / maxf(max_health, 1.0), _pcfg)
	damaged.emit(amount, blocked)
	if not blocked:
		Sfx.play(&"hurt")
	if health <= 0.0 and not _dead:
		_dead = true
		health = 0.0
		control_enabled = false
		Sfx.play(&"death")
		# Fall: the camera drops and rolls.
		var tw := create_tween()
		tw.tween_property(_head, "position:y", 0.3, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(_head, "rotation:z", 0.9, 0.9)
		died.emit()


## Restores health (used between mission phases).
func heal(amount: float) -> void:
	if not _dead:
		health = minf(health + amount, max_health)


func _update_focus() -> void:
	# A tree query: run it a few times a second, not every tick.
	_focus_wait -= 1
	if _focus_wait > 0:
		return
	_focus_wait = 6
	var best: Interactable = null
	var best_score := INF
	var origin := camera.global_position
	var aim := -camera.global_transform.basis.z
	for node in get_tree().get_nodes_in_group(&"interactables"):
		var it := node as Interactable
		if it == null or not it.enabled or not it.is_inside_tree() \
				or (it.wanted_by.is_valid() and not it.wanted_by.call(self)):
			continue
		var to := it.focus_point() - origin
		var dist := to.length()
		if dist > it.radius:
			continue
		var ang := aim.angle_to(to) if dist > 0.4 else 0.0
		if ang <= it.aim_cone and ang < best_score:
			best_score = ang
			best = it
	if best != focus:
		focus = best
		hold_progress = 0.0
		focus_changed.emit(focus)
	takedown_target = _find_takedown()
	_finish_wait -= 1
	if _finish_wait <= 0:
		_finish_wait = 4
		finish_target = _find_finish()


## The man nearest in front, within reach of the weapon in hand, who is open
## to a finishing blow ([method Soldier.can_be_finished]), or null.
func _find_finish() -> Node3D:
	var id := current_weapon()
	if battle == null or not combat_enabled or _td != null or id == "" or _dead:
		return null
	var reach := float(Data.weapons.get(id, {}).get("reach", 1.8)) + float(Data.tune("combat.finish_reach_extra", 0.5))
	var aim := -camera.global_transform.basis.z
	aim.y = 0.0
	var best: Node3D = null
	var best_d := INF
	for e in battle.enemies_of(side):
		if not e.has_method("can_be_finished") or not e.can_be_finished():
			continue
		var to: Vector3 = e.global_position - global_position
		to.y = 0.0
		var d := to.length()
		if d > reach or (d > 0.4 and aim.angle_to(to) > 0.6) or not battle.wall_between(self, e).is_empty():
			continue
		if d < best_d:
			best_d = d
			best = e
	return best


## The man nearest at hand who could be taken silently now, or null.
func _find_takedown() -> Soldier:
	if battle == null or not combat_enabled or _td != null:
		return null
	var aim := -camera.global_transform.basis.z
	var best: Soldier = null
	var best_d := INF
	for e in battle.enemies_of(side):
		var s := e as Soldier
		if s == null or not s.can_be_taken():
			continue
		var fwd := -s.global_transform.basis.z
		if not Takedown.can_take(global_position, aim, s.global_position, fwd, s.aware, s.asleep) \
				or not battle.wall_between(self, s).is_empty():
			continue
		var d := global_position.distance_to(s.global_position)
		if d < best_d:
			best_d = d
			best = s
	return best


func _physics_process(delta: float) -> void:
	_step_from = global_position
	if _dead:
		velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
		velocity.y -= GRAVITY * delta
		move_and_slide()
		return
	if _td != null:
		_run_takedown(delta)
		return
	_look_guard -= delta
	if _capture_check > 0.0:
		_capture_check -= delta
		if _capture_check <= 0.0 and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Game.free_look = true
	var active := control_enabled and not staged and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or bot_control or Game.mobile or Game.free_look)
	if active and Game.free_look and not get_tree().paused:
		# No captured pointer: the view also turns while the cursor rests near a side edge.
		var vp := get_viewport()
		var fx := vp.get_mouse_position().x / maxf(vp.get_visible_rect().size.x, 1.0)
		if fx < 0.14:
			_turn(2.2 * delta * (0.14 - fx) / 0.14 * look_scale, 0.0)
		elif fx > 0.86:
			_turn(-2.2 * delta * (fx - 0.86) / 0.14 * look_scale, 0.0)
	_bowled = maxf(_bowled - delta, 0.0)
	var can_move := active and move_enabled and _bowled <= 0.0 and (deed == &"" or Handwork.says(deed, "free"))
	_run_deed(delta)

	# Gamepad look.
	if active:
		var look := Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down")
		if look.length() > 0.05:
			var k := _friction(Data.tune("aim_assist.friction_touch", 0.65)) * look_scale
			_turn(-look.x * 2.6 * delta * k, -look.y * 1.8 * delta * k)
			_looking = true
		_aim_assist(delta, look.length() > 0.05)

	# Crouch; running, it is a slide.
	if can_move and _sprinting and not crouching and _slide_left <= 0.0 and is_on_floor() \
			and wading < float(Data.tune("water.slide_until", 0.3)) and (Input.is_action_pressed(&"crouch") or Input.is_action_just_pressed(&"crouch")) \
			and stamina >= float(Data.tune("flow.slide_stamina", 14.0)) * 0.6:
		_begin_slide()
	var want_crouch := (can_move and Input.is_action_pressed(&"crouch")) or _slide_left > 0.0
	if want_crouch != crouching:
		if want_crouch or _can_stand():
			crouching = want_crouch
			_shape.height = 1.2 if crouching else 1.76
			_collider.position.y = _shape.height * 0.5
	var eye_target := float(_cfg.get("crouch_eye_height", 1.02)) if crouching else _eye
	if _slide_left > 0.0:
		eye_target = float(Data.tune("flow.slide_eye", 0.72))
	if stoop or _bowled > 0.0:
		eye_target = float(Data.tune("cling.eye", 0.34)) if action == &"cling" else 0.62
	elif hold_progress > 0.0 and focus != null and focus.action == &"dig":
		# Down on one knee to it.
		eye_target = minf(eye_target, float(_cfg.get("dig_eye_height", 0.86)))
	elif _doing() != &"" and _doing_t() < Handwork.contact(_doing()) + 0.25:
		eye_target = minf(eye_target, _stoops_to(_doing(), eye_target))
	_head.position.y = lerpf(_head.position.y, eye_target, 1.0 - exp(-12.0 * delta))

	# Shield.
	# (Up again as soon as a blow is far enough round, not when it is over.)
	blocking = active and combat_enabled and action == &"" and deed == &"" and Input.is_action_pressed(&"block") and viewmodel.wards() \
		and _slide_left <= 0.0 and _bowled <= 0.0 and _kick_t < 0.0 and (_attack_t < 0.0 or (_next == &"" \
		and Combat.can_follow(_attack_t, _attack_hit_at, _attack_end, _held_up, Data.tuning.get("flow", {}))))
	if debug_block:
		blocking = true
	_block_age = _block_age + delta if blocking else 0.0
	_bash_wait -= delta
	_combo_left -= delta
	_dodge_grace -= delta
	viewmodel.blocking = blocking
	if blocking:
		stamina = maxf(stamina - float(_cfg.get("block_hold_cost", 2.0)) * delta, 0.0)

	# Movement.
	var input := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back") if can_move else Vector2.ZERO
	var wish := (global_transform.basis * Vector3(input.x, 0, input.y))
	wish.y = 0.0
	if wish.length() > 1.0:
		wish = wish.normalized()
	var sprinting := can_move and Input.is_action_pressed(&"sprint") and input.y < -0.2 and not crouching \
		and not blocking and stamina > 1.0
	_sprinting = sprinting
	var speed := float(_cfg.get("walk_speed", 4.2))
	if crouching:
		speed = float(_cfg.get("crouch_speed", 2.0))
	elif sprinting:
		speed = float(_cfg.get("sprint_speed", 6.8))
		stamina = maxf(stamina - float(role.get("sprint_cost", _cfg.get("sprint_cost", 10.0))) * delta, 0.0)
		_stamina_wait = 0.4
	if blocking:
		speed *= 0.6
	speed *= pace
	# Water about his legs.
	wading = 0.0 if riding else Water.depth_at(global_position)
	if wading > 0.0:
		speed *= Combat.wade(wading, float(Data.tune("water.hero_slowest", 0.6)), Data.tuning.get("water", {}))
	# A man walks slower backward and to the side than ahead.
	if input.y > 0.1:
		speed *= lerpf(1.0, float(_cfg.get("back_speed_scale", 0.62)), clampf(input.y, 0.0, 1.0))
	elif absf(input.x) > 0.1:
		speed *= lerpf(1.0, float(_cfg.get("strafe_speed_scale", 0.85)), clampf(absf(input.x) - maxf(-input.y, 0.0), 0.0, 1.0))
	var accel := float(_cfg.get("acceleration", 17.0))
	# Into a run takes longer than into a walk; stopping is quicker than either.
	var going := Vector2(velocity.x, velocity.z).length()
	if (wish * speed).length() < going - 0.05:
		accel = float(_cfg.get("deceleration", 26.0))
	elif going > float(_cfg.get("walk_speed", 4.2)) - 0.1:
		accel = float(_cfg.get("sprint_acceleration", 8.0))
	if not is_on_floor():
		accel *= float(_cfg.get("air_control", 0.3))
	var cfg: Dictionary = Data.tuning.get("combat", {})
	if _slide_left > 0.0:
		_run_slide(delta)
	elif _dodge_left > 0.0 or _dash_left > 0.0:
		# Mid-dodge or mid-lunge: carried by the step already taken.
		_dodge_left -= delta
		_dash_left -= delta
	else:
		velocity.x = move_toward(velocity.x, wish.x * speed, accel * delta)
		velocity.z = move_toward(velocity.z, wish.z * speed, accel * delta)
		if deed != &"" and not can_move:
			var step := _step_to_work()
			velocity.x = step.x
			velocity.z = step.z
	if is_on_floor():
		velocity.y = -1.0
		# Jump pressed while stepping sideways or back is a dodge: a quick
		# step out of the way that a blow passes through.
		var aside := absf(input.x) > 0.4 or input.y > 0.4
		if can_move and combat_enabled and aside and Input.is_action_just_pressed(&"jump") and not crouching \
				and stamina >= float(cfg.get("dodge_stamina", 14.0)) and _dodge_left <= 0.0:
			stamina -= float(cfg.get("dodge_stamina", 14.0))
			_stamina_wait = 0.5
			var step := wish.normalized() * float(cfg.get("dodge_speed", 7.5))
			velocity.x = step.x
			velocity.z = step.z
			_dodge_left = float(cfg.get("dodge_seconds", 0.22))
			_dodge_grace = float(cfg.get("dodge_grace", 0.34))
			_evade_paid = false
			# Out of the way first: a blow not yet struck is given up.
			if _attack_t >= 0.0 and _attack_t < _attack_hit_at:
				_attack_t = -1.0
				viewmodel.break_off()
			_dust_underfoot(0.35)
			Sfx.play(&"step", -8.0)
			feat.emit(&"dodge")
		elif can_move and Input.is_action_just_pressed(&"jump") and not crouching and stamina >= 4.0:
			velocity.y = float(_cfg.get("jump_velocity", 4.6))
			stamina = maxf(stamina - float(_cfg.get("jump_cost", 8.0)), 0.0)
			_stamina_wait = 0.5
	else:
		velocity.y -= GRAVITY * delta
	if riding:
		# Carried by the ship: its node moves him, not his legs.
		velocity = Vector3.ZERO
	elif _hoisted.is_valid():
		velocity = Vector3.ZERO
		global_position = _hoisted.call(maxf(deed_t, 0.0))
	else:
		velocity += carried
		_footing.step(self, delta)
		velocity -= Vector3(carried.x, 0.0, carried.z)

	# Footsteps.
	var flat := move_speed()
	if is_on_floor() and flat > 0.8:
		_step_t -= delta * flat
		if _step_t <= 0.0:
			_step_t = 2.3 if wading <= 0.0 else 1.5
			if wading > float(Data.tune("water.splash_from", 0.08)):
				Sfx.play(&"wade", -12.0 if sprinting else -17.0)
				Impact.splash(battle, global_position - global_basis.z * 0.45, 0.4 if sprinting else 0.22)
			else:
				Sfx.play(&"step", -22.0 if crouching else (-9.0 if sprinting else -14.0))
			if sprinting and not Game.lite and wading <= 0.0:
				_dust_underfoot(float(Data.tune("impact.sprint_dust", 0.2)))

	# Attacks.
	if active and combat_enabled and action == &"" and deed == &"" and _attack_t < 0.0 and takedown_target != null \
			and is_instance_valid(takedown_target) and takedown_target.can_be_taken() \
			and (Input.is_action_just_pressed(&"interact") or Input.is_action_just_pressed(&"attack")):
		_begin_takedown(takedown_target)
		return
	_fight(delta, active and combat_enabled and action == &"" and deed == &"" and _bowled <= 0.0, input, cfg)

	# Interaction.
	_update_focus()
	if focus != null and active and deed == &"":
		if focus.hold_seconds <= 0.0:
			if Input.is_action_just_pressed(&"interact"):
				use(focus)
		elif Input.is_action_pressed(&"interact"):
			hold_progress += delta / focus.hold_seconds
			if hold_progress >= 1.0:
				hold_progress = 0.0
				use(focus, true)
		else:
			hold_progress = maxf(hold_progress - delta * 2.0, 0.0)

	# Recovery.
	_grace -= delta
	_stamina_wait -= delta
	if _stamina_wait <= 0.0 and not sprinting and not blocking:
		stamina = minf(stamina + float(_cfg.get("stamina_regen", 24.0)) * delta, max_stamina)
	_regen_wait -= delta
	if _regen_wait <= 0.0 and health < max_health:
		health = minf(health + float(_cfg.get("regen_rate", 5.0)) * delta, max_health)
	_tick_prowess(delta)


## The fighting hand, one step: what the player asks for, and the blow or
## kick under way. A blow asked for while another is under way is kept for a
## moment and struck as soon as the arm has come round (see
## [method Combat.can_follow]), so blows run together.
func _fight(delta: float, can_fight: bool, input: Vector2, cfg: Dictionary) -> void:
	var flow: Dictionary = Data.tuning.get("flow", {})
	_next_left -= delta
	if _next_left <= 0.0:
		_next = &""
	if can_fight and Input.is_action_just_pressed(&"kick"):
		_ask(&"kick")
	if current_weapon() == "bow":
		_bow(delta, can_fight and _kick_t < 0.0)
	elif can_fight:
		if Input.is_action_just_pressed(&"attack"):
			if blocking:
				_bash()
			else:
				_strike_held = 0.0
		elif Input.is_action_just_pressed(&"throw"):
			_ask(&"throw")
		if _strike_held >= 0.0:
			# A tap is a quick blow; held, the arm draws back for a heavy one.
			_strike_held += delta
			viewmodel.charge = clampf(_strike_held / float(cfg.get("heavy_hold", 0.32)), 0.0, 1.0)
			if not Input.is_action_pressed(&"attack") or _strike_held >= float(cfg.get("heavy_auto_release", 0.9)):
				_ask(&"heavy" if Combat.is_heavy(_strike_held, cfg) else &"light")
				_heading = input
				_strike_held = -1.0
				viewmodel.charge = 0.0
	else:
		_strike_held = -1.0
		_next = &""
		viewmodel.charge = 0.0
	# The arm is free, or far enough round to be drawn again.
	if _next != &"" and _kick_t < 0.0:
		var free := _attack_t < 0.0 or Combat.can_follow(_attack_t, _attack_hit_at, _attack_end, _held_up, flow)
		if _next == &"kick" and (free or _attack_t < _attack_hit_at):
			_kick()
		elif free and _next != &"kick":
			var heavy := _next == &"heavy"
			var before := _attack_t
			_start_attack(_next == &"throw", heavy)
			if heavy and _attack_t == 0.0 and before != 0.0:
				feat.emit(&"heavy")
	if _kick_t >= 0.0:
		_kick_t += delta
		if not _kick_landed and _kick_t >= float(flow.get("kick_hit_at", 0.17)):
			_kick_landed = true
			_land_kick()
		if _kick_t >= float(flow.get("kick_seconds", 0.44)):
			_kick_t = -1.0
	if _attack_t >= 0.0:
		_attack_t += delta
		if not _attack_swung and _attack_t >= _attack_swing_at:
			_attack_swung = true
			Sfx.play(Sfx.swing_sound(Data.weapons.get(current_weapon(), {})), -4.0)
			if _attack_heavy:
				Sfx.play(&"effort", -8.0)
		if not _attack_resolved and _attack_t >= _attack_hit_at:
			_attack_resolved = true
			_resolve_attack()
		if _attack_t >= _attack_end:
			_attack_t = -1.0


## Asks for a blow, to be struck when the arm is free.
func _ask(what: StringName) -> void:
	_next = what
	_next_left = float(Data.tune("flow.buffer_seconds", 0.45))


## Gains [param feat] of prowess; the aristeia starts when the meter fills.
func _gain_prowess(feat_id: StringName) -> bool:
	if not prowess.gain(feat_id, _pcfg):
		return false
	_begin_aristeia()
	return true


## The day of glory begins: a war cry, and the men near him take heart while
## the men against him falter (see Soldier.shaken and Soldier.rally).
func _begin_aristeia() -> void:
	aristeias += 1
	feat.emit(&"aristeia")
	Sfx.play(&"roar", -3.0)
	_shake = maxf(_shake, 0.35)
	_rally_wait = 0.0
	if battle == null:
		return
	var scare := float(_pcfg.get("scare_range", 9.0))
	var shock := float(_pcfg.get("scare_nerve", 0.5))
	for e in battle.enemies_of(side):
		if e is Soldier and e.global_position.distance_to(global_position) <= scare:
			(e as Soldier).shaken(shock)


## Time passes in his prowess; in an aristeia the men about him are rallied
## twice a second.
func _tick_prowess(delta: float) -> void:
	prowess.tick(delta, _pcfg)
	if not prowess.active() or battle == null:
		return
	_rally_wait -= delta
	if _rally_wait > 0.0:
		return
	_rally_wait = 0.5
	var reach := float(_pcfg.get("rally_range", 14.0))
	var nerve := float(_pcfg.get("rally_nerve", 0.35))
	for s in battle.living(side):
		if s.global_position.distance_to(global_position) <= reach:
			s.rally(nerve)


## Puts the hands to [param kind] until told otherwise (see [member action]).
func set_action(kind: StringName, anchor: Node3D = null) -> void:
	if kind != action:
		# What his hands have just done they need not begin again.
		_action_t = Handwork.contact(kind) if kind == deed and deed != &"" else 0.0
	action = kind
	action_anchor = anchor
	action_drive = 0.0


## Uses [param it]: the hands do its deed, and it is used when the deed is
## done to it (at [method Handwork.contact]). [param held] is set when they have
## already come that far while Use was held.
func use(it: Interactable, held: bool = false) -> void:
	if not Handwork.has(it.action):
		it.interact(self)
		return
	perform(it.action, it.handhold(), it)
	if held:
		deed_t = Handwork.contact(deed)


## Does the deed [param kind] with his own hands (see [Handwork]), to
## [param at] (or to nothing); [param it] is used by it.
func perform(kind: StringName, at: Node3D = null, it: Interactable = null) -> void:
	deed = kind
	# (What he holds goes down out of the way first.)
	deed_t = -0.2
	deed_till = INF
	_hoisted = Callable()
	_eyes_goal = Vector3.INF
	_deed_at = at
	_deed_use = it
	_deed_told = false
	hold_progress = 0.0
	blocking = false
	if _attack_t >= 0.0:
		_attack_t = -1.0
		viewmodel.break_off()
	if it != null:
		it.begun.emit(self)


func _run_deed(delta: float) -> void:
	if deed == &"":
		return
	deed_t = maxf(minf(deed_t + delta, deed_till), deed_t)
	if not _deed_told and deed_t >= Handwork.contact(deed):
		_deed_told = true
		if is_instance_valid(_deed_use):
			var it := _deed_use
			_deed_use = null
			it.interact(self)
	if deed_t >= Handwork.seconds(deed):
		deed = &""
		_deed_at = null
		_hoisted = Callable()
		_eyes_goal = Vector3.INF


## Has the deed now begun turn his eyes to [param point], from
## [param seconds] into it until it is done.
func eyes_go(point: Vector3, seconds: float = 0.0) -> void:
	_eyes_goal = point
	_eyes_from = seconds


## Has the deed now begun carry him: he goes up a rope, or over a side.
## [param way] says where his feet are so many seconds into it, as
## `func(t: float) -> Vector3`; its end sets him on his own feet again.
func hoist(way: Callable) -> void:
	_hoisted = way


## The deed his hands are at, done in one or held (see [member hold_progress]),
## and how far into it they are.
func _doing() -> StringName:
	if deed != &"":
		return deed
	return focus.action if focus != null and hold_progress > 0.0 and Handwork.has(focus.action) else &""


func _doing_t() -> float:
	if deed != &"":
		return deed_t
	return hold_progress * Handwork.contact(focus.action) if focus != null else 0.0


## How high (m) his eyes are over his feet at the deed [param kind], or
## [param otherwise]: as low as it asks, but no nearer above what he works at
## than its "over", where the ground under him is not level with it.
func _stoops_to(kind: StringName, otherwise: float) -> float:
	var low := Handwork.number(kind, "eye", otherwise)
	var over := Handwork.number(kind, "over")
	if over > 0.0 and kind == deed and is_instance_valid(_deed_at) and _deed_at.is_inside_tree():
		low = maxf(low, _deed_at.global_position.y - global_position.y + over)
	return low


## How he goes (m/s) to be as near to what he works at as the deed asks. To a
## long thing that lies as it lies ("turned") he goes round to the side from
## which it lies across him, its point to his left, for both hands to take.
func _step_to_work() -> Vector3:
	var near := Handwork.number(deed, "near")
	if near <= 0.0 or rooted or not is_instance_valid(_deed_at) or deed_t > Handwork.contact(deed):
		return Vector3.ZERO
	var to := _deed_at.global_position - global_position
	to.y = 0.0
	if Handwork.says(deed, "turned"):
		var ahead := (-_deed_at.global_basis.z).cross(Vector3.UP).normalized()
		to -= ahead * near
		return (to * 6.0).limit_length(3.0) if to.length() > 0.02 else Vector3.ZERO
	var gap := to.length() - near
	return to.normalized() * clampf(gap * 6.0, -1.2, 3.0) if absf(gap) > 0.02 else Vector3.ZERO


func _process(delta: float) -> void:
	# The hands and the shield belong to the hero's own eye: a film camera
	# set behind him must not catch them floating in the air.
	viewmodel.visible = get_viewport().get_camera_3d() == camera
	viewmodel.lowered = not combat_enabled
	# Holding Use on something shows the hands at it; else the standing action.
	if _td != null:
		viewmodel.act(&"takedown" if _td_kind == &"stand" else &"takedown_low", _td.figure.mouth_anchor())
		viewmodel.progress = _td_t
	elif deed != &"":
		viewmodel.act(deed, _deed_at if is_instance_valid(_deed_at) else null)
		viewmodel.progress = deed_t
		# What he carries besides is taken up again after it.
		if deed != action:
			_action_t = 0.0
	elif focus != null and focus.action != &"" and hold_progress > 0.0:
		viewmodel.act(focus.action, focus.handhold())
		viewmodel.progress = _doing_t() if Handwork.has(focus.action) else hold_progress
	else:
		# The bow is held in both hands: it is shown as their work.
		viewmodel.act(&"bow" if action == &"" and current_weapon() == "bow" else action, action_anchor)
		# (A deed kept up is held at the point where it has hold of its object.)
		_action_t += delta
		viewmodel.progress = minf(_action_t, Handwork.contact(action)) if Handwork.has(action) else 0.0
	# At work on something, the eyes settle on it.
	var work: Variant = null
	if deed != &"" and _eyes_goal.is_finite() and deed_t >= _eyes_from:
		work = _eyes_goal
	elif deed != &"" and is_instance_valid(_deed_at) and not Handwork.says(deed, "free"):
		if deed_t < Handwork.number(deed, "look", Handwork.contact(deed) + 0.2):
			work = _deed_at.global_position
		elif _hoisted.is_valid():
			# Over the edge: what lies ahead of him, not the way he came.
			work = eye_position() - global_basis.z * 3.0 + Vector3(0.0, -0.5, 0.0)
	elif focus != null and focus.action != &"" and hold_progress > 0.0:
		work = focus.focus_point()
	if work != null and control_enabled:
		var to := (work as Vector3) - eye_position()
		var yaw := atan2(-to.x, -to.z)
		if riding:
			yaw -= get_parent_node_3d().global_rotation.y
		var k := 1.0 - exp((-7.0 if deed != &"" else -2.5) * delta)
		rotation.y = lerp_angle(rotation.y, yaw, k)
		_pitch = lerpf(_pitch, clampf(atan2(to.y, Vector2(to.x, to.z).length()), -1.4, 1.4), k)
		_head.rotation.x = _pitch
	# A man held by the hero takes hold of the arms holding him.
	_grabbed_by_hands()
	# Holding a man's mouth shut, the eyes stay on his face.
	if action == &"stifle" and action_anchor != null and action_anchor.is_inside_tree():
		var to := action_anchor.global_position - eye_position()
		var k := 1.0 - exp(-6.0 * delta)
		rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), k)
		_pitch = lerpf(_pitch, clampf(atan2(to.y, Vector2(to.x, to.z).length()), -1.4, 1.4), k)
		_head.rotation.x = _pitch
	# At the tiller the drive is the turn asked of it.
	if action == &"helm":
		action_drive = Input.get_axis(&"move_left", &"move_right")
	viewmodel.drive = action_drive
	viewmodel.update(delta, move_speed() if is_on_floor() else 0.0, _look_delta, crouching)
	_look_delta = Vector2.ZERO
	# Camera shake from blows given and taken.
	_shake = maxf(_shake - delta * 2.4, 0.0)
	var t := Time.get_ticks_msec() * 0.001
	camera.rotation.z = sin(t * 47.0) * 0.012 * _shake
	camera.rotation.x = sin(t * 61.0) * 0.01 * _shake
	var bob := 0.0
	if Game.settings.get("head_bob", true) and is_on_floor() and not _dead:
		var s := clampf(move_speed() / 6.0, 0.0, 1.0)
		bob = sin(t * (6.0 + move_speed())) * 0.018 * s
	# The body moves in fixed physics steps (60 a second) but a phone or a
	# browser draws at its own, uneven rate: two steps fall in one frame and
	# none in the next, and walking stutters against the smoothly turning
	# view. Draw the eye where the body is between its last two steps.
	var step := _step_from - global_position
	if step.length_squared() > 2.25:
		# Placed by the script, not walked there: no sweep across the gap.
		step = Vector3.ZERO
		_step_from = global_position
	var lag := step * (1.0 - Engine.get_physics_interpolation_fraction())
	camera.position = _head.global_basis.inverse() * lag + Vector3(0.0, bob, 0.0)
	# The body in the work: a jolt with each blow, a lean into the stake.
	var give := 1.0 - exp(-20.0 * delta)
	_body_pose = _body_pose.lerp(Vector3(viewmodel.body_pitch, viewmodel.body_roll, viewmodel.body_push), give)
	_body_yaw = lerpf(_body_yaw, viewmodel.body_yaw, give)
	camera.rotation.x += _body_pose.x
	camera.rotation.y = _body_yaw
	camera.rotation.z += _body_pose.y
	_widen(delta)
	camera.position += Vector3(0.0, -_body_pose.z * 0.4, -_body_pose.z)


## The view opens a little as he runs and more as he slides, so speed is felt.
func _widen(delta: float) -> void:
	if not is_equal_approx(look_scale, 1.0) or not control_enabled:
		# Through a narrowed view, or in a scene, the lens is someone else's.
		_fov_k = 1.0
		return
	var want := 1.0
	if _slide_left > 0.0:
		want = float(Data.tune("flow.slide_fov", 1.14))
	elif _sprinting and move_speed() > float(_cfg.get("walk_speed", 4.2)):
		want = float(Data.tune("flow.sprint_fov", 1.07))
	if is_equal_approx(want, 1.0) and absf(_fov_k - 1.0) < 0.0005:
		if _fov_k != 1.0:
			_fov_k = 1.0
			camera.fov = float(Game.settings.get("fov", 75.0))
		return
	_fov_k = lerpf(_fov_k, want, 1.0 - exp(-6.0 * delta))
	camera.fov = float(Game.settings.get("fov", 75.0)) * _fov_k


## Seizes [param victim] for a silent takedown (see [Takedown]).
func _begin_takedown(victim: Soldier) -> void:
	_td = victim
	_td_kind = victim.begin_takedown(self)
	_td_t = 0.0
	_td_from = global_position
	_td_at = victim.global_position
	var fwd := -victim.global_transform.basis.z
	fwd.y = 0.0
	_td_fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
	_td_done.clear()
	takedown_target = null
	focus = null
	hold_progress = 0.0
	blocking = false
	velocity = Vector3.ZERO
	# Quick, low and quiet: the last steps are a lunge.
	Sfx.play(&"gear_step", -16.0)


## One step of a takedown: the hero moves in, takes him, holds him while
## he fights, lowers him and lets go. His eyes stay on the man's face.
func _run_takedown(delta: float) -> void:
	var v := _td
	if not is_instance_valid(v):
		_end_takedown()
		return
	_td_t += delta
	var t := _td_t
	var k := _td_kind
	var seize_at := Takedown.at(k, &"seize")
	var stab_at := Takedown.at(k, &"stab")
	var still_at := Takedown.at(k, &"still")
	var down_at := Takedown.at(k, &"down")
	# Where he stands: close behind a standing man to seize him, stepping
	# back as he lowers him to the ground; knelt beside a sleeper.
	var spot: Vector3
	if k == &"stand":
		# Chest to his back, the head a little to his right so the left arm
		# can come round his head: an arm reaches no further than that.
		var right := _td_fwd.cross(Vector3.UP).normalized()
		var hold := Takedown.ease_in(t, still_at, down_at)
		spot = _td_at - _td_fwd * lerpf(0.5, 1.3, hold) + right * 0.2 * (1.0 - hold)
	else:
		var from := _td_from - _td_at
		from.y = 0.0
		from = from.normalized() if from.length() > 0.1 else -_td_fwd
		spot = _td_at + from * 0.75
	var lunge := Takedown.ease_in(t, 0.0, seize_at)
	var at := _td_from.lerp(spot, lunge)
	global_position = Vector3(at.x, _td_from.y, at.z)
	velocity = Vector3.ZERO
	# Eyes on his face as it moves: thrown back, sinking, laid down.
	var head := v.figure.head_position()
	var to := head - camera.global_position
	var yaw := atan2(-to.x, -to.z)
	if riding:
		yaw -= get_parent_node_3d().global_rotation.y
	var turn := 1.0 - exp(-(14.0 if t < seize_at else 7.0) * delta)
	rotation.y = lerp_angle(rotation.y, yaw, turn)
	_pitch = lerpf(_pitch, clampf(atan2(to.y, Vector2(to.x, to.z).length()) - 0.05, -1.35, 0.6), turn)
	_head.rotation.x = _pitch
	# The body: upright to seize a standing man, down on one knee as he
	# lowers him; knelt at once over a sleeper.
	var eye := _eye
	if k == &"stand":
		eye = lerpf(_eye, 1.05, Takedown.ease_in(t, still_at - 0.2, down_at))
	else:
		eye = lerpf(_eye, 0.95, Takedown.ease_in(t, 0.0, seize_at))
	_head.position.y = lerpf(_head.position.y, eye, 1.0 - exp(-12.0 * delta))
	# The moments, each once.
	if t >= seize_at and not _td_done.has(&"seize"):
		_td_done[&"seize"] = true
		v.takedown_seized()
		Sfx.play_at(&"grunt", head, -20.0)
		_shake = maxf(_shake, 0.12)
	if t >= stab_at and not _td_done.has(&"stab"):
		_td_done[&"stab"] = true
		var dir := (head - Vector3(0, 0.3, 0) - camera.global_position).normalized()
		viewmodel.bloody(0.4)
		v.takedown_stabbed(head - Vector3(0, 0.35 if k == &"stand" else 0.15, 0), dir)
		Sfx.play_at(&"stab", head, -6.0)
		_shake = maxf(_shake, 0.24)
		_hit_stop(0.05)
	if t >= stab_at + 0.35 and t < still_at and not _td_done.has(&"muffled"):
		_td_done[&"muffled"] = true
		Sfx.play_at(&"grunt", head, -24.0)
	if t >= down_at and not _td_done.has(&"down"):
		_td_done[&"down"] = true
		Sfx.play_at(&"fall", _td_at, -18.0)
	if t >= Takedown.seconds(k):
		v.finish_takedown(self)
		kills += 1
		struck.emit(v, {"killed": true, "stealth": true, "takedown": true, "zone": &"body", "damage": v.max_health})
		feat.emit(&"takedown")
		_end_takedown()


## Gives the hero back to the player after a takedown.
func _end_takedown() -> void:
	_td = null
	_td_t = 0.0


## True while the hero is taking a man silently.
func is_taking_down() -> bool:
	return _td != null


## Gives the man in the hero's hands the arms to grab at: in a takedown
## both his hands on the forearm across his face; stifled, one on each arm.
func _grabbed_by_hands() -> void:
	var fig: Humanoid = null
	var pts := PackedVector3Array()
	if _td != null and is_instance_valid(_td) and viewmodel.visible:
		fig = _td.figure
		pts = viewmodel.touch_points()
		fig.reach_l = pts[1]
		fig.reach_r = pts[0]
	elif action == &"stifle" and action_anchor != null and viewmodel.visible:
		var n: Node = action_anchor
		while n != null and not (n is Humanoid):
			n = n.get_parent()
		fig = n as Humanoid
		if fig != null:
			pts = viewmodel.touch_points()
			fig.reach_r = pts[1]
			fig.reach_l = pts[3]
	if _held_figure != null and _held_figure != fig and is_instance_valid(_held_figure):
		_held_figure.reach_l = null
		_held_figure.reach_r = null
	_held_figure = fig


## The sound of the hands at work, and the jar of a blow through the body.
func _on_work_beat(kind: StringName) -> void:
	# A cry held in behind the hand: barely heard.
	Sfx.play(kind, -6.0 if kind == &"chop" else (-21.0 if kind == &"grunt" else -9.0))
	if kind in [&"chop", &"dig"]:
		_shake = maxf(_shake, 0.25)


func _can_stand() -> bool:
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.0, 0), global_position + Vector3(0, 1.85, 0), 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Sparks off his own shield, before his eyes on the left, thrown back toward
## [param to_att] (where the blow came from).
func _shield_sparks(to_att: Vector3, amount: float) -> void:
	if battle == null or camera == null:
		return
	var eye := camera.global_basis
	var at := camera.global_position - eye.z * 0.6 - eye.x * 0.18 - eye.y * 0.22
	Impact.sparks(battle, at, to_att.normalized() + Vector3(0, 0.4, 0), amount)
