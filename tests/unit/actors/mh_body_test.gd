extends TestCase
## Bodies made from MakeHuman (see MHBody and tools/makehuman/bake_bodies.py):
## the baked data is whole, the skin is bound to a skeleton that the
## figure's own joints drive, the clothes are cut to each body, and the
## face moves by blend shapes.

const BONES := 43
const SHAPES := ["jaw", "smile", "frown", "wide", "round", "brows_up", "brows_inner", "brows_down", "blink",
	"eyes_wide", "squint",
		"press", "sneer", "flare", "chin", "grimace", "part", "brow_l", "brow_r", "smirk_l", "smirk_r",
		"bite", "tongue", "pout"]


func _outfit(id: String) -> Dictionary:
	return Data.characters.get("outfits", {}).get(id, {})


func _figure(id: String, variant: int = 0, weapon: String = "spear") -> Humanoid:
	var h := Humanoid.new()
	tree.root.add_child(h)
	h.setup(id, _outfit(id), variant, weapon)
	return h


func test_the_baked_bodies_are_whole() -> void:
	# Arrange / Act
	var m := MHBody.manifest()
	# Assert
	check(not m.is_empty(), "the manifest is shipped")
	check(MHBody.use(), "MakeHuman bodies are drawn")
	eq((m["bones"] as Array).size(), BONES, "13 joints and 15 finger bones a hand")
	eq(MHBody.shapes(), SHAPES, "the face's blend shapes, in order")
	var bodies: Dictionary = m["bodies"]
	check(bodies.size() >= 8, "men, women, an old man and an old woman")
	for name: String in bodies:
		var b: Dictionary = bodies[name]
		var height: float = b["height"]
		if name == "infant":
			check(height > 0.6 and height < 0.85, "%s is as long as a child in arms (%.2f m)" % [name, height])
		else:
			check(height > 1.4 and height < 1.95, "%s stands a man's or woman's height (%.2f m)" % [name, height])
		var hips := MHBody.joint(name, "hips")
		var knee := MHBody.joint(name, "shin_l")
		var head := MHBody.joint(name, "head")
		check(knee.y < hips.y and hips.y < head.y, "%s: knees below hips below the neck" % name)
		check(MHBody.joint(name, "arm_l").x < 0.0 and MHBody.joint(name, "arm_r").x > 0.0, "%s: his left arm on his left (-x)" % name)


func test_the_skin_is_bound_to_the_skeleton_with_weights_that_sum_to_one() -> void:
	# Arrange
	var body := "man_a"
	# Act
	var mesh := MHBody.skin_mesh(body)
	var arrays := mesh.surface_get_arrays(0)
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	# Assert
	eq(bones.size(), verts.size() * 4, "four bones a vertex")
	var worst := 0.0
	var highest := 0
	for i in verts.size():
		var sum := weights[i * 4] + weights[i * 4 + 1] + weights[i * 4 + 2] + weights[i * 4 + 3]
		worst = maxf(worst, absf(sum - 1.0))
		for k in 4:
			highest = maxi(highest, bones[i * 4 + k])
	check(worst < 0.001, "weights sum to one (worst off by %.4f)" % worst)
	check(highest < BONES, "every weight is on a bone of the skeleton")
	var sk := MHBody.skeleton(body)
	eq(sk.get_bone_count(), BONES, "the skeleton has every bone")
	eq(sk.get_bone_parent(sk.find_bone("finger3-2_r")), sk.find_bone("finger3-1_r"), "a finger hangs from its knuckle")
	eq(sk.get_bone_parent(sk.find_bone("finger3-1_r")), sk.find_bone("hand_r"), "and the knuckle from the hand")
	eq(sk.get_bone_parent(sk.find_bone("arm_r")), sk.find_bone("spine"), "the bones in the joints' own tree")
	sk.free()


