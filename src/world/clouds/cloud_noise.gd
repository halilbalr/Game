class_name CloudNoise
## The noise the volumetric clouds are shaped from ([CloudVolume]), all made
## in code: SunshineClouds2 ships some of these as images, which this game
## does not carry. Each is built once per run and kept.
##
## The 3D noises and the height gradient follow SunshineClouds2's own
## resources; the dither and the curl are worked out here.

## Side of the dither cube: one slice a frame, the slices cycling.
const DITHER_SIZE := 64
## Side of the curl cube. Sampled across the medium cloud scale (20 km), so
## each voxel spans a few hundred metres and linear filtering smooths it.
const CURL_SIZE := 32
## Brings the curl's central differences to a mean length of about 0.5.
const CURL_GAIN := 1.1
## The R3 sequence (Roberts): 1 / phi3 and its powers, phi3 the real root
## of x^3 = x + 1. Successive points fill space evenly with no clumping,
## which is what a dither wants.
const R3 := Vector3(0.8191725134, 0.6710436067, 0.5497004779)

static var _cache: Dictionary = {}


## Blue-ish dither, values spread evenly through [0, 1) in every slice.
static func dither() -> Texture3D:
	if not _cache.has(&"dither"):
		var slices: Array[Image] = []
		for z in DITHER_SIZE:
			var data := PackedByteArray()
			data.resize(DITHER_SIZE * DITHER_SIZE)
			for y in DITHER_SIZE:
				for x in DITHER_SIZE:
					data[y * DITHER_SIZE + x] = int(dither_value(x, y, z) * 255.0)
			slices.append(Image.create_from_data(DITHER_SIZE, DITHER_SIZE, false, Image.FORMAT_R8, data))
		var tex := ImageTexture3D.new()
		tex.create(Image.FORMAT_R8, DITHER_SIZE, DITHER_SIZE, DITHER_SIZE, false, slices)
		_cache[&"dither"] = tex
	return _cache[&"dither"]


## The dither at voxel ([param x], [param y], [param z]): the R3 sequence
## with the voxel as its index, in [0, 1).
static func dither_value(x: int, y: int, z: int) -> float:
	return fposmod(0.5 + x * R3.x + y * R3.y + z * R3.z, 1.0)


## How dense cloud is with height between the floor and the ceiling
## (SunshineClouds2's HeightGradient).
static func height_gradient() -> Texture2D:
	if not _cache.has(&"height"):
		var g := Gradient.new()
		g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
		g.offsets = PackedFloat32Array([0.0, 0.0707071, 0.179293, 0.560472, 0.876033, 1.0])
		g.colors = PackedColorArray([Color(0, 0.278431, 1, 0), Color(1, 0.847059, 1, 0.478431),
			Color(0.93, 1, 1, 0.917647), Color(0.866667, 1, 0.894118, 1), Color(0.8, 0.8980392, 0.56078434, 1),
			Color(0, 0.9254902, 0.34509805, 1)])
		var tex := GradientTexture1D.new()
		tex.gradient = g
		_cache[&"height"] = tex
	return _cache[&"height"]


## The widest shapes: where weather is and is not, over hundreds of km.
static func extra_large() -> Texture2D:
	if not _cache.has(&"xl"):
		var n := FastNoiseLite.new()
		n.frequency = 0.0039
		var ramp := Gradient.new()
		ramp.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1)])
		var tex := NoiseTexture2D.new()
		tex.width = 1024
		tex.height = 1024
		tex.noise = n
		tex.color_ramp = ramp
		tex.seamless = true
		tex.seamless_blend_skirt = 0.3
		_cache[&"xl"] = tex
	return _cache[&"xl"]


static func large() -> Texture3D:
	return _cellular(&"large", 2, 0.0382, 0.487, true)


static func medium() -> Texture3D:
	return _cellular(&"medium", 1, 0.0306, 0.2, false)


static func small() -> Texture3D:
	return _cellular(&"small", 2, 0.0727, 0.2, false)


