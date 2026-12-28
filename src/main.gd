extends Node
## Entry scene. Opens the menu, or jumps straight to a mission or a debug
## stage when asked on the command line:
##   -- --mission=<id>             start a mission directly (see Game.MISSIONS)
##   -- --menu=iliad|odyssey       open the menu on that poem's page
##   -- --menu=options              open the menu with its options shown
##   -- --scene=figures             line-up of outfits
##   -- --scene=hands               the hero's arms at work on a bare floor (src/debug/hands_stage.gd)
##   -- --scene=deeds               what a man does with his hands, seen from outside (src/debug/deed_stage.gd)
##   -- --scene=takedown            a silent takedown, pictured step by step
##   -- --scene=sirens              a Siren singing on her crag (src/debug/siren_stage.gd)
##   -- --scene=horses              the white team of Rhesus (src/debug/horse_stage.gd)
##   -- --scene=flock               sheep standing, walking, lying, grazing (src/debug/flock_stage.gd)
##   -- --scene=river               a reach of the river, calm or in flood (src/debug/river_stage.gd)
##   -- --scene=faces               every mood on a face, close up (src/debug/face_stage.gd)
##   -- --scene=bodies              the MakeHuman bodies bare (with --pose, --face=<shape>)
##   -- --shot=/abs/file.png        save screenshots and quit (with --cams, --frames)
##   -- --autoplay                  let the mission script play itself (logic test)
##   -- --tour --autoplay           menu, city, menu, mission: tests the transitions
##   -- --bench=<seconds>           time the frames of a stretch of play (src/debug/bench.gd)
##   -- --costs                     what each script costs a frame (src/debug/costs.gd)


func _ready() -> void:
	Game.main = self
	var scene: String = Game.args.get("scene", "")
	if scene == "figures":
		add_child((load("res://src/debug/figure_stage.gd") as GDScript).new())
	elif scene == "arena":
		add_child((load("res://src/debug/arena.gd") as GDScript).new())
	elif scene == "hands":
		add_child((load("res://src/debug/hands_stage.gd") as GDScript).new())
	elif scene == "deeds":
		add_child((load("res://src/debug/deed_stage.gd") as GDScript).new())
	elif scene == "faces":
		add_child((load("res://src/debug/face_stage.gd") as GDScript).new())
	elif scene == "bodies":
		add_child((load("res://src/debug/body_stage.gd") as GDScript).new())
	elif scene == "takedown":
		add_child((load("res://src/debug/takedown_stage.gd") as GDScript).new())
	elif scene == "shades":
		add_child((load("res://src/debug/shade_stage.gd") as GDScript).new())
	elif scene == "sirens":
		add_child((load("res://src/debug/siren_stage.gd") as GDScript).new())
	elif scene == "horses":
		add_child((load("res://src/debug/horse_stage.gd") as GDScript).new())
	elif scene == "place":
		add_child((load("res://src/debug/place_stage.gd") as GDScript).new())
	elif scene == "flock":
		add_child((load("res://src/debug/flock_stage.gd") as GDScript).new())
	elif scene == "river":
		add_child((load("res://src/debug/river_stage.gd") as GDScript).new())
	elif Game.args.has("tour"):
		# Harness: walk every screen in turn to prove the transitions hold.
		await Game.start_menu()
		await _frames(40)
		await Game.start_mission("roam")
		await _frames(150)
		await Game.start_menu()
		await _frames(40)
		await Game.start_mission("gate")
		await _frames(100000)
	elif Game.args.has("mission"):
		# --resume=<mark> starts it from that checkpoint, as after a death.
		# (A strip of film is drawn only where a picture is taken.)
		_seen(not (Game.args.has("strip") and Game.args.has("shot")))
		await Game.start_mission(Game.args["mission"], str(Game.args.get("resume", "")))
	else:
		await Game.start_menu()
	if Game.args.has("bench"):
		add_child((load("res://src/debug/bench.gd") as GDScript).new())
	if Game.args.has("costs"):
		add_child((load("res://src/debug/costs.gd") as GDScript).new())
	if Game.args.has("shot"):
		# --broken: every picture is searched for pixels that are no colour at
		# all (what a shader makes of 0/0), which the glow blows up to a flash.
		get_viewport().use_hdr_2d = Game.args.has("broken") or get_viewport().use_hdr_2d
		await _capture()


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


## Whether frames are drawn: a run that only waits for its next picture is let
## through undrawn, or, where the engine draws all the same, without its world.
func _seen(on: bool) -> void:
	RenderingServer.render_loop_enabled = on
	get_viewport().disable_3d = not on


