class_name AchillesHut
extends Node3D
## The house of Achilles by the ships, at night (Iliad 24.448-476, 24.643-676):
## walls of hewn pine under a thatch of rushes from the meadow, a hearth with
## its fire in the middle, his chair, the table still standing by it, skins on
## the floor, the arms Hephaestus made hung on a post; and before the door the
## yard with its palisade, Priam's wagon, torches, and the huts and black ships
## behind. Built in code with its collision, on the level ground at
## [method ground]; [member markers] names its places (local).
##
## [codeblock]
## var hut := AchillesHut.new()
## add_child(hut)
## hut.build()
## var chair: Vector3 = hut.at("chair")
## [/codeblock]

const HALF_W := 3.9
const BACK := -5.2
const FRONT := 4.2
const EAVES := 2.5
const RIDGE := 5.0
const DOOR := 0.95
## The floor stands this high over the yard.
const FLOOR := 0.22

## Named places, in the hut's own space.
var markers := {
	"chair": Vector3(0.0, FLOOR, -2.0),
	"seat": Vector3(0.0, FLOOR + 0.02, -1.72),
	"kneel": Vector3(0.0, FLOOR, -1.02),
	"stool": Vector3(1.35, FLOOR, -1.0),
	"hearth": Vector3(0.0, FLOOR, 1.1),
	"door": Vector3(0.0, FLOOR, FRONT),
	"yard": Vector3(0.0, 0.0, 8.0),
	"bier": Vector3(-2.7, 0.0, 6.6),
	"wagon": Vector3(3.9, 0.0, 11.0),
	"bed": Vector3(3.95, 0.98, 11.0),
}
var fires: Array[Fire] = []


## Where the hut stands: the levellest ground on the ships' side of the river.
static func ground() -> Vector3:
	return TroyLayout.ground(-568.0, 240.0) + Vector3(0, 0.12, 0)


## The world position of the place [param id].
func at(id: String) -> Vector3:
	return global_transform * (markers[id] as Vector3)


## Builds it all. Call with the node where it is to stand.
func build() -> void:
	name = "AchillesHut"
	var gb := GeoBuilder.new()
	gb.chunk_size = 8.0
	_ground(gb)
	_walls(gb)
	_roof(gb)
	_inside(gb)
	_yard(gb)
	gb.commit(self, Mats.all_local())
	_arms()
	_fires()
	_camp()


## The yard's trodden earth and the plank floor.
func _ground(gb: GeoBuilder) -> void:
	gb.block(&"tint", Vector3(-15.0, -0.6, -11.0), Vector3(30.0, 0.6, 30.0), Color(0.33, 0.27, 0.2), 0.0, Vector3.ZERO, true, 8)
	for i in 14:
		var x := -HALF_W + (i + 0.5) * HALF_W * 2.0 / 14.0
		gb.box(&"wood", Transform3D(Basis.IDENTITY, Vector3(x, FLOOR * 0.5, (BACK + FRONT) * 0.5)),
			Vector3(HALF_W * 2.0 / 14.0 - 0.012, FLOOR, FRONT - BACK), Color(0.62, 0.52, 0.4).darkened(0.12 * fposmod(i * 0.618, 1.0)), true, 8)
	# A worn stone for a step.
	gb.frustum(&"limestone", Transform3D(Basis.IDENTITY, Vector3(0, 0, FRONT + 0.55)), Vector2(2.3, 0.8), Vector2(2.0, 0.6), 0.12)


