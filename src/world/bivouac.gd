class_name Bivouac
extends Node3D
## Men asleep in the open round a fire that has burned low, "worn out with
## weariness, and their fine gear lay by them on the ground, well ordered, in
## three rows" (Iliad 10.471-473): a fleece under each, his spear driven
## upright by its butt-spike at his head (10.152), jars of water and wood for
## the fire, and the king's chariot, wrought with gold and silver (10.438),
## drawn up beside him with his shield against the wheel.
##
## [codeblock]
## var camp := Bivouac.new(func(x: float, z: float) -> float: return ground(x, z))
## add_child(camp)
## camp.bed(at, yaw, 3)
## camp.fire(by_the_king)
## [/codeblock]

const WOOLS := [Color(0.74, 0.68, 0.56), Color(0.64, 0.54, 0.42), Color(0.52, 0.42, 0.31)]
## The Thracians' cloaks, and what they are edged with.
const CLOAKS := [[Color(0.50, 0.12, 0.08), Color(0.80, 0.66, 0.36)], [Color(0.22, 0.24, 0.40), Color(0.74, 0.68, 0.54)], [Color(0.58, 0.44, 0.20), Color(0.30, 0.10, 0.08)],
	[Color(0.30, 0.33, 0.22), Color(0.72, 0.62, 0.40)]]
## How far (m) and how fast (s) a man who wakes throws his cloak from him.
const THROWN := 0.62
const THROWS := 0.4
## How far beyond his feet's middle a sleeper's head lies, and his spear.
const SPEAR_AT := Vector3(0.62, 0.0, 1.12)

var car: Chariot
var hearth: Hearth
var _ground: Callable
## Who sleeps under which cloak: [Soldier, MeshInstance3D].
var _covered: Array[Array] = []


## [param ground] is the land's height at (x, z).
func _init(ground: Callable = func(_x: float, _z: float) -> float: return 0.0) -> void:
	name = "Bivouac"
	_ground = ground


## A fleece where a man lies at [param at] turned [param yaw], and his spear
## upright by his head; [param which] of them it is.
func bed(at: Vector3, yaw: float, which: int) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var hide := MeshInstance3D.new()
	hide.mesh = _fleece(which % 3)
	add_child(hide)
	hide.global_transform = Transform3D(_lie_of(at) * turn * Basis(Vector3.UP, 0.12 * sin(which * 2.4)), _down(at) + Vector3(0.0, 0.004, 0.0))
	var p := _down(at + turn * SPEAR_AT)
	var spear := MeshInstance3D.new()
	spear.mesh = Gear.weapon_mesh("spear", Mats.all())
	add_child(spear)
	# (Head up: its point is toward its own -Z.)
	var lean := Vector3(0.05 * sin(which * 1.9), 1.0, 0.06 * cos(which * 2.7)).normalized()
	spear.global_transform = Transform3D(Basis.looking_at(lean, Vector3.RIGHT), p + lean * 0.86)


## Lays a cloak of [param dye] edged with [param trim] over [param man] as he
## lies; he throws it off when he wakes, or is taken.
func cover(man: Soldier, dye: Color, trim: Color) -> void:
	man.figure.settle()
	_covered.append([man, Draped.cloak_over(man.figure, dye, trim)])


func _process(_delta: float) -> void:
	for i in range(_covered.size() - 1, -1, -1):
		var man: Variant = _covered[i][0]
		if is_instance_valid(man) and (man as Soldier).is_alive() and (man as Soldier).asleep and not (man as Soldier).is_taken():
			continue
		if is_instance_valid(_covered[i][1]):
			_throw_off(_covered[i][1], i)
		_covered.remove_at(i)


