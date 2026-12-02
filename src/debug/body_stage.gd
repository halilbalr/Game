extends Node3D
## Debug stage: every MakeHuman body bare, at rest and posed, for
## screenshots (-- --scene=bodies; add --pose to bend the joints).


func _ready() -> void:
	var atmo := Atmosphere.new()
	add_child(atmo)
	atmo.apply(Game.args.get("preset", "day"), Game.settings["quality"])
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40, 40)
	ground.mesh = plane
	ground.material_override = Mats.get_mat(&"paving")
	add_child(ground)
	var names: Array = MHBody.manifest().get("bodies", {}).keys()
	names.sort()
	for i in names.size():
		var body: String = names[i]
		var root := Node3D.new()
		add_child(root)
		root.position = Vector3(i * 0.9 - names.size() * 0.45, 0, 0)
		root.rotation.y = PI
		var sk := MHBody.skeleton(body)
		root.add_child(sk)
		var mat := MHBody.material(body, Color(0.72, 0.52, 0.38), Color(0.12, 0.08, 0.05))
		var mi := MeshInstance3D.new()
		mi.mesh = MHBody.skin_mesh(body)
		mi.material_override = mat
		sk.add_child(mi)
		mi.skin = MHBody.skin(body)
		mi.skeleton = mi.get_path_to(sk)
		var joints := {}
		for b: String in ["hips", "spine", "head", "arm_l", "fore_l", "hand_l", "arm_r", "fore_r", "hand_r",
				"thigh_l", "shin_l", "thigh_r", "shin_r"]:
			var parent: Node3D = root
			var at := MHBody.joint(body, b)
			var up := {"spine": "hips", "head": "spine", "arm_l": "spine", "fore_l": "arm_l", "hand_l": "fore_l",
				"arm_r": "spine", "fore_r": "arm_r", "hand_r": "fore_r", "thigh_l": "hips", "shin_l": "thigh_l",
				"thigh_r": "hips", "shin_r": "thigh_r"}
			if up.has(b):
				parent = joints[up[b]]
				at -= MHBody.joint(body, up[b])
			var n := Node3D.new()
			n.position = at
			parent.add_child(n)
			joints[b] = n
		var head := MeshInstance3D.new()
		head.mesh = MHBody.head_mesh(body)
		head.material_override = mat
		(joints["head"] as Node3D).add_child(head)
		if Game.args.has("pose"):
			(joints["arm_r"] as Node3D).rotation = Vector3(1.2, 0, 0.3)
			(joints["fore_r"] as Node3D).rotation.x = 1.3
			(joints["arm_l"] as Node3D).rotation = Vector3(-0.4, 0, -0.2)
			(joints["thigh_l"] as Node3D).rotation.x = 0.7
			(joints["shin_l"] as Node3D).rotation.x = -1.0
			(joints["head"] as Node3D).rotation = Vector3(0.2, 0.5, 0)
			(joints["spine"] as Node3D).rotation = Vector3(0.15, 0.2, 0)
		# Each bone takes its joint's pose (as Humanoid._sync_bones does).
		var order: Array = MHBody.manifest()["bones"]
		for b: String in joints:
			sk.set_bone_pose(order.find(b), (joints[b] as Node3D).transform)
		if Game.args.has("face"):
			var k := MHBody.shapes().find(str(Game.args["face"]))
			if k >= 0:
				head.set_blend_shape_value(k, 1.0)
