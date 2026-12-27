extends Node3D
## Debug stage: one thing of the world by itself, for looking at it from all
## sides (-- --scene=place --what=<name>; see [method _raise]). Pictures as for
## every scene: --cams=<x,y,z,yaw,pitch>/… with --frames and --shot;
## --preset=<hour> and --quality as in the game. For example:
##   -- --scene=place --what=cave --preset=dusk --shot=/tmp/a.png --frames=30 --cams=0,1.7,9,0,0


func _ready() -> void:
	if Game.args.has("isle"):
		_isle(Game.args["isle"])
		return
	var atmo := Atmosphere.new()
	add_child(atmo)
	atmo.apply(Game.args.get("preset", "day"), Game.settings["quality"], Game.lite, Game.lite_tier() if Game.lite else {})
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(200, 200)
	ground.mesh = plane
	var turf := StandardMaterial3D.new()
	turf.albedo_color = Color(0.32, 0.32, 0.22)
	turf.roughness = 0.95
	ground.material_override = turf
	ground.position.y = -0.01
	add_child(ground)
	for what: String in str(Game.args.get("what", "hearth")).split(","):
		_raise(what)


## The islands of a voyage ([param voyage], a mission's id) with no one on
## them: --isle=cyclops.
func _isle(voyage: String) -> void:
	var m: SeaMission = (load("res://src/missions/mission_%s.gd" % voyage) as GDScript).new()
	m.sea_world = SeaWorld.new()
	add_child(m.sea_world)
	m.sea_world.setup(Game.args.get("preset", m.preset))
	m.build_islands()
	if m.get("cave") is Cave:
		(m.get("cave") as Cave).set_door(Game.args.has("shut"), 0.0)


func _raise(what: String) -> void:
	match what:
		"trees":
			# One of each kind in a row, ten metres apart; two bushes of each before them.
			var kinds: Array = str(Game.args.get("kinds", ",".join(Arbor.KINDS.keys()))).split(",")
			for i in kinds.size():
				var tree := MeshInstance3D.new()
				tree.mesh = Arbor.tree(kinds[i], int(Game.args.get("seed", "3")) + i)
				tree.position = Vector3((i - (kinds.size() - 1) * 0.5) * 10.0, 0.0, 0.0)
				add_child(tree)
			var bushes := Arbor.BUSHES.keys()
			for i in bushes.size() * 2:
				var bush := MeshInstance3D.new()
				bush.mesh = Arbor.bush(bushes[i % bushes.size()], i)
				bush.position = Vector3((i - bushes.size() + 0.5) * 2.4, 0.0, 7.0)
				bush.scale = Vector3.ONE * (1.2 if i < bushes.size() else 2.2)
				add_child(bush)
		"ships":
			# One at sea with her sail set and one drawn up beside her.
			var ship := Ship.new()
			ship.moored = true
			ship.position = Vector3(-4.0, 1.0, 0.0)
			add_child(ship)
			var up := MeshInstance3D.new()
			up.mesh = Props.ship_mesh(false)
			up.position = Vector3(4.0, 0.0, 0.0)
			add_child(up)
		"blood":
			# A pool run out, and a wound that sprays again and again.
			Blood.pool(self, Vector3.ZERO, 1.3)
			Blood.pool(self, Vector3(1.8, 0.0, 0.6), 1.0)
			for i in 200:
				Blood.spray(self, Vector3(-0.4, 1.2, 0.0), Vector3(1.0, 0.6, 0.2))
				await get_tree().create_timer(0.25).timeout
		"jars":
			# One of each, upright; before them the first fallen, and a group.
			var kinds := Pottery.JARS.keys()
			for i in kinds.size():
				Pottery.stand(self, [Transform3D(Basis(Vector3.UP, 0.4), Vector3((i - 1.5) * 0.75, 0.0, 0.0))] as Array[Transform3D], [kinds[i]] as Array[String], "Jar%d" % i)
			Pottery.stand(self, [Pottery.fallen("amphora", Vector3(-1.0, 0.0, 0.9), 0.7)] as Array[Transform3D], ["amphora"] as Array[String], "Fallen")
			Pottery.group(self, [Transform3D(Basis.IDENTITY, Vector3(0.3, 0.0, 0.9))] as Array[Transform3D], "Group")
		"hearth":
			var h := Hearth.new(float(Game.args.get("size", "0.7")))
			add_child(h)
			h.burn(0.32, true, true)
		"cave":
			var cave := Cave.new()
			add_child(cave)
			var rock := ShaderMaterial.new()
			rock.shader = load("res://assets/shaders/island.gdshader")
			if Mats.photo_wanted():
				Mats.apply_photo(rock, Mats.ISLAND_PHOTO)
			cave.build(rock)
			cave.set_door(Game.args.has("shut"), 0.0)
			var fire := cave.fireplace.burn(0.62, true, true)
			fire.light.omni_range = 22.0
			fire.light.omni_attenuation = 0.8
			fire.give(0.75)
