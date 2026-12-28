class_name Tools
extends RefCounted
## What a man works with who builds a raft and is wrecked on her: Calypso's
## great axe of bronze, a mallet and pegs, Ino's veil, a leafy bough, and
## leaves by the armful (Odyssey 5.234-261, 346, 482-493; 6.128); and the stake
## that put out the Cyclops' eye (9.319-328). Each is made once and kept.
##
## [codeblock]
## var axe := MeshInstance3D.new()
## axe.mesh = Tools.mesh(&"axe")      # its haft along -Z, gripped at the origin
## [/codeblock]

static var _made: Dictionary = {}


static func reset() -> void:
	_made.clear()


static func mesh(kind: StringName) -> ArrayMesh:
	var key := "%s%s" % [kind, Game.lite]
	if not _made.has(key):
		match kind:
			&"axe":
				_made[key] = _axe()
			&"mallet":
				_made[key] = _mallet()
			&"peg":
				_made[key] = _peg()
			&"veil":
				_made[key] = _veil(1.5, 0.62, 0.0)
			&"veil_flying":
				_made[key] = _veil(1.5, 0.62, 1.0)
			&"veil_bound":
				_made[key] = _bound_veil()
			&"bough":
				_made[key] = _bough()
			&"robe":
				_made[key] = _veil(1.5, 0.95, 0.35, Color(0.96, 0.84, 0.78), Color(0.78, 0.52, 0.2))
			&"stone":
				_made[key] = _stone()
			&"stake":
				_made[key] = _stake()
			&"pellet":
				_made[key] = _pellet()
			&"leaves":
				_made[key] = _armful(90, 0.19, 0.12)
			&"heap":
				_made[key] = _armful(420, 0.95, 0.42)
			_:
				push_error("Tools: nothing called %s" % kind)
				_made[key] = ArrayMesh.new()
	return _made[key]


## A fathom of green olive, barked and sharpened, charred toward its point,
## which glows from the fire. The point is at -X.
static func _stake() -> ArrayMesh:
	var w := Shipwright.new()
	var bare := Color(0.56, 0.45, 0.28, 0.0)
	var shaft := PackedVector3Array()
	for i in 9:
		# (No trunk of olive is straight.)
		var x := lerpf(1.0, -0.62, i / 8.0)
		shaft.append(Vector3(x, 0.018 * sin(x * 4.1), 0.014 * cos(x * 3.3)))
	w.rod(shaft, PackedFloat32Array([0.112, 0.122, 0.116, 0.12, 0.108, 0.104]), 14, bare)
	var last := shaft[-1]
	var point := Vector3(-1.05, 0.0, 0.0)
	w.rod(PackedVector3Array([last, last.lerp(point, 0.35), last.lerp(point, 0.7)]), PackedFloat32Array([0.1045, 0.08, 0.046]), 14, Color(0.13, 0.095, 0.07, 0.0))
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	Sculpt.lathe(gb, &"ember", Transform3D(Basis(Vector3(0, 0, 1), PI * 0.5), Vector3.ZERO), PackedVector2Array([Vector2(0.056, 0.88), Vector2(0.03, 0.98), Vector2(0.0, 1.06)]), 10, Color.WHITE, 1.0, 3)
	return _join(w.mesh(), gb.build_mesh(Mats.all()), null)


static func _bare(c: Color) -> Color:
	return Color(c.r, c.g, c.b, 0.0)


static func _join(to: ArrayMesh, more: ArrayMesh, mat: Material) -> ArrayMesh:
	for i in more.get_surface_count():
		to.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, more.surface_get_arrays(i))
		to.surface_set_material(to.get_surface_count() - 1, mat if mat != null else more.surface_get_material(i))
	return to


