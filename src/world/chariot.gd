class_name Chariot
extends Node3D
## A two-horse chariot of the Late Bronze Age, as they are painted at Tiryns
## and Pylos and as Homer tells them (Iliad 5.722-731): a light car on a floor
## of plaited straps, its rail one bent rod with a hide laced under it, two
## wheels of four spokes with tyres of bronze, and a pole up to the yoke of two
## horses. It heads toward local -Z, its axle over its origin.
##
## [codeblock]
## var car := Chariot.new()
## car.coats = ["chestnut", "dapple"]
## add_child(car)
## car.build()
## car.roll_on(6.0, delta)
## [/codeblock]

const WHEEL := 0.48
const TRACK := 0.78
## The floor and the rail over the ground (m), half the car's width, and how
## far before the axle its front stands.
const FLOOR := 0.60
const RAIL := 1.28
const HALF := 0.54
const FRONT := 0.74
## Where the yoke lies: over the withers of the two.
const YOKE := Vector3(0.0, 1.36, -2.9)
const ASH := Color(0.62, 0.47, 0.30, 0.0)
const DARK := Color(0.30, 0.20, 0.12, 0.0)
const THONG := Color(0.42, 0.28, 0.17, 0.0)

## The coats of the near and the off horse ([constant HorseHide.COATS]); set
## before it is built, like the three below.
var coats: Array[String] = ["white", "white"]
## False for one that is drawn up without its horses, the pole on a crutch.
var teamed: bool = true
## True for a king's, "well wrought with gold and silver" (Iliad 10.438).
var gilt: bool = false
## The dye of the hide under its rail.
var dye: Color = Color(0.52, 0.13, 0.08)
## Who drives it, if anyone: see [method carry].
var driver: Humanoid
var _wheels: Array[Node3D] = []
var _team: Array[TeamHorse] = []
var _reins: Array[Cord] = []
var _car: Node3D
var _t: float = 0.0


func _init() -> void:
	name = "Chariot"


## Builds the car, and its team if it has one, on the ground beneath its origin.
func build() -> void:
	_car = Node3D.new()
	add_child(_car)
	var w := Shipwright.new()
	_frame(w)
	_pole(w)
	_part(_car, w.mesh(Shipwright.material()))
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	_screen(gb)
	if gilt:
		_gilding(gb)
	_part(_car, gb.build_mesh(Mats.all_local()))
	var wheel := _wheel()
	for sx: float in [-1.0, 1.0]:
		var at := Node3D.new()
		at.position = Vector3(sx * TRACK, WHEEL, 0.0)
		add_child(at)
		# (Its outer face out, on either side.)
		var turned := Node3D.new()
		turned.scale.x = sx
		at.add_child(turned)
		for m in wheel:
			_part(turned, m)
		_wheels.append(at)
	if not teamed:
		return
	for i in 2:
		var horse := TeamHorse.new()
		horse.coat = coats[i]
		add_child(horse)
		horse.build()
		horse.position = Vector3((i * 2.0 - 1.0) * TeamHorse.ABREAST * 0.42, 0.0, -2.5)
		_team.append(horse)
		var rein := Cord.new(0.007, 10, Color(0.25, 0.15, 0.09))
		add_child(rein)
		_reins.append(rein)
	_draw_reins()


## Where the driver's feet are, in its own space.
static func stand() -> Vector3:
	return Vector3(0.0, FLOOR + 0.02, -0.3)


func _part(to: Node3D, mesh: Mesh) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	to.add_child(mi)


## A point of the car's outline, from the left hind corner (0) round the front
## to the right hind one (1), [param out] metres outside it, at height [param y].
static func outline(t: float, y: float, out: float = 0.0) -> Vector3:
	var a := PI * clampf(t, 0.0, 1.0)
	var x := -signf(cos(a)) * pow(absf(cos(a)), 0.6) * (HALF + out)
	return Vector3(x, y, 0.12 - pow(maxf(sin(a), 0.0), 0.6) * (0.12 + FRONT + out))