func test_the_head_carries_the_face_s_blend_shapes() -> void:
	# Arrange / Act
	var head := MHBody.head_mesh("woman_a")
	# Assert
	eq(head.get_blend_shape_count(), SHAPES.size(), "one blend shape for each movement of the face")
	eq(head.get_blend_shape_mode(), Mesh.BLEND_SHAPE_MODE_RELATIVE, "shapes added to the face, not blended between")


func test_a_look_is_drawn_with_a_body_of_its_sex_and_age() -> void:
	# Arrange
	var man := Humanoid.resolve_look("achaean", _outfit("achaean"), 3)
	var woman := Humanoid.resolve_look("andromache", _outfit("andromache"), 0)
	var old := Humanoid.resolve_look("priam", _outfit("priam"), 0)
	# Act
	var bm := MHBody.pick(man)
	var bw := MHBody.pick(woman)
	var bo := MHBody.pick(old)
	# Assert
	check(not bool(MHBody.info(bm)["female"]) and float(MHBody.info(bm)["age"]) < 0.8, "a soldier gets a man's body (%s)" % bm)
	check(bool(MHBody.info(bw)["female"]), "Andromache a woman's (%s)" % bw)
	check(float(MHBody.info(bo)["age"]) > 0.8, "Priam an old man's (%s)" % bo)
	var cyclops := _figure("polyphemus")
	eq(cyclops._mh, "man_d", "the Cyclops has a great heavy man's body")
	check(cyclops.get("_one_eye") != null or bool(cyclops.look.get("cyclops", false)), "and the one eye of his kind")
	cyclops.free()


func test_the_figure_s_joints_drive_the_skin() -> void:
	# Arrange
	var h := _figure("achaean", 2)
	await tree.process_frame
	var body: String = h._mh
	check(body != "", "drawn with a MakeHuman body")
	# Act: bend the right arm and the left knee.
	h.set_process(false)
	h._arm_r.rotation = Vector3(1.1, 0.0, 0.3)
	h._fore_r.rotation.x = 1.2
	h._shin_l.rotation.x = -0.9
	h._sync_bones()
	# Assert: each bone is where its joint is, in the skeleton's space.
	var sk: Skeleton3D = h._skel
	for pair: Array in [["arm_r", h._arm_r], ["fore_r", h._fore_r], ["hand_r", h._wrist_r], ["shin_l", h._shin_l]]:
		var bone: Transform3D = sk.get_bone_global_pose(sk.find_bone(pair[0]))
		var want: Transform3D = sk.global_transform.affine_inverse() * (pair[1] as Node3D).global_transform
		check(bone.origin.distance_to(want.origin) < 0.001, "%s bone at its joint" % pair[0])
		check(bone.basis.y.distance_to(want.basis.y) < 0.001, "%s bone turned with its joint" % pair[0])
	h.free()


func test_at_rest_the_joints_stand_where_the_body_s_do() -> void:
	# Arrange / Act
	var h := _figure("trojan", 1)
	h.set_process(false)
	h._cur.reset()
	h._apply(h._cur)
	var body: String = h._mh
	# Assert
	for pair: Array in [["hips", h._body], ["head", h._head], ["fore_l", h._fore_l], ["hand_r", h._wrist_r], ["shin_r", h._shin_r]]:
		var want := MHBody.joint(body, pair[0])
		if pair[0] == "hips":
			want.x = 0.0
		var got := h.global_transform.affine_inverse() * (pair[1] as Node3D).global_position
		# The rest pose itself turns the arms out a little (see Pose.reset).
		var room := 0.09 if pair[0] in ["fore_l", "hand_r"] else 0.002
		check(got.distance_to(want) < room, "%s joint at the body's (off by %.3f m)" % [pair[0], got.distance_to(want)])
	h.free()


