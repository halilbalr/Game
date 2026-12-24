extends Node3D
## Debug stage: a ewe, a ram, a lamb, a black ewe, one at rest and one at the
## grass, for screenshots (-- --scene=flock; --pace=<metres a second> has them
## go, --fear=0..1, --cry, --preset=<name>). They face -Z. For example, from
## the side:
##   -- --scene=flock --shot=/tmp/flock.png --frames=60 --cams=4.5,1.2,0,1.5708,-0.1
## With --under: the great ram with Odysseus beneath it, before the blind
## Cyclops on his knees.

var _all: Array[Sheep] = []
var _man: Humanoid
var _giant: Humanoid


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
	if Game.args.has("under"):
		_under()
		return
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


func _under() -> void:
	var ram := Sheep.place(self, Vector3.ZERO, 0.0, Sheep.Kind.RAM)
	ram.scale = Vector3.ONE * 1.3
	_man = _figure("odysseus_bare", Vector3(0.0, 0.0, 0.46), PI)
	_man.stance = &"cling"
	_giant = _figure("polyphemus", Vector3(-2.1, 0.0, 0.1), -PI * 0.5)
	_giant.scale = Vector3.ONE * 3.2
	_giant.stance = &"grope"
	_giant.blind()
	_all.append(ram)


func _figure(who: String, at: Vector3, yaw: float) -> Humanoid:
	var h := Humanoid.new()
	add_child(h)
	h.setup(who, Data.characters["outfits"][who], 0, "")
	h.position = at
	h.rotation.y = yaw
	return h


func _process(delta: float) -> void:
	if _man != null:
		_man.reach_l = _all[0].flank(1.0, 0.0, 0.64)
		_man.reach_r = _all[0].flank(-1.0, 0.0, 0.64)
		_giant.reach_l = _all[0].flank(1.0, -0.3, 0.95)
		_giant.reach_r = _all[0].flank(-1.0, 0.3, 0.75)
		return
	for s in _all:
		if s.mood == Sheep.Mood.STAND:
			s.position.z -= float(Game.args.get("pace", "0")) * delta
		if Game.args.has("cry"):
			s._cry = 0.6
