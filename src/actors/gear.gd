class_name Gear
extends RefCounted
## Mesh builders for Late Bronze Age arms: spears, swords, daggers and shields.
## Weapons lie along local -Z with the grip at the origin; shields face -Z.
## [param mats] maps material names to materials so the same shapes serve
## both world figures and the first-person view model.

const WOOD := Color(0.42, 0.29, 0.16)
const GRIP := Color(0.16, 0.10, 0.07)
const TANNED := Color(0.27, 0.17, 0.1)

static var _cache: Dictionary = {}


static func _new_builder() -> GeoBuilder:
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	return gb


## Basis whose local +Y points along world -Z: turns an upright lathe into a
## forward-pointing one.
static func _forward_basis() -> Basis:
	return Basis(Vector3.RIGHT, -PI * 0.5)


## Half the length of the bow from tip to tip, and how far its tips stand
## back toward the string from the grip at rest.
const BOW_HALF := 0.62
const BOW_TIP_Z := 0.12


## How far the point of the long pike is from the hand that thrusts it (m).
const PIKE_AHEAD := 3.95
## Where along a torch, from the hand, its flame burns (m ahead).
const TORCH_FLAME := 0.56


## The bronze head of the long pike, its socket's mouth at [param at] along
## its shaft (Z) and the leaf ahead of it.
static func _pike_head(gb: GeoBuilder, fwd: Basis, at: float) -> void:
	Sculpt.lathe_hard(gb, &"bronze", Transform3D(fwd, Vector3(0, 0, at + 0.09)), PackedVector2Array([Vector2(0.024, 0.0),
		Vector2(0.021, 0.014), Vector2(0.0175, 0.17)]), 10)
	var leaf := PackedVector2Array([Vector2(0.013, 0.0), Vector2(0.044, 0.09), Vector2(0.038, 0.21), Vector2(0.017, 0.36), Vector2(0.0, 0.42)])
	Sculpt.lathe(gb, &"bronze", Transform3D(fwd, Vector3(0, 0, at - 0.02)), leaf, 12, Color.WHITE, 0.16)
	Sculpt.lathe(gb, &"bronze", Transform3D(fwd, Vector3(0, 0, at - 0.02)), PackedVector2Array([Vector2(0.013, 0.0),
		Vector2(0.01, 0.2), Vector2(0.0, 0.4)]), 6, Color.WHITE, 1.0, 1)