func test_a_hand_closes_on_what_it_holds_and_rests_open() -> void:
	# Arrange
	var armed := _figure("achaean", 0, "sword")
	var empty := _figure("townsman", 0, "")
	await tree.process_frame
	# Act
	var bone_a := armed._skel.find_bone("finger3-2_r")
	var bone_e := empty._skel.find_bone("finger3-2_r")
	var curl_a := armed._skel.get_bone_pose_rotation(bone_a).get_angle()
	var curl_e := empty._skel.get_bone_pose_rotation(bone_e).get_angle()
	# Assert
	check(curl_a > 1.0, "the sword hand's fingers close round the grip (%.2f rad)" % curl_a)
	check(curl_e > 0.05 and curl_e < 0.6, "an empty hand at rest curls a little (%.2f rad)" % curl_e)
	armed.free()
	empty.free()


func test_the_face_speaks_and_blinks_by_blend_shapes() -> void:
	# Arrange
	var h := _figure("odysseus")
	h.set_process(false)
	# Act: a jaw half open in a smile, then shut eyes.
	h._jaw = 0.8
	h._face[FaceExpression.SMILE] = 0.6
	h._shape_mouth()
	var jaw := h._head_mesh.get_blend_shape_value(MHBody.S_JAW)
	var smile := h._head_mesh.get_blend_shape_value(MHBody.S_SMILE)
	h._set_lids(true)
	var blink := h._head_mesh.get_blend_shape_value(MHBody.S_BLINK)
	h._shut_mouth()
	# Assert
	check(jaw > 0.3, "the jaw opens (%.2f)" % jaw)
	check(smile > 0.5, "the corners lift (%.2f)" % smile)
	eq(blink, 1.0, "the eyes shut")
	eq(h._head_mesh.get_blend_shape_value(MHBody.S_JAW), 0.0, "shut again, the jaw closes")
	eq(h._head_mesh.get_blend_shape_value(MHBody.S_BLINK), 1.0, "and the eyes stay as they were")
	h.free()


func test_a_head_cut_off_leaves_the_neck() -> void:
	# Arrange
	var host := Node3D.new()
	var parent := Node3D.new()
	tree.root.add_child(host)
	host.add_child(parent)
	var h := Humanoid.new()
	parent.add_child(h)
	h.setup("trojan", _outfit("trojan"), 0, "spear")
	await tree.process_frame
	var sk: Skeleton3D = h._skel
	var neck_before: Vector3 = sk.get_bone_global_pose(sk.find_bone("head")).origin
	# Act
	h.sever(&"head", Vector3(3.0, 0.0, 0.0))
	for i in 10:
		await tree.physics_frame
	await tree.process_frame
	# Assert: the head (drawn on its joint) flies; the bone that bends the
	# neck stays on the trunk, so the neck does not stretch after it.
	var neck_after: Vector3 = sk.get_bone_global_pose(sk.find_bone("head")).origin
	check(h._head.global_position.distance_to(h.global_transform * neck_before) > 0.05, "the head has gone")
	check(neck_after.distance_to(neck_before) < 0.01, "the neck stays where it was")
	# And it still goes with the trunk: bowed, the neck bows with it.
	h.set_process(false)
	h._spine.rotation = Vector3(0.6, 0.0, 0.0)
	h._sync_bones()
	var bowed: Vector3 = sk.get_bone_global_pose(sk.find_bone("head")).origin
	check(bowed.distance_to(neck_before) > 0.1, "the neck's bone bows with the trunk (moved %.2f m)" % bowed.distance_to(neck_before))
	host.free()


func test_every_part_of_a_face_is_on_the_face() -> void:
	# (One body's lashes once hung in the air eighty centimetres off.)
	for body: String in MHBody.manifest()["bodies"]:
		# Act
		var far := 0
		for p in MHBody._own(body, "head_pos", 4).to_vector3_array():
			if absf(p.x) > 0.13 or absf(p.y) > 0.3 or absf(p.z) > 0.25:
				far += 1
		# Assert
		eq(far, 0, "%s: points of the head out in the air" % body)


