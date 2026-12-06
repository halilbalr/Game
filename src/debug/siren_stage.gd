extends Node3D
## Debug stage: a Siren perched on her crag over a meadow, singing with her
## wings spread, for screenshots of her from the sea, near and far
## (-- --scene=sirens; --still leaves her silent, wings folded; --variant=1
## dresses her sister). She faces +X, as on the mission's shore; her head is
## about 4 m up. For example, from the sea, a little below her:
##   -- --scene=sirens --shot=/tmp/siren.png --frames=150 --cams=4,1.8,0.6,1.5708,0.4

## The crag she perches on (m), the taller of the mission's two.
const CRAG := 2.6


func _ready() -> void:
	var atmo := Atmosphere.new()
	add_child(atmo)
	atmo.apply(Game.args.get("preset", "day"), Game.settings["quality"])
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(80, 80)
	ground.mesh = plane
	var turf := StandardMaterial3D.new()
	turf.albedo_color = Color(0.36, 0.5, 0.24)
	turf.roughness = 0.95
	ground.material_override = turf
	add_child(ground)
	var crag := MeshInstance3D.new()
	crag.mesh = Siren.crag_mesh(CRAG, 31)
	add_child(crag)
	var her := Humanoid.new()
	add_child(her)
	her.setup("sirens", Data.characters["outfits"]["sirens"], int(Game.args.get("variant", "0")), "")
	her.scale = Vector3.ONE * Siren.SIZE
	her.position = Vector3(0.0, Siren.perch_at(CRAG), 0.0)
	her.rotation.y = -PI * 0.5
	her.stance = &"perch"
	var wings := Siren.dress(her)
	if not Game.args.has("still"):
		wings.singing = true
		her.give_voice(600.0, &"warm")
	var bones := MeshInstance3D.new()
	bones.mesh = Siren.bones_mesh(Vector3(-1.5, 0.0, 0.0), 5.0, func(_x: float, _z: float) -> float: return 0.0, 12)
	add_child(bones)
	bones.position = Vector3(-1.5, 0.0, 0.0)
