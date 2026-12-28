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
## A step (m) between dug ground and the hill it is dug from that is left open
## for a face of rock.
const SHEER := 0.8

var center: Vector2
var radii: Vector2
var peak: float
var seed_value: int
## Areas levelled to a height: [centre Vector2, radius, height]. Blended at the
## edges. With a fourth, a unit Vector2, only the half on that side of the
## centre is dug out, and the hill stands sheer behind it: the ground is left
## out along that line, for whoever dug it to face with rock (see Cave.face).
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
## Ways worn in the turf by feet and hooves, as points (x, z) the way runs
## through, at most [constant TRACK_POINTS]: bare earth, and no grass on it.
var track: Array[Vector2] = []
const TRACK_POINTS := 12
## How wide (m) such a way is worn.
const TRACK_WIDTH := 1.5
## Places where [method turf] sets nothing: [centre Vector2, radius].
var bare: Array = []
## Areas (x, z) whose ground is laid [constant FINER] times as close, for a
## river bank or a strand the player stands on: seen from a man's height, the
## corners of the wide grid show where water meets it.
var fine: Array[Rect2] = []
const FINER := 4
## The heights laid there: [first cell, one past the last, the grid of them].
var _laid_fine: Array = []
## Colours of the ground other than an Aegean island's: parameters of
## island.gdshader (sand, wet_sand, rock, scrub, grass) by name.
var tint: Dictionary = {}
## Holes in its cliffs, each [middle, half as wide, half as high]: the rock is
## left out there, and [method den] walls it. They look out along -x or +x.
var holes: Array = []
## The longest side (m) of the pieces the ground is cut in along a hole's rim.
const HOLE_CUT := 0.9
## How far in (m) a hole goes.
const DEN_DEPTH := 26.0
## What the ground is drawn with, once built.
var material: ShaderMaterial
## The ground as [method build] laid it: the height at each corner of its
## grid, which side of a dug yard that lies, and how many cells there are.
var _laid := PackedFloat32Array()
var _laid_dug := PackedInt32Array()
var _laid_n := Vector2i.ZERO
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
## The steepest slope a face of rock is set on: on a wall that is nearly sheer
## only its edge would stand out, like a shelf.
const CRAG_STEEPEST := 2.2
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
		if flat.size() > 3 and (Vector2(x, z) - (flat[0] as Vector2)).dot(flat[3]) < 0.0:
			continue
		var k := smoothstep(float(flat[1]) * 1.6, float(flat[1]), d)
		h = lerpf(h, float(flat[2]), k)
	# Below the strand the bottom falls away quickly, so the shallows never
	# show through the troughs of the swell as sandbars.
	if h < SHELF:
		h = SHELF + (h - SHELF) * 2.6
	return h


## Where (x, z) lies by a flat dug into a hillside: 1 on the dug side, -1 on
## the hill, 0 away from any.
func _dug(x: float, z: float) -> int:
	for flat: Array in flats:
		var off := Vector2(x, z) - (flat[0] as Vector2)
		if flat.size() > 3 and off.length() < float(flat[1]) * 1.7:
			return 1 if off.dot(flat[3]) >= 0.0 else -1
	return 0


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
	if not _laid.is_empty() and i >= 0.0 and j >= 0.0 and i < _laid_n.x and j < _laid_n.y:
		# Built already: read from what was laid.
		var row := _laid_n.x + 1
		var k := int(j) * row + int(i)
		if _laid_dug[k] * _laid_dug[k + row + 1] < 0:
			return height(x, z)
		for patch: Array in _laid_fine:
			var from: Vector2i = patch[0]
			var to: Vector2i = patch[1]
			if i >= from.x and j >= from.y and i < to.x and j < to.y:
				return _on_grid(patch[2], (to.x - from.x) * FINER + 1, (fx - from.x) * FINER, (fz - from.y) * FINER)
		if u >= w:
			return _laid[k] + (_laid[k + 1] - _laid[k]) * u + (_laid[k + row + 1] - _laid[k + 1]) * w
		return _laid[k] + (_laid[k + row + 1] - _laid[k + row]) * u + (_laid[k + row] - _laid[k]) * w
	var x0 := o.x + i * step
	var z0 := o.y + j * step
	if _dug(x0, z0) * _dug(x0 + step, z0 + step) < 0:
		return height(x, z)
	var a := height(x0, z0)
	var c := height(x0 + step, z0 + step)
	# The cell's two triangles, a-c-b and a-d-c, split along a to c.
	if u >= w:
		var b := height(x0 + step, z0)
		return a + (b - a) * u + (c - b) * w
	var d := height(x0, z0 + step)
	return a + (c - d) * u + (d - a) * w


