extends Mission
## Debug stage for silent takedowns: a watchman with his back to the hero
## and a sleeper beside the oak on the plain. Launched with
## `-- --scene=takedown`. The hero takes the watchman (or, with
## `--td_kind=sleep`, the sleeper) through the real input path, and the
## stage saves a picture at each of `--td_times` (seconds into the act) to
## `--td_out` (a path prefix), seen through the hero's eyes or, with
## `--td_view=side`, from a camera standing off to one side. Then it quits.
## `--td_kind=falls` strikes four men down; `--td_kind=sever` does it with
## finishing cuts that take a head or an arm (see Humanoid.sever);
## `--td_kind=finish` has the hero strike a finishing blow on a spent man;
## `--td_kind=sparks` rings blows off four men's shields and raises dust at
## their feet (see Impact), without killing anyone.

var _watchman: Soldier
var _sleeper: Soldier
var _times: PackedFloat64Array = []
var _shot_i: int = 0
var _frame: int = 0
var _pressed: bool = false
var _side_cam: Camera3D
var _busy: bool = false
var _fallers: Array[Soldier] = []
var _fall_t: float = -1.0


func _init() -> void:
	id = "arena"
	hero = "odysseus"
	preset = str(Game.args.get("td_preset", "day"))


func prepare() -> void:
	var oak := world.marker("oak")
	var at := oak + Vector3(8, 0, 12)
	var ground := TroyLayout.ground(at.x, at.z)
	place_player(ground + Vector3(0, 0.3, 0), 0.0)
	player.combat_enabled = true
	_watchman = spawn("trojan_sentry", ground + Vector3(0, 0.15, -1.5), 0.0, {"aware": false, "stance": &"sentry"})
	var sp := TroyLayout.ground(at.x + 3.0, at.z - 1.2)
	_sleeper = spawn("trojan_sentry", sp + Vector3(0, 0.15, 0), PI * 0.5, {"aware": false, "asleep": true, "stance": &"sit"})
	for v in str(Game.args.get("td_times", "0.2,0.45,0.7,1.2,1.9,2.6")).split(","):
		_times.append(float(v))
	if Game.args.get("td_kind", "stand") == "sleep":
		player.look_toward(_sleeper.global_position + Vector3(0, 0.6, 0))
		player.global_position = sp + Vector3(-1.3, 0.3, 0.0)
		player.look_toward(_sleeper.global_position + Vector3(0, 0.6, 0))
	else:
		player.look_toward(_watchman.global_position + Vector3(0, 1.4, 0))
	if Game.args.get("td_kind", "stand") == "stifle":
		# The grip on Anticlus, in daylight: the watchman pressed down into a
		# crouch, both hands on his face.
		# Held still: his own mind would have him up and fighting.
		_watchman.set_physics_process(false)
		_watchman.figure.stance = &"stifled"
		var fwd := -_watchman.global_transform.basis.z
		player.global_position = _watchman.global_position + fwd * 0.62 + Vector3(0, 0.15, 0)
		player.look_toward(_watchman.figure.head_position())
		player.set_action.call_deferred(&"stifle", _watchman.figure.mouth_anchor())
		_fallers.append(_watchman)
		_fall_t = 0.0
		if Game.args.get("td_view", "fp") == "side":
			_side_cam = Camera3D.new()
			_side_cam.fov = 45.0
			add_child(_side_cam)
			_side_cam.global_position = _watchman.global_position + Vector3(2.2, 1.1, -0.3)
			_side_cam.look_at(_watchman.global_position + fwd * 0.3 + Vector3(0, 0.75, 0), Vector3.UP)
			_side_cam.make_current()
		return
	if Game.args.get("td_kind", "stand") == "finish":
		# A Trojan nearly spent, in front of the hero with his sword: the
		# hero strikes the finishing blow (pictures from his eyes).
		for s: Soldier in [_watchman, _sleeper]:
			battle.soldiers.erase(s)
			s.queue_free()
		var foe := spawn("trojan_swordsman", ground + Vector3(0, 0.15, -1.6), PI, {"aware": true, "hold": true, "engage_range": 0.0})
		foe.set("_stun", 30.0)
		foe.health = foe.max_health * 0.2
		player.equip("sword")
		player.look_toward(foe.global_position + Vector3(0, 1.3, 0))
		_fallers.append(foe)
		return
	if Game.args.get("td_kind", "stand") in ["falls", "sever", "sparks"]:
		# Four men struck down from four sides, for the falls (or, with
		# --td_kind=sever, by finishing cuts that take a head or an arm).
		# The watchman and the sleeper are not wanted in the picture.
		for s: Soldier in [_watchman, _sleeper]:
			battle.soldiers.erase(s)
			s.queue_free()
		for i in 4:
			var at_i := TroyLayout.ground(at.x - 4.5 + i * 3.0, at.z - 6.0)
			_fallers.append(spawn("trojan_spearman", at_i + Vector3(0, 0.15, 0), 0.0, {"aware": false, "stance": &"guard"}))
		_side_cam = Camera3D.new()
		_side_cam.fov = 50.0
		add_child(_side_cam)
		_side_cam.global_position = TroyLayout.ground(at.x, at.z - 6.0) + Vector3(0.0, 1.5, 6.0)
		_side_cam.look_at(TroyLayout.ground(at.x, at.z - 6.0) + Vector3(0, 0.6, 0), Vector3.UP)
		_side_cam.make_current()
	if Game.args.get("td_view", "fp") == "side":
		_side_cam = Camera3D.new()
		_side_cam.fov = 50.0
		add_child(_side_cam)