## A weapon mesh by id ("spear", "spear_long", "sword", "dagger", "arrow"
## along -Z like the rest; "bow" upright along +Y, its grip at the origin and
## the string's side toward +Z).
static func weapon_mesh(kind: String, mats: Dictionary, cache_key: String = "world") -> ArrayMesh:
	var key := "w:%s:%s" % [kind, cache_key]
	if _cache.has(key):
		return _cache[key]
	# Rounded as finely as the hands that hold it (see Sculpt.body).
	var was_body := Sculpt.body
	Sculpt.body = Sculpt.hero if cache_key.begins_with("view") else Sculpt.crowd
	var gb := _new_builder()
	var fwd := _forward_basis()
	match kind:
		"spear", "spear_long":
			var length := 2.9 if kind == "spear_long" else 2.3
			var butt := 0.85
			var tip_z := butt - length
			# Ash shaft, a little thicker at the grip, with the grain running along it.
			var grain := func(u: float, v: float) -> Color:
				return WOOD.darkened(0.25 * Sculpt.noise(floorf(u * 9.0), floorf(v * 5.0)))
			Sculpt.lathe(gb, &"hide", Transform3D(fwd, Vector3(0, 0, butt)), PackedVector2Array([Vector2(0.0135, 0.0), Vector2(0.016, length * 0.3),
				Vector2(0.0155, length * 0.6), Vector2(0.0135, length)]), 8, grain, 1.0, 4)
			# Leaf-shaped bronze head with a midrib, on a socket.
			Sculpt.lathe_hard(gb, &"bronze", Transform3D(fwd, Vector3(0, 0, tip_z + 0.07)), PackedVector2Array([Vector2(0.0205, 0.0),
				Vector2(0.0185, 0.012), Vector2(0.015, 0.11)]), 8)
			var leaf := PackedVector2Array([Vector2(0.011, 0.0), Vector2(0.036, 0.075), Vector2(0.031, 0.16), Vector2(0.013, 0.27), Vector2(0.0, 0.315)])
			Sculpt.lathe(gb, &"bronze", Transform3D(fwd, Vector3(0, 0, tip_z - 0.02)), leaf, 10, Color.WHITE, 0.16)
			Sculpt.lathe(gb, &"bronze", Transform3D(fwd, Vector3(0, 0, tip_z - 0.02)), PackedVector2Array([Vector2(0.011, 0.0),
				Vector2(0.008, 0.15), Vector2(0.0, 0.3)]), 6, Color.WHITE, 1.0, 1)
			# Butt spike, the sauroter.
			Sculpt.lathe(gb, &"bronze", Transform3D(fwd, Vector3(0, 0, butt)), PackedVector2Array([Vector2(0.0, -0.14), Vector2(0.012, -0.04),
				Vector2(0.017, 0.0), Vector2(0.015, 0.03)]), 8, Color.WHITE, 1.0, 2)
			if kind == "spear_long":
				# The ring of gold that held Hector's spearhead (Iliad 6.320).
				Sculpt.lathe_hard(gb, &"gold", Transform3D(fwd, Vector3(0, 0, tip_z + 0.1)), PackedVector2Array([Vector2(0.019, 0.0),
					Vector2(0.023, 0.012), Vector2(0.023, 0.03), Vector2(0.019, 0.04)]), 8)
		"pike", "pike_cut":
			# The long pike for fighting from the ships, "jointed with rings, of
			# two and twenty cubits" (Iliad 15.677-678), here a man's three
			# lengths: ash scarfed in lengths under bands of bronze. Cut, it is
			# what Hector's sword left Ajax: a shaft without a point (16.114-118).
			var cut := kind == "pike_cut"
			var butt := 1.15
			var tip_z := -PIKE_AHEAD if not cut else -PIKE_AHEAD + 0.62
			var long := butt - tip_z
			var grain := func(u: float, v: float) -> Color:
				var worn := smoothstep(0.35, 0.0, absf(v * long - butt - 0.25))
				var wood := WOOD.lightened(0.06).darkened(0.25 * Sculpt.noise(floorf(u * 9.0), floorf(v * 9.0)) + 0.16 * worn)
				return wood.lerp(Color(0.72, 0.6, 0.42), smoothstep(0.992, 1.0, v)) if cut else wood
			var line := PackedVector2Array([Vector2(0.017, 0.0), Vector2(0.021, long * 0.2), Vector2(0.021, long * 0.45),
				Vector2(0.019, long * 0.75), Vector2(0.0165, long)])
			if cut:
				line.append(Vector2(0.0, long - 0.03))
			Sculpt.lathe(gb, &"hide", Transform3D(fwd, Vector3(0, 0, butt)), line, 10, grain, 1.0, 5)
			# The rings over its scarfs, two and two.
			for z: float in [-0.95, -1.3, -2.35, -2.7]:
				Sculpt.lathe_hard(gb, &"bronze", Transform3D(fwd, Vector3(0, 0, z)), PackedVector2Array([Vector2(0.0205, 0.0),
					Vector2(0.0245, 0.006), Vector2(0.0245, 0.045), Vector2(0.0205, 0.051)]), 10)
			# Its foot shod with bronze.
			Sculpt.lathe(gb, &"bronze", Transform3D(fwd, Vector3(0, 0, butt)), PackedVector2Array([Vector2(0.0, -0.05), Vector2(0.015, -0.03),
				Vector2(0.021, 0.0), Vector2(0.0195, 0.09)]), 9, Color.WHITE, 1.0, 2)
			if not cut:
				_pike_head(gb, fwd, tip_z)
		"pike_head":
			# What flew from it: the bronze, with a hand's breadth of the ash.
			Sculpt.lathe(gb, &"hide", Transform3D(fwd, Vector3(0, 0, 0.32)), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.0165, 0.0),
				Vector2(0.0165, 0.24)]), 10, func(_u: float, v: float) -> Color: return Color(0.72, 0.6, 0.42) if v < 0.1 else WOOD, 1.0, 1)
			_pike_head(gb, fwd, 0.0)
		"torch":
			# A brand of pitch pine to burn the ships with: gripped near its foot,
			# its head bound with tow and pitch.
			var burnt := func(_u: float, v: float) -> Color:
				return Color(0.4, 0.3, 0.19).lerp(Color(0.05, 0.04, 0.035), smoothstep(0.56, 0.7, v))
			Sculpt.lathe(gb, &"hide", Transform3D(fwd, Vector3(0, 0, 0.16)), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.017, 0.006),
				Vector2(0.02, 0.3), Vector2(0.024, 0.52), Vector2(0.04, 0.56), Vector2(0.046, 0.68), Vector2(0.034, 0.76), Vector2(0.0, 0.79)]), 9, burnt, 1.0, 3)
		"bow":
			# A composite bow of horn, wood and sinew, like the bow of Eurytus
			# that Iphitus gave Odysseus (Odyssey 21.11-38): the limbs sweep
			# back toward the string from a leather-bound grip, and the horn
			# tips curl forward again.
			var rings: Array = []
			for i in 13:
				var y := lerpf(-BOW_HALF, BOW_HALF, i / 12.0)
				var t := absf(y) / BOW_HALF
				var back := BOW_TIP_Z * (t * t * 1.3) - 0.05 * smoothstep(0.78, 1.0, t)
				# Closed at the tips.
				var w := lerpf(0.017, 0.006, t) if i > 0 and i < 12 else 0.001
				rings.append([y, w, w * 0.75, w * 0.75, 0.0, back, 2])
			var bow_col := func(_u: float, v: float) -> Color:
				var t := absf(v - 0.5) * 2.0
				if t < 0.1:
					return GRIP
				if t > 0.86:
					return Color(0.12, 0.1, 0.08)
				return Color(0.34, 0.21, 0.11).darkened(0.18 * Sculpt.noise(floorf(v * 24.0), 3.0))
			Sculpt.loft(gb, &"hide", Transform3D.IDENTITY, rings, 8, bow_col, 2)
		"arrow":
			# A reed shaft with a leaf-shaped bronze head and three vanes of feather.
			var nock := 0.36
			Sculpt.lathe(gb, &"hide", Transform3D(fwd, Vector3(0, 0, nock)), PackedVector2Array([Vector2(0.0, 0.0),
				Vector2(0.0045, 0.01), Vector2(0.005, 0.36), Vector2(0.0042, 0.72)]), 6, Color(0.62, 0.5, 0.3), 1.0, 2)
			Sculpt.lathe(gb, &"bronze", Transform3D(fwd, Vector3(0, 0, nock - 0.72)), PackedVector2Array([Vector2(0.006, 0.0),
				Vector2(0.013, 0.03), Vector2(0.009, 0.06), Vector2(0.0, 0.085)]), 6, Color.WHITE, 0.3, 2)
			for k in 3:
				var vane := Basis(Vector3(0, 0, 1), TAU * k / 3.0) * fwd
				Sculpt.lathe(gb, &"hide", Transform3D(vane, Vector3(0, 0, nock - 0.02)), PackedVector2Array([Vector2(0.0, 0.0),
					Vector2(0.013, 0.025), Vector2(0.011, 0.1), Vector2(0.0, 0.12)]), 4, Color(0.82, 0.78, 0.7), 0.12, 1)
		"sword", "dagger":
			var blade := 0.62 if kind == "sword" else 0.27
			var width := 0.03 if kind == "sword" else 0.022
			# Naue II: parallel-edged blade swelling slightly toward the
			# point. Rolled a quarter turn so the edge, not the flat, faces down.
			var edge := Basis(Vector3(0, 0, 1), PI * 0.5) * fwd
			var prof := PackedVector2Array([Vector2(width * 0.85, 0.0), Vector2(width * 0.8, blade * 0.45), Vector2(width, blade * 0.74),
				Vector2(width * 0.6, blade * 0.92), Vector2(0.0, blade)])
			Sculpt.lathe(gb, &"bronze", Transform3D(edge, Vector3(0, 0, -0.05)), prof, 10, Color.WHITE, 0.13)
			Sculpt.lathe(gb, &"bronze", Transform3D(edge, Vector3(0, 0, -0.05)), PackedVector2Array([Vector2(0.007, 0.0),
				Vector2(0.006, blade * 0.6), Vector2(0.0, blade * 0.9)]), 6, Color.WHITE, 1.0, 1)
			# Flanged hilt with grip plates and silver studs: Homer's "silver-studded sword".
			Sculpt.lathe(gb, &"bronze", Transform3D(Basis(Vector3(0, 0, 1), PI * 0.5), Vector3(0, 0, -0.045)), PackedVector2Array([Vector2(0.0, -0.046),
				Vector2(0.011, -0.04), Vector2(0.013, 0.0), Vector2(0.011, 0.04), Vector2(0.0, 0.046)]), 8, Color.WHITE, 0.9, 2)
			Sculpt.lathe(gb, &"hide", Transform3D(fwd, Vector3(0, 0, 0.07)), PackedVector2Array([Vector2(0.013, 0.0), Vector2(0.0165, 0.03),
				Vector2(0.0155, 0.075), Vector2(0.013, 0.115)]), 8, GRIP, 0.8, 2)
			for z: float in [-0.015, 0.02]:
				for sx: float in [-1.0, 1.0]:
					Sculpt.lathe(gb, &"silver", Transform3D(Basis(Vector3(0, 0, 1), -sx * PI * 0.5), Vector3(sx * 0.0125, 0, z)),
						PackedVector2Array([Vector2(0.006, 0.0), Vector2(0.004, 0.003), Vector2(0.0, 0.004)]), 6, Color.WHITE, 1.0, 1)
			Sculpt.lathe(gb, &"ivory", Transform3D(fwd, Vector3(0, 0, 0.078)), PackedVector2Array([Vector2(0.0, -0.024), Vector2(0.021, -0.012),
				Vector2(0.025, 0.004), Vector2(0.0, 0.02)]), 12, Color(0.78, 0.69, 0.52), 0.85)
	Sculpt.body = was_body
	var mesh := Sculpt.mesh_with_lods(gb, mats)
	_cache[key] = mesh
	return mesh