## Walls of round logs laid one on another, crossed at the corners.
func _walls(gb: GeoBuilder) -> void:
	var r := 0.135
	var pine := Color(0.6, 0.47, 0.33)
	var course := 0
	var y := FLOOR + r * 0.6
	var over := 0.34
	while y < EAVES + 0.12:
		var shade := pine.darkened(0.16 * fposmod(course * 0.618, 1.0))
		for sx: float in [-1.0, 1.0]:
			_log(gb, Vector3(sx * HALF_W, y, BACK - over), Vector3(sx * HALF_W, y, FRONT + over), r, shade)
		_log(gb, Vector3(-HALF_W - over, y + r, BACK), Vector3(HALF_W + over, y + r, BACK), r, shade)
		for sx: float in [-1.0, 1.0]:
			if y < FLOOR + 2.15:
				_log(gb, Vector3(sx * (HALF_W + over), y + r, FRONT), Vector3(sx * DOOR, y + r, FRONT), r, shade)
		if y >= FLOOR + 2.15:
			_log(gb, Vector3(-HALF_W - over, y + r, FRONT), Vector3(HALF_W + over, y + r, FRONT), r, shade)
		y += r * 1.86
		course += 1
	# The gables, in upright planks.
	for z: float in [BACK, FRONT]:
		for i in 15:
			var x := lerpf(-HALF_W + 0.26, HALF_W - 0.26, i / 14.0)
			var h := (RIDGE - EAVES - 0.1) * (1.0 - absf(x) / HALF_W)
			if h > 0.1:
				gb.box(&"wood", Transform3D(Basis.IDENTITY, Vector3(x, EAVES + 0.2 + h * 0.5, z)), Vector3(0.5, h, 0.08), pine.darkened(0.2 + 0.1 * (i % 3)), false, 0)
	# Door posts and lintel.
	for sx: float in [-1.0, 1.0]:
		gb.box(&"wood_dark", Transform3D(Basis.IDENTITY, Vector3(sx * DOOR, FLOOR + 1.1, FRONT)), Vector3(0.2, 2.2, 0.36), Color.WHITE, false, 0)
	gb.box(&"wood_dark", Transform3D(Basis.IDENTITY, Vector3(0, FLOOR + 2.2, FRONT)), Vector3(2.3, 0.2, 0.38), Color.WHITE, false, 0)
	# The door itself, swung in, with the great bar three men lifted (24.453).
	var door := Transform3D(Basis(Vector3.UP, 1.75), Vector3(-DOOR + 0.1, FLOOR, FRONT - 0.12))
	gb.box(&"wood_door", door.translated_local(Vector3(0.82, 1.05, 0)), Vector3(1.6, 2.08, 0.09), Color.WHITE, false, 0)
	gb.box(&"wood_dark", Transform3D(Basis(Vector3(0, 0, 1), 1.35), Vector3(1.7, FLOOR + 1.1, FRONT - 0.3)), Vector3(2.5, 0.16, 0.13), Color.WHITE, false, 0)
	# What stops a man walking through them.
	var t := 0.3
	for solid: Array in [[Vector3(-HALF_W, 1.3, (BACK + FRONT) * 0.5), Vector3(t, 2.6, FRONT - BACK)],
			[Vector3(HALF_W, 1.3, (BACK + FRONT) * 0.5), Vector3(t, 2.6, FRONT - BACK)],
			[Vector3(0, 1.3, BACK), Vector3(HALF_W * 2.0, 2.6, t)],
			[Vector3(-(HALF_W + DOOR) * 0.5, 1.3, FRONT), Vector3(HALF_W - DOOR, 2.6, t)],
			[Vector3((HALF_W + DOOR) * 0.5, 1.3, FRONT), Vector3(HALF_W - DOOR, 2.6, t)]]:
		var body := StaticBody3D.new()
		body.collision_layer = 1
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = solid[1]
		cs.shape = box
		body.add_child(cs)
		body.position = solid[0]
		add_child(body)


static func _log(gb: GeoBuilder, a: Vector3, b: Vector3, r: float, col: Color) -> void:
	var along := (b - a).normalized()
	var up := Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT
	var z := along.cross(up).normalized()
	var xf := Transform3D(Basis(z.cross(along).normalized() * -1.0, along, z), a)
	gb.lathe(&"wood", xf, PackedVector2Array([Vector2(0.0, 0.0), Vector2(r, 0.0), Vector2(r, a.distance_to(b)), Vector2(0.0, a.distance_to(b))]), 9, col)


