extends TestCase
## Every "use" in the game is really done: by hands that go to the thing and
## do it, in the hero's own view and, in a scene, before others' eyes.

const SHOULDERS := {"l": Vector3(-0.19, -0.19, 0.06), "r": Vector3(0.19, -0.19, 0.06)}


## The calls that make something usable, with what is said of each after it.
func _uses() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for dir: String in ["res://src/missions", "res://src/combat", "res://src/world", "res://src/sea"]:
		for file in DirAccess.get_files_at(dir):
			if not file.ends_with(".gd") or file in ["mission.gd", "interactable.gd"]:
				continue
			var lines := FileAccess.get_file_as_string(dir + "/" + file).split("\n")
			for i in lines.size():
				if "add_interactable(" in lines[i] or "Interactable.new()" in lines[i]:
					# As far as the next use, or for a scene's worth of lines.
					var to := i + 1
					while to < mini(i + 18, lines.size()) and not ("add_interactable(" in lines[to]):
						to += 1
					out.append({"where": "%s:%d" % [file, i + 1], "text": "\n".join(lines.slice(i, to))})
	return out


func test_every_use_in_the_game_is_done_by_hands() -> void:
	var uses := _uses()
	check(uses.size() >= 24, "found only %d uses" % uses.size())
	# (By name as it is set up, by a figure in a film, or with the whole body.)
	var deed := RegEx.create_from_string("add_interactable\\([^\\n]*&\"|add_interactable\\([^\\n]*, deed\\)|(perform|act_out|set_action|_put_up|hold_to|_haul_aboard|rhythm|worked|viewmodel\\.attack)\\(|stance = &\"|\\.action = ")
	for u: Dictionary in uses:
		check(deed.search(u["text"]) != null, "%s: nothing is done when it is used" % u["where"])


func test_the_deeds_named_exist() -> void:
	var named := RegEx.create_from_string("(?:perform|act_out|set_action|_put_up)\\([^\\n]*?&\"([a-z_]+)\"")
	var given := RegEx.create_from_string("add_interactable\\([^\\n]*, &\"([a-z_]+)\"")
	var known := FileAccess.get_file_as_string("res://src/actors/viewmodel.gd")
	var seen := 0
	for file in DirAccess.get_files_at("res://src/missions"):
		if not file.ends_with(".gd"):
			continue
		var code := FileAccess.get_file_as_string("res://src/missions/" + file)
		for m: RegExMatch in named.search_all(code) + given.search_all(code):
			var kind := m.get_string(1)
			seen += 1
			check(Handwork.has(StringName(kind)) or ("&\"%s\"" % kind) in known, "%s does \"%s\", which nobody knows" % [file, kind])
	check(seen > 20, "found only %d" % seen)


func test_deeds_run_in_order_and_end_with_the_hands_free() -> void:
	for kind: String in Handwork.all():
		var d: Dictionary = Handwork.all()[kind]
		check(Handwork.contact(StringName(kind)) <= Handwork.seconds(StringName(kind)), kind + " is over before it is done")
		check(str(d.get("about", "")) != "", kind + " says nothing of itself")
		for part: String in ["l", "r", "thing"]:
			var before := -1.0
			for k: Dictionary in d.get(part, []):
				check(float(k["t"]) >= before, "%s: a key of %s out of order" % [kind, part])
				before = float(k["t"])


func test_hands_go_where_arms_can() -> void:
	# Reached from the shoulders, never through him nor off the arm.
	for kind: String in Handwork.all():
		if Handwork.number(StringName(kind), "near") > 0.0 or Handwork.number(StringName(kind), "eye") > 0.0:
			continue
		var before := Transform3D(Basis.IDENTITY, Vector3(0.0, -0.45, -0.55))
		for i in 13:
			var t := minf(Handwork.seconds(StringName(kind)), 8.0) * i / 12.0
			var now := Handwork.at(StringName(kind), t, before)
			for side: String in SHOULDERS:
				if not now.has(side):
					continue
				var far := ((now[side] as Dictionary)["at"] as Vector3).distance_to(SHOULDERS[side])
				check(far < 1.05, "%s at %.1f s: the %s hand is %.2f m from its shoulder" % [kind, t, side, far])