## Metres from the middle of a shield to its rim.
const SHIELD_RADIUS := {"round": 0.44, "round_great": 0.58, "hephaestus": 0.6, "tower": 0.6, "crescent": 0.37}


## A shield mesh by id ("round", "round_great", "tower", "crescent",
## "hephaestus").
static func shield_mesh(kind: String, hide: Color, mats: Dictionary, cache_key: String = "world") -> ArrayMesh:
	var key := "s:%s:%s:%s" % [kind, hide.to_html(false), cache_key]
	if _cache.has(key):
		return _cache[key]
	# Rounded as finely as the hands that hold it (see Sculpt.body).
	var was_body := Sculpt.body
	Sculpt.body = Sculpt.hero if cache_key.begins_with("view") else Sculpt.crowd
	var gb := _new_builder()
	var fwd := _forward_basis()
	var xf := Transform3D(fwd, Vector3.ZERO)
	match kind:
		"round", "round_great", "crescent":
			var r := 0.44
			if kind == "round_great":
				r = 0.58
			elif kind == "crescent":
				r = 0.37
			# Layers of ox-hide with the hair left on, gently domed, stitched in rings.
			var dome := PackedVector2Array([Vector2(r, 0.0), Vector2(r * 0.72, r * 0.075), Vector2(r * 0.36, r * 0.135), Vector2(0.0, r * 0.155)])
			var stitched := func(_u: float, v: float) -> Color:
				return hide.darkened(0.35) if absf(fposmod(v * 3.0 + 0.5, 1.0) - 0.5) < 0.035 and v < 0.8 else hide
			# A flat dome has no clear "middle" to face away from: say where behind is.
			var behind := Vector3(0, -1, 0)
			Sculpt.lathe(gb, &"oxhide", xf, dome, 30, stitched, 1.0, 4, behind)
			Sculpt.lathe_hard(gb, &"bronze", xf, PackedVector2Array([Vector2(r * 0.945, 0.024), Vector2(r + 0.006, 0.014), Vector2(r + 0.016, 0.0),
				Vector2(r + 0.006, -0.014), Vector2(r * 0.95, -0.016)]), 30)
			Sculpt.lathe(gb, &"bronze", xf, PackedVector2Array([Vector2(r * 0.27, r * 0.125), Vector2(r * 0.22, r * 0.15), Vector2(r * 0.2, r * 0.2),
				Vector2(r * 0.1, r * 0.262), Vector2(0.0, r * 0.285)]), 16, Color.WHITE)
			# Rivets holding the rim.
			for i in 12:
				var a := TAU * i / 12.0
				Sculpt.lathe(gb, &"bronze_dull", Transform3D(fwd, Vector3(cos(a) * r * 0.975, sin(a) * r * 0.975, -0.016)),
					PackedVector2Array([Vector2(0.011, 0.0), Vector2(0.008, 0.005), Vector2(0.0, 0.007)]), 6, Color.WHITE, 1.0, 1)
			if kind == "round_great":
				for ring: float in [0.48, 0.78]:
					var y := r * (0.15 - ring * ring * 0.11)
					Sculpt.lathe_hard(gb, &"bronze", xf, PackedVector2Array([Vector2(r * ring - 0.022, y - 0.002), Vector2(r * ring, y + 0.009),
						Vector2(r * ring + 0.022, y - 0.01)]), 30)
			_shield_back(gb, r * 0.96, r + 0.014, hide, 30)
		"hephaestus":
			_figured_shield(gb, hide)
		"tower":
			# The sakos: a tall body shield of hide on a curved frame, its top arched.
			var h := 1.28
			var w := 0.66
			var rad := w * 0.5 / sin(0.75)
			var face := func(u: float, v: float) -> Vector3:
				var a := lerpf(-0.75, 0.75, u)
				var arch := 0.1 * cos(a * 2.0) * smoothstep(0.75, 1.0, v)
				return Vector3(sin(a) * rad, (v - 0.5) * h + arch, -cos(a) * rad + rad * cos(0.75))
			var seams := func(u: float, v: float) -> Color:
				var seam := absf(fposmod(u * 3.0 + 0.5, 1.0) - 0.5) < 0.03 or absf(v - 0.5) < 0.012
				return hide.darkened(0.4) if seam else hide
			Sculpt.grid(gb, &"oxhide", 14, 14, face, seams, false, Vector3(0, 0, 1.0))
			_tower_back(gb, face, hide)
			for edge: float in [0.0, 1.0]:
				var band := func(u: float, v: float) -> Vector3:
					var q: Vector3 = face.call(u, lerpf(edge, 1.0 - edge, v * 0.035) if edge < 0.5 else 1.0 - v * 0.035)
					return q + Vector3(0, 0, -0.008)
				Sculpt.grid(gb, &"bronze", 14, 1, band, Color.WHITE, false, Vector3(0, 0, 1.0))
			for side: float in [0.0, 1.0]:
				var strip := func(u: float, v: float) -> Vector3:
					var q: Vector3 = face.call(lerpf(side, 1.0 - side, u * 0.04) if side < 0.5 else 1.0 - u * 0.04, v)
					return q + Vector3(0, 0, -0.008)
				Sculpt.grid(gb, &"bronze", 1, 14, strip, Color.WHITE, false, Vector3(0, 0, 1.0))
			Sculpt.lathe(gb, &"bronze", Transform3D(fwd, Vector3(0, 0.12, -0.115)), PackedVector2Array([Vector2(0.1, 0.0), Vector2(0.08, 0.03),
				Vector2(0.04, 0.062), Vector2(0.0, 0.07)]), 14, Color.WHITE)
	Sculpt.body = was_body
	var mesh := Sculpt.mesh_with_lods(gb, mats)
	_cache[key] = mesh
	return mesh


