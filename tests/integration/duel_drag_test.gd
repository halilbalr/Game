extends TestCase
## Paris dragged by the crest (Iliad 3.369-372): at the distance the duel
## holds him from the man who drags him, Menelaus's hand is on the crest.


func _pair(root: Node3D, hold: float, men_stance: StringName) -> Array:
	var paris := Humanoid.new()
	root.add_child(paris)
	paris.setup("paris_armed", Data.characters["outfits"]["paris_armed"], 0, "")
	paris.stance = &"dragged"
	paris.rotation.y = PI
	var holder := Node3D.new()
	root.add_child(holder)
	holder.position = Vector3(0, 0, -hold)
	var men := Humanoid.new()
	men.scale = Vector3.ONE * float(Data.characters["roles"]["menelaus"].get("scale", 1.0))
	holder.add_child(men)
	men.setup("menelaus", Data.characters["outfits"]["menelaus"], 0, "")
	men.stance = men_stance
	return [paris, men]


func _gap(hold: float, men_stance: StringName) -> float:
	var root := Node3D.new()
	tree.root.add_child(root)
	var pair := _pair(root, hold, men_stance)
	var paris: Humanoid = pair[0]
	var men: Humanoid = pair[1]
	var gap := 0.0
	for i in 90:
		var crest := paris.head_position() + Vector3(0, 0.22, 0)
		men.reach_r = crest
		men.reach_weight = 1.0
		await frames(1)
		gap = men.hand_transform().origin.distance_to(paris.head_position() + Vector3(0, 0.22, 0))
	root.queue_free()
	await frames(1)
	return gap


func test_at_the_duels_drag_distance_menelauss_hand_is_on_the_crest() -> void:
	# Arrange: the distance the duel holds Paris from the man who drags him.
	var tuning: Dictionary = Data.mission("duel").get("tuning", {})
	var hold := float(tuning.get("drag_hold", 0.62))
	# Act
	var gap: float = await _gap(hold, &"haul")
	# Assert
	check(gap < 0.06, "his hand is on the crest at %.2f m (%.2f m off)" % [hold, gap])
