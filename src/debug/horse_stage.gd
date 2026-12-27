extends Node3D
## Debug stage: the white team of Rhesus side by side on a turf, for
## screenshots of them standing, walking and trotting (-- --scene=horses;
## --pace=<metres a second> has them go on the spot; --coats=bay,dapple,…: see
## HorseHide.COATS; --chariot: a chariot with its team, and a king's drawn up
## without one). They face -Z. For
## example, from the side, at a trot:
##   -- --scene=horses --pace=4 --shot=/tmp/horses.png --frames=60 --cams=4.5,1.4,0,1.5708,-0.05

var _team: Array[TeamHorse] = []
var _car: Chariot


func _ready() -> void:
	var atmo := Atmosphere.new()
	add_child(atmo)
	atmo.apply(Game.args.get("preset", "day"), Game.settings["quality"])
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(80, 80)
	ground.mesh = plane
	var turf := StandardMaterial3D.new()
	turf.albedo_color = Color(0.36, 0.42, 0.24)
	turf.roughness = 0.95
	ground.material_override = turf
	add_child(ground)
	if Game.args.has("chariot"):
		_car = Chariot.new()
		_car.coats = ["chestnut", "dapple"]
		add_child(_car)
		_car.build()
		var man := Humanoid.new()
		var up := Node3D.new()
		add_child(up)
		up.add_child(man)
		man.setup("achilles", Data.characters["outfits"]["achilles"], 0)
		_car.carry(man)
		var kings := Chariot.new()
		kings.teamed = false
		kings.gilt = true
		kings.dye = Color(0.34, 0.07, 0.22)
		add_child(kings)
		kings.position.x = 3.4
		kings.build()
		return
	for i in str(Game.args.get("coats", "white,white")).get_slice_count(","):
		var h := TeamHorse.new()
		h.coat = str(Game.args.get("coats", "white,white")).get_slice(",", i)
		add_child(h)
		h.build()
		h.position.x = -TeamHorse.ABREAST * i
		_team.append(h)


func _process(delta: float) -> void:
	if _car != null:
		var pace := float(Game.args.get("pace", "0"))
		_car.driver.drive = minf(pace / 6.0, 1.0)
		_car.roll_on(pace, delta)
	for h in _team:
		h.go(float(Game.args.get("pace", "0")), delta)