## Rafters, and a thatch of rushes laid in thick courses, open over the fire.
func _roof(gb: GeoBuilder) -> void:
	var rushes := Color(0.55, 0.47, 0.28)
	var depth := FRONT - BACK + 1.5
	var mid := (BACK + FRONT) * 0.5
	var hole := Vector2(0.45, 1.8)
	for sx: float in [-1.0, 1.0]:
		var slope := Vector2(HALF_W + 0.7, RIDGE - EAVES + 0.42)
		var lean := atan2(slope.y, slope.x)
		var courses := 9
		for i in courses:
			var k := (i + 0.5) / courses
			var x := sx * lerpf(HALF_W + 0.6, 0.12, k)
			var y := lerpf(EAVES - 0.05, RIDGE + 0.12, k)
			var tilt := Basis(Vector3(0, 0, 1), -sx * (lean + 0.07))
			var shade := rushes.darkened(0.2 * fposmod(i * 0.618 + (0.3 if sx > 0 else 0.0), 1.0))
			var pieces: Array = [[mid, depth]]
			if i == courses - 1:
				# The smoke hole, over the hearth.
				var z0 := mid - depth * 0.5
				var z1 := (markers["hearth"] as Vector3).z - hole.y * 0.5
				var z2 := z1 + hole.y
				pieces = [[(z0 + z1) * 0.5, z1 - z0], [(z2 + mid + depth * 0.5) * 0.5, mid + depth * 0.5 - z2]]
			for piece: Array in pieces:
				gb.box(&"tint", Transform3D(tilt, Vector3(x, y, piece[0])),
					Vector3(slope.length() / courses * 1.35, 0.2, piece[1]), shade, false, 0)
		for i in 6:
			var z := lerpf(BACK + 0.3, FRONT - 0.3, i / 5.0)
			_log(gb, Vector3(sx * (HALF_W + 0.45), EAVES - 0.1, z), Vector3(sx * 0.02, RIDGE - 0.12, z), 0.07, Color(0.42, 0.32, 0.22))
	_log(gb, Vector3(0, RIDGE - 0.1, BACK - 0.5), Vector3(0, RIDGE - 0.1, FRONT + 0.5), 0.11, Color(0.42, 0.32, 0.22))
	for z: float in [BACK + 1.7, FRONT - 1.0]:
		_log(gb, Vector3(-HALF_W, EAVES + 0.12, z), Vector3(HALF_W, EAVES + 0.12, z), 0.12, Color(0.42, 0.32, 0.22))


