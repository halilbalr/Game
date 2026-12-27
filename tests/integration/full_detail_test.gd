extends TestCase
## A phone, a tablet or a browser does what a computer does. With the
## "Full detail" option it draws what a computer draws too: the whole crowd
## and full detail. Without it, the bodies still fall in the physics engine.


## Runs [param body] as on a phone with the option [param full], then puts
## the device flags and settings back as they were.
func _as_phone(full: bool, body: Callable) -> void:
	var was_mobile := Game.mobile
	var was_full: bool = Game.settings.get("full", false)
	var was_quality: int = int(Game.settings["quality"])
	Game.mobile = true
	Game.settings["full"] = full
	Game.apply_settings()
	await body.call()
	Game.mobile = was_mobile
	Game.settings["full"] = was_full
	Game.settings["quality"] = was_quality
	Game.apply_settings()


func test_a_phone_with_full_detail_draws_what_a_computer_draws() -> void:
	# Arrange / Act
	var seen := {}
	await _as_phone(true, func() -> void:
		seen["lite"] = Game.lite
		seen["crowd"] = Game.crowd_scale()
		seen["detail"] = Game.detail())
	# Assert
	check(not bool(seen["lite"]), "no reduced tier")
	near(float(seen["crowd"]), 1.0, 0.0001, "the whole crowd")
	near(float(seen["detail"]), 1.0, 0.0001, "full shader detail")


func test_a_phone_without_it_keeps_the_lighter_tier() -> void:
	# Arrange
	Game.settings["quality"] = 0
	var seen := {}
	# Act
	await _as_phone(false, func() -> void:
		seen["lite"] = Game.lite
		seen["crowd"] = Game.crowd_scale())
	# Assert
	check(bool(seen["lite"]), "the reduced tier")
	check(float(seen["crowd"]) < 1.0, "a smaller crowd at Low (%.2f)" % float(seen["crowd"]))


func test_a_phone_draws_at_its_tier_scale_less_what_a_slow_frame_rate_gave_up() -> void:
	# Arrange: a phone that has already had to give up a fifth of its sharpness.
	Game.settings["quality"] = 1
	var was_scale := Game._res_scale
	Game._res_scale = 0.8
	var seen := {}
	# Act
	await _as_phone(false, func() -> void:
		seen["lite"] = Game.get_viewport().scaling_3d_scale)
	await _as_phone(true, func() -> void:
		seen["full"] = Game.get_viewport().scaling_3d_scale
		seen["msaa"] = Game.get_viewport().msaa_3d)
	Game._res_scale = was_scale
	Game.apply_settings()
	# Assert
	near(float(seen["lite"]), float(Game.LITE_TIERS[1]["scale"]) * 0.8, 0.0001, "the tier's scale, less what was given up")
	near(float(seen["full"]), 0.8, 0.0001, "full detail too gives up sharpness, never content")
	eq(int(seen["msaa"]), Viewport.MSAA_DISABLED, "no multisampling pass on a phone")


func test_a_browser_with_time_to_spare_draws_every_pixel() -> void:
	# Arrange: a computer's browser at Medium, whose tier draws two thirds.
	var was := {"web": Game.web, "mobile": Game.mobile, "scale": Game._res_scale, "quality": Game.settings["quality"], "full": Game.settings.get("full", false)}
	Game.web = true
	Game.mobile = false
	Game.settings["quality"] = 1
	Game.settings["full"] = false
	Game._res_scale = 1.0
	Game.apply_settings()
	var first := Game.render_scale()
	var plain := Game.get_viewport().msaa_3d
	# Act: sixty frames a second for half a minute.
	for i in 20:
		Game._res_scale = Game.sharper(Game._res_scale, 60.0, Game._res_top)
	var best := Game.render_scale()
	var smooth: Viewport.MSAA = Game._multisampling()
	var top := Game._res_top
	Game.mobile = true
	Game.apply_settings()
	var phone_top := Game._res_top
	var on_phone := Game.render_scale()
	Game.web = was["web"]
	Game.mobile = was["mobile"]
	Game.settings["quality"] = was["quality"]
	Game.settings["full"] = was["full"]
	Game._res_scale = was["scale"]
	Game.apply_settings()
	# Assert
	near(first, float(Game.LITE_TIERS[1]["scale"]), 0.001, "it does not begin at its tier's")
	eq(plain, Viewport.MSAA_DISABLED, "")
	near(best, 1.0, 0.001, "it stays at %.2f of the pixels" % best)
	eq(smooth, Viewport.MSAA_2X, "its edges stay jagged")
	check(top > 1.4, "")
	near(phone_top, 1.0, 0.001, "a phone goes over its option")
	near(on_phone, float(Game.LITE_TIERS[1]["scale"]), 0.001, "")


func test_sharpness_gives_way_before_the_frame_rate_does() -> void:
	near(Game.sharper(1.3, 60.0, 1.49), 1.3 * 1.08, 0.001, "")
	near(Game.sharper(1.45, 60.0, 1.49), 1.49, 0.001, "over the top")
	check(Game.sharper(1.4, 40.0, 1.49) < 1.4, "forty frames a second are not smooth: what was added goes")
	near(Game.sharper(1.0, 40.0, 1.49), 1.0, 0.001, "but the option's own sharpness stays")
	check(Game.sharper(1.0, 22.0, 1.49) < 0.9, "")
	near(Game.sharper(0.46, 10.0, 1.49), 0.45, 0.001, "there is a floor")


func test_on_a_phone_a_struck_man_still_falls_in_the_physics_engine() -> void:
	# Arrange
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(20, 1, 20)
	cs.shape = box
	cs.position = Vector3(0, -0.5, 0)
	floor_body.add_child(cs)
	tree.root.add_child(floor_body)
	var holder := Node3D.new()
	tree.root.add_child(holder)
	var h := Humanoid.new()
	holder.add_child(h)
	h.setup("trojan", Data.characters.get("outfits", {}).get("trojan", {}), 1, "spear")
	await frames(2)
	# A camera beside him: a man far from the eye falls the drawn way.
	var cam := Camera3D.new()
	holder.add_child(cam)
	cam.position = Vector3(0, 1.6, 5)
	cam.current = true
	var was_ragdolls := Humanoid.ragdolls
	Humanoid.ragdolls = true
	var seen := {}
	# Act
	await _as_phone(false, func() -> void:
		h.die(false, Vector3(0, 0, 4.0))
		await frames(2)
		seen["rag"] = h.is_ragdoll())
	# Assert
	check(bool(seen["rag"]), "the body is the physics engine's, as on a computer")
	Humanoid.ragdolls = was_ragdolls
	holder.queue_free()
	floor_body.queue_free()
	await frames(2)
