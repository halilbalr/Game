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
	if str(Game.args.get("what", "")) == "raft":
		_afloat()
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


## The raft on the sea: --swell=1, a great wave with --wave=<metres,seconds
## until it comes>, --lose=mast or --lose=all to see her broken.
func _afloat() -> void:
	var world := SeaWorld.new()
	add_child(world)
	world.setup(Game.args.get("preset", "day"))
	world.sea.swell = float(Game.args.get("swell", "1"))
	var raft := Raft.new()
	raft.sea = world.sea
	raft.ground = func(_x: float, _z: float) -> float: return -30.0
	add_child(raft)
	if Game.args.has("wave"):
		var w := str(Game.args["wave"]).split(",")
		world.sea.raise_surge(Vector2(0, 1), Vector3.ZERO, float(w[0]), float(w[1]))
	if Game.args.has("swim"):
		# --swim=<stance>,<drive>,<stroke>: a man beside her in the water.
		var how := str(Game.args["swim"]).split(",")
		var man := Humanoid.new()
		add_child(man)
		man.setup("odysseus_spent", Data.characters["outfits"]["odysseus_spent"], 0, "")
		man.stance = StringName(how[0])
		man.drive = float(how[1])
		man.position = Vector3(3.6, 0.0, 1.0)
		get_tree().process_frame.connect(func() -> void:
			man.position.y = world.sea.height(3.6, 1.0)
			man.stroke = float(how[2]) if float(how[2]) >= 0.0 else world.sea.time * 0.6)
	if Game.args.has("lose"):
		await get_tree().create_timer(0.3).timeout
		if Game.args["lose"] == "mast":
			raft.lose_mast(1.0)
		else:
			raft.break_up()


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
		"camp":
			# A hut, and a piece of the wall about the camp with its towers and
			# the breach in it.
			for i in 2:
				var hut := MeshInstance3D.new()
				hut.mesh = Camp.hut()
				hut.position = Vector3(-6.0 + i * 11.0, 0.0, 14.0)
				hut.rotation.y = 0.5 - i * 0.9
				add_child(hut)
			Camp.rampart(self, 0.0, -40.0, 40.0, Vector2(-6.0, 6.0), func(_x: float, _z: float) -> float: return 0.0)
		"decks":
			# Three ships side by side with their decks and what is laid
			# between them; --heat=<0 to 1> sets the middle one on fire.
			for i in 3:
				var ship := FightingShip.new(i == 1)
				ship.position = Vector3((i - 1) * 5.6, 0.0, 0.0)
				add_child(ship)
				if i == 1:
					ship.kindle(float(Game.args.get("heat", "0")))
					if Game.args.has("blaze"):
						ship.blaze(1.0)
			for at: Array in [[-2.8, 0.6], [2.8, 0.6], [-2.8, 4.6], [2.8, 4.6]]:
				var plank := MeshInstance3D.new()
				plank.mesh = Shipwright.gangplank(2.6, 1.4, false)
				plank.transform = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(at[0], FightingShip.DECK_Y + 0.04, at[1]))
				add_child(plank)
			for side: float in [-1.0, 1.0]:
				var way := MeshInstance3D.new()
				way.mesh = Shipwright.gangplank(5.4, 2.2, true, 0.447)
				way.transform = Transform3D(Basis(Vector3.UP, side * PI * 0.5) * Basis(Vector3.RIGHT, 0.447), Vector3(side * (5.6 + 4.15), FightingShip.DECK_Y * 0.5 + 0.03, 3.0))
				add_child(way)
		"arms":
			# How men hold what they fight with: a bow at the side, half drawn,
			# full, and its string broken; a brand; the long pike at ease, on
			# guard and thrust home.
			var row := [["teucer", "bow", 0.0], ["trojan_archer", "bow", 0.5], ["teucer", "bow", 1.0], ["teucer", "bow", -1.0],
				["trojan", "torch", 0.0], ["ajax_ships", "pike", 0.0], ["ajax_ships", "pike", 0.5], ["ajax_ships", "pike", 1.0]]
			for i in row.size():
				var man := Humanoid.new()
				add_child(man)
				man.setup(row[i][0], Data.characters["outfits"][row[i][0]], i, "")
				man.set_weapon(row[i][1])
				man.position = Vector3((i - 3.5) * 1.6, 0.0, 0.0)
				man.stance = &"guard"
				var k: float = row[i][2]
				if man.bow != null:
					if k > 0.0:
						man.bow.aim_at(man.position + Vector3(0.0, 1.35, -20.0))
						man.bow.drawn = k
					elif k < 0.0:
						man.bow.aim_at(man.position + Vector3(0.0, 1.35, -20.0))
						man.bow.snap()
				elif row[i][1] == "pike":
					man.slung = true
					if k > 0.6:
						man.attack(&"pike_thrust", 0.6, 1e6, 1.0)
						man.set("_attack_t", 0.6 + 6e5)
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
