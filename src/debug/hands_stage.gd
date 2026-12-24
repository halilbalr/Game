extends Node3D
## Harness (`--scene=hands`): the hero on a bare floor under an open sky with
## one man before him, for quick pictures of his arms and legs at work
## (--fp_gallery, see move_gallery.gd) without building a city. --weapon=<id>
## chooses what he holds, --hero=<role> who he is, --alone leaves the man out.
## --play=<action>:<frames>,... presses each action through the real input and
## takes a picture that many frames later (<gallery_out>_<n>.png); "run" holds
## Forward and Sprint, "block" stays held, "-" waits. --side looks on from beside him.
## --act=<work>, with --look=<pitch>, shows his hands at a piece of work (see
## [method Viewmodel.act]) in eight pictures, a sixth of a second apart.

var player: Player
var battle: Battlefield


func _ready() -> void:
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.7, 0.0)
	sun.shadow_enabled = true
	add_child(sun)
	var floor_body := StaticBody3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(80, 1, 80)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position.y = -0.5
	floor_body.add_child(cs)
	var mi := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(80, 80)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.42, 0.34, 0.24)
	plane.material = mat
	mi.mesh = plane
	floor_body.add_child(mi)
	add_child(floor_body)
	battle = Battlefield.new()
	add_child(battle)
	player = Player.new()
	player.battle = battle
	var hero := str(Game.args.get("hero", "odysseus"))
	player.configure(hero, Data.characters["roles"][hero])
	add_child(player)
	battle.player = player
	player.bot_control = true
	player.spears = 2
	player.global_position = Vector3(0, 0.1, 0)
	if Game.args.has("weapon"):
		player.equip(str(Game.args["weapon"]))
	if not Game.args.has("alone"):
		battle.spawn("trojan_swordsman", Vector3(0, 0.1, -float(Game.args.get("gap", "1.9"))), PI, {"aware": true, "hold": not Game.args.has("play"), "engage_range": 0.0}).set("_stun", 1e6)
	if Game.args.has("act"):
		_work()
		return
	if Game.args.has("play"):
		_play()
		return
	var gallery: Node = (load("res://src/debug/move_gallery.gd") as GDScript).new()
	gallery.set("mission", self)
	add_child(gallery)


func _work() -> void:
	player.combat_enabled = true
	player.set_action(StringName(str(Game.args["act"])))
	var ahead := player.eye_position() + Vector3(0.0, tan(float(Game.args.get("look", "-0.6"))), -1.0)
	for i in 12:
		await get_tree().physics_frame
	for n in 8:
		player.look_toward(ahead)
		for i in 10:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s_%d.png" % [Game.args["gallery_out"], n])
	print("work: 8 pictures")
	get_tree().quit()


func _play() -> void:
	if Game.args.has("side"):
		var cam := Camera3D.new()
		add_child(cam)
		cam.global_position = Vector3(3.4, 1.3, -1.6)
		cam.look_at(Vector3(0, 0.8, -1.9))
		cam.current = true
	player.combat_enabled = true
	for i in 20:
		await get_tree().physics_frame
	var n := 0
	for step: String in str(Game.args["play"]).split(","):
		var what := step.get_slice(":", 0)
		if what == "run":
			Input.action_press(&"move_forward")
			Input.action_press(&"sprint")
		elif what != "-":
			Input.action_press(StringName(what))
		for i in int(step.get_slice(":", 1)):
			await get_tree().physics_frame
			if i == 1 and not what in ["run", "block", "-"]:
				Input.action_release(StringName(what))
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s_%d.png" % [Game.args["gallery_out"], n])
		n += 1
	print("play: %d pictures, foe %s" % [n, "down" if battle.soldiers[0].is_down() else "up"])
	get_tree().quit()