## The height at ([param fx], [param fz]), in cells, of the ground whose
## corners' heights are [param hs], [param row] to a row.
static func _on_grid(hs: PackedFloat32Array, row: int, fx: float, fz: float) -> float:
	var i := mini(int(fx), row - 2)
	var j := mini(int(fz), hs.size() / row - 2)
	var u := fx - i
	var w := fz - j
	var k := j * row + i
	if u >= w:
		return hs[k] + (hs[k + 1] - hs[k]) * u + (hs[k + row + 1] - hs[k + 1]) * w
	return hs[k] + (hs[k + row + 1] - hs[k + row]) * u + (hs[k + row] - hs[k]) * w


## Lays the ground of [param area] close: [first cell, one past the last, the
## heights]. Along its border it follows the straight edges of the wide grid,
## so that no gap shows between the two.
func _lay_fine(area: Rect2, hs: PackedFloat32Array, n: Vector2i, step: float) -> Array:
	var o := center - _grid_half()
	var from := Vector2i(((area.position - o) / step).floor()).clamp(Vector2i.ZERO, n)
	var to := Vector2i(((area.end - o) / step).ceil()).clamp(Vector2i.ZERO, n)
	var wide := (to.x - from.x) * FINER + 1
	var deep := (to.y - from.y) * FINER + 1
	var out := PackedFloat32Array()
	out.resize(wide * deep)
	for j in deep:
		for i in wide:
			if i == 0 or j == 0 or i == wide - 1 or j == deep - 1:
				out[j * wide + i] = _on_grid(hs, n.x + 1, from.x + float(i) / FINER, from.y + float(j) / FINER)
			else:
				out[j * wide + i] = height(o.x + (from.x + float(i) / FINER) * step, o.y + (from.y + float(j) / FINER) * step)
	return [from, to, out]


## Draws the ground laid close in [param patch] (see [method _lay_fine]).
func _draw_fine(gb: GeoBuilder, patch: Array, hs: PackedFloat32Array, dug: PackedInt32Array, step: float) -> void:
	var from: Vector2i = patch[0]
	var to: Vector2i = patch[1]
	var laid: PackedFloat32Array = patch[2]
	var wide := (to.x - from.x) * FINER + 1
	var deep := (to.y - from.y) * FINER + 1
	var small := step / FINER
	var o := center - _grid_half() + Vector2(from) * step
	var normals := PackedVector3Array()
	normals.resize(laid.size())
	for j in deep:
		for i in wide:
			var k := j * wide + i
			if i == 0 or j == 0 or i == wide - 1 or j == deep - 1:
				# Lit along the border as the wide grid is lit there.
				var ci := from.x + i / FINER
				var cj := from.y + j / FINER
				var on := _normal(hs, dug, _laid_n.x, _laid_n.y, ci, cj, step)
				var next := _normal(hs, dug, _laid_n.x, _laid_n.y, mini(ci + 1, _laid_n.x) if i % FINER > 0 else ci, mini(cj + 1, _laid_n.y) if j % FINER > 0 else cj, step)
				normals[k] = on.lerp(next, float(i % FINER + j % FINER) / FINER if (i % FINER == 0 or j % FINER == 0) else 0.0).normalized()
			else:
				normals[k] = Vector3(laid[k - 1] - laid[k + 1], 2.0 * small, laid[k - wide] - laid[k + wide]).normalized()
	for j in deep - 1:
		for i in wide - 1:
			var k := j * wide + i
			var x := o.x + i * small
			var z := o.y + j * small
			var a := Vector3(x, laid[k], z)
			var b := Vector3(x + small, laid[k + 1], z)
			var c := Vector3(x + small, laid[k + wide + 1], z + small)
			var d := Vector3(x, laid[k + wide], z + small)
			if maxf(maxf(a.y, b.y), maxf(c.y, d.y)) < -3.0:
				continue
			gb.tri_smooth(&"island", a, c, b, normals[k], normals[k + wide + 1], normals[k + 1], Color.WHITE, Color.WHITE, Color.WHITE, true)
			gb.tri_smooth(&"island", a, d, c, normals[k], normals[k + wide], normals[k + wide + 1], Color.WHITE, Color.WHITE, Color.WHITE, true)