## The hearth, his chair and footstool, the table he had just eaten at, the
## bed at the back under its fleeces, chests, a lamp stand, skins.
func _inside(gb: GeoBuilder) -> void:
	var fire: Vector3 = markers["hearth"]
	for i in 13:
		var a := TAU * i / 13.0
		gb.frustum(&"limestone", Transform3D(Basis(Vector3.UP, -a), fire + Vector3(cos(a), 0, sin(a)) * 0.82), Vector2(0.3, 0.38), Vector2(0.22, 0.3),
			0.2 + 0.05 * sin(i * 5.0), Color(0.62, 0.6, 0.57))
	gb.cylinder(&"tint", fire, 0.74, 0.7, 0.07, 14, Color(0.1, 0.09, 0.085), false)
	for i in 5:
		var a := i * 1.26 + 0.3
		_log(gb, fire + Vector3(cos(a) * 0.55, 0.08, sin(a) * 0.55), fire + Vector3(cos(a) * -0.1, 0.24 + 0.03 * i, sin(a) * -0.1), 0.055, Color(0.13, 0.1, 0.08))
	# The chair: a high back, arms ending in a ram's curl, a fleece thrown on it.
	var c: Vector3 = markers["chair"]
	var oak := Color(0.5, 0.36, 0.24)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-0.24, 0.26]:
			gb.box(&"wood", Transform3D(Basis.IDENTITY, c + Vector3(sx * 0.33, 0.24 if sz > 0 else 0.62, sz)), Vector3(0.075, 0.48 if sz > 0 else 1.24, 0.075), oak, false, 0)
		gb.box(&"wood", Transform3D(Basis.IDENTITY, c + Vector3(sx * 0.33, 0.72, 0.02)), Vector3(0.08, 0.06, 0.62), oak, false, 0)
		gb.box(&"wood", Transform3D(Basis.IDENTITY, c + Vector3(sx * 0.33, 0.58, 0.28)), Vector3(0.06, 0.24, 0.06), oak, false, 0)
		gb.cylinder(&"bronze", c + Vector3(sx * 0.33, 0.7, 0.3), 0.05, 0.05, 0.075, 10)
	gb.box(&"wood", Transform3D(Basis.IDENTITY, c + Vector3(0, 0.42, 0.02)), Vector3(0.68, 0.06, 0.58), oak, false, 0)
	for i in 4:
		gb.box(&"wood", Transform3D(Basis.IDENTITY, c + Vector3(-0.21 + i * 0.14, 0.86, -0.25)), Vector3(0.09, 0.74, 0.03), oak.darkened(0.08 * (i % 2)), false, 0)
	gb.box(&"wood", Transform3D(Basis.IDENTITY, c + Vector3(0, 1.25, -0.24)), Vector3(0.8, 0.12, 0.09), oak, false, 0)
	_fleece(gb, c + Vector3(0, 0.46, 0.02), Vector2(0.62, 0.6), Color(0.5, 0.45, 0.37))
	# The table drawn up beside it, with bread, meat and the mixing cup.
	var t := Vector3(-1.55, FLOOR, -1.7)
	gb.cylinder(&"wood", t + Vector3(0, 0.6, 0), 0.52, 0.54, 0.05, 20, oak)
	for i in 3:
		var a := TAU * i / 3.0 + 0.4
		_log(gb, t + Vector3(cos(a) * 0.42, 0, sin(a) * 0.42), t + Vector3(cos(a) * 0.24, 0.6, sin(a) * 0.24), 0.035, oak)
	gb.lathe(&"gold", Transform3D(Basis.IDENTITY, t + Vector3(0.14, 0.65, 0.12)), PackedVector2Array([Vector2(0.05, 0.0), Vector2(0.02, 0.05), Vector2(0.075, 0.1), Vector2(0.085, 0.17), Vector2(0.075, 0.17), Vector2(0.06, 0.1), Vector2(0.0, 0.08)]), 16)
	gb.lathe(&"tint", Transform3D(Basis.IDENTITY, t + Vector3(-0.2, 0.65, 0.05)), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.12, 0.0), Vector2(0.135, 0.045), Vector2(0.09, 0.085), Vector2(0.0, 0.095)]), 14, Color(0.66, 0.46, 0.24))
	gb.lathe(&"wood_pale", Transform3D(Basis.IDENTITY, t + Vector3(0.02, 0.65, -0.24)), PackedVector2Array([Vector2(0.06, 0.0), Vector2(0.16, 0.03), Vector2(0.17, 0.05), Vector2(0.0, 0.035)]), 14)
	# The stool he will seat the old man on.
	var s: Vector3 = markers["stool"]
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			gb.box(&"wood", Transform3D(Basis.IDENTITY, s + Vector3(sx * 0.2, 0.2, sz * 0.17)), Vector3(0.055, 0.4, 0.055), oak, false, 0)
	gb.box(&"wood", Transform3D(Basis.IDENTITY, s + Vector3(0, 0.42, 0)), Vector3(0.52, 0.05, 0.44), oak, false, 0)
	_fleece(gb, s + Vector3(0, 0.45, 0), Vector2(0.5, 0.42), Color(0.42, 0.33, 0.25))
	# The bed at the back: leather straps on a frame, fleeces, a dyed blanket.
	var bed := Vector3(2.35, FLOOR, -3.7)
	gb.box(&"wood", Transform3D(Basis.IDENTITY, bed + Vector3(0, 0.34, 0)), Vector3(1.5, 0.14, 2.3), oak, true, 0)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			gb.box(&"wood", Transform3D(Basis.IDENTITY, bed + Vector3(sx * 0.68, 0.24, sz * 1.08)), Vector3(0.1, 0.48, 0.1), oak, false, 0)
	_fleece(gb, bed + Vector3(0, 0.44, 0), Vector2(1.42, 2.2), Color(0.52, 0.47, 0.4))
	gb.box(&"cloth", Transform3D(Basis(Vector3.UP, 0.08), bed + Vector3(0.05, 0.5, 0.45)), Vector3(1.5, 0.05, 1.2), Color(0.42, 0.1, 0.12), false, 0)
	# Chests against the walls: what Thetis packed for him (16.221-224).
	for spec: Array in [[Vector3(-3.1, FLOOR, -4.3), 0.0, Vector3(1.2, 0.6, 0.62)], [Vector3(-3.25, FLOOR, 1.9), 1.57, Vector3(0.95, 0.5, 0.55)]]:
		var xf := Transform3D(Basis(Vector3.UP, spec[1]), spec[0])
		var size: Vector3 = spec[2]
		gb.box(&"wood_red", xf.translated_local(Vector3(0, size.y * 0.5, 0)), size, Color.WHITE, true, 0)
		gb.box(&"wood_dark", xf.translated_local(Vector3(0, size.y + 0.035, 0)), Vector3(size.x + 0.06, 0.07, size.z + 0.06), Color.WHITE, false, 0)
		for sx: float in [-0.32, 0.32]:
			gb.box(&"bronze", xf.translated_local(Vector3(sx * size.x, size.y * 0.5, 0)), Vector3(0.05, size.y + 0.02, size.z + 0.02), Color.WHITE, false, 0)
	# A bull's hide before the chair, and another by the door.
	_hide(gb, Vector3(0.1, FLOOR + 0.012, -0.55), 1.15, 0.3, Color(0.36, 0.22, 0.14))
	_hide(gb, Vector3(0.7, FLOOR + 0.012, 3.0), 0.95, 2.0, Color(0.55, 0.47, 0.37))
	# The lyre he sang to (9.186), leaning on the chest.
	var ly := Transform3D(Basis(Vector3(0, 0, 1), 0.22) * Basis(Vector3.RIGHT, -0.24), Vector3(-2.35, FLOOR, -4.0))
	gb.box(&"wood_dark", ly.translated_local(Vector3(0, 0.12, 0)), Vector3(0.3, 0.2, 0.08), Color.WHITE, false, 0)
	for sx: float in [-1.0, 1.0]:
		gb.box(&"ivory", ly.translated_local(Vector3(sx * 0.15, 0.4, 0)), Vector3(0.035, 0.44, 0.035), Color(0.85, 0.78, 0.62), false, 0)
	gb.box(&"silver", ly.translated_local(Vector3(0, 0.6, 0)), Vector3(0.4, 0.03, 0.03), Color.WHITE, false, 0)
	for i in 7:
		gb.box(&"ivory", ly.translated_local(Vector3(-0.09 + i * 0.03, 0.4, 0.02)), Vector3(0.004, 0.42, 0.004), Color(0.9, 0.86, 0.74), false, 0)


