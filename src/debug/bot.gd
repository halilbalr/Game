extends Node
## Harness only (`--bot`): plays the mission through the real input path.
## Walks to the objective marker along the navigation mesh, fights what it
## meets, and holds Use on anything it can use. It cannot sneak.

var mission: Mission
var _tick: int = 0
var _path := PackedVector3Array()
var _path_i: int = 0
var _repath: int = 0
var _last_pos := Vector3.ZERO
var _stuck: int = 0
## Whether he went for an enemy last, and till when he lets those be who are
## not close by, having lost one on the way to him.
var _after: bool = false
var _let_be: int = 0
## What a player would see to be wrong with the picture now, and for how many
## ticks on end it has been so.
var _wrong: String = ""
var _wrong_for: int = 0


func _release() -> void:
	for action: StringName in [&"move_forward", &"attack", &"throw", &"block", &"interact", &"sprint", &"move_left", &"move_right", &"kick", &"crouch"]:
		Input.action_release(action)


## Turns [param p] to [param at], but not while a film has him: where he
## stands in it, and which way, is the mission's.
func _look(p: Player, at: Vector3) -> void:
	if not p.staged:
		p.look_toward(at)


## The bot sees nothing, and would fight a whole battle on a black screen: it
## says so when the picture stays black, or when the man is the player's while
## the letterbox stands or another's eyes are looked through, or when a scene
## falls back to his own in the middle of a line.
func _watch_the_picture() -> void:
	var p := mission.player
	var playing := p.control_enabled and p.is_alive() and not mission.can_skip()
	var wrong := ""
	if mission.ended or mission.autoplay:
		# (Catching up to a checkpoint happens behind a dark cover.)
		pass
	elif mission.hud.darkness() > 0.9:
		wrong = "in the dark"
	elif playing and mission.cinema.barred():
		wrong = "behind the letterbox"
	elif playing and get_viewport().get_camera_3d() != mission.view_camera():
		wrong = "not through his own eyes"
	elif mission.can_skip() and mission.hud.speaking() and get_viewport().get_camera_3d() == p.camera:
		wrong = "spoken through his own eyes"
	if wrong != "":
		wrong = ("played " if playing else "a scene ") + wrong
	_wrong_for = _wrong_for + 1 if wrong != "" and wrong == _wrong else 0
	_wrong = wrong
	# (A scene may stand in the dark for a line; a man in the player's hands not.)
	if _wrong_for == (480 if wrong == "a scene in the dark" else 180 if playing else 90):
		push_error("BOT SEES: %s, objective '%s', at %s" % [wrong, mission.hud.objective_text(), p.global_position.round()])


