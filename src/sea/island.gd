class_name Island
extends RefCounted
## An island raised from a height function: a ridge of hills round a centre,
## a ragged coast, and places flattened for a beach or a cave floor. Built as
## one walkable, solid mesh; [method height] answers for any point.
##
## [codeblock]
## var isle := Island.new(Vector2(0, -300), Vector2(180, 140), 42.0, 7)
## isle.flats.append([Vector2(20, -170), 14.0, 1.2])  # a beach at 1.2 m
## isle.build(world)
## [/codeblock]

## Height (m) below which the sea bottom drops away steeply.
const SHELF := 0.5

var center: Vector2
var radii: Vector2
var peak: float
var seed_value: int
## Areas levelled to a height: [centre Vector2, radius, height]. Blended at the edges.
var flats: Array = []
## Extra hills: [centre Vector2, radius, height].
var hills: Array = []
## 1 for a flowering meadow (the Sirens).
var meadow: float = 0.0
## Cliffs: sides steepened toward the sea.
var cliffs: float = 0.0
## True for ground the player climbs: it keeps its full detail on phones,
## where a coarser grid can leave a step too steep to walk up.
var walked: bool = false
## False for ground whose trees and stones someone else sets out.
var clothed: bool = true
## Colours of the ground other than an Aegean island's: parameters of
## island.gdshader (sand, wet_sand, rock, scrub, grass) by name.
var tint: Dictionary = {}
## What the ground is drawn with, once built.
var material: ShaderMaterial
## The side, in metres, of the pieces the ground, scrub and boulders of an
## island walked on are drawn in, so those behind the eye are left out. One
## seen only from the sea is drawn whole: each piece is a draw call, and a
## phone pays dearly for those.
const WALKED_TILE := 128.0
## 0 rounded hills; 1 sharp ridges and the gullies between them, as on the
## limestone mountains of the Ionian and Aegean islands.
var ridges: float = 0.0
## How much the coast is cut into headlands and coves (0 smooth, 1 ragged).
var coves: float = 0.5
## Rocks standing out of the sea near the shore: [centre Vector2, radius, height].
var stacks: Array = []
## How much larger a face of rock on the steepest slopes is drawn than a
## boulder of the same scale (Scans' crags are as wide as a stone, 0.6 m).
const CRAG_SCALE := 2.2
## Slopes steeper than this (rise over run) are stony: there a share
## [constant ROCKY_SHARE] of the maquis's places hold a boulder instead.
const ROCKY_SLOPE := 0.45
const ROCKY_SHARE := 0.3
## How much wider a boulder on a stony slope is than the bush whose place
## it takes: big enough to read as rock from the sea, 0.9 to 3 m across.
const ROCKY_SCALE := 1.2
## How far a boulder leans with the slope it lies on (0 upright, 1 flat on
## it), and how deep it is bedded, as a share of its scale: just enough that
## its downhill edge does not float on the steepest stony slope.
const BED_TILT := 0.8
const BED_SINK := 0.06


func _init(c: Vector2, r: Vector2, top: float, s: int) -> void:
	center = c
	radii = r
	peak = top
	seed_value = s


static func _noise(p: Vector2, s: float) -> float:
	var i := p.floor()
	var f := p - i
	var u := f * f * (Vector2(3, 3) - 2.0 * f)
	var a := Sculpt.noise(i.x + s, i.y)
	var b := Sculpt.noise(i.x + 1.0 + s, i.y)
	var c := Sculpt.noise(i.x + s, i.y + 1.0)
	var d := Sculpt.noise(i.x + 1.0 + s, i.y + 1.0)
	return lerpf(lerpf(a, b, u.x), lerpf(c, d, u.x), u.y)


static func _fbm(p: Vector2, s: float) -> float:
	return _noise(p, s) * 0.55 + _noise(p * 2.1, s + 5.0) * 0.28 + _noise(p * 4.3, s + 9.0) * 0.17


## Ridged noise, 0..1: sharp crests where plain noise crosses its middle,
## broad hollows between, finer ridges branching off the larger.
static func _ridged(p: Vector2, s: float) -> float:
	var sum := 0.0
	var amp := 0.5
	var f := 1.0
	for o in 4:
		var n := 1.0 - absf(_noise(p * f, s + o * 3.0) * 2.0 - 1.0)
		sum += n * n * amp
		amp *= 0.5
		f *= 2.03
	return sum / 0.9375