## A sheepskin: a low uneven pile of wool, [param size] across.
static func _fleece(gb: GeoBuilder, at_: Vector3, size: Vector2, col: Color) -> void:
	var skin := func(u: float, v: float) -> Vector3:
		var e := pow(absf(u * 2.0 - 1.0), 4.0) + pow(absf(v * 2.0 - 1.0), 4.0)
		return at_ + Vector3((u - 0.5) * size.x, 0.05 * (1.0 - clampf(e, 0.0, 1.0)) + 0.022 * Sculpt.noise(u * 13.0, v * 13.0 + at_.x), (v - 0.5) * size.y)
	Sculpt.grid(gb, &"wool", 16, 16, skin, col, true, func(u: float, v: float) -> Color:
		return col.darkened(0.22 * Sculpt.noise(u * 9.0 + 3.0, v * 9.0)))


## A bull's hide spread on the floor: the four legs drawn out at its corners.
static func _hide(gb: GeoBuilder, at_: Vector3, size: float, yaw: float, col: Color) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var pts: Array[Vector3] = []
	var n := 40
	for i in n:
		var a := TAU * i / n
		var r := size * (0.72 + 0.3 * pow(maxf(cos((a - PI * 0.25) * 4.0), 0.0), 3.0) + 0.07 * cos(a * 2.0))
		pts.append(at_ + turn * Vector3(cos(a) * r, 0.0, sin(a) * r * 1.2))
	for i in n:
		gb.tri(&"oxhide", at_, pts[(i + 1) % n], pts[i], col, false)