func _physics_process(_delta: float) -> void:
	_watch_the_picture()
	var p := mission.player
	if mission.ended or not p.is_alive() or not p.control_enabled:
		_release()
		return
	p.bot_control = true
	_tick += 1
	if _tick % 900 == 0:
		print("bot t=%ds pos=%s objective='%s' focus=%s enemies=%d allies=%d" % [_tick / 60, str(p.global_position.round()),
			mission.hud.objective_text(), str(p.focus != null), mission.battle.enemies_of(p.side).size(),
			mission.battle.living(p.side).size()])
		if Game.args.has("verbose"):
			for e in mission.battle.enemies_of(p.side):
				var s := e as Soldier
				if s != null:
					print("   enemy %s at %s d=%.1f aware=%s state=%d fought=%s mood=%s nerve=%.2f goal=%s hold=%s after=%s" % [s.name,
						str(s.global_position.snappedf(0.1)), s.global_position.distance_to(p.global_position), str(s.aware),
						s.state, str(s.has_fought), str(s.mood()), s.nerve, str(s.goal) if s.has_goal else "-", str(s.hold),
						"%s at %s" % [s.target.name, str(s.target.global_position.snappedf(0.1))] if is_instance_valid(s.target) else "-"])
	Input.action_release(&"attack")
	Input.action_release(&"throw")
	Input.action_release(&"kick")
	Input.action_release(&"crouch")
	if mission.rhythm_cue:
		# A beat of effort: a fresh press on the breath, not a held key.
		if _tick % 6 < 3:
			Input.action_press(&"interact")
		else:
			Input.action_release(&"interact")
	elif p.focus != null and _stuck < 4 and (p.focus.hold_seconds > 0.0 or _tick % 30 > 2):
		# (What is done at a press is pressed again: a tree takes several strokes.)
		Input.action_press(&"interact")
	else:
		Input.action_release(&"interact")
	if p.riding:
		var man: Swimmer = mission.get("swimmer")
		if man != null and man.swimming():
			_swim(p, man)
		else:
			_sail(p)
		return
	# A stake turned in an eye: the stick goes side to side, a while to each side.
	if mission.get("twisting") == true:
		Input.action_release(&"move_forward")
		if (_tick / 12) % 2 == 0:
			Input.action_press(&"move_left")
			Input.action_release(&"move_right")
		else:
			Input.action_release(&"move_left")
			Input.action_press(&"move_right")
		return
	# A wave coming down a river: turned to it, behind the shield.
	var brace: Variant = mission.get("brace_from")
	if brace is Vector3 and brace != Vector3.INF:
		for action: StringName in [&"move_forward", &"sprint", &"move_left", &"move_right"]:
			Input.action_release(action)
		_look(p, Vector3((brace as Vector3).x, p.eye_position().y, (brace as Vector3).z))
		Input.action_press(&"block")
		return
	var here := p.global_position
	var enemy := mission.battle.nearest_enemy(here, p.side, 40.0)
	var watch: BloodWatch = mission.get("watch")
	if watch != null and watch.on:
		# The dead about the blood: the one nearest to it, wherever he stands.
		enemy = watch.most_pressing()
	var goal := mission.hud.marker_position()
	var dest := Vector3.INF
	var fight := false
	var within := 13.0 if _tick >= _let_be else 7.0
	if enemy != null and (goal == Vector3.INF or here.distance_to(enemy.global_position) < within):
		dest = enemy.global_position
		fight = true
	elif goal != Vector3.INF:
		dest = goal
		if _after and enemy != null:
			_let_be = _tick + 900
	_after = fight
	# Where the mission would have him stand (on a ship's deck, over the men
	# below): from there he thrusts at whoever comes within reach.
	var post: Vector3 = mission.call("bot_post") if mission.has_method("bot_post") else Vector3.INF
	var below: Node3D = null
	if post != Vector3.INF and (enemy == null or absf(enemy.global_position.y - here.y) > 1.2 or here.distance_to(enemy.global_position) > 5.0):
		var arm := float(Data.weapons.get(p.current_weapon(), {}).get("reach", 1.8))
		if enemy != null and p.eye_position().distance_to(enemy.global_position + Vector3(0, 1.1, 0)) < arm + 0.3:
			below = enemy
		dest = post
		fight = false
	if dest == Vector3.INF or not p.move_enabled:
		Input.action_release(&"move_forward")
		_stuck = 0
		# Seated or held in talk: at least look where the script points. With
		# a bow in hand, shoot at it: a man to be shot, or a mark.
		var bow := bool(Data.weapons.get(p.current_weapon(), {}).get("ranged", false)) and p.combat_enabled
		if bow and enemy != null:
			_look(p, enemy.global_position + Vector3(0, 1.1, 0))
		elif goal != Vector3.INF and not p.move_enabled:
			# Something within reach to use is looked at; else the marker.
			_look(p, goal if bow else _usable_near(p, goal + Vector3(0, 0.6, 0)))
		if bow and (enemy != null or goal != Vector3.INF) and _tick % 50 == 0:
			Input.action_press(&"attack")
		return
	_repath -= 1
	if _repath <= 0:
		_repath = 24
		_path = NavigationServer3D.map_get_path(p.get_world_3d().navigation_map, here, dest, true)
		_path_i = 1
		if not _path.is_empty() and _path[-1].distance_to(dest) > here.distance_to(dest):
			# A place off the mesh, and he nearer to it than the mesh comes: straight on.
			_path.clear()
	# Wedged at a corner he turned too early for, he goes right up to it first.
	var near := 1.1 if _stuck < 2 else 0.35
	while _path_i < _path.size() and Vector2(here.x - _path[_path_i].x, here.z - _path[_path_i].z).length() < near:
		_path_i += 1
	var next := dest
	if _path_i < _path.size():
		next = _path[_path_i]
	var dist := here.distance_to(dest)
	# A bow is aimed at the man from wherever he is in reach.
	var ranged := bool(Data.weapons.get(p.current_weapon(), {}).get("ranged", false))
	if below != null:
		_look(p, below.global_position + Vector3(0, 1.1, 0))
		if _tick % 42 == 0:
			Input.action_press(&"attack")
	elif fight and (dist < 3.4 or ranged):
		_look(p, enemy.global_position + Vector3(0, 1.2, 0))
	elif p.focus != null and _stuck < 4:
		_look(p, p.focus.focus_point())
	elif not fight and dist < 3.0:
		# Close by: look at the thing to use (at one's feet, or held up to
		# a giant), else at the marker itself.
		_look(p, _usable_near(p, dest + Vector3(0, 0.3, 0)))
	else:
		_look(p, Vector3(next.x, p.eye_position().y, next.z))
	var reach := float(Data.weapons.get(p.current_weapon(), {}).get("reach", 1.8))
	var arrived := (fight and dist < reach * 0.72) or (not fight and dist < (0.6 if post != Vector3.INF else 1.6))
	if arrived:
		Input.action_release(&"move_forward")
		Input.action_release(&"sprint")
	else:
		Input.action_press(&"move_forward")
		if not fight:
			Input.action_press(&"sprint")
	if fight and dist < reach + 0.15 and _tick % 42 == 0 and (not ranged or p.arrows > 0):
		Input.action_press(&"attack")
	if fight and dist < 1.9 and _tick % 210 == 100:
		Input.action_press(&"kick")
	if fight and dist > 3.0 and dist < 5.5 and not ranged and _tick % 300 < 60:
		# Now and then he runs in, and goes the last stretch on his back.
		Input.action_press(&"sprint")
		if dist < 4.0:
			Input.action_press(&"crouch")
	if fight and _tick % 160 > 118 and dist < 4.0:
		Input.action_press(&"block")
	else:
		Input.action_release(&"block")
	# Sidestep when wedged against something.
	if _tick % 30 == 0:
		if not arrived and here.distance_to(_last_pos) < 0.25:
			_stuck += 1
		else:
			_stuck = 0
		_last_pos = here
	if _stuck >= 2:
		_repath = 0
	# To one side, and if that is into a corner, to the other.
	Input.action_release(&"move_left")
	Input.action_release(&"move_right")
	if _stuck >= 4:
		Input.action_press(&"move_left" if (_stuck / 4) % 2 == 1 else &"move_right")