## Ground height at (x, z), metres above sea level (negative under water).
func height(x: float, z: float) -> float:
	var p := Vector2(x, z) - center
	var ang := atan2(p.y, p.x)
	var round_dir := Vector2(cos(ang), sin(ang))
	# A ragged coast: broad lobes, then headlands and coves cut into them,
	# and the whole outline pushed about so it is never a star round a centre.
	var edge := 1.0 + 0.22 * (_fbm(round_dir * 2.2, seed_value) - 0.5) * 2.0
	edge += 0.14 * coves * (_fbm(round_dir * 7.0, seed_value + 7.0) - 0.5) * 2.0
	if cliffs > 0.0:
		# A cliff's foot zigzags: buttresses standing out, gullies cut back,
		# so its face is ribbed from the sea to the top, not one smooth sweep.
		var span := (radii.x + radii.y) / 100.0
		edge += cliffs * (0.05 * (_fbm(round_dir * 9.0 * span, seed_value + 29.0) - 0.5) * 2.0
			+ 0.022 * (_noise(round_dir * 26.0 * span, seed_value + 31.0) - 0.5) * 2.0)
	var warp := (_fbm(Vector2(x, z) * 0.009, seed_value + 13.0) - 0.5) * 0.3 * coves
	var r := Vector2(p.x / radii.x, p.y / radii.y).length() / edge + warp
	var land := clampf(1.0 - r * r, 0.0, 1.0)
	var body := pow(land, 1.0 + cliffs * -0.6)
	if cliffs > 0.0:
		# Walls: the ground stands up sheer from the sea and levels off above.
		body = lerpf(body, smoothstep(0.0, 0.3, land) * (0.75 + 0.25 * land), cliffs * 0.65)
	var plain := 0.7 + 0.6 * _fbm(Vector2(x, z) * 0.012, seed_value + 2.0)
	var crest := 0.4 + 1.0 * _ridged(Vector2(x, z) * 0.0085, seed_value + 6.0)
	var h := peak * body * lerpf(plain, crest, ridges)
	if cliffs > 0.0:
		# Gullies and buttresses down a cliff, where rain has cut the rock.
		var gully := _ridged(round_dir * (6.0 * (radii.x + radii.y) / 200.0) + Vector2(0.0, r * 1.5), seed_value + 17.0)
		h *= 1.0 - 0.22 * cliffs * smoothstep(0.55, 0.95, r) * (1.0 - gully)
	h += 6.0 * (_fbm(Vector2(x, z) * 0.04, seed_value + 4.0) - 0.5) * land
	h -= 6.0 * smoothstep(0.82, 1.15, r) + 2.0
	for hill: Array in hills:
		var d := Vector2(x, z).distance_to(hill[0]) / float(hill[1])
		h += float(hill[2]) * clampf(1.0 - d * d, 0.0, 1.0) ** 1.5
	for stack: Array in stacks:
		# Sheer-sided pillars of rock, a little crowned.
		var d := Vector2(x, z).distance_to(stack[0]) / float(stack[1])
		if d < 1.0:
			var top := float(stack[2]) * (0.85 + 0.15 * _noise(Vector2(x, z) * 0.3, seed_value + 23.0))
			h = maxf(h, lerpf(-8.0, top, pow(clampf(1.0 - pow(d, 4.0), 0.0, 1.0), 0.35)))
	for flat: Array in flats:
		var d := Vector2(x, z).distance_to(flat[0])
		var k := smoothstep(float(flat[1]) * 1.6, float(flat[1]), d)
		h = lerpf(h, float(flat[2]), k)
	# Below the strand the bottom falls away quickly, so the shallows never
	# show through the troughs of the swell as sandbars.
	if h < SHELF:
		h = SHELF + (h - SHELF) * 2.6
	return h


## The spacing (m) of the drawn ground's grid.
func _grid_step() -> float:
	return 4.0 if Game.lite and not walked else 2.5


## Half the side (m) of the drawn ground, round [member center].
func _grid_half() -> Vector2:
	var half := Vector2(radii.x, radii.y) * 1.3
	for stack: Array in stacks:
		var off: Vector2 = (stack[0] as Vector2) - center
		half = half.max(off.abs() + Vector2.ONE * (float(stack[1]) + 6.0))
	return half


## The height of the ground as [method build] draws it: [method height]
## taken at the grid's corners and laid flat in its triangles. On rough
## ground it is a hand above or below [method height] between the corners,
## and a stone set on it must sit on what is seen.
func drawn_height(x: float, z: float) -> float:
	var step := _grid_step()
	var o := center - _grid_half()
	var fx := (x - o.x) / step
	var fz := (z - o.y) / step
	var i := floorf(fx)
	var j := floorf(fz)
	var u := fx - i
	var w := fz - j
	var x0 := o.x + i * step
	var z0 := o.y + j * step
	var a := height(x0, z0)
	var c := height(x0 + step, z0 + step)
	# The cell's two triangles, a-c-b and a-d-c, split along a to c.
	if u >= w:
		var b := height(x0 + step, z0)
		return a + (b - a) * u + (c - b) * w
	var d := height(x0, z0 + step)
	return a + (c - d) * u + (d - a) * w