## "A great axe, well fitted to the hands, bronze, sharpened on both sides,
## with a fine olive-wood handle, close set" (5.234-236).
static func _axe() -> ArrayMesh:
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	# Two blades from one socket, flaring to their edges.
	for way: float in [-1.0, 1.0]:
		var blade := func(u: float, v: float) -> Vector3:
			var out := lerpf(0.018, 0.158, v)
			var half := lerpf(0.027, 0.085, pow(v, 1.7))
			var a := u * TAU
			var thick := lerpf(0.021, 0.0012, pow(v, 0.8))
			# The edge is an arc, its horns drawn back a little.
			var across := cos(a)
			return Vector3(sin(a) * thick, way * (out - 0.021 * across * across * v), -0.69 + across * half)
		var worn := func(_u: float, v: float) -> Color:
			return Color(0.95, 0.9, 0.82).lerp(Color(1.22, 1.16, 1.04), smoothstep(0.82, 0.95, v))
		Sculpt.grid(gb, &"bronze", 22, 9, blade, worn, true, Vector3(0, way * 0.08, -0.69))
	Sculpt.lathe(gb, &"bronze", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0, -0.69)), PackedVector2Array([Vector2(0.021, -0.036),
		Vector2(0.028, -0.03), Vector2(0.027, 0.0), Vector2(0.028, 0.03), Vector2(0.021, 0.036)]), 14, Color(0.92, 0.87, 0.8))
	var out_mesh := gb.build_mesh(Mats.all_local())
	var w := Shipwright.new()
	var olive := _bare(Color(0.50, 0.35, 0.19))
	w.rod(PackedVector3Array([Vector3(0, -0.012, 0.16), Vector3(0, -0.008, 0.08), Vector3(0, 0.004, -0.2), Vector3(0, 0.002, -0.5), Vector3(0, 0, -0.76)]),
		PackedFloat32Array([0.021, 0.0165, 0.0165, 0.0155, 0.0175]), 11, olive)
	return _join(out_mesh, w.mesh(), Shipwright.material())


static func _mallet() -> ArrayMesh:
	var w := Shipwright.new()
	w.rod(PackedVector3Array([Vector3(0, 0, 0.13), Vector3(0, 0, -0.27)]), PackedFloat32Array([0.0165, 0.0145]), 9, _bare(Color(0.50, 0.36, 0.2)))
	w.rod(PackedVector3Array([Vector3(0, -0.105, -0.25), Vector3(0, -0.095, -0.25), Vector3(0, 0.0, -0.25), Vector3(0, 0.095, -0.25), Vector3(0, 0.105, -0.25)]),
		PackedFloat32Array([0.045, 0.052, 0.056, 0.052, 0.045]), 14, _bare(Color(0.36, 0.25, 0.15)))
	return w.mesh()


## A peg of oak, standing up its own length out of the hole.
static func _peg() -> ArrayMesh:
	var w := Shipwright.new()
	w.rod(PackedVector3Array([Vector3(0, -0.08, 0), Vector3(0, 0.0, 0), Vector3(0, 0.082, 0), Vector3(0, 0.088, 0)]), PackedFloat32Array([0.019, 0.021, 0.023, 0.019]), 9,
		_bare(Color(0.60, 0.44, 0.25)))
	return w.mesh()


## The stone Diomedes throws, two hands' width across.
static func _pellet() -> ArrayMesh:
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	Sculpt.grid(gb, &"tint", 10, 8, func(u: float, v: float) -> Vector3:
		var th := PI * v
		return Vector3(sin(th) * cos(u * TAU), -cos(th), sin(th) * sin(u * TAU)) * 0.013 * (1.0 + 0.2 * sin(u * TAU * 2.0) * sin(th)),
		Color(0.6, 0.43, 0.19), true)
	return gb.build_mesh(Mats.all_local())


static func _stone() -> ArrayMesh:
	var whole: Mesh = Boulder.mesh(3)
	var skin: Material = Mats.all_local()[&"limestone"]
	# A photoscanned one of the plain, where those are drawn.
	var field := Scans.sets("field") if Scans.wanted() else ([] as Array[String])
	if not field.is_empty():
		whole = Scans.mesh(field[0])
		skin = Scans.material(field[0], Scans.PLAIN)
	var box := whole.get_aabb()
	var k := Vector3(0.42, 0.33, 0.36) / box.size.max(Vector3.ONE * 0.001)
	var st := SurfaceTool.new()
	st.append_from(whole, 0, Transform3D(Basis.from_scale(k), -box.get_center() * k))
	var out := st.commit()
	out.surface_set_material(0, skin)
	return out