## How far the domed face of the shield of Achilles stands forward of its rim
## at [param q] of the way from the middle to the rim.
static func _dome(q: float) -> float:
	return 0.02 + 0.075 * (1.0 - q * q)


## The shield Hephaestus made for Achilles (Iliad 18.478-608): bronze, tin,
## silver and gold laid in bands about the middle. The sun with the moon and
## the stars; the city at peace, dancing hand in hand; the oxen at the plough
## and the vineyard, its fruit dark on silver poles; and Ocean's stream along
## the outermost rim.
static func _figured_shield(gb: GeoBuilder, hide: Color) -> void:
	var r: float = SHIELD_RADIUS["hephaestus"]
	var xf := Transform3D(_forward_basis(), Vector3.ZERO)
	var behind := Vector3(0, -1, 0)
	# The bands of the face, each of its own metal, from the rim inward.
	for band: Array in [[&"bronze_dull", 1.0, 0.86], [&"bronze", 0.86, 0.6], [&"silver", 0.6, 0.34], [&"bronze_dull", 0.34, 0.0]]:
		var face := PackedVector2Array()
		for i in 5:
			var q := lerpf(band[1], band[2], i / 4.0)
			face.append(Vector2(r * q, _dome(q)))
		Sculpt.lathe(gb, band[0], xf, face, 40, Color.WHITE, 1.0, 1, behind)
	# The threefold rim, and a gold ring between band and band.
	for ring: Array in [[1.0, 0.016, &"gold"], [0.955, 0.009, &"bronze"], [0.86, 0.01, &"gold"], [0.6, 0.01, &"gold"], [0.34, 0.01, &"gold"]]:
		var q: float = ring[0]
		var w: float = ring[1]
		var y := _dome(q)
		Sculpt.lathe(gb, ring[2], xf, PackedVector2Array([Vector2(r * q + w, y - 0.012), Vector2(r * q + w, y + 0.002),
			Vector2(r * q, y + w * 0.8), Vector2(r * q - w, y + 0.002), Vector2(r * q - w, y - 0.012)]), 40, Color.WHITE, 1.0, 2, behind)
	# The sun in the middle, his rays, and round him the moon and the stars.
	Sculpt.lathe(gb, &"gold", xf, PackedVector2Array([Vector2(0.075, 0.09), Vector2(0.066, 0.112), Vector2(0.04, 0.126), Vector2(0.0, 0.13)]), 20, Color.WHITE)
	for i in 14:
		_inlay(gb, &"gold", _on_face(TAU * i / 14.0, 0.175, r), [Vector2(-0.008, -0.026), Vector2(0.008, -0.026), Vector2(0.0, 0.026)], 0.005)
	for i in 9:
		var at := _on_face(TAU * (i + 0.5) / 9.0, 0.275, r)
		if i == 4:
			var moon: Array = []
			for k in 9:
				moon.append(Vector2(cos(-1.9 + k * 0.475), sin(-1.9 + k * 0.475)) * 0.017)
			for k in 7:
				moon.append(Vector2(-0.004, 0.0) + Vector2(cos(1.5 - k * 0.5), sin(1.5 - k * 0.5)) * 0.013)
			_inlay(gb, &"silver", at, moon, 0.006)
			continue
		var star: Array = []
		for k in 10:
			star.append(Vector2(sin(TAU * k / 10.0), cos(TAU * k / 10.0)) * (0.013 if k % 2 == 0 else 0.0055))
		_inlay(gb, &"silver", at, star, 0.005)
	# The dancers: men and women by turns, in a ring, their hands joined.
	var ring_of := 18
	for i in ring_of:
		var at := _on_face(TAU * i / ring_of, 0.468, r)
		var lift := 0.004 if i % 2 == 0 else -0.003
		var body: Array = [Vector2(-0.006, -0.012), Vector2(-0.016, -0.05), Vector2(0.016, -0.05), Vector2(0.006, -0.012), Vector2(0.012, 0.022), Vector2(-0.012, 0.022)]
		if i % 2 == 1:
			# A youth, stepping.
			body = [Vector2(0.0, -0.012), Vector2(-0.012, -0.05), Vector2(-0.019, -0.05), Vector2(-0.009, -0.008), Vector2(-0.012, 0.022), Vector2(0.012, 0.022),
				Vector2(0.009, -0.008), Vector2(0.018, -0.044), Vector2(0.011, -0.05)]
		_inlay(gb, &"gold", at.translated_local(Vector3(0, lift, 0)), body, 0.006)
		Sculpt.lathe(gb, &"gold", at * Transform3D(_forward_basis().inverse(), Vector3(0, lift + 0.034, 0.002)), PackedVector2Array([Vector2(0.0085, 0.0),
			Vector2(0.007, 0.005), Vector2(0.0, 0.008)]), 8, Color.WHITE, 1.0, 1)
		# An arm to each side, meeting the next one's.
		for side: float in [-1.0, 1.0]:
			_inlay(gb, &"gold", at.translated_local(Vector3(0, lift, 0)), [Vector2(side * 0.01, 0.021), Vector2(side * 0.052, 0.004 - lift), Vector2(side * 0.052, -0.002 - lift),
				Vector2(side * 0.01, 0.014)], 0.004)
	# Oxen, and between them vines on their poles.
	for i in 16:
		var at := _on_face(TAU * i / 16.0, 0.725, r)
		if i % 2 == 0:
			_inlay(gb, &"gold" if i % 4 == 0 else &"silver", at, [Vector2(-0.045, 0.012), Vector2(-0.05, -0.01), Vector2(-0.042, -0.045), Vector2(-0.034, -0.045),
				Vector2(-0.03, -0.018), Vector2(0.016, -0.02), Vector2(0.02, -0.045), Vector2(0.028, -0.045), Vector2(0.032, -0.012), Vector2(0.05, -0.012),
				Vector2(0.062, -0.004), Vector2(0.052, 0.014), Vector2(0.066, 0.034), Vector2(0.044, 0.022), Vector2(0.03, 0.026), Vector2(-0.01, 0.018)], 0.007)
		else:
			_inlay(gb, &"silver", at, [Vector2(-0.003, -0.05), Vector2(0.003, -0.05), Vector2(0.003, 0.05), Vector2(-0.003, 0.05)], 0.005)
			for k in 7:
				var side := -1.0 if k % 2 == 0 else 1.0
				Sculpt.lathe(gb, &"bronze_dull", at * Transform3D(_forward_basis().inverse(), Vector3(side * (0.011 + 0.006 * (k % 3)), 0.036 - k * 0.011, 0.001)),
					PackedVector2Array([Vector2(0.0075, 0.0), Vector2(0.005, 0.006), Vector2(0.0, 0.008)]), 6, Color(0.55, 0.36, 0.5), 1.0, 1)
	# Ocean's river: a silver wave that runs without end.
	var waves := 26
	for i in waves:
		_inlay(gb, &"silver", _on_face(TAU * i / waves, 0.907, r), [Vector2(-0.062, -0.012), Vector2(-0.03, -0.013), Vector2(0.004, -0.006), Vector2(0.03, 0.006), Vector2(0.036, -0.004),
			Vector2(0.046, 0.002), Vector2(0.036, 0.017), Vector2(0.012, 0.014), Vector2(-0.02, -0.002)], 0.006)
	_shield_back(gb, r * 0.955, r + 0.016, hide, 40)