func _round(y: float, many: int, out: float = 0.0) -> PackedVector3Array:
	var path := PackedVector3Array()
	for i in many + 1:
		path.append(outline(float(i) / many, y, out))
	return path


## The floor's frame, the straps plaited on it, the axle, and the rail with
## its uprights.
func _frame(w: Shipwright) -> void:
	var fine := 14 if Game.lite else 26
	w.rod(_round(FLOOR - 0.02, fine), PackedFloat32Array([0.026, 0.026]), 8, ASH)
	w.rod(PackedVector3Array([Vector3(-HALF, FLOOR - 0.02, 0.12), Vector3(HALF, FLOOR - 0.02, 0.12)]), PackedFloat32Array([0.028, 0.028]), 8, ASH)
	# The straps: over and under each other, drawn tight.
	var many := 9 if Game.lite else 15
	for i in many:
		var k := (i + 0.5) / many
		var x := lerpf(-HALF, HALF, k)
		var deep := pow(maxf(1.0 - pow(absf(x) / HALF, 1.0 / 0.6 * 1.0), 0.02), 0.3)
		var front := 0.12 - (0.12 + FRONT) * deep
		var along := PackedVector3Array()
		var z := lerpf(0.12, -FRONT, k)
		var side := HALF * pow(maxf(1.0 - pow(clampf((0.12 - z) / (0.12 + FRONT), 0.0, 1.0), 1.0 / 0.6), 0.02), 0.3)
		var across := PackedVector3Array()
		for j in 13:
			var s := j / 12.0
			var wave := 0.004 * (1.0 if (i + j) % 2 == 0 else -1.0)
			along.append(Vector3(x, FLOOR + wave, lerpf(0.12, front, s)))
			across.append(Vector3(lerpf(-side, side, s), FLOOR - wave, z))
		w.strap(along, Vector2(0.052, 0.004), THONG, Vector3.UP, Shipwright.Stuff.LEATHER)
		w.strap(across, Vector2(0.046, 0.004), THONG.darkened(0.12), Vector3.UP, Shipwright.Stuff.LEATHER)
	# The axle, and what binds the car to it.
	w.rod(PackedVector3Array([Vector3(-TRACK - 0.13, WHEEL, 0.0), Vector3(-TRACK, WHEEL, 0.0), Vector3(-0.4, WHEEL, 0.0), Vector3(0.4, WHEEL, 0.0), Vector3(TRACK, WHEEL, 0.0), Vector3(TRACK + 0.13, WHEEL, 0.0)]),
		PackedFloat32Array([0.026, 0.03, 0.042, 0.042, 0.03, 0.026]), 9, DARK)
	for x: float in [-0.36, 0.36]:
		w.board(Transform3D(Basis.IDENTITY, Vector3(x, (WHEEL + FLOOR) * 0.5, -0.02)), Vector3(0.06, FLOOR - WHEEL - 0.03, 0.2), DARK)
		w.lashing(Vector3(x, WHEEL, 0.0), Vector3.RIGHT, 0.046, 3)
	# The rail: one ash rod steamed and bent, coming down behind at either side
	# into a loop for the hand of him who mounts.
	var rail := PackedVector3Array([Vector3(-HALF, FLOOR, 0.13), Vector3(-HALF - 0.01, FLOOR + 0.3, 0.15), Vector3(-HALF - 0.005, RAIL - 0.12, 0.17)])
	rail.append_array(_round(RAIL, fine))
	rail.append_array([Vector3(HALF + 0.005, RAIL - 0.12, 0.17), Vector3(HALF + 0.01, FLOOR + 0.3, 0.15), Vector3(HALF, FLOOR, 0.13)])
	w.rod(Shipwright.smooth(rail, 2), PackedFloat32Array([0.019, 0.019]), 8, ASH)
	w.rod(_round(FLOOR + 0.36, fine, -0.004), PackedFloat32Array([0.012, 0.012]), 6, ASH)
	for t: float in [0.13, 0.3, 0.44, 0.56, 0.7, 0.87]:
		w.rod(PackedVector3Array([outline(t, FLOOR - 0.02), outline(t, RAIL)]), PackedFloat32Array([0.015, 0.012]), 6, ASH)
		w.lashing(outline(t, RAIL - 0.005), (outline(t + 0.01, RAIL) - outline(t - 0.01, RAIL)).normalized(), 0.017, 2)


