extends Node
## Debug: what each kind of script costs a frame. Launched with
## `-- --costs` (and usually `--stop=<mark> --autoplay`); after the stop and
## `--bench_wait` seconds (8 by default) it times 120 frames with everything
## running, then, for each script that has nodes processing, 120 frames
## with those nodes' processing paused, and prints the difference: the
## milliseconds a frame that script's _process and _physics_process take.
## The game is not meant to be played while it measures. Quits when done.
##
##   godot --headless --fixed-fps 60 -- --mission=sirens --autoplay --stop=song --god --costs

const FRAMES := 120

var _wait: float = 8.0


func _ready() -> void:
	_wait = float(Game.args.get("bench_wait", "8"))
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


## Prints, for each node at the top of the mission and for each script
## class below it, how many visible mesh surfaces it draws (each is at least
## one draw call, more where it casts shadows) and their triangles.
func _count_draws() -> void:
	var by := {}
	var stack: Array[Node] = [get_tree().root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		var gi := n as GeometryInstance3D
		if gi == null or not gi.is_visible_in_tree():
			continue
		var surfaces := 0
		var tris := 0
		var casts := gi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if gi is MeshInstance3D and (gi as MeshInstance3D).mesh == null:
			continue
		if gi is MeshInstance3D:
			var m := (gi as MeshInstance3D).mesh
			surfaces = m.get_surface_count()
			for s in surfaces:
				var a := m.surface_get_arrays(s)
				var idx: Variant = a[Mesh.ARRAY_INDEX]
				tris += (idx as PackedInt32Array).size() / 3 if idx != null else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
		elif gi is MultiMeshInstance3D and (gi as MultiMeshInstance3D).multimesh != null:
			surfaces = 1
		else:
			surfaces = 1
		# Who owns it: the nearest ancestor with a script.
		var owner_node: Node = n
		while owner_node != null and owner_node.get_script() == null:
			owner_node = owner_node.get_parent()
		var key: String = (owner_node.get_script() as Script).resource_path.get_file() if owner_node != null else "?"
		if not by.has(key):
			by[key] = [0, 0, 0]
		by[key][0] += surfaces
		by[key][1] += tris
		by[key][2] += surfaces if casts else 0
		# And by the node's own name, numbers left out (chunk_3_-2 → chunk__-).
		var name_key := "  · " + key + " / " + String(n.name).rstrip("0123456789_-").replace("@", "")
		if not by.has(name_key):
			by[name_key] = [0, 0, 0]
		by[name_key][0] += surfaces
		by[name_key][1] += tris
		by[name_key][2] += surfaces if casts else 0
	var rows := []
	for k: String in by:
		rows.append([k, by[k]])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[1][0] > b[1][0])
	for r: Array in rows:
		print("DRAWS %4d surfaces (%4d casting shadows) %7d triangles  %s" % [r[1][0], r[1][2], r[1][1], r[0]])
	# What one figure is made of: the nearest to the eye but the player.
	var cam := get_viewport().get_camera_3d()
	var best: Node3D = null
	for h: Node3D in get_tree().root.find_children("*", "Humanoid", true, false):
		if cam != null and h.is_visible_in_tree() and h.get_viewport().get_camera_3d() == cam \
				and (best == null or h.global_position.distance_to(cam.global_position) < best.global_position.distance_to(cam.global_position)):
			best = h
	if best != null:
		for mi: MeshInstance3D in best.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh == null or not mi.is_visible_in_tree():
				continue
			print("FIGURE %-14s on %-12s %d surfaces %6d vertices%s" % [mi.name, mi.get_parent().name, mi.mesh.get_surface_count(),
				(mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(),
				"  casts" if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF else ""])


func _frames(n: int) -> Vector2:
	var p := 0.0
	var f := 0.0
	for i in n:
		await get_tree().process_frame
		p += Performance.get_monitor(Performance.TIME_PROCESS)
		f += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
	return Vector2(p, f) * 1000.0 / n


func _run() -> void:
	while Game.args.has("stop") and not Game.args.has("stopped"):
		await get_tree().process_frame
	await get_tree().create_timer(_wait).timeout
	# Every node with a script, by script.
	var by_script := {}
	var stack: Array[Node] = [get_tree().root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if n == self or n.get_script() == null:
			continue
		var path: String = (n.get_script() as Script).resource_path
		if not by_script.has(path):
			by_script[path] = []
		(by_script[path] as Array).append(n)
	_count_draws()
	var base: Vector2 = await _frames(FRAMES)
	print("COSTS all running: process %.2f ms, physics %.2f ms a frame" % [base.x, base.y])
	var rows := []
	for path: String in by_script:
		var nodes: Array = by_script[path]
		var was := []
		var any := false
		for n: Node in nodes:
			was.append([n.is_processing(), n.is_physics_processing()])
			any = any or n.is_processing() or n.is_physics_processing()
		if not any:
			continue
		for n: Node in nodes:
			if is_instance_valid(n):
				n.set_process(false)
				n.set_physics_process(false)
		var off: Vector2 = await _frames(FRAMES)
		for i in nodes.size():
			var n: Node = nodes[i]
			if is_instance_valid(n):
				n.set_process(was[i][0])
				n.set_physics_process(was[i][1])
		rows.append([base.x - off.x, base.y - off.y, path, nodes.size()])
		await _frames(20)
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] + a[1] > b[0] + b[1])
	for r: Array in rows:
		print("COSTS %6.2f process %6.2f physics  %s (%d)" % [r[0], r[1], r[2], r[3]])
	get_tree().process_frame.connect(func() -> void: OS.kill(OS.get_process_id()))