## Builds the mesh and its collision under [param parent].
func build(parent: Node3D) -> void:
	var step := _grid_step()
	var half := _grid_half()
	var nx := int(half.x * 2.0 / step)
	var nz := int(half.y * 2.0 / step)
	var hs := PackedFloat32Array()
	hs.resize((nx + 1) * (nz + 1))
	_laid.clear()
	var dug := PackedInt32Array()
	dug.resize(hs.size())
	for j in nz + 1:
		for i in nx + 1:
			hs[j * (nx + 1) + i] = height(center.x - half.x + i * step, center.y - half.y + j * step)
			dug[j * (nx + 1) + i] = _dug(center.x - half.x + i * step, center.y - half.y + j * step)
	_laid = hs
	_laid_dug = dug
	_laid_n = Vector2i(nx, nz)
	_laid_fine.clear()
	for area in fine:
		_laid_fine.append(_lay_fine(area, hs, _laid_n, step))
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
	if not track.is_empty():
		var way := PackedVector2Array(track)
		way.resize(TRACK_POINTS)
		mat.set_shader_parameter("track", way)
		mat.set_shader_parameter("track_points", mini(track.size(), TRACK_POINTS))
		mat.set_shader_parameter("track_width", TRACK_WIDTH)
	material = mat
	for patch: Array in _laid_fine:
		_draw_fine(gb, patch, hs, dug, step)
	for j in nz:
		for i in nx:
			var close := false
			for patch: Array in _laid_fine:
				close = close or (i >= (patch[0] as Vector2i).x and j >= (patch[0] as Vector2i).y and i < (patch[1] as Vector2i).x and j < (patch[1] as Vector2i).y)
			if close:
				continue
			var x0 := center.x - half.x + i * step
			var z0 := center.y - half.y + j * step
			var a := Vector3(x0, hs[j * (nx + 1) + i], z0)
			var b := Vector3(x0 + step, hs[j * (nx + 1) + i + 1], z0)
			var c := Vector3(x0 + step, hs[(j + 1) * (nx + 1) + i + 1], z0 + step)
			var d := Vector3(x0, hs[(j + 1) * (nx + 1) + i], z0 + step)
			if maxf(maxf(a.y, b.y), maxf(c.y, d.y)) < -3.0:
				continue
			var sides := [dug[j * (nx + 1) + i], dug[j * (nx + 1) + i + 1], dug[(j + 1) * (nx + 1) + i + 1], dug[(j + 1) * (nx + 1) + i]]
			if sides.has(1) and sides.has(-1) and maxf(maxf(a.y, b.y), maxf(c.y, d.y)) - minf(minf(a.y, b.y), minf(c.y, d.y)) > SHEER:
				continue
			var na := _normal(hs, dug, nx, nz, i, j, step)
			var nb := _normal(hs, dug, nx, nz, i + 1, j, step)
			var nc := _normal(hs, dug, nx, nz, i + 1, j + 1, step)
			var nd := _normal(hs, dug, nx, nz, i, j + 1, step)
			_ground(gb, [a, c, b], [na, nc, nb])
			_ground(gb, [a, d, c], [na, nd, nc])
	for hole: Array in holes:
		den(gb, hole)
	gb.commit(parent, {&"island": mat})