## The aim point of the nearest usable thing within reach, else [param fallback].
func _usable_near(p: Player, fallback: Vector3) -> Vector3:
	var best := fallback
	var best_d := INF
	for node in get_tree().get_nodes_in_group(&"interactables"):
		var it := node as Interactable
		if it == null or not it.enabled:
			continue
		var d := it.focus_point().distance_to(p.camera.global_position)
		if d < it.radius and d < best_d:
			best_d = d
			best = it.focus_point()
	return best


## In the water: make for the objective marker, and look at what is to be used
## once it is within reach.
func _swim(p: Player, man: Swimmer) -> void:
	for action: StringName in [&"move_forward", &"move_left", &"move_right", &"sprint"]:
		Input.action_release(action)
	var goal := mission.hud.marker_position()
	if goal == Vector3.INF:
		_look(p, _usable_near(p, p.camera.global_position - p.camera.global_basis.z * 5.0))
		return
	_look(p, _usable_near(p, goal))
	if man.controlled:
		Input.action_press(&"move_forward")
		if man.breath > 0.5 or (Input.is_action_pressed(&"sprint") and man.breath > 0.1):
			Input.action_press(&"sprint")


## Aboard: steer for the objective marker if the ship is ours to steer,
## otherwise look at it (so that something on deck can be used).
func _sail(p: Player) -> void:
	for action: StringName in [&"move_forward", &"move_left", &"move_right", &"sprint"]:
		Input.action_release(action)
	var goal := mission.hud.marker_position()
	var ship: Ship = mission.get("ship")
	if goal == Vector3.INF or ship == null:
		return
	if not ship.controlled:
		_look(p, goal + Vector3(0, 0.2, 0))
		return
	# (A course to hold, where the marker is not what one steers for.)
	var course: Vector3 = mission.call("bot_helm") if mission.has_method("bot_helm") else Vector3.INF
	var to := (course if course != Vector3.INF else goal) - ship.global_position
	to.y = 0.0
	var turn := ship.forward().signed_angle_to(to, Vector3.UP)
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	if turn > 0.06:
		Input.action_press(&"move_left", clampf(turn * 2.0, 0.3, 1.0))
	elif turn < -0.06:
		Input.action_press(&"move_right", clampf(-turn * 2.0, 0.3, 1.0))
