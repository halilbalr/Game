class_name TeamHorse
extends Node3D
## One of the white horses of Rhesus's team, built from lathed tubes: the body,
## neck, head, four legs and tail. It stands with its head toward local -Z.
## The night raid walks it behind its new leader (see mission_rhesus.gd).

## The height of the horse's body above the ground, at the centre of the barrel.
const BODY_HEIGHT := 1.25


func _init() -> void:
	name = "TeamHorse"


## Builds the horse on the ground beneath its origin.
func build() -> void:
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	var coat := Color(0.9, 0.88, 0.82)
	# The barrel, laid along the horse from the rump (+Z) to the chest (-Z).
	var along := Basis(Vector3.RIGHT, -PI * 0.5)
	var barrel := PackedVector2Array([Vector2(0.0, -0.85), Vector2(0.18, -0.8), Vector2(0.3, -0.45),
		Vector2(0.33, 0.0), Vector2(0.3, 0.45), Vector2(0.18, 0.8), Vector2(0.0, 0.85)])
	gb.lathe(&"tint", Transform3D(along, Vector3(0.0, BODY_HEIGHT, 0.0)), barrel, 10, coat)
	# The neck rises forward from the chest, and the head hangs at its top.
	var neck_dir := Vector3(0.0, 0.85, -0.5).normalized()
	var neck_at := Vector3(0.0, BODY_HEIGHT + 0.2, -0.7)
	var neck := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.15, 0.0), Vector2(0.14, 0.4),
		Vector2(0.11, 0.8), Vector2(0.0, 0.88)])
	gb.lathe(&"tint", Transform3D(Basis(Quaternion(Vector3.UP, neck_dir)), neck_at), neck, 10, coat)
	var head_dir := Vector3(0.0, -0.45, -1.0).normalized()
	var head := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.1, 0.0), Vector2(0.12, 0.14),
		Vector2(0.09, 0.32), Vector2(0.05, 0.44), Vector2(0.0, 0.46)])
	gb.lathe(&"tint", Transform3D(Basis(Quaternion(Vector3.UP, head_dir)), neck_at + neck_dir * 0.88), head, 10, coat)
	# Four legs, hanging from the barrel down to the ground.
	var leg := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.07, 0.0), Vector2(0.06, 0.4),
		Vector2(0.05, 0.75), Vector2(0.06, 0.9), Vector2(0.04, 1.0), Vector2(0.0, 1.0)])
	for corner in [Vector2(-0.2, -0.62), Vector2(0.2, -0.62), Vector2(-0.2, 0.62), Vector2(0.2, 0.62)]:
		gb.lathe(&"tint", Transform3D(Basis(Vector3.RIGHT, PI), Vector3(corner.x, 1.0, corner.y)), leg, 8, coat)
	# The tail, falling from the rump.
	var tail_dir := Vector3(0.0, -0.4, 1.0).normalized()
	var tail := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.03, 0.5), Vector2(0.0, 0.6)])
	gb.lathe(&"tint", Transform3D(Basis(Quaternion(Vector3.UP, tail_dir)), Vector3(0.0, BODY_HEIGHT + 0.15, 0.82)),
		tail, 8, coat)
	var mi := MeshInstance3D.new()
	mi.mesh = gb.build_mesh(Mats.all())
	add_child(mi)