## One piece of the ground, corners [param p] with normals [param n]: whole,
## or cut round a hole it lies over (see [member holes]).
func _ground(gb: GeoBuilder, p: Array[Vector3], n: Array[Vector3]) -> void:
	for hole: Array in holes:
		var box := AABB(p[0], Vector3.ZERO).expand(p[1]).expand(p[2])
		var middle: Vector3 = hole[0]
		var wide: float = hole[1]
		var high: float = hole[2]
		if not box.grow(0.01).intersects(AABB(middle - Vector3(DEN_DEPTH, high, wide), Vector3(DEN_DEPTH, high, wide) * 2.0)):
			continue
		var long := maxf(p[0].distance_to(p[1]), maxf(p[1].distance_to(p[2]), p[2].distance_to(p[0])))
		if long > HOLE_CUT:
			# In half across its longest side, and again.
			var k := 0
			for i in 3:
				if p[i].distance_to(p[(i + 1) % 3]) >= long - 1e-4:
					k = i
			var mid := (p[k] + p[(k + 1) % 3]) * 0.5
			var up := (n[k] + n[(k + 1) % 3]).normalized()
			var far := (k + 2) % 3
			_ground(gb, [p[k], mid, p[far]], [n[k], up, n[far]])
			_ground(gb, [mid, p[(k + 1) % 3], p[far]], [up, n[(k + 1) % 3], n[far]])
			return
		var at := (p[0] + p[1] + p[2]) / 3.0 - middle
		if Vector2(at.z / wide, at.y / high).length_squared() < 1.0:
			return
	gb.tri_smooth(&"island", p[0], p[1], p[2], n[0], n[1], n[2], Color.WHITE, Color.WHITE, Color.WHITE, true)


## How far out (x) the cliff stands at height [param y] by [param z], looked
## for from [param x] inward along [param way] (-1 or 1).
func _cliff_at(x: float, y: float, z: float, way: float) -> float:
	var from := x
	while drawn_height(from, z) < y and absf(from - x) < DEN_DEPTH * 2.0:
		from += way * 0.5
	return from


## The rock of [param hole] (see [member holes]): a torn lip that stands out
## of the cliff all round it, and a way in that narrows into the dark.
func den(gb: GeoBuilder, hole: Array) -> void:
	var middle: Vector3 = hole[0]
	var wide: float = hole[1]
	var high: float = hole[2]
	# Inward is where the ground is higher.
	var way := 1.0 if height(middle.x + 8.0, middle.z) > height(middle.x - 8.0, middle.z) else -1.0
	# From the cliff over the lip to the back, as [of the hole's size, in from the cliff].
	var line := [Vector2(1.32, 0.9), Vector2(1.2, -0.5), Vector2(1.04, -1.0), Vector2(0.9, 0.3), Vector2(0.86, 3.0),
		Vector2(0.92, 8.0), Vector2(0.72, 14.0), Vector2(0.45, 20.0), Vector2(0.02, DEN_DEPTH)]
	var rough := FastNoiseLite.new()
	rough.seed = seed_value
	rough.frequency = 0.11
	rough.fractal_octaves = 4
	var fronts := PackedFloat32Array()
	const ROUND := 72
	for i in ROUND:
		var a := i * TAU / ROUND
		fronts.append(_cliff_at(middle.x - way * DEN_DEPTH, middle.y + sin(a) * high * 1.15, middle.z + cos(a) * wide * 1.15, way))
	var wall := func(u: float, v: float) -> Vector3:
		var f := v * (line.size() - 1)
		var i := mini(int(f), line.size() - 2)
		var q: Vector2 = (line[i] as Vector2).lerp(line[i + 1], f - i)
		var a := u * TAU
		var torn := rough.get_noise_3d(cos(a) * wide, sin(a) * high, q.y * 1.3)
		var r := q.x * (1.0 + 0.32 * torn)
		var k := fposmod(u, 1.0) * ROUND
		var front := lerpf(fronts[int(k) % ROUND], fronts[(int(k) + 1) % ROUND], fposmod(k, 1.0))
		# Its lip follows the leaning cliff; farther in it is level.
		var x := lerpf(front, middle.x, smoothstep(2.0, 12.0, q.y)) + way * (q.y + 1.6 * torn * smoothstep(0.0, 1.0, v * 4.0))
		return Vector3(x, middle.y + sin(a) * high * r, middle.z + cos(a) * wide * r)
	var shade := func(_u: float, v: float) -> Color:
		return Color.WHITE.darkened(smoothstep(0.3, 0.5, v))
	Sculpt.collide = true
	Sculpt.inward = true
	Sculpt.grid(gb, &"island", ROUND if not Game.lite else 40, 40 if not Game.lite else 20, wall, shade, true, null)
	Sculpt.inward = false
	Sculpt.collide = false