## Builds the mesh and its collision under [param parent].
func build(parent: Node3D) -> void:
	var step := _grid_step()
	var half := _grid_half()
	var nx := int(half.x * 2.0 / step)
	var nz := int(half.y * 2.0 / step)
	var hs := PackedFloat32Array()
	hs.resize((nx + 1) * (nz + 1))
	for j in nz + 1:
		for i in nx + 1:
			hs[j * (nx + 1) + i] = height(center.x - half.x + i * step, center.y - half.y + j * step)
	var gb := GeoBuilder.new()
	gb.chunk_size = WALKED_TILE if walked else 0.0
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/island.gdshader")
	mat.set_shader_parameter("meadow", meadow)
	mat.set_shader_parameter("detail_scale", Game.detail())
	if Mats.photo_wanted():
		Mats.apply_photo(mat, Mats.ISLAND_PHOTO)
	for key: String in tint:
		mat.set_shader_parameter(key, tint[key])
	material = mat
	for j in nz:
		for i in nx:
			var x0 := center.x - half.x + i * step
			var z0 := center.y - half.y + j * step
			var a := Vector3(x0, hs[j * (nx + 1) + i], z0)
			var b := Vector3(x0 + step, hs[j * (nx + 1) + i + 1], z0)
			var c := Vector3(x0 + step, hs[(j + 1) * (nx + 1) + i + 1], z0 + step)
			var d := Vector3(x0, hs[(j + 1) * (nx + 1) + i], z0 + step)
			if maxf(maxf(a.y, b.y), maxf(c.y, d.y)) < -3.0:
				continue
			var na := _normal(hs, nx, nz, i, j, step)
			var nb := _normal(hs, nx, nz, i + 1, j, step)
			var nc := _normal(hs, nx, nz, i + 1, j + 1, step)
			var nd := _normal(hs, nx, nz, i, j + 1, step)
			gb.tri_smooth(&"island", a, c, b, na, nc, nb, Color.WHITE, Color.WHITE, Color.WHITE, true)
			gb.tri_smooth(&"island", a, d, c, na, nd, nc, Color.WHITE, Color.WHITE, Color.WHITE, true)
	gb.commit(parent, {&"island": mat})


static func _normal(hs: PackedFloat32Array, nx: int, nz: int, i: int, j: int, step: float) -> Vector3:
	var l := hs[j * (nx + 1) + maxi(i - 1, 0)]
	var r := hs[j * (nx + 1) + mini(i + 1, nx)]
	var u := hs[maxi(j - 1, 0) * (nx + 1) + i]
	var dn := hs[mini(j + 1, nz) * (nx + 1) + i]
	return Vector3(l - r, 2.0 * step, u - dn).normalized()