## Palisade, the bier under the eaves, and the old man's wagon.
func _yard(gb: GeoBuilder) -> void:
	var stake := Color(0.45, 0.36, 0.27)
	for i in 84:
		var k := i / 84.0
		var a := lerpf(-0.75, PI + 0.75, k)
		var p := Vector3(cos(a) * 12.0, 0.0, 4.0 + sin(a) * 13.0)
		if absf(a - PI * 0.5) < 0.13:
			continue
		gb.cylinder(&"wood", p + Vector3(0, -0.2, 0), 0.09, 0.075, 2.1 + 0.25 * sin(i * 7.0), 6, stake.darkened(0.14 * fposmod(i * 0.618, 1.0)), i % 2 == 0)
	# The bier they laid him on, washed (24.587-590).
	var b: Vector3 = markers["bier"]
	var turn := Basis(Vector3.UP, 0.35)
	gb.box(&"wood", Transform3D(turn, b + Vector3(0, 0.5, 0)), Vector3(0.8, 0.07, 2.2), Color(0.55, 0.42, 0.3), true, 0)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			gb.box(&"wood", Transform3D(turn, b + turn * Vector3(sx * 0.34, 0.25, sz * 0.98)), Vector3(0.08, 0.5, 0.08), Color(0.5, 0.38, 0.27), false, 0)
	gb.box(&"cloth", Transform3D(turn, b + Vector3(0, 0.55, 0)), Vector3(0.9, 0.04, 2.26), Color(0.46, 0.4, 0.5), false, 0)
	# The wagon: four wheels, a wicker body, room for a man at full length.
	var w: Vector3 = markers["wagon"]
	var ash := Color(0.62, 0.5, 0.36)
	gb.box(&"wood", Transform3D(Basis.IDENTITY, w + Vector3(0, 0.78, 0)), Vector3(1.25, 0.07, 2.7), ash, true, 0)
	for sx: float in [-1.0, 1.0]:
		for i in 12:
			gb.cylinder(&"wood", w + Vector3(sx * 0.6, 0.8, -1.28 + i * 0.233), 0.018, 0.016, 0.42, 5, ash.darkened(0.1 * (i % 3)))
		for y: float in [0.92, 1.05, 1.18]:
			gb.box(&"wood_pale", Transform3D(Basis.IDENTITY, w + Vector3(sx * 0.6, y, 0)), Vector3(0.03, 0.05, 2.66), Color.WHITE, false, 0)
		for sz: float in [-0.85, 0.85]:
			var hub := w + Vector3(sx * 0.78, 0.48, sz)
			for i in 20:
				var a := TAU * (i + 0.5) / 20.0
				gb.box(&"wood", Transform3D(Basis(Vector3.RIGHT, a), hub + Vector3(0, cos(a), sin(a)) * 0.44), Vector3(0.07, 0.09, 0.145), ash.darkened(0.12), false, 0)
			for i in 2:
				gb.box(&"wood", Transform3D(Basis(Vector3.RIGHT, PI * 0.5 * i + 0.3), hub), Vector3(0.05, 0.9, 0.06), ash.darkened(0.12), false, 0)
			gb.cylinder(&"wood_dark", hub + Vector3(0, -0.07, 0), 0.08, 0.08, 0.14, 8)
	gb.box(&"cloth", Transform3D(Basis.IDENTITY, w + Vector3(0, 0.83, 0)), Vector3(1.12, 0.04, 2.5), Color(0.62, 0.55, 0.42), false, 0)
	_log(gb, w + Vector3(0, 0.66, 1.3), w + Vector3(0, 0.9, 3.9), 0.045, ash)
	gb.box(&"wood", Transform3D(Basis.IDENTITY, w + Vector3(0, 0.98, 3.7)), Vector3(1.5, 0.08, 0.08), ash, false, 0)
	# Torch posts at the gate of the yard and by the door.
	for p: Vector3 in [Vector3(-2.3, 0, 15.6), Vector3(2.3, 0, 15.6), Vector3(-1.8, 0, FRONT + 0.7)]:
		gb.cylinder(&"wood_dark", p, 0.05, 0.045, 1.75, 7, Color.WHITE, true)
		gb.lathe(&"bronze_dull", Transform3D(Basis.IDENTITY, p + Vector3(0, 1.72, 0)), PackedVector2Array([Vector2(0.04, 0.0), Vector2(0.11, 0.08), Vector2(0.12, 0.13)]), 10)


