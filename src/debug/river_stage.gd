extends Node3D
## Debug stage: a reach of the Scamander with Achilles waist-deep in it, for
## screenshots (-- --scene=river; --fury=0..1 the flood, --rise=<m>,
## --bore=<m ahead of him> a wave on its way, --tall=<m>, --preset=<name>).
## He stands at the origin and looks upstream (+Z). For example:
##   -- --scene=river --fury=1 --bore=9 --shot=/tmp/r.png --frames=60 --cams=1.5,1.1,-4,3.5,-0.1

## Half the width of the reach, and how deep it is before it rises (m).
const HALF_WIDTH := 22.0
const DEEP := 0.95


func _ready() -> void:
	var atmo := Atmosphere.new()
	add_child(atmo)
	atmo.apply(Game.args.get("preset", "day"), Game.settings["quality"])
	var bed := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(200, 200)
	bed.mesh = plane
	bed.position.y = -DEEP
	var silt := StandardMaterial3D.new()
	silt.albedo_color = Color(0.42, 0.36, 0.25)
	silt.roughness = 0.95
	bed.material_override = silt
	add_child(bed)
	var river := River.new()
	add_child(river)
	var points := PackedVector3Array()
	var widths := PackedFloat32Array()
	for i in 241:
		points.append(Vector3(0.0, 0.0, 70.0 - i * 0.5))
		widths.append(HALF_WIDTH)
	river.build(points, widths)
	river.rise = float(Game.args.get("rise", "0"))
	river.fury = float(Game.args.get("fury", "0"))
	if Game.args.has("bore"):
		river.bore = Vector4(float(Game.args["bore"]), float(Game.args.get("tall", "1.05")), 7.0, 2.4)
		var spray := Impact.crest_spray(self, 16.0, Vector3.FORWARD)
		spray.position = Vector3(0.0, river.rise + river.bore.y, river.bore.x - river.bore.y * River.LEAN)
		spray.amount_ratio = 1.0
	var h := Humanoid.new()
	add_child(h)
	h.setup("achilles", Data.characters["outfits"]["achilles"], 0, "")
	h.position.y = -DEEP
	h.rotation.y = PI
