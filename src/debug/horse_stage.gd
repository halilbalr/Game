extends Node3D
## Debug stage: the white team of Rhesus side by side on a turf, for
## screenshots of them standing, walking and trotting (-- --scene=horses;
## --pace=<metres a second> has them go on the spot; --coats=bay,dapple,…: see
## HorseHide.COATS). They face -Z. For
## example, from the side, at a trot:
##   -- --scene=horses --pace=4 --shot=/tmp/horses.png --frames=60 --cams=4.5,1.4,0,1.5708,-0.05

var _team: Array[TeamHorse] = []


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
	for i in str(Game.args.get("coats", "white,white")).get_slice_count(","):
		var h := TeamHorse.new()
		h.coat = str(Game.args.get("coats", "white,white")).get_slice(",", i)
		add_child(h)
		h.build()
		h.position.x = -TeamHorse.ABREAST * i
		_team.append(h)


func _process(delta: float) -> void:
	for h in _team:
		h.go(float(Game.args.get("pace", "0")), delta)