static func _cellular(key: StringName, seed_value: int, frequency: float, skirt: float, invert: bool) -> Texture3D:
	if not _cache.has(key):
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_CELLULAR
		n.seed = seed_value
		n.frequency = frequency
		var tex := NoiseTexture3D.new()
		tex.width = 128
		tex.height = 128
		tex.depth = 128
		tex.noise = n
		tex.seamless = true
		tex.invert = invert
		tex.seamless_blend_skirt = skirt
		_cache[key] = tex
	return _cache[key]


## Curl noise that swirls the clouds' edges: the curl of three seamless
## noise fields, so the swirl neither gathers nor spreads, packed as
## RGB = (curl + 1) / 2.
static func curl() -> Texture3D:
	if not _cache.has(&"curl"):
		var fields: Array[PackedFloat32Array] = []
		for k in 3:
			fields.append(potential_field(CURL_SIZE, 11 + k))
		var slices: Array[Image] = []
		for z in CURL_SIZE:
			var data := PackedByteArray()
			data.resize(CURL_SIZE * CURL_SIZE * 3)
			for y in CURL_SIZE:
				for x in CURL_SIZE:
					var c := curl_at(fields, CURL_SIZE, x, y, z)
					var i := (y * CURL_SIZE + x) * 3
					data[i] = int(clampf(c.x * 0.5 + 0.5, 0.0, 1.0) * 255.0)
					data[i + 1] = int(clampf(c.y * 0.5 + 0.5, 0.0, 1.0) * 255.0)
					data[i + 2] = int(clampf(c.z * 0.5 + 0.5, 0.0, 1.0) * 255.0)
			slices.append(Image.create_from_data(CURL_SIZE, CURL_SIZE, false, Image.FORMAT_RGB8, data))
		var tex := ImageTexture3D.new()
		tex.create(Image.FORMAT_RGB8, CURL_SIZE, CURL_SIZE, CURL_SIZE, false, slices)
		_cache[&"curl"] = tex
	return _cache[&"curl"]


## A seamless noise field of [param size] cubed, in [-1, 1], index
## (z * size + y) * size + x.
static func potential_field(size: int, seed_value: int) -> PackedFloat32Array:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.seed = seed_value
	n.frequency = 2.0 / size
	var imgs := n.get_seamless_image_3d(size, size, size)
	var out := PackedFloat32Array()
	out.resize(size * size * size)
	for z in size:
		var bytes := imgs[z].get_data()
		for i in size * size:
			out[z * size * size + i] = bytes[i] / 127.5 - 1.0
	return out


## The curl of the three [param fields] at voxel (x, y, z), by central
## differences that wrap round the cube; scaled so a typical swirl is about 1.
static func curl_at(fields: Array[PackedFloat32Array], size: int, x: int, y: int, z: int) -> Vector3:
	var xp := (x + 1) % size
	var xm := (x + size - 1) % size
	var yp := (y + 1) % size
	var ym := (y + size - 1) % size
	var zp := (z + 1) % size
	var zm := (z + size - 1) % size
	var px := fields[0]
	var py := fields[1]
	var pz := fields[2]
	var s2 := size * size
	var dpz_dy := pz[z * s2 + yp * size + x] - pz[z * s2 + ym * size + x]
	var dpy_dz := py[zp * s2 + y * size + x] - py[zm * s2 + y * size + x]
	var dpx_dz := px[zp * s2 + y * size + x] - px[zm * s2 + y * size + x]
	var dpz_dx := pz[z * s2 + y * size + xp] - pz[z * s2 + y * size + xm]
	var dpy_dx := py[z * s2 + y * size + xp] - py[z * s2 + y * size + xm]
	var dpx_dy := px[z * s2 + yp * size + x] - px[z * s2 + ym * size + x]
	# Scaled so the mean swirl is about 0.5 (measured: 1.16 unscaled by 2.5),
	# leaving room before the packing clips at 1.
	return Vector3(dpz_dy - dpy_dz, dpx_dz - dpz_dx, dpy_dx - dpx_dy) * CURL_GAIN