func test_where_his_head_is_can_be_asked_of_a_man_whose_head_is_gone() -> void:
	# Arrange: his head has been struck off, and has been cleared away since.
	var h := _figure("trojan")
	await tree.process_frame
	var was := h.head_position()
	h.sever(&"head", Vector3(3.0, 0.0, 0.0))
	h._head.free()
	# Act
	var at: Variant = h.head_position()
	# Assert
	check(at is Vector3 and (at as Vector3).distance_to(was) < 0.35, "where it was on his shoulders (%s, was %s)" % [at, was])
	h.free()


func test_an_arm_cut_off_takes_its_skin_with_it() -> void:
	# Arrange
	var host := Node3D.new()
	var parent := Node3D.new()
	tree.root.add_child(host)
	host.add_child(parent)
	var h := Humanoid.new()
	parent.add_child(h)
	h.setup("achaean", _outfit("achaean"), 1, "sword")
	await tree.process_frame
	var sk: Skeleton3D = h._skel
	# Act
	h.sever(&"arm_r", Vector3(0.0, 0.0, 3.0))
	for i in 20:
		await tree.physics_frame
	await tree.process_frame
	# Assert: the hand's bone is where the flying arm's wrist is.
	var bone: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("hand_r")).origin
	check(bone.distance_to(h._wrist_r.global_position) < 0.01, "the hand's skin follows the arm (%.3f m off)" % bone.distance_to(h._wrist_r.global_position))
	check(h._wrist_r.global_position.distance_to(h.global_transform * MHBody.joint(h._mh, "hand_r")) > 0.1, "and the arm has flown")
	host.free()


func test_the_clothes_are_cut_to_the_body() -> void:
	# Arrange
	var small := Humanoid.resolve_look("andromache", _outfit("andromache"), 0)
	var big := Humanoid.resolve_look("achaean", _outfit("achaean"), 0)
	small["body"] = "woman_b"
	big["body"] = "man_c"
	for pair: Array in [[small, "woman_b"], [big, "man_c"]]:
		var look: Dictionary = pair[0]
		var fit: Dictionary = (MHBody.info(pair[1])["fit"] as Dictionary).duplicate()
		fit["shoulder"] = [0.2, 0.43, 0.0]
		fit["knee_y"] = MHBody.joint(pair[1], "shin_l").y - MHBody.joint(pair[1], "hips").y
		fit["ankle_y"] = MHBody.joint(pair[1], "ankle_l").y - MHBody.joint(pair[1], "hips").y
		look["fit"] = fit
		look["mh"] = true
	# Act
	var m := Mats.all()
	var torso_s := FigureMesh.torso(small, m).get_aabb()
	var torso_b := FigureMesh.torso(big, m).get_aabb()
	var kilt := FigureMesh.pelvis(big, m).get_aabb()
	# Assert
	check(torso_b.size.x > torso_s.size.x, "a big man's tunic is wider than a small woman's (%.2f, %.2f)" % [torso_b.size.x, torso_s.size.x])
	var knee := float(big["fit"]["knee_y"])
	check(kilt.position.y > knee and kilt.position.y < knee + 0.2, "the kilt's hem a hand above his knee")
	var trunk: Array = big["fit"]["trunk"]
	var chest: Array = trunk[trunk.size() / 2]
	check(torso_b.size.x * 0.5 >= float(chest[1]) - 0.001, "the tunic holds his chest")


func test_a_stiff_spring_holds_together_through_long_frames() -> void:
	# Arrange: the stiff spring of a man bracing behind his shield, at the
	# longest frame a figure takes (a slow machine).
	var cur := Humanoid.Pose.new()
	var vel := Humanoid.Pose.new()
	vel.zero()
	var to := Humanoid.Pose.new()
	to.body_y = -0.06
	to.arm_l = Vector3(0.7, 0.0, -0.05)
	# Act
	for i in 60:
		cur.spring(to, vel, 22.0 * 1.15, 0.72, 0.05)
	# Assert
	check(absf(cur.body_y - to.body_y) < 0.01, "settles where it should (%.3f)" % cur.body_y)
	check(cur.arm_l.distance_to(to.arm_l) < 0.01, "the arm too")