## The bearer's side of a round shield, its hide [param r] metres in radius
## and its rim [param rim]: the metal of the rim folded over the edge, the
## layers of hide sewn together in rings, the band his forearm goes through,
## the cord he grips near the rim, and the strap it is slung by.
static func _shield_back(gb: GeoBuilder, r: float, rim: float, hide: Color, segs: int) -> void:
	var xf := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
	var before := Vector3(0, -1, 0)
	Sculpt.lathe_hard(gb, &"bronze_dull", xf, PackedVector2Array([Vector2(rim, -0.02), Vector2(rim - 0.002, 0.003), Vector2(r, 0.007),
		Vector2(r - 0.022, 0.002)]), segs, Color.WHITE, 1.0, before)
	# The inner layer is tanned, whatever the outer one's coat.
	var tan := hide.lerp(TANNED, 0.6)
	var worn := func(u: float, v: float) -> Color:
		return tan.darkened(0.12 * Sculpt.noise(u * 7.0, v * 5.0) + 0.14 * v)
	Sculpt.lathe(gb, &"hide", xf, PackedVector2Array([Vector2(r - 0.012, 0.001), Vector2(r * 0.66, -0.012), Vector2(r * 0.33, -0.02), Vector2(0.0, -0.022)]),
		segs, worn, 1.0, 2, before)
	# The seams, pressed into the hide.
	for q: float in [0.42, 0.74]:
		var y := -0.0195 + 0.018 * q * q
		Sculpt.lathe_hard(gb, &"hide", xf, PackedVector2Array([Vector2(r * q + 0.004, y + 0.0004), Vector2(r * q - 0.004, y)]), segs, tan.darkened(0.45), 1.0, before)
	_arm_band(gb)
	# The strap, slack across it from one side of the rim to the other.
	var strap := func(u: float, v: float) -> Vector3:
		var x := lerpf(-0.78, 0.78, v) * r
		return Vector3(x, r * 0.42 - 0.12 * sin(v * PI) + (u - 0.5) * 0.034, -0.004 + 0.012 * sin(v * PI))
	Sculpt.grid(gb, &"hide", 1, 12, strap, tan.darkened(0.35), false, Vector3(0, 0, -2.0))
	for end: float in [-1.0, 1.0]:
		Sculpt.lathe(gb, &"bronze_dull", xf * Transform3D(Basis.IDENTITY, Vector3(end * 0.78 * r, 0.0, -r * 0.42)), PackedVector2Array([Vector2(0.02, -0.008),
			Vector2(0.016, 0.006), Vector2(0.0, 0.009)]), 8, Color.WHITE, 1.0, 1, before)


