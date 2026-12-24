extends Node3D
## Debug stage: a ewe, a ram, a lamb, a black ewe, one at rest and one at the
## grass, for screenshots (-- --scene=flock; --pace=<metres a second> has them
## go, --fear=0..1, --cry, --preset=<name>). They face -Z. For example, from
## the side:
##   -- --scene=flock --shot=/tmp/flock.png --frames=60 --cams=4.5,1.2,0,1.5708,-0.1

var _all: Array[Sheep] = []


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
	var kinds := [Sheep.Kind.EWE, Sheep.Kind.RAM, Sheep.Kind.LAMB, Sheep.Kind.EWE, Sheep.Kind.EWE, Sheep.Kind.EWE]
	for i in kinds.size():
		var s := Sheep.place(self, Vector3(-0.25 * (i % 2), 0.0, (i - 2.5) * 1.75), 0.0, kinds[i], i == 3)
		s.fear = float(Game.args.get("fear", "0"))
		if i == 4:
			s.mood = Sheep.Mood.REST
		if i == 5:
			s.grazes = true
			s._graze = 1.0
			s._chew = 1.0
			s._next = 99.0
		_all.append(s)


func _process(delta: float) -> void:
	for s in _all:
		if s.mood == Sheep.Mood.STAND:
			s.position.z -= float(Game.args.get("pace", "0")) * delta
		if Game.args.has("cry"):
			s._cry = 0.6
