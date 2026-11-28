extends Mission
## Debug stage for silent takedowns: a watchman with his back to the hero
## and a sleeper beside the oak on the plain. Launched with
## `-- --scene=takedown`. The hero takes the watchman (or, with
## `--td_kind=sleep`, the sleeper) through the real input path, and the
## stage saves a picture at each of `--td_times` (seconds into the act) to
## `--td_out` (a path prefix), seen through the hero's eyes or, with
## `--td_view=side`, from a camera standing off to one side. Then it quits.

var _watchman: Soldier
var _sleeper: Soldier
var _times: PackedFloat64Array = []
var _shot_i: int = 0
var _frame: int = 0
var _pressed: bool = false
var _side_cam: Camera3D
var _busy: bool = false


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
	if Game.args.get("td_view", "fp") == "side":
		_side_cam = Camera3D.new()
		_side_cam.fov = 50.0
		add_child(_side_cam)


func _physics_process(_delta: float) -> void:
	_frame += 1
	if _frame == 40 and not _pressed:
		_pressed = true
		Input.action_press(&"interact")
	elif _frame == 41:
		Input.action_release(&"interact")


func _process(_delta: float) -> void:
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
