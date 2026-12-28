extends TestCase
## How finely the figures are sculpted: finer on a desk, where there is power
## to spare, and no heavier on a phone than its frame rate allows.

## A soldier of the crowd on a phone, at its default graphics setting and
## nearest level of detail, hands aside: the most triangles one may cost
## (about 14,000 to 17,500 now).
const PHONE_FIGURE_BUDGET := 19000
const LOOKS := ["achaean", "hector", "andromache"]


## Triangles in every surface of [param mesh], at its full detail.
func _tris(mesh: Mesh) -> int:
	var t := 0
	for i in mesh.get_surface_count():
		var il: int = mesh.surface_get_array_index_len(i)
		t += (il if il > 0 else mesh.surface_get_array_len(i)) / 3
	return t


## Triangles of each part of [param id]'s figure, sculpted at [param detail]
## and [param body]: arms and legs counted twice.
func _figure(id: String, detail: float, body: float) -> Dictionary:
	var was := [Sculpt.detail, Sculpt.body]
	Sculpt.detail = detail
	Sculpt.body = body
	var look := Humanoid.resolve_look(id, Data.characters.get("outfits", {}).get(id, {}), 0)
	var m := Mats.all()
	var parts := {
		"head": _tris(FigureMesh.head(look, m)), "torso": _tris(FigureMesh.torso(look, m)),
		"pelvis": _tris(FigureMesh.pelvis(look, m)),
		"upper arms": 2 * _tris(FigureMesh.arm(look, true, m)), "forearms": 2 * _tris(FigureMesh.arm(look, false, m)),
		"thighs": 2 * _tris(FigureMesh.leg(look, true, m)), "shins": 2 * _tris(FigureMesh.leg(look, false, m)),
	}
	Sculpt.detail = was[0]
	Sculpt.body = was[1]
	return parts


func _sum(parts: Dictionary) -> int:
	var t := 0
	for k: String in parts:
		t += int(parts[k])
	return t


func test_a_desk_sculpts_bodies_limbs_and_gear_finer_than_a_phone() -> void:
	for id: String in LOOKS:
		# Arrange / Act: a desk at its default setting, a phone at its default.
		var desk := _figure(id, 1.0, 1.7)
		var phone := _figure(id, 0.8, 1.0)
		# Assert
		for part: String in desk:
			check(int(desk[part]) > int(phone[part]), "%s: %s finer on a desk (%d against %d)" % [id, part, desk[part], phone[part]])
		check(_sum(desk) > _sum(phone) * 1.5, "%s: half as many triangles again on a desk (%d against %d)" % [id, _sum(desk), _sum(phone)])


func test_a_phone_figure_stays_within_its_triangle_budget() -> void:
	for id: String in LOOKS:
		# Arrange / Act
		var phone := _sum(_figure(id, 0.8, 1.0))
		# Assert
		check(phone <= PHONE_FIGURE_BUDGET, "%s: %d triangles on a phone (budget %d)" % [id, phone, PHONE_FIGURE_BUDGET])


func test_the_graphics_option_rounds_figures_finer_on_a_desk_and_named_ones_everywhere() -> void:
	# Arrange
	# (The reduced tier follows the device: a phone without "Full detail".)
	var was_mobile: bool = Game.mobile
	var was_full: bool = Game.settings.get("full", false)
	var was_q: int = int(Game.settings["quality"])
	Game.settings["full"] = false
	# Act / Assert
	Game.mobile = true
	Game.settings["quality"] = 2
	Game.apply_settings()
	near(Sculpt.crowd, 1.0, 0.0001, "a phone at High: the crowd's bodies as the face is")
	check(Sculpt.hero > 1.5, "but the named characters finer (%.2f)" % Sculpt.hero)
	Game.settings["quality"] = 1
	Game.apply_settings()
	check(Sculpt.hero > Sculpt.crowd, "a phone at Medium: named characters finer than the crowd (%.2f against %.2f)" % [Sculpt.hero, Sculpt.crowd])
	Game.mobile = false
	Game.settings["quality"] = 1
	Game.apply_settings()
	check(Sculpt.crowd > 1.5, "a desk at Medium: bodies rounded finer (%.2f)" % Sculpt.crowd)
	Game.settings["quality"] = 2
	Game.apply_settings()
	check(Sculpt.crowd > 2.0, "a desk at High: finer still (%.2f)" % Sculpt.crowd)
	near(Sculpt.hero, Sculpt.crowd, 0.0001, "and the named characters with them")
	near(Sculpt.body, 1.0, 0.0001, "and the world as it was")
	# Cleanup
	Game.mobile = was_mobile
	Game.settings["full"] = was_full
	Game.settings["quality"] = was_q
	Game.apply_settings()


