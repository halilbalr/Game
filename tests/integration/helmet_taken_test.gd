extends TestCase
## A helmet torn off a man's head (Paris's, left empty in Menelaus's hand when
## the strap breaks, Iliad 3.375-376) is a thing of its own where it was worn,
## and his head is bare after.


func _paris(root: Node3D) -> Humanoid:
	var h := Humanoid.new()
	root.add_child(h)
	h.setup("paris_armed", Data.characters["outfits"]["paris_armed"], 0, "sword")
	return h


func test_a_helmet_taken_off_is_left_where_it_was_worn_and_the_head_is_bare() -> void:
	# Arrange: Paris armed for the duel, his helmet on.
	var root := Node3D.new()
	tree.root.add_child(root)
	var paris := _paris(root)
	await frames(2)
	eq(str(paris.look["helmet"]), "bronze_crest_tall", "armed for the duel he wears the crested helmet")
	var head := paris.head_position()
	# Act
	var helm := paris.take_helmet(root)
	# Assert
	check(helm != null and helm.mesh != null, "the helmet is a thing of its own")
	if helm != null:
		check(helm.get_parent() == root, "it is where the caller put it")
		check(helm.global_position.distance_to(head) < 0.35, "it is where it was worn (%.2f m from the head)" %
			helm.global_position.distance_to(head))
	eq(str(paris.look["helmet"]), "none", "his head is bare")
	check(paris.take_helmet(root) == null, "there is no second helmet to take")
	root.queue_free()
	await frames(2)