## The pole: out from under the floor, up in a bow between the horses, and
## the yoke lashed over its end; or a crutch under it when it has no team.
func _pole(w: Shipwright) -> void:
	var path := Shipwright.smooth(PackedVector3Array([Vector3(0, FLOOR - 0.07, 0.1), Vector3(0, FLOOR - 0.07, -0.55), Vector3(0, FLOOR + 0.02, -1.1), Vector3(0, 1.02, -2.0),
		Vector3(0, YOKE.y - 0.09, YOKE.z + 0.3), Vector3(0, YOKE.y - 0.04, YOKE.z - 0.14)]), 4)
	w.rod(path, PackedFloat32Array([0.036, 0.038, 0.034, 0.028, 0.024]), 9, ASH)
	# (And the brace from the rail's front down to it.)
	w.line(outline(0.5, RAIL), Vector3(0, 1.1, -2.2), 0.009, 0.01)
	var yoke := PackedVector3Array()
	for k: Vector2 in [Vector2(-0.80, 0.10), Vector2(-0.70, 0.05), Vector2(-0.48, 0.075), Vector2(-0.24, 0.02), Vector2(0.0, 0.0), Vector2(0.24, 0.02), Vector2(0.48, 0.075), Vector2(0.70, 0.05), Vector2(0.80, 0.10)]:
		yoke.append(YOKE + Vector3(k.x, k.y, 0.0))
	w.rod(Shipwright.smooth(yoke, 4), PackedFloat32Array([0.014, 0.024, 0.027, 0.03, 0.027, 0.024, 0.014]), 8, ASH.darkened(0.1))
	w.lashing(YOKE, Vector3.BACK, 0.036, 6)
	if teamed:
		for sx: float in [-1.0, 1.0]:
			var x := sx * TeamHorse.ABREAST * 0.42
			# The yoke-saddle: a forked stick over the withers, padded, and the
			# breast band from it.
			for s: float in [-1.0, 1.0]:
				w.rod(Shipwright.smooth(PackedVector3Array([YOKE + Vector3(x, 0.1, 0.0), YOKE + Vector3(x + s * 0.07, 0.0, 0.01), YOKE + Vector3(x + s * 0.155, -0.2, 0.03), YOKE + Vector3(x + s * 0.185, -0.33, 0.03)]), 3),
					PackedFloat32Array([0.018, 0.02, 0.026, 0.02]), 7, DARK)
		return
	for s: float in [-1.0, 1.0]:
		w.rod(PackedVector3Array([Vector3(s * 0.34, -0.05, -2.3 - 0.1 * s), Vector3(-s * 0.05, 1.21, -2.3)]), PackedFloat32Array([0.026, 0.02]), 7, DARK)
	w.lashing(Vector3(0, 1.1, -2.3), Vector3.UP, 0.04, 4)