## How many pixels of [param img] are no colour at all, and where the first of
## them are in the world, a metre and five metres out.
func _broken(img: Image) -> String:
	img.convert(Image.FORMAT_RGBAF)
	var light := img.get_data().to_float32_array()
	var wide := img.get_width()
	var out := ""
	var many := 0
	for i in range(0, light.size(), 4):
		if is_finite(light[i] + light[i + 1] + light[i + 2]):
			continue
		many += 1
		if many <= 3:
			var at := Vector2((i / 4) % wide, (i / 4) / wide)
			var cam := get_viewport().get_camera_3d()
			out += " %s (%s, %s)" % [at, cam.project_position(at, 1.0), cam.project_position(at, 5.0)]
	return "%d broken pixels%s" % [many, out]


func _capture() -> void:
	# --frames: frames to wait before the first shot; a comma list gives the
	# wait before each shot in turn (6 for any shot past the list's end).
	var waits := str(Game.args.get("frames", "30")).split(",")
	# With --stop, wait for the mission script to reach that point first.
	var guard := 0
	while Game.args.has("stop") and not Game.args.has("stopped") and guard < 2000:
		_seen(not Game.args.has("strip"))
		await get_tree().process_frame
		guard += 1
	# --stand=x,y,z,yaw: and the player put there first.
	if Game.args.has("stand"):
		var s := str(Game.args["stand"]).split_floats(",")
		(get_tree().root.find_children("*", "Mission", true, false)[0] as Mission).place_player(Vector3(s[0], s[1], s[2]), s[3])
	var cams: PackedStringArray = PackedStringArray()
	if Game.args.has("cams"):
		cams = (Game.args["cams"] as String).split(";")
	var free_cam: Camera3D = null
	var scene_cam: Camera3D = null
	var count := maxi(maxi(cams.size(), waits.size()), 1)
	for ci in count:
		# "-" (or no entry) is the scene's own camera, as a player sees it.
		if ci < cams.size() and cams[ci] != "-":
			# "x,y,z,yaw,pitch": a free camera overriding the scene's own.
			# With a leading "@" the numbers are in the ship's own frame
			# (a voyage), so a shot can follow her wherever she has sailed.
			var on_ship := cams[ci].begins_with("@")
			var c := cams[ci].trim_prefix("@").split(",")
			if free_cam == null:
				free_cam = Camera3D.new()
				free_cam.far = 9000.0
				free_cam.fov = float(Game.args.get("fov", "70"))
				add_child(free_cam)
			free_cam.position = Vector3(float(c[0]), float(c[1]), float(c[2]))
			free_cam.rotation = Vector3(float(c[4]), float(c[3]), 0.0)
			var ship := get_tree().root.find_child("Ship", true, false) as Node3D
			if on_ship and ship != null:
				var yaw := ship.global_rotation.y
				free_cam.position = Vector3(ship.global_position.x, 0.0, ship.global_position.z) + Basis(Vector3.UP, yaw) * free_cam.position
				free_cam.rotation.y += yaw
			if not free_cam.current:
				scene_cam = get_viewport().get_camera_3d()
			free_cam.make_current()
		elif free_cam != null and free_cam.current and is_instance_valid(scene_cam):
			scene_cam.make_current()
		# --strip: the time between two pictures passes undrawn, so that a
		# scene of a minute can be seen as a strip of film in a few seconds;
		# the last two before each are drawn, for what builds up over them.
		var frames := int(waits[ci]) if ci < waits.size() else 6
		for i in frames:
			_seen(not Game.args.has("strip") or i >= frames - 2)
			await get_tree().process_frame
			var env := get_viewport().find_world_3d().environment
			if Game.args.has("broken") and env != null:
				# (What comes after the shaders would hide what they made; and
				# most of it is made at the edges, where these are smoothed.)
				get_viewport().msaa_3d = Viewport.MSAA_2X
				env.glow_enabled = false
				env.adjustment_enabled = false
				env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		if Game.args.has("broken"):
			print("shot %d: %s" % [ci, _broken(img)])
		var path: String = (Game.args["shot"] as String).replace(".png", "_%d.png" % ci)
		img.save_png(path)
		print("shot saved: %s (%d triangles, %d draw calls)" % [path,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	# Harness runs end here. A hard exit: a clean quit can hang on teardown
	# under the software renderer.
	await get_tree().process_frame
	OS.kill(OS.get_process_id())