func test_use_is_done_when_the_hands_have_done_it() -> void:
	var p := Player.new()
	p.configure("odysseus", Data.characters["roles"]["odysseus"])
	tree.root.add_child(p)
	await frames(2)
	p.set_process(false)
	p.set_physics_process(false)
	var it := Interactable.new()
	it.action = &"untie"
	tree.root.add_child(it)
	it.global_position = p.global_position + Vector3(0.0, 1.0, -0.6)
	var heard: Array[String] = []
	it.begun.connect(func(_by: Node3D) -> void: heard.append("begun"))
	it.used.connect(func(_by: Node3D) -> void: heard.append("used"))
	p.use(it)
	eq(heard, ["begun"] as Array[String], "used before a hand has touched it")
	var t := 0.0
	while t < Handwork.contact(&"untie") + 0.1:
		eq(heard.size(), 1, "used after %.1f s" % t)
		p._run_deed(0.1)
		t += 0.1
	while p.deed != &"" and t < 20.0:
		p._run_deed(0.1)
		t += 0.1
	eq(heard, ["begun", "used"] as Array[String], "")
	eq(p.deed, &"", "his hands never come free")
	it.free()
	p.free()


func _man(outfit: String, weapon: String) -> Humanoid:
	var h := Humanoid.new()
	tree.root.add_child(h)
	h.setup(outfit, Data.characters["outfits"][outfit], 0, weapon)
	return h


func test_working_hands_hold_nothing_else() -> void:
	var h := _man("hector", "spear")
	await frames(1)
	check(h._weapon.visible and h._shield.visible, "he has no arms to begin with")
	h.perform(&"doff", null, null)
	check(not h._weapon.visible, "the spear stays in a hand that lifts the helmet off")
	check(not h._shield.visible, "the shield stays on an arm that lifts the helmet off")
	h.end_deed()
	check(h._weapon.visible and h._shield.visible, "he has lost his arms")
	# With the shield on his back, both his hands are free and it hangs there.
	h.slung = true
	h.perform(&"hold_post", null, null)
	check(h._shield.visible, "the shield on his back is gone while he works")
	h.end_deed()
	check(h._shield.visible, "the shield on his back is gone after")
	h.free()


func test_arms_laid_by_stand_in_the_ground_and_are_taken_up() -> void:
	var h := _man("hector", "spear")
	var holder := Node3D.new()
	tree.root.add_child(holder)
	await frames(1)
	var stand := h.lay_by_arms(holder, Transform3D(Basis.IDENTITY, Vector3(1.0, 2.0, 0.0)))
	check(not h._weapon.visible and not h._shield.visible, "he holds them still")
	eq(stand.get_child_count(), 2, "spear and shield")
	var spear := stand.get_child(0) as MeshInstance3D
	var box := spear.global_transform * spear.mesh.get_aabb()
	check(box.position.y < 2.0 and box.position.y > 1.75, "the spear's foot is at %.2f, the ground at 2" % box.position.y)
	check(box.size.y > 1.8, "the spear does not stand")
	var shield := stand.get_child(1) as MeshInstance3D
	var round := shield.global_transform * shield.mesh.get_aabb()
	near(round.position.y, 2.0, 0.05, "the shield stands on the ground")
	# (The double is posed again and again while the scene goes on.)
	h.carry_shield(true)
	check(not h._shield.visible, "the shield is in two places")
	h.perform(&"dandle", null, null)
	h.end_deed()
	check(not h._weapon.visible, "the spear is in two places")
	h.take_up_arms(stand)
	check(h._weapon.visible and h._shield.visible, "he does not take them up")
	holder.free()
	h.free()


func test_a_thing_is_carried_by_the_hands_that_lift_it() -> void:
	var h := _man("hector", "")
	var helmet := Node3D.new()
	tree.root.add_child(helmet)
	helmet.global_position = h.head_position()
	h.perform(&"doff", null, helmet)
	h.deed_t = Handwork.contact(&"doff")
	h._place_hands()
	var l: Vector3 = h.reach_l
	var r: Vector3 = h.reach_r
	check(l.distance_to(helmet.global_position) < 0.35 and r.distance_to(helmet.global_position) < 0.35,
		"the helmet is %.2f and %.2f m from his hands" % [l.distance_to(helmet.global_position), r.distance_to(helmet.global_position)])
	near(helmet.global_basis.get_scale().y, 1.0, 0.001, "it changes size in his hands")
	helmet.free()
	h.free()


func test_a_giants_arms_go_farther() -> void:
	var man := _man("achaean", "")
	var giant := _man("achaean", "")
	giant.scale = Vector3.ONE * 3.0
	for h: Humanoid in [man, giant]:
		h.perform(&"call")
		h.deed_t = Handwork.contact(&"call")
		h._place_hands()
	var small := (man.reach_r as Vector3).distance_to(man.eye_frame().origin)
	var great := (giant.reach_r as Vector3).distance_to(giant.eye_frame().origin)
	near(great / small, 3.0, 0.05, "he reaches %.2f times as far" % (great / small))
	man.free()
	giant.free()