## The ox-hide laced under the rail, round the front and sides: a painted
## border at its edges and bronze nails along it.
func _screen(gb: GeoBuilder) -> void:
	var fine := 26 if Game.lite else 44
	for face: float in [1.0, -1.0]:
		var skin := func(u: float, v: float) -> Vector3:
			# It hangs a little slack between its laces.
			var slack := 0.012 * sin(PI * v) * (0.6 + 0.4 * sin(u * 31.0))
			return outline(lerpf(0.05, 0.95, u), lerpf(FLOOR, RAIL - 0.035 - 0.012 * absf(sin(u * PI * 14.0)), v), 0.012 * face * 0.5 - slack)
		var paint := func(_u: float, v: float) -> Color:
			if face < 0.0:
				return Color(0.5, 0.38, 0.26)
			var edge := maxf(smoothstep(0.13, 0.12, v), smoothstep(0.86, 0.87, v))
			var line := maxf(smoothstep(0.03, 0.02, absf(v - 0.17)), smoothstep(0.03, 0.02, absf(v - 0.82)))
			return dye.lerp(dye.darkened(0.65), edge).lerp(Color(0.86, 0.76, 0.56), line)
		var within := Vector3(0, 0.95, -0.25)
		Sculpt.grid(gb, &"hide", fine, 12, skin, paint, false, within if face > 0.0 else Vector3(0, 0.95, -9.0))
	if Game.lite:
		return
	for i in 27:
		for y: float in [FLOOR + 0.045, RAIL - 0.09]:
			var at := outline(lerpf(0.06, 0.94, i / 26.0), y, 0.008)
			var out := (at - Vector3(0, y, -0.25)).normalized()
			Sculpt.lathe(gb, &"gold" if gilt else &"bronze", Transform3D(Basis(Quaternion(Vector3.UP, out)), at), PackedVector2Array([Vector2(0.011, 0.0), Vector2(0.008, 0.006), Vector2(0.0, 0.008)]), 7, Color.WHITE)


## Leaf of gold and silver on a king's: about the rail, the pole's end and the
## yoke's, and rosettes on the hide.
func _gilding(gb: GeoBuilder) -> void:
	for t: float in [0.05, 0.215, 0.37, 0.5, 0.63, 0.785, 0.95]:
		var way := (outline(t + 0.01, RAIL) - outline(t - 0.01, RAIL)).normalized()
		_sleeve(gb, &"gold", outline(t, RAIL), way, 0.0225, 0.085)
	for x: float in [-0.79, 0.79]:
		_sleeve(gb, &"gold", YOKE + Vector3(x, 0.095, 0.0), Vector3(signf(x), 0.45, 0.0).normalized(), 0.021, 0.07)
	_sleeve(gb, &"silver", YOKE + Vector3(0, -0.04, -0.13), Vector3(0, 0.25, -1.0).normalized(), 0.031, 0.08)
	_sleeve(gb, &"silver", Vector3(0, 1.0, -1.96), Vector3(0, 0.45, -1.0).normalized(), 0.036, 0.12)
	for t: float in [0.16, 0.34, 0.5, 0.66, 0.84]:
		var at := outline(t, (FLOOR + RAIL) * 0.5 - 0.01, 0.006)
		var out := (at - Vector3(0, at.y, -0.25)).normalized()
		var turn := Transform3D(Basis(Quaternion(Vector3.UP, out)), at)
		var petals := func(u: float, v: float) -> Vector3:
			var r := v * (0.095 + 0.014 * absf(cos(u * PI * 8.0)))
			return Vector3(cos(u * TAU) * r, 0.003 + 0.012 * sin(PI * pow(1.0 - v, 0.7)) * (0.55 + 0.45 * absf(cos(u * PI * 8.0))), sin(u * TAU) * r)
		Sculpt.grid(gb, &"gold", 48, 7, petals, Color.WHITE, true, Vector3(0, -1.0, 0), turn)
		Sculpt.lathe(gb, &"silver", turn, PackedVector2Array([Vector2(0.027, 0.008), Vector2(0.022, 0.018), Vector2(0.0, 0.023)]), 12, Color.WHITE)


static func _sleeve(gb: GeoBuilder, of: StringName, at: Vector3, way: Vector3, r: float, long: float) -> void:
	Sculpt.lathe_hard(gb, of, Transform3D(Basis(Quaternion(Vector3.UP, way)), at), PackedVector2Array([Vector2(r - 0.004, -long * 0.5), Vector2(r + 0.004, -long * 0.5), Vector2(r + 0.004, -long * 0.38),
		Vector2(r, -long * 0.36), Vector2(r, long * 0.36), Vector2(r + 0.004, long * 0.38), Vector2(r + 0.004, long * 0.5), Vector2(r - 0.004, long * 0.5)]), 14)