func test_the_lips_are_found_where_the_mouth_opens() -> void:
	for body: String in MHBody.manifest()["bodies"]:
		# Act
		var lips := MHBody.lip_line(body)
		var head: Dictionary = MHBody.info(body)["head"]
		# Assert: between the chin and the nose, at the front of the face.
		var chin := 0.018 if body == "infant" else 0.03
		check(lips.y > float(head["chin"]) + chin and lips.y < float(head["chin"]) + 0.06, "%s: %.3f above the chin" % [body, lips.y - float(head["chin"])])
		check(lips.z < float(head["eyes_mid"][2]) - 0.01, "%s: before the eyes" % body)


func test_a_beard_leaves_the_lips_bare() -> void:
	# Arrange
	var outfit: Dictionary = Data.characters["outfits"]["hector"]
	var look := Humanoid.resolve_look("hector", outfit, 0)
	# Act
	var arrays := MHBody.hair_mesh("man_a", look).surface_get_arrays(0)
	var lips := MHBody.lip_line("man_a")
	var on_lips := 0
	var below := 0
	for p: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
		if absf(p.x) < 0.012 and p.z < lips.z + 0.004:
			if absf(p.y - lips.y) < 0.004:
				on_lips += 1
			elif p.y < lips.y - 0.02:
				below += 1
	# Assert
	eq(on_lips, 0, "no hair stands over the parting of the lips")
	check(below > 5, "the chin has its beard (%d)" % below)


func test_the_skin_of_the_neck_goes_down_inside_the_collar() -> void:
	for body: String in MHBody.manifest()["bodies"]:
		if body == "infant":
			continue # Swaddled and smocked: no collar (see Infant).
		# Arrange
		var fit: Dictionary = MHBody.info(body)["fit"]
		var ring: Array = fit["trunk"][-1]
		var spine := MHBody.joint(body, "spine")
		var arrays := MHBody.skin_mesh(body).surface_get_arrays(0)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var seen := 0
		var widest := 0.0
		var nodding := 0.0
		# Act: the skin of the trunk at the height of the collar and under it.
		for i in verts.size():
			var limb := 0.0
			var head := 0.0
			for k in 4:
				if bones[i * 4 + k] > 2:
					limb += weights[i * 4 + k]
				elif bones[i * 4 + k] == 2:
					head += weights[i * 4 + k]
			var p := verts[i] - spine
			if limb > 0.5 or p.y > float(ring[0]) + 0.004 or p.y < 0.3:
				continue
			seen += 1
			nodding = maxf(nodding, head)
			widest = maxf(widest, Vector2(p.x / float(ring[1]), (p.z - float(ring[5])) / float(ring[3])).length())
		# Assert
		check(seen > 8, "%s: there is skin under the collar (%d)" % [body, seen])
		check(widest <= 1.0, "%s: none of it lies out over the cloth (%.2f of the collar)" % [body, widest])
		check(nodding < 0.05, "%s: nor is it drawn out as the head bows (%.2f)" % [body, nodding])