## The arms of Hephaestus, on a post where he can see them.
func _arms() -> void:
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	gb.cylinder(&"wood_dark", Vector3.ZERO, 0.05, 0.045, 1.7, 7)
	var post := MeshInstance3D.new()
	post.mesh = gb.build_mesh(Mats.all_local())
	add_child(post)
	post.position = Vector3(-3.1, FLOOR, -2.6)
	var shield := MeshInstance3D.new()
	shield.mesh = Gear.shield_mesh("hephaestus", Color(0.4, 0.26, 0.16), Mats.all_local())
	post.add_child(shield)
	shield.position = Vector3(0.12, 0.72, 0.14)
	shield.rotation = Vector3(-0.16, PI + 0.9, 0.0)
	var spear := MeshInstance3D.new()
	spear.mesh = Gear.weapon_mesh("spear", Mats.all_local())
	add_child(spear)
	spear.position = Vector3(-3.5, FLOOR + 1.2, -1.5)
	spear.rotation = Vector3(PI * 0.5 - 0.1, 0.0, 0.08)


func _fires() -> void:
	var hearth := Fire.new(0.4, true, not Game.lite)
	hearth.position = (markers["hearth"] as Vector3) + Vector3(0, 0.22, 0)
	add_child(hearth)
	fires.append(hearth)
	for p: Vector3 in [Vector3(-2.3, 1.88, 15.6), Vector3(2.3, 1.88, 15.6), Vector3(-1.8, 1.88, FRONT + 0.7)]:
		var torch := Fire.new(0.13)
		torch.position = p
		add_child(torch)
		fires.append(torch)
	# What the fire throws back off the logs and the thatch, so that a face
	# turned from it is dim and not lost.
	var bounce := OmniLight3D.new()
	bounce.light_color = Color(0.86, 0.72, 0.6)
	bounce.light_energy = 0.55
	bounce.light_specular = 0.0
	bounce.omni_range = 8.0
	bounce.omni_attenuation = 0.6
	bounce.position = Vector3(0.0, FLOOR + 2.3, (BACK + FRONT) * 0.5 - 0.8)
	add_child(bounce)


## The rest of the camp, in the dark: huts, black ships drawn up, a few fires.
func _camp() -> void:
	var huts: Array[Transform3D] = []
	var ships: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 24
	for i in 11:
		var a := lerpf(-0.5, PI + 0.5, i / 10.0) + rng.randf_range(-0.08, 0.08)
		var r := rng.randf_range(24.0, 36.0)
		huts.append(_stand(Vector3(cos(a) * r, 0, 4.0 + sin(a) * r), rng.randf_range(0.0, TAU)))
	for i in 7:
		ships.append(_stand(Vector3(-46.0 + i * 15.0, 0, -34.0 + rng.randf_range(-3.0, 3.0)), PI + rng.randf_range(-0.06, 0.06)))
	Props._multimesh(self, Props.hut_mesh(), huts, "Huts")
	Props._multimesh(self, Props.ship_mesh(false), ships, "Ships")
	for p: Vector3 in [Vector3(-17, 0, 22), Vector3(20, 0, 17), Vector3(2, 0, 31)]:
		var f := Fire.new(0.3, true)
		f.position = _stand(p, 0.0).origin + Vector3(0, 0.15, 0)
		add_child(f)
		fires.append(f)


## A thing standing on the plain at [param p] (local), turned by [param yaw].
func _stand(p: Vector3, yaw: float) -> Transform3D:
	var w := global_transform * p
	p.y = TroyLayout.height(w.x, w.z) - global_position.y
	return Transform3D(Basis(Vector3.UP, yaw), p)
