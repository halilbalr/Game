extends Node
## Harness: measures how long frames take over a stretch of play, and where
## the time goes among the figures. Launched with `-- --bench=<seconds>`
## beside a mission (`--mission=gate --autoplay --stop=battle --god`). It
## waits for `--stop` to be reached, then `--bench_wait` seconds more (8 by
## default), samples for the given seconds, prints a summary and quits.
##
##   godot --headless --fixed-fps 60 -- --mission=gate --autoplay --stop=battle --god --bench=20
##
## Headless, with a fixed step, the times are the processor's work per frame
## (scripts, physics, animation): the part a phone's slower cores feel most.

var _seconds: float = 20.0
var _wait: float = 8.0
var _t: float = -1.0
var _process_ms: PackedFloat32Array = []
var _physics_ms: PackedFloat32Array = []
var _frame_ms: PackedFloat32Array = []
var _last_us: int = 0
var _faces: int = 0
var _figures: int = 0
var _awake: int = 0
var _samples: int = 0
var _draws: int = 0
## Bodies falling in the physics engine (see Ragdoll), summed and at most.
var _rags: int = 0
var _rags_max: int = 0
var _tris: int = 0


func _ready() -> void:
	_seconds = float(Game.args.get("bench", "20"))
	_wait = float(Game.args.get("bench_wait", "8"))
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	if _t < 0.0:
		# After --stop is reached (when given), then --bench_wait seconds more.
		if Game.args.has("stop") and not Game.args.has("stopped"):
			return
		_wait -= delta
		if _wait > 0.0:
			return
		_t = 0.0
		_last_us = Time.get_ticks_usec()
		Humanoid.profiling = true
		for k: String in Humanoid.prof:
			Humanoid.prof[k] = 0
		return
	var now := Time.get_ticks_usec()
	_frame_ms.append((now - _last_us) / 1000.0)
	_last_us = now
	_process_ms.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	_physics_ms.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
	_draws += int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	_tris += int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	if _process_ms.size() % 30 == 0:
		_count()
	_t += delta
	if _t >= _seconds:
		_report()
		get_tree().process_frame.connect(func() -> void: OS.kill(OS.get_process_id()))
		set_process(false)


func _count() -> void:
	_samples += 1
	_rags += Ragdoll.active
	_rags_max = maxi(_rags_max, Ragdoll.active)
	for h in Humanoid.everyone:
		if not is_instance_valid(h):
			continue
		_figures += 1
		if h.is_processing():
			_awake += 1
		if not (h.get("_jaw_mats") as Array).is_empty():
			_faces += 1


static func _stats(v: PackedFloat32Array) -> String:
	if v.is_empty():
		return "-"
	var s := v.duplicate()
	s.sort()
	var total := 0.0
	for x in s:
		total += x
	return "avg %.2f  p50 %.2f  p95 %.2f  max %.2f" % [total / s.size(), s[s.size() / 2], s[int(s.size() * 0.95)], s[s.size() - 1]]


func _report() -> void:
	var n := maxi(_process_ms.size(), 1)
	var m := maxi(_samples, 1)
	print("BENCH frames %d over %.1f s" % [_process_ms.size(), _t])
	print("BENCH frame ms    %s" % _stats(_frame_ms))
	print("BENCH process ms  %s" % _stats(_process_ms))
	print("BENCH physics ms  %s" % _stats(_physics_ms))
	print("BENCH figures %.1f (animating %.1f, faces with own materials %.1f), draw calls %.0f, triangles %.0f" % [
		float(_figures) / m, float(_awake) / m, float(_faces) / m, float(_draws) / n, float(_tris) / n])
	print("BENCH ragdolls falling %.2f on average, %d at most" % [float(_rags) / m, _rags_max])
	for k: String in Humanoid.prof:
		print("BENCH %-10s %.3f ms a frame" % [k, Humanoid.prof[k] / 1000.0 / n])