func test_locks_and_rivets_everywhere_but_a_phone_at_low() -> void:
	# Arrange
	var was := [Sculpt.detail, Sculpt.body]
	var cases := [[0.6, 1.0, false, "a phone at Low"], [0.8, 1.0, true, "a phone at Medium"],
		[1.0, 1.0, true, "a phone at High"], [1.0, 1.7, true, "a desk"]]
	for c: Array in cases:
		# Act
		Sculpt.detail = c[0]
		Sculpt.body = c[1]
		# Assert
		eq(Sculpt.trimmings(), c[2], c[3])
	Sculpt.detail = was[0]
	Sculpt.body = was[1]


## The triangles of the upper arm a figure was given.
func _upper_arm_tris(h: Humanoid) -> int:
	for c in (h.get("_arm_l") as Node3D).get_children():
		if c is MeshInstance3D:
			return _tris((c as MeshInstance3D).mesh)
	return 0


func test_a_named_character_is_sculpted_at_the_finer_hero_detail() -> void:
	# Arrange: a phone at Medium, Hector and a Trojan of the ranks.
	var was := [Sculpt.detail, Sculpt.crowd, Sculpt.hero]
	Sculpt.detail = 0.8
	Sculpt.crowd = 1.0
	Sculpt.hero = 1.5
	var outfits: Dictionary = Data.characters["outfits"]
	# Act
	var hector := Humanoid.new()
	hector.setup("hector", outfits["hector"], 0, "spear")
	var trojan := Humanoid.new()
	trojan.setup("trojan", outfits["trojan"], 0, "spear")
	Sculpt.hero = 1.0
	var plain := Humanoid.new()
	plain.setup("hector", outfits["hector"], 0, "spear")
	# Assert
	check(bool(hector.look["named"]) and not bool(trojan.look["named"]), "Hector is named, the Trojan is not")
	check(_upper_arm_tris(hector) > _upper_arm_tris(plain) * 1.3,
		"Hector's arm finer at the hero detail (%d against %d)" % [_upper_arm_tris(hector), _upper_arm_tris(plain)])
	check(_upper_arm_tris(trojan) < _upper_arm_tris(hector),
		"the Trojan at the crowd's (%d against %d)" % [_upper_arm_tris(trojan), _upper_arm_tris(hector)])
	# Cleanup
	for h: Humanoid in [hector, trojan, plain]:
		h.free()
	Sculpt.detail = was[0]
	Sculpt.crowd = was[1]
	Sculpt.hero = was[2]


## The band at the wrist lies on the arm all the way round: nowhere does it
## stand off from it like a cup.
func test_a_wristband_lies_on_the_arm() -> void:
	for body: String in ["man_a", "man_b", "man_c", "man_d", "old_man", "woman_a"]:
		for left: bool in [true, false]:
			var look := {"skin": Color.WHITE, "armor": "none", "body": body, "fit": MHBody.info(body)["fit"]}
			var band := FigureMesh.arm(look, false, Mats.all(), false, false, left)
			var far := 0.0
			var under := 0
			var seen := 0
			for v: Vector3 in band.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				var line := MHBody.arm_round(body, v.y, left)
				var at := Vector2(v.x, v.z)
				var off := INF
				for k in line.size() - 1:
					off = minf(off, at.distance_to(Geometry2D.get_closest_point_to_segment(at, line[k], line[k + 1])))
				seen += 1
				if Geometry2D.is_point_in_polygon(at, line):
					under += 1
				else:
					far = maxf(far, off)
			check(far < 0.0075, "the band of %s stands %.1f mm off the arm" % [body, far * 1000.0])
			check(under < seen / 2, "the band of %s is not sunk in the arm (%d of %d)" % [body, under, seen])