## It slides from him to one side, and lies there as it fell.
func _throw_off(cloak: MeshInstance3D, i: int) -> void:
	var was := cloak.global_transform
	cloak.reparent(self)
	var side := was.basis.x.normalized() * (THROWN if i % 2 == 0 else -THROWN)
	var fallen := Transform3D(was.basis.scaled_local(Vector3(1.12, 0.14, 0.94)).rotated(Vector3.UP, 0.22), was.origin + side)
	fallen.origin.y = float(_ground.call(fallen.origin.x, fallen.origin.z)) + 0.03
	create_tween().tween_property(cloak, "global_transform", fallen, THROWS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## The fire at [param at], low now, with wood by it and jars.
func fire(at: Vector3) -> Fire:
	hearth = Hearth.new(0.62, 8, true, 5.0)
	add_child(hearth)
	hearth.global_position = _down(at)
	var flames := hearth.burn(0.34, true, not Game.lite)
	var w := Shipwright.new()
	for i in 9:
		var row := i % 5 if i < 5 else i - 5
		var high := 0.05 if i < 5 else 0.135
		var x := (row - (2.0 if i < 5 else 1.5)) * 0.105
		var long := 0.62 + 0.14 * sin(i * 3.7)
		w.rod(PackedVector3Array([Vector3(x, high, -long * 0.5), Vector3(x + 0.012 * sin(i), high + 0.008, 0.0), Vector3(x, high, long * 0.5)]), PackedFloat32Array([0.05, 0.055, 0.045]), 8,
			Color(0.33, 0.25, 0.17, 0.0))
	var stack := MeshInstance3D.new()
	stack.mesh = w.mesh(Shipwright.material())
	add_child(stack)
	stack.global_transform = Transform3D(Basis(Vector3.UP, 0.7), _down(at + Vector3(1.35, 0.0, 0.7)))
	var jars: Array[Transform3D] = []
	for p: Vector3 in [Vector3(-1.25, 0.0, 0.95), Vector3(-1.62, 0.0, 0.72), Vector3(-1.38, 0.0, 1.38)]:
		jars.append(global_transform.affine_inverse() * Transform3D(Basis(Vector3.UP, p.x * 7.0), _down(at + p)))
	Pottery.group(self, jars, "Jars")
	return flames


## The king's chariot at [param at], its pole [param yaw] on a crutch, and
## [param shield] (a kind of [Gear]) set against its wheel.
func chariot(at: Vector3, yaw: float, dye: Color, shield: String) -> void:
	car = Chariot.new()
	car.teamed = false
	car.gilt = true
	car.dye = dye
	add_child(car)
	car.global_transform = Transform3D(Basis(Vector3.UP, yaw), _down(at))
	car.build()
	var arms := MeshInstance3D.new()
	arms.mesh = Gear.shield_mesh(shield, Color(0.62, 0.44, 0.16), Mats.all())
	car.add_child(arms)
	arms.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5) * Basis(Vector3.RIGHT, 0.24), Vector3(Chariot.TRACK + 0.27, 0.47, 0.05))
	# One does not walk through it.
	var solid := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.7, 1.3, 1.1)
	shape.shape = box
	shape.position = Vector3(0.0, 0.65, -0.2)
	solid.add_child(shape)
	car.add_child(solid)


func _down(p: Vector3) -> Vector3:
	return Vector3(p.x, _ground.call(p.x, p.z), p.z)


## The slope of the ground there.
func _lie_of(p: Vector3) -> Basis:
	var up := Vector3(float(_ground.call(p.x - 0.7, p.z)) - float(_ground.call(p.x + 0.7, p.z)), 1.4, float(_ground.call(p.x, p.z - 0.7)) - float(_ground.call(p.x, p.z + 0.7))).normalized()
	return Basis(Quaternion(Vector3.UP, up))


static var _hides: Dictionary = {}


## A sheepskin a man can lie on: two sewn together, their edges ragged.
static func _fleece(which: int) -> ArrayMesh:
	if not _hides.has(which):
		var gb := GeoBuilder.new()
		gb.chunk_size = 0.0
		var skin := func(u: float, v: float) -> Vector3:
			var a := u * TAU
			var far := 1.0 + 0.09 * sin(a * 3.0 + which) + 0.05 * sin(a * 7.0 + which * 2.0)
			# (A long round-cornered thing, not an egg.)
			var c := cos(a)
			var s := sin(a)
			var r := far * pow(pow(absf(c), 3.2) + pow(absf(s), 3.2), -1.0 / 3.2) * v
			var lump := 0.02 * Sculpt.noise(floorf(c * r * 7.0), floorf(s * r * 12.0) + which)
			return Vector3(c * r * 0.52, (0.035 + lump) * (1.0 - pow(v, 6.0)) + 0.004, s * r * 1.03 + 0.05)
		Sculpt.grid(gb, &"wool", 30, 9, skin, Color.WHITE, true, Vector3(0.0, -4.0, 0.0))
		_hides[which] = gb.build_mesh({&"figure": Fur.material(WOOLS[which], 0.045, 0.03, true), &"wool": Fur.material(WOOLS[which], 0.045, 0.03, true)})
	return _hides[which]


static func reset() -> void:
	_hides.clear()
