class_name Chariot
extends Node3D
## A two-horse chariot of the Late Bronze Age: a light railed box with a woven
## floor, two wheels of four spokes set at its back, a pole up to the yoke, and
## two horses under it. Seen from far off before the wall of Troy (Iliad
## 22.395-404). It heads toward local -Z.

const WHEEL := 0.48
const TRACK := 0.78

var _wheels: Array[Node3D] = []
## The coats of the near and the off horse ([constant HorseHide.COATS]); set
## before it enters the scene.
var coats: Array[String] = ["white", "white"]
var _team: Array[TeamHorse] = []
var _car: Node3D
var _t: float = 0.0


func _init() -> void:
	name = "Chariot"


## Builds the car and its team on the ground beneath its origin (the axle).
func build() -> void:
	_car = Node3D.new()
	add_child(_car)
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	var ash := Color(0.72, 0.56, 0.38)
	var red := Color(0.55, 0.14, 0.09)
	gb.box(&"wood", Transform3D(Basis.IDENTITY, Vector3(0, 0.56, -0.28)), Vector3(1.1, 0.06, 0.86), ash, false, 0)
	# The rail: a bent rod round the front and sides, on uprights, hung with hide.
	for sx: float in [-1.0, 1.0]:
		gb.box(&"wood", Transform3D(Basis.IDENTITY, Vector3(sx * 0.54, 1.26, -0.32)), Vector3(0.045, 0.045, 0.78), ash, false, 0)
		gb.box(&"hide", Transform3D(Basis.IDENTITY, Vector3(sx * 0.53, 0.9, -0.42)), Vector3(0.02, 0.66, 0.56), red, false, 0)
		gb.cylinder(&"wood", Vector3(sx * 0.54, 0.58, 0.05), 0.022, 0.022, 0.7, 6, ash)
	gb.box(&"wood", Transform3D(Basis.IDENTITY, Vector3(0, 1.26, -0.7)), Vector3(1.12, 0.045, 0.045), ash, false, 0)
	gb.box(&"hide", Transform3D(Basis.IDENTITY, Vector3(0, 0.9, -0.7)), Vector3(1.08, 0.66, 0.02), red, false, 0)
	gb.box(&"wood_dark", Transform3D(Basis.IDENTITY, Vector3(0, WHEEL, 0)), Vector3(TRACK * 2.0 + 0.2, 0.07, 0.07), Color.WHITE, false, 0)
	# The pole, rising from under the floor to the yoke across the horses' withers.
	var foot := Vector3(0, 0.52, -0.6)
	var yoke := Vector3(0, 1.34, -2.95)
	var along := (yoke - foot)
	gb.box(&"wood", Transform3D(Basis.looking_at(along.normalized()), (foot + yoke) * 0.5), Vector3(0.07, 0.07, along.length()), ash, false, 0)
	gb.box(&"wood", Transform3D(Basis.IDENTITY, yoke), Vector3(1.5, 0.07, 0.07), ash, false, 0)
	var mi := MeshInstance3D.new()
	mi.mesh = gb.build_mesh(Mats.all_local())
	_car.add_child(mi)
	for sx: float in [-1.0, 1.0]:
		var wheel := Node3D.new()
		wheel.position = Vector3(sx * TRACK, WHEEL, 0)
		add_child(wheel)
		var wb := GeoBuilder.new()
		wb.chunk_size = 0.0
		var steps := 24
		for i in steps:
			var a := TAU * (i + 0.5) / steps
			var seg := Transform3D(Basis(Vector3.RIGHT, a), Vector3(0, cos(a), sin(a)) * (WHEEL - 0.035))
			wb.box(&"wood", seg, Vector3(0.055, 0.07, TAU * WHEEL / steps * 1.04), ash, false, 0)
			wb.box(&"bronze_dull", seg.translated_local(Vector3(0, 0.04, 0)), Vector3(0.06, 0.012, TAU * WHEEL / steps * 1.06), Color.WHITE, false, 0)
		for i in 2:
			wb.box(&"wood", Transform3D(Basis(Vector3.RIGHT, PI * 0.5 * i), Vector3.ZERO), Vector3(0.04, WHEEL * 1.9, 0.045), ash, false, 0)
		wb.box(&"wood_dark", Transform3D.IDENTITY, Vector3(0.16, 0.13, 0.13), Color.WHITE, false, 0)
		var wm := MeshInstance3D.new()
		wm.mesh = wb.build_mesh(Mats.all_local())
		wheel.add_child(wm)
		_wheels.append(wheel)
		var horse := TeamHorse.new()
		horse.coat = coats[0 if sx < 0.0 else 1]
		add_child(horse)
		horse.build()
		horse.position = Vector3(sx * TeamHorse.ABREAST * 0.42, 0.0, -2.5)
		_team.append(horse)


## Drives on at [param speed] m/s for [param delta] seconds: wheels, horses
## and the jolting of the car. The node itself is moved by whoever drives.
func roll_on(speed: float, delta: float) -> void:
	_t += delta * speed
	for w in _wheels:
		w.rotation.x -= speed * delta / WHEEL
	for h in _team:
		h.go(speed, delta)
	_car.position.y = 0.015 * sin(_t * 2.7) + 0.01 * sin(_t * 6.1)
	_car.rotation.x = 0.012 * sin(_t * 1.9)
	_car.rotation.z = 0.014 * sin(_t * 2.3)