func test_a_small_child_goes_from_arm_to_arm() -> void:
	var a := _man("andromache", "")
	var b := _man("andromache", "")
	b.position = Vector3(2.0, 0.0, 0.0)
	var child := _man("astyanax", "")
	a.hold_small(child)
	a._carry_small(1.0)
	check(child.global_position.distance_to(a.eye_frame() * Humanoid.ON_ARM) < 0.02, "he does not sit on her arm")
	eq(a.small_child(), child, "")
	a.hold_small(null)
	eq(a.small_child(), null, "")
	b.hold_small(child)
	b._carry_small(1.0)
	check(child.global_position.distance_to(b.eye_frame() * Humanoid.ON_ARM) < 0.02, "the other does not have him")
	near(child.global_basis.get_scale().y, 1.0, 0.001, "he changes size")
	for h: Humanoid in [a, b, child]:
		h.free()


func test_a_seated_man_keeps_his_seat_whatever_his_hands_do() -> void:
	for rooted: bool in [false, true]:
		# Arrange: a bow held out to him, farther off than the deed has it.
		var root := Node3D.new()
		tree.root.add_child(root)
		var floor_body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		cs.shape = WorldBoundaryShape3D.new()
		floor_body.add_child(cs)
		root.add_child(floor_body)
		var battle := Battlefield.new()
		root.add_child(battle)
		var player := Player.new()
		player.battle = battle
		player.configure("odysseus", Data.characters["roles"]["odysseus"])
		root.add_child(player)
		player.move_enabled = false
		player.rooted = rooted
		var bow := Node3D.new()
		root.add_child(bow)
		bow.global_position = Vector3(0.5, 1.0, -1.6)
		await frames(10)
		var from := player.global_position
		# Act
		player.perform(&"take_bow", bow)
		await frames(60)
		# Assert
		var gone := from.distance_to(player.global_position)
		if rooted:
			near(gone, 0.0, 0.01, "he sits where he sat")
		else:
			check(gone > 0.3, "one who stands goes nearer (%.2f m)" % gone)
		root.queue_free()
		await frames(1)


func test_his_arms_hang_from_his_shoulders_in_every_deed() -> void:
	# A hand turned further than its arm can follow throws the elbow out, and
	# the upper arm ends in the air before his eyes.
	var cam := Camera3D.new()
	tree.root.add_child(cam)
	cam.position = Vector3(0.0, 1.6, 0.0)
	var vm := Viewmodel.new()
	cam.add_child(vm)
	vm.setup(Humanoid.resolve_look("odysseus", Data.characters["outfits"]["odysseus"], 0))
	var anchor := Node3D.new()
	tree.root.add_child(anchor)
	await frames(1)
	# (The skin is drawn out some way to the shoulder; and where he takes hold
	# of another man, how he stands to him is the scene's.)
	var drawn_out := 0.4
	for kind: StringName in Handwork.all():
		if Handwork.prop(kind) == &"":
			continue
		anchor.position = vm.global_position + Vector3(0.0, -0.55, -Handwork.number(kind, "near", 0.5))
		anchor.rotation.y = PI * 0.5 if Handwork.says(kind, "turned") else 0.0
		vm._shown = kind
		vm._anchor = anchor
		var touch := Handwork.says(kind, "touch")
		for side: String in ["l", "r"]:
			var left := side == "l"
			var arm: HeroArm = (vm._touch_l if left else vm._touch_r) if touch else (vm._hand_l if left else vm._hand_r)
			var off := 0.0
			var when := 0.0
			for i in 49:
				vm.progress = minf(Handwork.seconds(kind), 6.0) * i / 48.0
				vm._beat_n = 99
				vm._deed_pose()
				if not arm.visible:
					break
				var elbow := arm.transform * arm.wrist + arm.transform.basis.y * Viewmodel.LOWER
				var gap := elbow.distance_to(Viewmodel.SHOULDER_L if left else Viewmodel.SHOULDER_R) - Viewmodel.UPPER
				if gap > off:
					off = gap
					when = vm.progress
			check(off < drawn_out, "%s: his %s arm ends %.2f m from his shoulder (%.2f s)" % [kind, "left" if left else "right", off, when])
	anchor.free()
	cam.free()
