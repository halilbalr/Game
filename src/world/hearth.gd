class_name Hearth
extends Node3D
## A fire that burns something: billets laid in to the middle, black and
## glowing where they burn and pale with bark at the other end, on a bed of
## embers and ash, in a ring of field stones. [method burn] lights it.

## The stones of the ring, blackened a little on this place.
const STONES := {"tone": Color(0.40, 0.37, 0.33), "dust": Color(0.10, 0.09, 0.08), "dust_amount": 0.45}

var radius: float = 0.6


## [param r] is the ring's own radius (m); [param billets] how many lie in it.
func _init(r: float = 0.6, billets: int = 6, ring: bool = true, salt: float = 3.0) -> void:
	name = "Hearth"
	radius = r
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	_ash(gb, salt)
	for i in billets:
		_billet(gb, i, billets, salt)
	gb.commit(self, Mats.all())
	if ring:
		_ring(salt)


## Lights it: flames of [param size] over the billets.
func burn(size: float, smoke: bool = true, shadows: bool = false) -> Fire:
	var fire := Fire.new(size, smoke, shadows)
	fire.position.y = radius * 0.16
	add_child(fire)
	# (From among the flames, not from the ground under them.)
	fire.light.position.y = maxf(fire.light.position.y, radius * 1.1)
	return fire


## The bed: ash heaped in the ring, with coals glowing through it.
func _ash(gb: GeoBuilder, salt: float) -> void:
	var wide := radius * 0.95
	var heap := func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var r := wide * v
		var lump := 0.025 * Sculpt.noise(floorf(u * 20.0), floorf(v * 7.0) + salt)
		return Vector3(cos(a) * r, 0.012 + (0.07 * radius + lump) * (1.0 - v * v), sin(a) * r)
	var grey := func(u: float, v: float) -> Color:
		var n := Sculpt.noise(floorf(u * 40.0), floorf(v * 14.0) + salt)
		return Color(0.055, 0.05, 0.048).lerp(Color(0.32, 0.3, 0.28), 0.65 * n * smoothstep(0.2, 0.9, v))
	Sculpt.grid(gb, &"tint", 30, 8, heap, grey, true, Vector3(0.0, -3.0, 0.0))
	for i in 26:
		var a := Sculpt.noise(i, salt + 11.0) * TAU
		var r := wide * 0.62 * sqrt(Sculpt.noise(i, salt + 12.0))
		var big := 0.035 + 0.035 * Sculpt.noise(i, salt + 13.0)
		var turn := Basis(Vector3(Sculpt.noise(i, 14.0) - 0.5, 1.0, Sculpt.noise(i, 15.0) - 0.5).normalized(), a * 3.0)
		_coal(gb, &"ember" if i % 3 != 0 else &"tint", Transform3D(turn, Vector3(cos(a) * r, 0.02 + 0.07 * radius * (1.0 - r / wide), sin(a) * r)),
			Vector3(big * 1.4, big * 0.9, big), i + salt, Color(0.05, 0.045, 0.04) if i % 3 == 0 else Color.WHITE)


## A lump of charcoal, [param size] across, broken as it burned.
static func _coal(gb: GeoBuilder, stuff: StringName, xf: Transform3D, size: Vector3, salt: float, col: Color) -> void:
	var lump := func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var out := sin(v * PI) * (0.72 + 0.5 * Sculpt.noise(fposmod(floorf(u * 6.0 + 0.5), 6.0), floorf(v * 3.0) + salt))
		return xf * (Vector3(cos(a) * out, -cos(v * PI) * (0.8 + 0.3 * Sculpt.noise(fposmod(floorf(u * 3.0), 3.0), salt + 4.0)), sin(a) * out) * size * 0.5)
	Sculpt.grid(gb, stuff, 6, 4, lump, col, true, xf.origin)


## Billet [param i] of [param n]: from the ring in to the middle, and up on
## those before it.
func _billet(gb: GeoBuilder, i: int, n: int, salt: float) -> void:
	var a := TAU * i / n + 0.5 * Sculpt.noise(i, salt + 1.0)
	var out := Vector3(cos(a), 0.0, sin(a))
	var thick := radius * (0.085 + 0.04 * Sculpt.noise(i, salt + 2.0))
	var from := out * radius * (0.86 + 0.14 * Sculpt.noise(i, salt + 3.0)) + Vector3(0.0, thick * 0.9, 0.0)
	var to := out * radius * -0.12 + Vector3(0.0, radius * (0.26 + 0.05 * i), 0.0)
	var way := to - from
	var long := way.length()
	var xf := Transform3D(Basis(Quaternion(Vector3.UP, way.normalized())), from)
	var bark := Color(0.34, 0.25, 0.17).darkened(0.25 * Sculpt.noise(i, salt + 4.0))
	var skin := func(u: float, v: float) -> Color:
		var rough := Sculpt.noise(floorf(u * 9.0), floorf(v * 5.0) + i)
		return bark.darkened(0.35 * rough).lerp(Color(0.022, 0.019, 0.018), smoothstep(0.3, 0.55, v + 0.1 * rough))
	Sculpt.lathe(gb, &"hide", xf, PackedVector2Array([Vector2(0.0, 0.0), Vector2(thick * 0.96, 0.0), Vector2(thick, long * 0.08),
		Vector2(thick * 1.04, long * 0.4), Vector2(thick * 0.9, long * 0.7), Vector2(thick * 0.72, long * 0.95), Vector2(0.0, long)]), 11, skin, 1.0, 3)
	# The sawn end, and the burning one.
	Sculpt.lathe(gb, &"hide", xf * Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0.0, 0.004, 0.0)), PackedVector2Array([
		Vector2(thick * 0.9, 0.0), Vector2(0.0, 0.006)]), 11, Color(0.6, 0.47, 0.3), 1.0, 1)
	for k in 3:
		var turn := TAU * (k / 3.0 + Sculpt.noise(i, k + salt))
		var at := long * (0.62 + 0.12 * k)
		gb.box(&"ember", xf * Transform3D(Basis(Vector3.UP, turn), Vector3(cos(turn) * thick * 0.78, at, -sin(turn) * thick * 0.78)),
			Vector3(thick * 0.32, long * 0.075, thick * 0.6), Color.WHITE, false, 0)


func _ring(salt: float) -> void:
	var stones: Array[Transform3D] = []
	var n := int(ceilf(TAU * radius / (0.3 + 0.12 * radius)))
	for i in n:
		var a := TAU * (i + 0.35 * Sculpt.noise(i, salt + 5.0)) / n
		var size := (0.62 + 0.3 * Sculpt.noise(i, salt + 6.0)) * (0.75 + 0.35 * radius)
		var turn := Basis(Vector3.UP, TAU * Sculpt.noise(i, salt + 7.0)).scaled(Vector3(size, size * 1.05, size))
		stones.append(Transform3D(turn, Vector3(cos(a), 0.0, sin(a)) * radius * 1.12))
	if not (Scans.wanted() and Scans.scatter(self, "field", stones, "Ring", 90.0, false, 0.0, STONES)):
		var gb := GeoBuilder.new()
		gb.chunk_size = 0.0
		for xf in stones:
			gb.frustum(&"limestone", xf, Vector2(0.46, 0.4), Vector2(0.32, 0.26), 0.26, Color(0.42, 0.39, 0.35))
		gb.commit(self, Mats.all())