## The arm band across the middle of a shield, bowed out from it, on two plates.
static func _arm_band(gb: GeoBuilder) -> void:
	var band := func(u: float, v: float) -> Vector3:
		var along := (v - 0.5) * 0.3
		return Vector3((u - 0.5) * 0.06, along, -0.014 + 0.06 * sqrt(maxf(1.0 - pow(absf(v * 2.0 - 1.0), 2.6), 0.0)))
	Sculpt.grid(gb, &"hide", 1, 10, band, GRIP, false, Vector3(0, 0, -2.0))
	Sculpt.grid(gb, &"hide", 1, 10, band, GRIP.darkened(0.3), false, Vector3(0, 0, 2.0))
	for end: float in [-1.0, 1.0]:
		gb.box(&"bronze_dull", Transform3D(Basis.IDENTITY, Vector3(0.0, end * 0.158, -0.009)), Vector3(0.085, 0.03, 0.012), Color.WHITE, false, 0)


## The hollow of a tower shield, [param face] the plan of its front (u across,
## v up): seven layers of hide on a frame of bent rods, the bronze folded over
## the edge, a board from side to side with the band for his forearm on it,
## and the strap it is slung by.
static func _tower_back(gb: GeoBuilder, face: Callable, hide: Color) -> void:
	var behind := Vector3(0, 0, -3.0)
	var tan := hide.lerp(TANNED, 0.6)
	var worn := func(u: float, v: float) -> Color:
		var seam := absf(fposmod(v * 5.0, 1.0) - 0.5) < 0.035
		return tan.darkened(0.5 if seam else 0.14 + 0.16 * Sculpt.noise(u * 7.0, v * 9.0))
	Sculpt.grid(gb, &"hide", 14, 24, func(u: float, v: float) -> Vector3: return (face.call(u, v) as Vector3) + Vector3(0, 0, 0.01), worn, false, behind)
	# The bronze of each edge, over it and a finger's breadth in.
	for edge in 4:
		var fold := func(u: float, v: float) -> Vector3:
			var inward := maxf(u - 0.5, 0.0) * (0.09 if edge < 2 else 0.05)
			var q: Vector3 = face.call(inward if edge == 0 else 1.0 - inward, v) if edge < 2 else face.call(v, inward if edge == 2 else 1.0 - inward)
			return q + Vector3(0, 0, lerpf(-0.009, 0.016, minf(u * 2.0, 1.0)))
		Sculpt.grid(gb, &"bronze_dull", 2, 14, fold, Color.WHITE, false, Vector3(0, 0, -0.6))
	# The frame: two rods upright and three bent across, half sunk in the hide.
	var rod := func(from: Vector2, to: Vector2) -> void:
		var across := (to - from).normalized().orthogonal() * 0.012
		var line := func(u: float, v: float) -> Vector3:
			var at := from.lerp(to, v) + across * cos(u * PI) * (1.0 if absf(from.x - to.x) > 0.01 else 1.6)
			return (face.call(at.x, at.y) as Vector3) + Vector3(0, 0, 0.009 + 0.013 * sin(u * PI))
		Sculpt.grid(gb, &"hide", 4, 12, line, WOOD.darkened(0.15), false, behind)
	for u: float in [0.24, 0.76]:
		rod.call(Vector2(u, 0.02), Vector2(u, 0.98))
	for v: float in [0.17, 0.83]:
		rod.call(Vector2(0.03, v), Vector2(0.97, v))
	# The board across the hollow, from side to side, and the slat on it.
	gb.box(&"hide", Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.019)), Vector3(0.09, 0.37, 0.012), WOOD.darkened(0.2), false, 0)
	Sculpt.lathe(gb, &"hide", Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.31, 0.0, -0.022)),
		PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.02, 0.0), Vector2(0.024, 0.31), Vector2(0.02, 0.62), Vector2(0.0, 0.62)]), 8, WOOD.darkened(0.05), 1.0, 2)
	_arm_band(gb)
	var strap := func(u: float, v: float) -> Vector3:
		return Vector3(lerpf(-0.3, 0.3, v), 0.36 - 0.14 * sin(v * PI) + (u - 0.5) * 0.04, 0.012 + 0.012 * sin(v * PI))
	Sculpt.grid(gb, &"hide", 1, 12, strap, tan.darkened(0.35), false, behind)