func test_the_lashes_are_hairs_along_the_lids() -> void:
	# (Full strips of them, in the hair's colour, looked like paint round the
	# eyes: the shader draws single hairs on what is kept of them.)
	for body: String in MHBody.manifest()["bodies"]:
		# Arrange
		var arrays := MHBody.head_mesh(body).surface_get_arrays(0)
		var pos: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var tags := MHBody._topo("head_tag", 1)
		# Act: how much of the face the four strips cover.
		var area := 0.0
		for i in range(0, index.size(), 3):
			if int(tags[index[i]]) == MHBody.TAG_LASH:
				area += (pos[index[i + 1]] - pos[index[i]]).cross(pos[index[i + 2]] - pos[index[i]]).length() * 0.5
		# Assert: four strips, each some 30 mm long and a few millimetres wide.
		check(area > 0.0002 and area < 0.0007, "%s: the lashes cover %.0f square millimetres" % [body, area * 1e6])
		# Each point knows where along the lid it is and how far out on a hair.
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var upper := Rect2(Vector2(8.5, 0.3), Vector2.ZERO)
		var lower := Rect2(Vector2(10.5, 0.5), Vector2.ZERO)
		for i in tags.size():
			if int(tags[i]) == MHBody.TAG_LASH:
				if uv[i].x < 9.5:
					upper = upper.expand(uv[i])
				else:
					lower = lower.expand(uv[i])
		near(upper.position.x, 8.0, 0.01, "%s: from the inner corner of the upper lid" % body)
		near(upper.end.x, 9.0, 0.01, "%s: to the outer" % body)
		near(lower.end.x, 11.0, 0.01, "%s: and along the lower" % body)
		near(upper.position.y, 0.0, 0.01, "%s: from the root" % body)
		check(upper.end.y > 0.4, "%s: out (%.2f)" % [body, upper.end.y])


## However far back he throws his head, no gap opens between his chin and his
## neck: where the two skins meet they go the same way.
func test_the_neck_goes_with_the_head() -> void:
	for body: String in MHBody.manifest()["bodies"]:
		var at := MHBody.joint(body, "head")
		var back := Basis(Vector3.RIGHT, 0.7)
		var head := MHBody.head_mesh(body).surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array
		var arrays := MHBody.skin_mesh(body).surface_get_arrays(0)
		var skin := arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
		var bones := arrays[Mesh.ARRAY_BONES] as PackedInt32Array
		var weights := arrays[Mesh.ARRAY_WEIGHTS] as PackedFloat32Array
		var bone := (MHBody.manifest()["bones"] as Array).find("head")
		var met := 0
		var widest := 0.0
		for i in skin.size():
			var p := skin[i] - at
			if p.y < -0.12 or p.y > 0.06 or Vector2(p.x, p.z).length() > 0.12:
				continue
			for q in head:
				if q.distance_squared_to(p) < 1e-6:
					met += 1
					var w := 0.0
					for k in 4:
						w += weights[i * 4 + k] if bones[i * 4 + k] == bone else 0.0
					widest = maxf(widest, (back * q).distance_to(p.lerp(back * p, w)))
					break
		check(met > 12, "%s: neck and head meet at %d points" % [body, met])
		check(widest < 0.003, "%s: they part by %.0f mm" % [body, widest * 1000.0])


## A mouth that opens in speech takes the skin under the chin with it: where
## head and neck meet they stay together.
func test_the_throat_goes_with_the_jaw() -> void:
	for body: String in ["man_a", "old_man", "woman_b"]:
		# Arrange
		var at := MHBody.joint(body, "head")
		var head := MHBody._own(body, "head_pos", 4).to_vector3_array()
		var moved := {}
		var idx := MHBody._own(body, "shape_jaw_index", 4).to_int32_array()
		var off := MHBody._own(body, "shape_jaw_pos", 4).to_vector3_array()
		for k in idx.size():
			moved[idx[k]] = off[k]
		var mesh := MHBody.skin_mesh(body)
		eq(mesh.get_blend_shape_count(), 1, "%s: the skin has the jaw's shape" % body)
		if mesh.get_blend_shape_count() == 0:
			continue
		var skin := mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array
		var goes := mesh.surface_get_blend_shape_arrays(0)[0][Mesh.ARRAY_VERTEX] as PackedVector3Array
		# Act: where a point of the neck lies on one of the head, how far the
		# one goes from the other when the jaw drops all the way.
		var met := 0
		var widest := 0.0
		var feet := 0.0
		for v in skin.size():
			if skin[v].y < 1.0:
				feet = maxf(feet, goes[v].length())
			if absf(skin[v].y - at.y) > 0.1:
				continue
			for i in head.size():
				if skin[v].distance_squared_to(head[i] + at) < 0.0000003:
					met += 1
					widest = maxf(widest, (goes[v] - (moved.get(i, Vector3.ZERO) as Vector3)).length())
					break
		# Assert
		check(met > 20, "%s: they meet (%d points)" % [body, met])
		check(widest < 0.002, "%s: a slit of %.1f mm opens" % [body, widest * 1000.0])
		check(feet == 0.0, "%s: nothing else of him moves with it" % body)