## Ino's veil: a length of stuff as thin as spray, [param long] by [param
## wide] metres, dyed [param dye] with an edge of [param edge]. Held between two hands it is gathered along X and hangs in
## folds; let go ([param loose] 1) it flies out on the air.
static func _veil(long: float, wide: float, loose: float, dye := Color(0.80, 0.90, 0.92), edge := Color(0.24, 0.50, 0.58)) -> ArrayMesh:
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	var fall := func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * lerpf(0.62, long, loose)
		var fold := sin(u * TAU * 6.0 + v * 1.3) * lerpf(0.022, 0.05, loose) * (0.35 + v)
		var sag := 0.05 * (1.0 - pow(absf(u - 0.5) * 2.0, 2.0))
		if loose > 0.5:
			return Vector3(x, 0.14 * sin(u * 5.0 + v * 2.0) + 0.1 * v, (v - 0.5) * wide + fold)
		# Past his hands the ends hang free.
		var end := smoothstep(0.38, 0.5, absf(u - 0.5))
		return Vector3(x * (1.0 - 0.16 * end), -sag - v * wide * (0.62 + 0.3 * end + 0.08 * sin(u * 9.0)), fold + 0.03 * v * sin(u * 4.0))
	var tone := func(u: float, v: float) -> Color:
		var hem := smoothstep(0.93, 0.97, v) + smoothstep(0.07, 0.03, v)
		return dye.lerp(edge, 0.8 * clampf(hem, 0.0, 1.0)).darkened(0.08 * sin(u * TAU * 6.0) * v + 0.08)
	Sculpt.grid(gb, &"wool_2s", 60 if not Game.lite else 36, 12 if not Game.lite else 7, fall, tone, false, Vector3(0, 0, 2))
	return gb.build_mesh(Mats.all_local())


## The veil bound under a man's arms: two turns of it round him, knotted on
## the breastbone, its two ends hanging. In the space of his chest joint
## (see [method Humanoid.attach]).
static func _bound_veil() -> ArrayMesh:
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	const HALF := Vector2(0.183, 0.142)
	const MID := Vector3(0.0, 0.225, 0.006)
	var band := func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var gather := 0.45 + 0.55 * smoothstep(0.0, 0.7, absf(wrapf(a, -PI, PI)))
		var ruck := 0.006 * sin(v * PI * 5.0 + sin(a * 3.0) * 1.2) * gather
		var bulge := 0.009 * sin(v * PI)
		var y := (v - 0.5) * 0.115 * gather + 0.012 * sin(a * 2.0 + 0.6)
		return MID + Vector3(sin(a) * (HALF.x + bulge + ruck), y, -cos(a) * (HALF.y + bulge + ruck))
	var tone := func(_u: float, v: float) -> Color:
		var hem := smoothstep(0.86, 0.94, v) + smoothstep(0.14, 0.06, v)
		return Color(0.80, 0.90, 0.92).lerp(Color(0.24, 0.50, 0.58), 0.7 * clampf(hem, 0.0, 1.0)).darkened(0.10 + 0.10 * sin(v * PI * 5.0))
	Sculpt.grid(gb, &"wool_2s", 44 if not Game.lite else 26, 10 if not Game.lite else 6, band, tone, true, MID)
	var pale := Color(0.72, 0.82, 0.85)
	var front := MID + Vector3(0.0, 0.0, -HALF.y - 0.016)
	Sculpt.lathe(gb, &"wool_2s", Transform3D(Basis(Vector3(0, 0, 1), 0.3) * Basis.from_scale(Vector3(1.0, 1.0, 0.7)), front + Vector3(0, -0.028, 0)),
		PackedVector2Array([Vector2(0.004, 0.0), Vector2(0.022, 0.008), Vector2(0.028, 0.026), Vector2(0.022, 0.046), Vector2(0.004, 0.054)]), 12, pale)
	for side: float in [-1.0, 1.0]:
		var end := func(u: float, v: float) -> Vector3:
			var x := (u - 0.5) * lerpf(0.026, 0.088, v)
			return front + Vector3(side * (0.008 + 0.055 * v) + x, -0.012 - v * (0.20 if side > 0.0 else 0.245), 0.004 - 0.012 * v + 0.009 * sin(u * 9.0 + v * 4.0))
		var dye := func(_u: float, v: float) -> Color:
			return Color(0.80, 0.90, 0.92).lerp(Color(0.24, 0.50, 0.58), 0.8 * smoothstep(0.88, 0.93, v)).darkened(0.1)
		Sculpt.grid(gb, &"wool_2s", 7, 10, end, dye, false, front + Vector3(0, 0, 2))
	return gb.build_mesh(Mats.all_local())