## A wheel about local X, its outer face toward +X: a felloe bent of one
## piece, four spokes let into the nave and bound with rawhide, a bronze tyre.
func _wheel() -> Array[ArrayMesh]:
	var w := Shipwright.new()
	var round := 28 if Game.lite else 48
	var felloe := PackedVector3Array()
	for i in round + 1:
		var a := TAU * i / round
		felloe.append(Vector3(0, cos(a), sin(a)) * (WHEEL - 0.045))
	w.strap(felloe, Vector2(0.058, 0.046), ASH, Vector3.RIGHT)
	w.rod(PackedVector3Array([Vector3(-0.13, 0, 0), Vector3(-0.1, 0, 0), Vector3(-0.045, 0, 0), Vector3(0.045, 0, 0), Vector3(0.1, 0, 0), Vector3(0.13, 0, 0)]),
		PackedFloat32Array([0.048, 0.052, 0.074, 0.074, 0.052, 0.046]), 14, DARK)
	for i in 4:
		var way := Vector3(0, cos(PI * 0.5 * i + 0.4), sin(PI * 0.5 * i + 0.4))
		w.rod(PackedVector3Array([way * 0.05, way * 0.12, way * 0.24, way * (WHEEL - 0.1), way * (WHEEL - 0.06)]), PackedFloat32Array([0.036, 0.029, 0.021, 0.024, 0.033]), 9, ASH.darkened(0.06))
		w.lashing(way * 0.105, way, 0.031, 3)
		if not Game.lite:
			w.lashing(way * (WHEEL - 0.105), way, 0.027, 2)
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	var about := Transform3D(Basis(Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)), Vector3.ZERO)
	var tyre := PackedVector2Array([Vector2(WHEEL - 0.018, -0.026), Vector2(WHEEL - 0.004, -0.027), Vector2(WHEEL, -0.018), Vector2(WHEEL, 0.018), Vector2(WHEEL - 0.004, 0.027), Vector2(WHEEL - 0.018, 0.026)])
	Sculpt.lathe_hard(gb, &"bronze_dull", about, tyre, round)
	Sculpt.lathe_hard(gb, &"gold" if gilt else &"bronze_dull", about, PackedVector2Array([Vector2(0.044, 0.1), Vector2(0.056, 0.1), Vector2(0.054, 0.132), Vector2(0.032, 0.14), Vector2(0.03, 0.15), Vector2(0.0, 0.153)]), 14)
	return [w.mesh(Shipwright.material()), gb.build_mesh(Mats.all_local())]


## [param man] gets up and drives: his feet on the straps, a rein in each hand.
func carry(man: Humanoid) -> void:
	driver = man
	var from := man.get_parent() as Node3D
	from.reparent(self, false)
	from.transform = Transform3D(Basis.IDENTITY, stand())
	man.stance = &"rein"
	# (With both hands on the reins his shield is on his back.)
	man.slung = true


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
	_draw_reins()


## From each bit back over the withers to the middle of the rail.
func _draw_reins() -> void:
	if not is_inside_tree():
		return
	for i in _reins.size():
		var end := _car.to_global(outline(0.5 + (i - 0.5) * 0.08, RAIL + 0.03))
		if driver != null and is_instance_valid(driver):
			# He gives and takes with the horses' heads.
			end = _car.to_global(Vector3((i - 0.5) * 0.24, RAIL + 0.10 + 0.012 * sin(_t * 1.6 + i * 1.3), -0.62 + 0.03 * sin(_t * 1.6 + i * 1.3)))
			if i == 0:
				driver.reach_l = end
			else:
				driver.reach_r = end
		_reins[i].span(_team[i].halter(), end, 0.012)