func test_no_hair_grows_on_the_ears() -> void:
	for body: String in MHBody.manifest()["bodies"]:
		if body == "infant":
			continue # His down is never drawn as a shell of long hair.
		# Arrange: the outermost point of each ear.
		var tags := MHBody._topo("head_tag", 1)
		var head := MHBody._own(body, "head_pos", 4).to_vector3_array()
		var ears: Array[Vector3] = []
		for sx: float in [-1.0, 1.0]:
			var tip := Vector3.ZERO
			for i in head.size():
				if int(tags[i]) == MHBody.TAG_SKIN and head[i].x * sx > tip.x * sx:
					tip = head[i]
			ears.append(tip)
		var hair := MHBody.hair_mesh(body, {"hair": Color.BLACK, "long_hair": true, "skin": Color(0.7, 0.5, 0.4)})
		var arrays := hair.surface_get_arrays(0)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var faces := PackedVector3Array()
		for i in arrays[Mesh.ARRAY_INDEX] as PackedInt32Array:
			faces.append(verts[i])
		var shell := TriangleMesh.new()
		shell.create_from_faces(faces)
		# Act: look at each ear from its own side.
		for tip in ears:
			var side := signf(tip.x)
			var met := shell.intersect_ray(tip + Vector3(side * 0.2, 0.0, 0.0), Vector3(-side, 0.0, 0.0))
			# Assert
			check(met.is_empty() or absf((met["position"] as Vector3).x) < absf(tip.x), "%s: hair lies over the ear" % body)


## How far each vertex of [param body]'s head goes when the jaw drops.
func _dropped(body: String, n: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(n)
	var at := MHBody._own(body, "shape_jaw_index", 4).to_int32_array()
	var by := MHBody._own(body, "shape_jaw_pos", 4).to_vector3_array()
	for i in at.size():
		out[at[i]] = by[i].length()
	return out


func test_the_gums_end_short_of_the_teeths_edge() -> void:
	var tags := MHBody._topo("head_tag", 1)
	for body: String in ["man_a", "man_c", "old_man", "woman_a"]:
		var pos := MHBody._own(body, "head_pos", 4).to_vector3_array()
		var drop := _dropped(body, tags.size())
		var most := 0.0
		for i in tags.size():
			if int(tags[i]) == MHBody.TAG_TEETH:
				most = maxf(most, drop[i])
		# By the front teeth: the lowest of the upper row, the highest of the lower.
		var tooth := Vector2(INF, -INF)
		var gum := Vector2(INF, -INF)
		for i in tags.size():
			if absf(pos[i].x) > 0.008 or not int(tags[i]) in [MHBody.TAG_TEETH, MHBody.TAG_GUM]:
				continue
			var teeth := int(tags[i]) == MHBody.TAG_TEETH
			if drop[i] < most * 0.5:
				if teeth: tooth.x = minf(tooth.x, pos[i].y)
				else: gum.x = minf(gum.x, pos[i].y)
			elif teeth: tooth.y = maxf(tooth.y, pos[i].y)
			else: gum.y = maxf(gum.y, pos[i].y)
		check(gum.x > tooth.x + 0.001, "%s: the upper gum comes %.1f mm short of the edge" % [body, (gum.x - tooth.x) * 1000.0])
		check(gum.y < tooth.y - 0.001, "%s: the lower gum comes %.1f mm short of the edge" % [body, (tooth.y - gum.y) * 1000.0])