static func _normal(hs: PackedFloat32Array, dug: PackedInt32Array, nx: int, nz: int, i: int, j: int, step: float) -> Vector3:
	var here := j * (nx + 1) + i
	# (The hill behind dug ground is not its slope, nor the ground before it the hill's.)
	var by := func(k: int) -> float:
		return hs[here] if dug[k] * dug[here] < 0 else hs[k]
	var l: float = by.call(j * (nx + 1) + maxi(i - 1, 0))
	var r: float = by.call(j * (nx + 1) + mini(i + 1, nx))
	var u: float = by.call(maxi(j - 1, 0) * (nx + 1) + i)
	var dn: float = by.call(mini(j + 1, nz) * (nx + 1) + i)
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
				if slope < CRAG_STEEPEST:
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
			# Two of each kind, in turn; in pieces, as the ground is, so only
			# the nearest are drawn in full.
			for half in 2 if walked else 1:
				var some: Array[Transform3D] = []
				for i in range(half, list.size(), 2 if walked else 1):
					some.append(list[i])
				if not some.is_empty():
					Clutter._scatter(parent, Arbor.tree(kind, seed_value + kind.length() + half), some, "Trees_%s%d" % [kind, half], 1400.0, not lite, WALKED_TILE * 0.5 if walked else 0.0)
	# In pieces as the ground is (see WALKED_TILE). A piece is dropped by
	# the distance to its middle, so its reach grows with its size.
	var tile := WALKED_TILE if walked else 0.0
	var reach := tile * 0.5 if walked else maxf(radii.x, radii.y)
	if not scrub.is_empty():
		Arbor.plant(parent, scrub, "Maquis", (500.0 if lite else 900.0) + reach, false, tile * 0.5)
	# Photoscanned boulders and faces of rock (Scans) where the photographed
	# materials are drawn; else the procedural stone, the steep ones among
	# the rest.
	var range_end := 900.0 + reach
	if not (Scans.wanted() and Scans.scatter(parent, "crag", crags, "Crags", range_end, not lite, tile, Scans.ISLAND)):
		rocks.append_array(steep)
	if not (Scans.wanted() and Scans.scatter(parent, "boulder", rocks, "Boulders", range_end, not lite, tile, Scans.ISLAND)):
		if not rocks.is_empty():
			Clutter._scatter(parent, Clutter.stone_mesh(), rocks, "Boulders", range_end, not lite, tile)


## How far (m) (x, z) lies from the nearest worn way ([member track]).
func off_track(x: float, z: float) -> float:
	var q := Vector2(x, z)
	var best := INF
	for i in track.size() - 1:
		best = minf(best, q.distance_to(Geometry2D.get_closest_point_to_segment(q, track[i], track[i + 1])))
	return best