## Clothes the island: holm oak, olive and fig on the gentler slopes, the
## low thorny maquis everywhere it can hold, boulders on the steep ground
## and along the shore. Levelled places (a beach, a path, a cave floor) are
## left clear.
func dress(parent: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 7919 + 13
	var lite := Game.lite
	var area := PI * radii.x * radii.y
	var trees: Dictionary = {"olive": [] as Array[Transform3D], "oak": [] as Array[Transform3D], "fig": [] as Array[Transform3D],
		"cypress": [] as Array[Transform3D], "pine": [] as Array[Transform3D]}
	var scrub: Array[Transform3D] = []
	var rocks: Array[Transform3D] = []
	# The steepest slopes' stone: as procedural boulders, and as faces of rock.
	var steep: Array[Transform3D] = []
	var crags: Array[Transform3D] = []
	var tries := int(area / (260.0 if lite else 120.0))
	for i in tries:
		var a := rng.randf() * TAU
		var rr := sqrt(rng.randf()) * 1.05
		var x := center.x + cos(a) * radii.x * rr
		var z := center.y + sin(a) * radii.y * rr
		var h := height(x, z)
		if h < 0.6 or _in_flat(x, z):
			continue
		var grad := Vector2(height(x + 1.5, z) - height(x - 1.5, z), height(x, z + 1.5) - height(x, z - 1.5)) / 3.0
		var slope := grad.length()
		var yaw := rng.randf() * TAU
		var grow := Island._fbm(Vector2(x, z) * 0.02, seed_value + 11.0)
		if slope > 0.9:
			# Too steep for anything but bare stone: faces of rock turned to
			# look downhill, their open backs in the slope.
			if rng.randf() < 0.18:
				var s := rng.randf_range(2.0, 6.0)
				var tall := rng.randf_range(0.6, 1.1)
				var downhill := Vector2(height(x - 1.5, z) - height(x + 1.5, z), height(x, z - 1.5) - height(x, z + 1.5))
				steep.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(s, s * tall, s)), Vector3(x, h - 0.3 * s, z)))
				var b := crag_basis(downhill, s, yaw - PI) * Basis.from_scale(Vector3(1.0, tall, 1.0))
				crags.append(Transform3D(b, Vector3(x, h - 0.2 * s * CRAG_SCALE, z)))
			continue
		if h < 2.5:
			# The shore: boulders and a little scrub.
			if rng.randf() < 0.35:
				var s := rng.randf_range(1.2, 4.5)
				rocks.append(bed(x, drawn_height(x, z), z, grad, yaw, s, 0.8))
			continue
		if grow > 0.5 and slope < 0.55 and rng.randf() < 0.45:
			var kind: String = "olive" if h < peak * 0.35 else ("oak" if rng.randf() < 0.75 else "fig")
			# Cypresses standing alone or in a line; pines on the higher slopes.
			var pick := rng.randf()
			if pick < 0.16:
				kind = "cypress"
			elif pick < 0.42 and h > peak * 0.3:
				kind = "pine"
			var s := rng.randf_range(0.8, 1.35)
			(trees[kind] as Array[Transform3D]).append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), Vector3(x, h - 0.1, z)))
		elif rng.randf() < 0.85:
			var s := rng.randf_range(1.2, 3.2) * (1.3 if grow > 0.45 else 1.0)
			var tall := rng.randf_range(0.7, 1.2)
			# On a stony slope some of the maquis is bare rock instead: chosen
			# by where it is, so the draw of everything else is unchanged.
			if slope > ROCKY_SLOPE and rocky(x, z):
				rocks.append(bed(x, drawn_height(x, z), z, grad, yaw, s * ROCKY_SCALE, 1.0))
			else:
				scrub.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(s, s * tall, s)), Vector3(x, h - 0.05, z)))
	for kind: String in trees:
		var list: Array[Transform3D] = trees[kind]
		if not list.is_empty():
			var mmi := Props._multimesh(parent, Props.tree_mesh(kind, seed_value + kind.length()), list, "Trees_" + kind, 1400.0)
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if lite else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# In pieces as the ground is (see WALKED_TILE). A piece is dropped by
	# the distance to its middle, so its reach grows with its size.
	var tile := WALKED_TILE if walked else 0.0
	var reach := tile * 0.5 if walked else maxf(radii.x, radii.y)
	if not scrub.is_empty():
		Clutter._scatter(parent, Clutter.scrub_mesh(), scrub, "Maquis", (500.0 if lite else 900.0) + reach, false, tile)
	# Photoscanned boulders and faces of rock (Scans) where the photographed
	# materials are drawn; else the procedural stone, the steep ones among
	# the rest.
	var range_end := 900.0 + reach
	if not (Scans.wanted() and Scans.scatter(parent, "crag", crags, "Crags", range_end, not lite, tile, Scans.ISLAND)):
		rocks.append_array(steep)
	if not (Scans.wanted() and Scans.scatter(parent, "boulder", rocks, "Boulders", range_end, not lite, tile, Scans.ISLAND)):
		if not rocks.is_empty():
			Clutter._scatter(parent, Clutter.stone_mesh(), rocks, "Boulders", range_end, not lite, tile)


## A boulder of scale [param r] (a stone's 0.6 m footprint times it) and
## height [param tall] times that, turned [param yaw] and laid on the ground
## at ([param x], [param h], [param z]) where it rises [param grad] (along x,
## along z): leaning back with the slope as a settled stone does
## ([constant BED_TILT]), and bedded [constant BED_SINK] of its scale deep.
static func bed(x: float, h: float, z: float, grad: Vector2, yaw: float, r: float, tall: float) -> Transform3D:
	var n := Vector3(-grad.x * BED_TILT, 1.0, -grad.y * BED_TILT).normalized()
	var b := Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, yaw).scaled(Vector3(r, r * tall, r))
	return Transform3D(b, Vector3(x, h - BED_SINK * r, z))


## True for the share [constant ROCKY_SHARE] of places on a stony slope
## that hold a boulder rather than maquis: a hash of where it is.
static func rocky(x: float, z: float) -> bool:
	return fposmod(sin(x * 12.9898 + z * 78.233) * 43758.5453, 1.0) < ROCKY_SHARE


## The turn of a face of rock (Scans, which look along +Z) of scale
## [param s] standing on a slope that falls toward [param downhill] (x, z):
## its face looks down the slope, give or take [param jitter] / 10 radians.
static func crag_basis(downhill: Vector2, s: float, jitter: float) -> Basis:
	var yaw := atan2(downhill.x, downhill.y) + jitter * 0.1
	return Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s * CRAG_SCALE)



func _in_flat(x: float, z: float) -> bool:
	for flat: Array in flats:
		if Vector2(x, z).distance_to(flat[0]) < float(flat[1]) * 1.15:
			return true
	return false
