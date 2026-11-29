extends Node
## Harness: the hero's arm strikes each blow of `--fp_gallery=a,b,c` in turn
## and holds it (at the wind-up with `--fp_hold=wind`, else where it lands),
## and a picture of each is saved to `--gallery_out` (a path prefix:
## <prefix>_<blow>.png). Then it quits. Added by Mission when asked for.

var mission: Mission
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
		_save(_moves[_i - 1])
	if _i >= _moves.size():
		set_process(false)
		await get_tree().process_frame
		OS.kill(OS.get_process_id())
		return
	var kind := StringName(_moves[_i])
	if Game.args.get("fp_hold", "hit") == "wind":
		mission.player.viewmodel.attack(kind, 0.2, 1e4, 1e4)
	else:
		mission.player.viewmodel.attack(kind, 0.2, 0.1, 1e4)
	_i += 1
	_wait = 30


func _save(kind: String) -> void:
	set_process(false)
	await RenderingServer.frame_post_draw
	var path := "%s_%s.png" % [str(Game.args.get("gallery_out", "user://gallery")), kind]
	get_viewport().get_texture().get_image().save_png(path)
	print("gallery: %s" % path)
	set_process(true)