## Grass, flowers and small stones on the ground a man walks close by: round
## every levelled place (see [member flats]) to [param reach] times its
## radius, [param thick] tufts to the square metre; a level place wider than
## [param widest] is country, not ground underfoot, and gets none. Seen near
## only.
func turf(parent: Node3D, reach: float = 2.0, thick: float = 2.6, widest: float = INF) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 104729 + 5
	var lite := Game.lite
	var step := 1.0 / sqrt(thick * (0.45 if lite else 1.0))
	var kinds := {"straw": [] as Array[Transform3D], "green": [] as Array[Transform3D], "white": [] as Array[Transform3D],
		"red": [] as Array[Transform3D]}
	var stones: Array[Transform3D] = []
	var taken := {}
	for flat: Array in flats:
		if float(flat[1]) > widest:
			continue
		var at: Vector2 = flat[0]
		# (A yard dug out of a hill has its walls at its edge.)
		var r := float(flat[1]) * (reach if flat.size() < 4 else 1.25)
		var n := int(r / step)
		for j in range(-n, n + 1):
			for i in range(-n, n + 1):
				var cell := Vector2i(roundi(at.x / step) + i, roundi(at.y / step) + j)
				if taken.has(cell):
					continue
				taken[cell] = true
				var x := (cell.x + rng.randf_range(-0.5, 0.5)) * step
				var z := (cell.y + rng.randf_range(-0.5, 0.5)) * step
				var turn := rng.randf() * TAU
				var size := rng.randf_range(0.7, 1.35)
				var pick := rng.randf()
				if Vector2(x, z).distance_to(at) > r or _dug(x, z) < 0:
					continue
				var y := drawn_height(x, z)
				var way := off_track(x, z)
				var rise := absf(drawn_height(x + 1.0, z) - drawn_height(x - 1.0, z)) + absf(drawn_height(x, z + 1.0) - drawn_height(x, z - 1.0))
				if y < 2.4 or rise > 1.7 or bare.any(func(b: Array) -> bool: return Vector2(x, z).distance_to(b[0]) < float(b[1])):
					continue
				# Drifts: thick here, thin there, one flower's own patch beside another's.
				var drift := Island._fbm(Vector2(x, z) * 0.09, seed_value + 41.0)
				if pick < 0.012 or (way < TRACK_WIDTH * 0.8 and pick < 0.02):
					var s := rng.randf_range(0.25, 0.8)
					stones.append(bed(x, y, z, Vector2.ZERO, turn, s, 0.9))
				if way < TRACK_WIDTH * (0.55 + 0.5 * drift) or pick > 0.35 + 1.1 * drift:
					continue
				var xf := Transform3D(Basis(Vector3.UP, turn).scaled(Vector3(size, size * rng.randf_range(0.8, 1.2), size)), Vector3(x, y - 0.02, z))
				var bloom := Island._fbm(Vector2(x, z) * 0.13, seed_value + 47.0)
				var kind := "green" if Island._fbm(Vector2(x, z) * 0.05, seed_value + 43.0) > 0.48 else "straw"
				if bloom > 0.62 and rng.randf() < 0.4:
					kind = "white"
				elif bloom < 0.34 and rng.randf() < 0.3:
					kind = "red"
				(kinds[kind] as Array[Transform3D]).append(xf)
	var far := 34.0 if lite else 80.0
	var meshes := {"straw": Clutter.grass_mesh(Clutter.STRAW, 0.36), "green": Clutter.grass_mesh(Clutter.OLIVE.lerp(Clutter.STRAW, 0.25), 0.3),
		"white": Clutter.meadow_mesh(true), "red": Clutter.meadow_mesh(false)}
	for kind: String in kinds:
		if not (kinds[kind] as Array).is_empty():
			Clutter._scatter(parent, meshes[kind], kinds[kind], "Turf_" + kind, far, false, 24.0, Mats.get_mat(&"grass"))
	if not (Scans.wanted() and Scans.scatter(parent, "field", stones, "TurfStones", 120.0, false, 48.0, Scans.ISLAND)) and not stones.is_empty():
		Clutter._scatter(parent, Clutter.stone_mesh(), stones, "TurfStones", 120.0, false, 48.0)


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
		var off := Vector2(x, z) - (flat[0] as Vector2)
		# (Behind a dug one the hill goes on, but for the edge of its face.)
		if off.length() < float(flat[1]) * (1.15 if flat.size() < 4 else 1.7) and (flat.size() < 4 or absf(off.dot(flat[3])) < 7.0):
			return true
		if off.length() < float(flat[1]) * 1.15 and (flat.size() < 4 or off.dot(flat[3]) > 0.0):
			return true
	return false
