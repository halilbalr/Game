extends TestCase
## What the hero's hands do to the world shows on the thing itself: the rope
## hangs and comes loose, the bar rises, the bolt is drawn, the hatch falls.


func test_a_rope_hangs_between_its_ends() -> void:
	var way := Vector3(2.0, 0.5, 0.0)
	eq(Cord.sag(way, 0.0, 0.05), Vector3.ZERO, "")
	check(Cord.sag(way, 1.0, 0.05).distance_to(way) < 1e-5, "it does not reach the other end")
	check(Cord.sag(way, 0.5, 0.05).y < way.y * 0.5 - 0.1, "it hangs straight in the air")
	near(Cord.sag(way, 0.5, 0.0).y, way.y * 0.5, 1e-5, "a taut one is straight")
	# It is as much longer than the way as its slack says.
	var run := 0.0
	for i in 60:
		run += Cord.sag(way, i / 60.0, 0.05).distance_to(Cord.sag(way, (i + 1) / 60.0, 0.05))
	near(run / way.length(), 1.05, 0.012, "it is %.3f of the way" % (run / way.length()))


func test_a_rope_follows_its_ends() -> void:
	var c := Cord.new()
	tree.root.add_child(c)
	c.span(Vector3(1, 1, 0), Vector3(3, 1, 0))
	var box := c.global_transform * c.get_aabb()
	near(box.position.x, 1.0, 0.03, "")
	near(box.end.x, 3.0, 0.03, "")
	c.span(Vector3(0, 1, 0), Vector3(0, 0, 0), 0.0)
	box = c.global_transform * c.get_aabb()
	near(box.size.y, 1.0, 0.03, "cut loose it hangs down")
	c.free()


func test_the_bar_rises_with_every_heave() -> void:
	var d := GateDoors.new()
	tree.root.add_child(d)
	d.setup({"width": 4.0, "height": 4.5, "normal": Vector3.BACK, "pos": Vector3.ZERO, "door_offset": 0.0}, false, true)
	var low := d.bar_position().y
	d.heave(1.0 / 3.0)
	await tree.create_timer(0.7).timeout
	var one := d.bar_position().y
	d.heave(1.0)
	await tree.create_timer(0.7).timeout
	check(one > low + 0.1, "one heave moves it %.2f m" % (one - low))
	near(d.bar_position().y, low + GateDoors.BRACKETS, 0.01, "three do not have it out of the brackets")
	eq(d.bar_node().global_position, d.bar_position(), "")
	d.free()


func test_the_bolt_is_drawn_and_the_hatch_falls() -> void:
	var h := WoodenHorse.new()
	tree.root.add_child(h)
	await frames(1)
	if h.interior == null:
		h.call(&"build")
	var bolt := h.hatch_bolt()
	var shut := bolt.global_position
	h.draw_bolt(0.1)
	await tree.create_timer(0.25).timeout
	check(bolt.global_position.distance_to(shut) > 0.15, "the bolt does not move")
	var y := bolt.global_position.y
	h.drop_hatch(0.1)
	await tree.create_timer(0.25).timeout
	check(bolt.global_position.y < y - 0.6, "the hatch stays shut")
	h.free()


func test_a_horse_throws_up_its_head() -> void:
	var h := TeamHorse.new()
	tree.root.add_child(h)
	h.build()
	h.go(0.0, 0.02)
	var rest := h.halter()
	h.toss()
	h.go(0.0, 0.1)
	check(h.halter().distance_to(rest) > 0.05, "it does not move its head")
	h.free()
