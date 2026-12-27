extends Node3D
## Harness (`--scene=hands`): the hero on a bare floor under an open sky with
## one man before him, for quick pictures of his arms and legs at work
## (--fp_gallery, see move_gallery.gd) without building a city. --weapon=<id>
## chooses what he holds, --hero=<role> who he is, --alone leaves the man out.
## --play=<action>:<frames>,... presses each action through the real input and
## takes a picture that many frames later (<gallery_out>_<n>.png); "run" holds
## Forward and Sprint, "block" stays held, "-" waits. --side looks on from beside him.
## --hand=<yaw>,<pitch>,<metres>;... looks at his weapon hand from all round.
## --act=<work>,... with --look=<pitch>, shows his hands at each piece of work
## (see [method Viewmodel.act]) in four pictures, from its start to its end; a
## deed (see [Handwork]) in eight, done to a mark --at=<up>,<ahead> of him, or
## to --man=<outfit>,<stance>,<part> lying or standing there (see [method
## Humanoid.handhold]; the stance "dead" is a body on its back).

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
	if Game.args.has("hand"):
		_round_hand()
		return
	if Game.args.has("act"):
		_work()
		return
	if Game.args.has("play"):
		_play()
		return
	player.combat_enabled = true
	var gallery: Node = (load("res://src/debug/move_gallery.gd") as GDScript).new()
	gallery.set("mission", self)
	add_child(gallery)


## Looks at the weapon hand from all round: --hand=<yaw>,<pitch>,<metres>;...
func _round_hand() -> void:
	player.combat_enabled = true
	for i in 90:
		await get_tree().physics_frame
	player.set_process(false)
	player.set_physics_process(false)
	var at := (player.viewmodel.get("_right") as Node3D).global_position
	var cam := Camera3D.new()
	cam.fov = 30.0
	cam.near = 0.01
	add_child(cam)
	cam.current = true
	var n := 0
	for from: String in str(Game.args["hand"]).split(";"):
		var v := from.split_floats(",")
		cam.global_position = at + Basis.from_euler(Vector3(v[1], v[0], 0.0)) * Vector3(0.0, 0.0, v[2])
		cam.look_at(at)
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s_%d.png" % [Game.args["gallery_out"], n])
		n += 1
	print("hand: %d pictures" % n)
	get_tree().quit()


func _work() -> void:
	var ahead := player.eye_position() + Vector3(0.0, tan(float(Game.args.get("look", "-0.6"))), -1.0)
	player.set_physics_process(false)
	player.set_process(false)
	var helm := Node3D.new()
	for side: float in [-1.0, 1.0]:
		var grip := Node3D.new()
		grip.name = "GripL" if side < 0.0 else "GripR"
		grip.position.x = 0.16 * side
		helm.add_child(grip)
	var bar := MeshInstance3D.new()
	var rod := CylinderMesh.new()
	rod.top_radius = 0.02
	rod.bottom_radius = 0.02
	rod.height = 0.8
	bar.mesh = rod
	bar.rotation.z = PI * 0.5
	helm.add_child(bar)
	add_child(helm)
	var vm := player.viewmodel
	for work: String in str(Game.args["act"]).split(","):
		player.look_toward(ahead)
		if Handwork.has(StringName(work)):
			await _deed(StringName(work))
			continue
		helm.global_transform = vm.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.28, -0.5))
		helm.visible = work == "helm"
		vm.act(StringName(work), helm)
		for n in 4:
			vm.progress = n / 3.0
			vm.drive = n / 3.0
			vm.draw = n / 3.0
			vm.nocked = true
			for i in 20:
				vm.update(1.0 / 60.0, 0.0, Vector2.ZERO, false)
			for i in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s_%s_%d.png" % [Game.args["gallery_out"], work, n])
		vm.act(&"")
	print("work done")
	get_tree().quit()


## A deed from its start to its end, the eye on what it is done to.
func _deed(kind: StringName) -> void:
	var v := str(Game.args.get("at", "1.1,0.8")).split_floats(",")
	var mark := Marker3D.new()
	add_child(mark)
	mark.global_position = Vector3(0.0, v[0], -v[1])
	if Handwork.says(kind, "turned"):
		# Lying across him, its point to his left (see Player._step_to_work).
		mark.rotation.y = PI * 0.5
	var him: Humanoid = null
	if Game.args.has("man"):
		var who := str(Game.args["man"]).split(",")
		him = Humanoid.new()
		add_child(him)
		him.setup(who[0], Data.characters["outfits"][who[0]], 0, "")
		him.position = Vector3(0.0, 0.0, -v[1])
		him.rotation.y = PI
		if who[1] == "dead":
			him.lie_dead(false)
		else:
			him.stance = StringName(who[1])
			him.settle()
		for i in 20:
			await get_tree().process_frame
		mark.queue_free()
		mark = him.handhold(StringName(who[2])) as Marker3D
		if mark == null:
			mark = Marker3D.new()
			him.handhold(StringName(who[2])).add_child(mark)
		player.viewmodel.spoils = him.look
	var near := Handwork.number(kind, "near")
	if near > 0.0 and him != null:
		player.global_position = Vector3(mark.global_position.x, 0.1, mark.global_position.z + near)
	var eye := Handwork.number(kind, "eye", 1.62)
	(player.get("_head") as Node3D).position.y = eye
	var vm := player.viewmodel
	if not Game.args.has("look"):
		player.look_toward(mark.global_position)
	vm.act(kind, mark)
	var shots := 8
	var dt := 1.0 / 60.0
	for i in 15:
		vm.progress = 0.0
		vm.update(dt, 0.0, Vector2.ZERO, false)
	var t := 0.0
	for n in shots:
		var to := Handwork.seconds(kind) * (n + 0.5) / shots
		while t < to:
			t += dt
			vm.progress = t
			vm.update(dt, 0.0, Vector2.ZERO, false)
		player.camera.position = Vector3(0.0, 0.0, -vm.body_push)
		player.camera.rotation = Vector3(vm.body_pitch, vm.body_yaw, vm.body_roll)
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s_%s_%d.png" % [Game.args["gallery_out"], kind, n])
	vm.act(&"")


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
