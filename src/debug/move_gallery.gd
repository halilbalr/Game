extends Node
## Harness: the hero's arm strikes each blow of `--fp_gallery=a,b,c` in turn
## and holds it (at the wind-up with `--fp_hold=wind`, else where it lands),
## and a picture of each is saved to `--gallery_out` (a path prefix:
## <prefix>_<blow>.png). A blow given as slash@0.3 is frozen that many seconds
## into it. Then it quits. Added by Mission when asked for.

## Whoever has the hero: the mission, or the bare stage (hands_stage.gd).
var mission: Node
var _moves: PackedStringArray = []
var _i: int = 0
var _wait: int = 60


func _ready() -> void:
	_moves = str(Game.args.get("fp_gallery", "")).split(",")


func _process(_delta: float) -> void:
	if Game.args.has("stop") and not Game.args.has("stopped"):
		return
	_wait -= 1
	if _wait > 0:
		return
	if _i > 0:
		await _save(_moves[_i - 1])
	if _i >= _moves.size():
		set_process(false)
		await get_tree().process_frame
		OS.kill(OS.get_process_id())
		return
	var kind := StringName(_moves[_i])
	if "@" in _moves[_i]:
		# slash@0.3: the blow as it is that long into it (0.24 drawn back,
		# 0.12 the strike, 0.4 home), frozen there.
		var vm := (mission.get("player") as Player).viewmodel
		kind = StringName(_moves[_i].get_slice("@", 0))
		if kind == &"kick":
			vm.kick(0.17, 0.44)
		else:
			vm.attack(kind, 0.24, 0.12, 0.4)
		(mission.get("player") as Player).set_process(false)
		(mission.get("player") as Player).set_physics_process(false)
		var left := float(_moves[_i].get_slice("@", 1))
		while left > 0.0:
			vm.update(minf(left, 1.0 / 120.0), 0.0, Vector2.ZERO, false)
			left -= 1.0 / 120.0
	elif Game.args.get("fp_hold", "hit") == "wind":
		(mission.get("player") as Player).viewmodel.attack(kind, 0.2, 1e4, 1e4)
	else:
		(mission.get("player") as Player).viewmodel.attack(kind, 0.2, 0.1, 1e4)
	_i += 1
	_wait = 5 if "@" in _moves[_i - 1] else 30


func _save(kind: String) -> void:
	set_process(false)
	await RenderingServer.frame_post_draw
	var path := "%s_%s.png" % [str(Game.args.get("gallery_out", "user://gallery")), kind]
	get_viewport().get_texture().get_image().save_png(path)
	print("gallery: %s" % path)
	set_process(true)
