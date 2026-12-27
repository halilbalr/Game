extends Node3D
## Deeds seen from outside (see [Handwork]): a man on a bare floor does them,
## one after the other, and each is saved in eight pictures.
##   -- --scene=deeds --who=hector --act=doff,set_down --gallery_out=/abs/prefix
## The mark is --at=<up>,<ahead> of him. --prop=helmet|child puts the thing in
## his hands (his own helmet, a small child); --man=<outfit>,<stance>,<part>
## stands another before him to do it to (see [method Humanoid.handhold]).
## --cam=<x>,<y>,<z> is where it is seen from, looking at --to=<x>,<y>,<z>.

var man: Humanoid
var thing: Node3D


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
	sun.rotation = Vector3(-0.8, 0.9 + PI, 0.0)
	sun.shadow_enabled = true
	add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(80, 80)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.42, 0.34, 0.24)
	plane.material = mat
	ground.mesh = plane
	add_child(ground)
	var who := str(Game.args.get("who", "hector"))
	man = _figure(who)
	man.set_weapon("fist")
	man.carry_shield(false)
	await get_tree().process_frame
	_run.call_deferred()


func _figure(who: String) -> Humanoid:
	var h := Humanoid.new()
	add_child(h)
	h.setup(who, Data.characters["outfits"][who], 0, "")
	return h


func _run() -> void:
	var v := str(Game.args.get("at", "1.1,0.8")).split_floats(",")
	var mark: Node3D = Marker3D.new()
	add_child(mark)
	mark.global_position = Vector3(0.0, v[0], -v[1])
	var him: Humanoid = null
	if Game.args.has("man"):
		var who := str(Game.args["man"]).split(",")
		him = _figure(who[0])
		him.position = Vector3(0.0, 0.0, -v[1])
		him.rotation.y = PI
		him.stance = StringName(who[1])
		him.settle()
		mark = him.handhold(StringName(who[2]))
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = float(Game.args.get("fov", 34.0))
	var from := str(Game.args.get("cam", "2.6,1.4,-2.4")).split_floats(",")
	var to := str(Game.args.get("to", "0,1.05,-0.3")).split_floats(",")
	cam.look_at_from_position(Vector3(from[0], from[1], from[2]), Vector3(to[0], to[1], to[2]))
	cam.make_current()
	if Game.args.get("prop", "") == "child":
		var child := _figure("astyanax")
		child.mood = &"glad"
		child.drive = float(Game.args.get("drive", 1.0))
		child.settle()
		thing = child
		if him != null:
			him.hold_small(child)
			mark = him.handhold(&"breast")
	for i in 30:
		await get_tree().process_frame
	for act: String in str(Game.args.get("act", "doff")).split(","):
		var kind := StringName(act)
		if Handwork.prop(kind) == &"helmet" and thing == null:
			thing = man.take_helmet(self)
		var seconds := man.perform(kind, mark, thing)
		var t := 0.0
		if kind == &"take_child":
			get_tree().create_timer(Handwork.contact(kind)).timeout.connect(him.hold_small.bind(null))
		elif kind == &"give_child":
			get_tree().create_timer(Handwork.contact(kind)).timeout.connect(him.hold_small.bind(thing))
		for n in 8:
			while t < seconds * (n + 0.5) / 8.0:
				await get_tree().process_frame
				t += get_process_delta_time()
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s_%s_%d.png" % [Game.args["gallery_out"], kind, n])
		while man.deed == kind:
			await get_tree().process_frame
	get_tree().quit()