func _physics_process(_delta: float) -> void:
	_frame += 1
	if not _fallers.is_empty():
		if Game.args.get("td_kind", "stand") == "finish":
			if _frame == 36:
				_fall_t = 0.0
			elif _frame == 44:
				Input.action_press(&"attack")
			elif _frame == 46:
				Input.action_release(&"attack")
			return
		if _frame == 40 and Game.args.get("td_kind", "stand") == "sparks":
			for f: Soldier in _fallers:
				var to_cam := (_side_cam.global_position - f.global_position) * Vector3(1, 0, 1)
				Impact.sparks(battle, f.global_position + to_cam.normalized() * 0.45 + Vector3(0, 1.15, 0),
					to_cam.normalized() + Vector3(0, 0.3, 0))
				Impact.dust(battle, f.global_position + Vector3(0, 0.05, 0), 1.0)
			_fall_t = 0.0
		if _frame == 40 and Game.args.get("td_kind", "stand") in ["falls", "sever"]:
			# Struck from behind, from the front, from his left, from his right.
			var dirs := [Vector3(0, 0, -1), Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(-1, 0, 0)]
			var parts := [&"head", &"arm_l", &"arm_r", &"head"] if Game.args.get("td_kind", "stand") == "sever" else [&"", &"", &"", &""]
			for i in _fallers.size():
				_fallers[i].call("_die", player, dirs[i], false, parts[i])
			_fall_t = 0.0
		return
	if _frame == 40 and not _pressed:
		_pressed = true
		Input.action_press(&"interact")
	elif _frame == 41:
		Input.action_release(&"interact")


func _process(delta: float) -> void:
	if not _fallers.is_empty():
		if _fall_t < 0.0 or _busy:
			return
		_fall_t += delta
		if _shot_i < _times.size() and _fall_t >= _times[_shot_i]:
			_busy = true
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			var path := "%s_%d.png" % [str(Game.args.get("td_out", "user://falls")), _shot_i]
			img.save_png(path)
			print("takedown shot %d at %.2f s: %s" % [_shot_i, _fall_t, path])
			_shot_i += 1
			_busy = false
			if _shot_i >= _times.size():
				await get_tree().process_frame
				OS.kill(OS.get_process_id())
		return
	if _side_cam != null and player.is_taking_down():
		var v: Soldier = _watchman if Game.args.get("td_kind", "stand") != "sleep" else _sleeper
		var mid := (player.global_position + v.global_position) * 0.5
		_side_cam.global_position = mid + Vector3(3.4, 1.5, 0.6)
		_side_cam.look_at(mid + Vector3(0, 0.9, 0), Vector3.UP)
		_side_cam.make_current()
	if not player.is_taking_down() or _shot_i >= _times.size():
		if _pressed and _frame > 60 and not player.is_taking_down() and _shot_i == 0:
			print("takedown stage: the takedown did not start (target %s)" % str(player.takedown_target))
			OS.kill(OS.get_process_id())
		return
	if float(player.get("_td_t")) >= _times[_shot_i] and not _busy:
		_busy = true
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var path := "%s_%d.png" % [str(Game.args.get("td_out", "user://takedown")), _shot_i]
		img.save_png(path)
		print("takedown shot %d at %.2f s: %s" % [_shot_i, float(player.get("_td_t")), path])
		_shot_i += 1
		_busy = false
		if _shot_i >= _times.size():
			await get_tree().process_frame
			OS.kill(OS.get_process_id())