## Where a figure stands on the face of a shield [param r] metres in radius:
## [param a] round it, [param q] of the way out, its head to the rim and its
## front (+Z of the frame) out of the metal.
static func _on_face(a: float, q: float, r: float) -> Transform3D:
	var out := Vector3(sin(a), cos(a), 0.0)
	var normal := (Vector3(0, 0, -1) + out * 0.15 * q / r).normalized()
	var up := (out - normal * out.dot(normal)).normalized()
	return Transform3D(Basis(up.cross(normal), up, normal), out * r * q + Vector3(0, 0, -_dome(q)))


## A flat figure of beaten metal [param thick] metres proud of [param at],
## its outline [param pts] (metres, x across and y up), its edges bevelled.
static func _inlay(gb: GeoBuilder, mat: StringName, at: Transform3D, pts: Array, thick: float) -> void:
	var line := PackedVector2Array(pts)
	if Geometry2D.is_polygon_clockwise(line):
		line.reverse()
	var faces := Geometry2D.triangulate_polygon(line)
	for i in range(0, faces.size(), 3):
		var p: Array[Vector3] = []
		for k in 3:
			var v := line[faces[i + k]]
			p.append(at * Vector3(v.x, v.y, thick))
		if (p[1] - p[0]).cross(p[2] - p[0]).dot(at.basis.z) < 0.0:
			p.reverse()
		gb.tri(mat, p[0], p[1], p[2], Color.WHITE, false)
	for i in line.size():
		var a := line[i]
		var b := line[(i + 1) % line.size()]
		var out := Vector2(b.y - a.y, a.x - b.x).normalized() * thick * 0.35
		gb.quad(mat, at * Vector3(a.x + out.x, a.y + out.y, -0.002), at * Vector3(b.x + out.x, b.y + out.y, -0.002),
			at * Vector3(b.x, b.y, thick), at * Vector3(a.x, a.y, thick), Color.WHITE, false)


## Drops cached meshes (their materials belong to a finished session).
static func reset() -> void:
	_cache.clear()
