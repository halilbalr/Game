extends TestCase
## The bow of Eurytus strung before all eyes (Odyssey 21.404-411), and the
## dress of the house the king's men wear until the arrows fly.


func test_the_bow_is_bent_before_the_loop_is_on() -> void:
	var on := Handwork.number(&"string_bow", "contact")
	check(GreatBow.bent(0.0) == 0.0, "taken up unstrung")
	check(GreatBow.bent((Handwork.number(&"string_bow", "braced") + on) * 0.5) > 0.2, "bent by degrees")
	near(GreatBow.bent(on), 1.0, 0.001, "full bent as the loop slips over the horn")


func test_the_string_goes_from_horn_to_horn_once_strung() -> void:
	var bow := GreatBow.new()
	tree.root.add_child(bow)
	bow.worked(Handwork.number(&"string_bow", "contact") + 0.2, Vector3(0.05, 0.56, 0.17))
	var ends := _ends(bow)
	near((ends[0][1] as Vector3).distance_to(ends[1][1]), 0.0, 0.002, "both halves meet at the nock")
	check((ends[0][0] as Vector3).y < -0.55 and (ends[1][0] as Vector3).y > 0.55, "from the lower horn to the upper")
	# Before that the lower half goes to the fingers, wherever they are.
	var hand := Vector3(0.02, 0.38, 0.07)
	bow.worked(1.6, hand)
	near((_ends(bow)[0][1] as Vector3).distance_to(hand), 0.0, 0.002, "the loop is in his fingers")
	bow.free()


func test_the_loop_reaches_the_upper_horn_when_it_is_said_to() -> void:
	# (Where the right hand is as the loop goes on, on the bow itself.)
	var on := Handwork.number(&"string_bow", "contact")
	var now := Handwork.at(&"string_bow", on, Transform3D.IDENTITY)
	var hand := (now["thing"] as Transform3D).affine_inverse() * (now["r"]["at"] as Vector3)
	check(absf(hand.y - Gear.BOW_HALF) < 0.06, "his fingers are at the horn (%.3f)" % hand.y)


func test_no_man_of_the_house_feasts_in_arms() -> void:
	for who: String in ["telemachus_home", "eumaeus_home", "philoetius_home"]:
		var role: Dictionary = Data.characters["roles"].get(who, {})
		check(not role.is_empty(), "%s is a role" % who)
		var outfit: Dictionary = Data.characters["outfits"].get(str(role.get("outfit", "")), {})
		eq(outfit.get("armor"), ["none"], "%s wears no corslet" % who)
		eq(outfit.get("helmet"), ["none"], "%s has no helmet" % who)
		eq(outfit.get("shield"), ["none"], "%s has no shield" % who)
		check((role.get("weapons", []) as Array).is_empty(), "%s bears no spear" % who)
		var armed: Dictionary = Data.characters["outfits"][who.trim_suffix("_home")]
		eq(outfit.get("traits"), armed.get("traits"), "%s keeps his face when he arms" % who)


func test_a_beggar_has_no_gold_at_his_shoulder() -> void:
	var look := Humanoid.resolve_look("odysseus_beggar", Data.characters["outfits"]["odysseus_beggar"], 0)
	check(str(look["pins"]) != "gold", "his cloak is pinned with bronze")
	check(Mats.FIGURE.has(StringName(str(look["pins"]))), "of a metal there is")


## Where each half of the string begins and ends, in the bow's own space.
func _ends(bow: GreatBow) -> Array:
	var out: Array = []
	for c in bow._cords:
		out.append([c.transform.origin, c.transform.origin + c.transform.basis.y])
	return out