## A young branch of olive, thick with leaf, gripped at its broken foot
## (the origin) and going away along -Z.
static func _bough() -> ArrayMesh:
	var away := Basis(Vector3.RIGHT, -PI * 0.5)
	var w := Shipwright.new()
	var bark := _bare(Color(0.27, 0.23, 0.18))
	var stem := PackedVector3Array([Vector3(0, -0.09, 0), Vector3(0.005, 0.1, -0.01), Vector3(-0.02, 0.34, -0.03), Vector3(0.02, 0.62, -0.02)])
	for i in stem.size():
		stem[i] = away * stem[i]
	w.rod(stem, PackedFloat32Array([0.013, 0.0115, 0.008, 0.003]), 7, bark)
	var cards := Arbor.Cards.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 611
	for i in 46 if not Game.lite else 28:
		var t := rng.randf_range(0.12, 1.0)
		var foot := away * Vector3(0.02 * sin(t * 4.0), t * 0.62, -0.02)
		var a := i * 2.4
		var out := away * Vector3(cos(a), rng.randf_range(0.25, 0.9), sin(a)).normalized()
		if i % 3 == 0:
			w.rod(PackedVector3Array([foot, foot + out * 0.16]), PackedFloat32Array([0.004, 0.0015]), 5, bark)
			foot += out * 0.12
		var tone := rng.randf_range(0.8, 1.25)
		cards.sprig(foot, out, (away * Vector3(-sin(a), 0.4, cos(a))).normalized(), rng.randf_range(0.17, 0.27), 0, Color(0.115 * tone, 0.145 * tone, 0.085 * tone, 0.9),
			(out + Vector3(0, 0.3, 0)).normalized(), away * Vector3(0, -0.1, 0), rng.randf(), 0.6, 0, 1)
	var made := w.mesh()
	cards.surface(made, Arbor.leaf_material())
	return made


## [param n] fallen leaves lying together, [param r] metres round and
## [param high] in the middle, brown and grey.
static func _armful(n: int, r: float, high: float) -> ArrayMesh:
	var cards := Arbor.Cards.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 487 + n
	for i in int(n * (0.5 if Game.lite else 1.0)):
		var a := rng.randf() * TAU
		var off := sqrt(rng.randf())
		var y := high * (1.0 - off * off) * rng.randf_range(0.45, 1.0)
		var foot := Vector3(cos(a) * off * r, y, sin(a) * off * r)
		var way := Vector3(rng.randfn(), rng.randf_range(-0.12, 0.3), rng.randfn()).normalized()
		var tone := rng.randf_range(0.7, 1.3)
		var dry := Color(0.20, 0.125, 0.06) if rng.randf() < 0.7 else Color(0.16, 0.145, 0.085)
		var size := rng.randf_range(0.12, 0.2) * (1.0 if r < 0.4 else 1.35)
		cards.sprig(foot - way * size * 0.5, way, Vector3(rng.randfn() * 0.35, 1.0, rng.randfn() * 0.35).normalized(), size, [0, 1, 0][i % 3],
			Color(dry.r * tone, dry.g * tone, dry.b * tone, 0.5 + 0.5 * y / high), Vector3(rng.randfn() * 0.4, 1.0, rng.randfn() * 0.4).normalized(),
			Vector3(0, -0.05, 0), rng.randf(), 0.05, 0, 1)
	var made := ArrayMesh.new()
	cards.surface(made, Arbor.leaf_material())
	return made
