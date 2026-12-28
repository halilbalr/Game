extends TestCase
## The title screen's pages (src/ui/menu_pages.gd): one for each poem, and
## every page fits the screen it is drawn on.


func _pages(size: Vector2i, phone: bool, told: Dictionary) -> MenuPages:
	Game.phone = phone
	Game.mobile = phone
	Game.told = told
	var vp := SubViewport.new()
	vp.size = size
	tree.root.add_child(vp)
	var pages := MenuPages.new()
	vp.add_child(pages)
	return pages


func _done(pages: MenuPages) -> void:
	pages.get_parent().queue_free()
	Game.phone = false
	Game.mobile = false
	Game.told = {}


func test_each_poem_has_its_page_with_all_its_episodes() -> void:
	# Arrange
	var pages := _pages(Vector2i(1920, 1080), false, {})
	await frames(2)
	# Act / Assert
	for p: String in Campaign.poems(Data.campaigns):
		pages.open(p)
		eq(pages.page, p)
		eq(pages.entries().size(), (Campaign.poem(Data.campaigns, p)["missions"] as Array).size(), "%s episodes" % p)
	pages.open("")
	eq(pages.page, "", "and back to the two poems")
	_done(pages)


func test_every_page_fits_a_desktop_and_a_phone_screen() -> void:
	# Arrange: a computer's screen, and a phone's (19.5 to 9) as the interface
	# measures it, drawn larger by Game.ui_scale().
	Game.phone = true
	var phone := Vector2i(Vector2(2340, 1080) / Game.ui_scale())
	for screen: Array in [[Vector2i(1920, 1080), false], [phone, true]]:
		var pages := _pages(screen[0], screen[1], {"duel": {"feats": 1, "of": 3}})
		await frames(3)
		for p: String in ["", "iliad", "odyssey"]:
			# Act
			pages.open(p)
			await frames(3)
			# Assert
			var bottom := pages.content_bottom()
			check(bottom > 300.0, "the page was laid out (%.0f)" % bottom)
			for b in pages.entries():
				var inside := b.get_child(0) as Control
				check(inside.position.y + inside.get_combined_minimum_size().y <= b.size.y, "'%s' holds both its lines" % p)
				check(inside.position.x + inside.get_combined_minimum_size().x <= b.size.x, "and neither runs out of it (%.0f of %.0f)" % [
					inside.position.x + inside.get_combined_minimum_size().x, b.size.x])
			check(bottom <= float(screen[0].y) - 8.0, "%s page '%s' ends at %.0f of %d" % ["phone" if screen[1] else "desktop", p, bottom, screen[0].y])
		_done(pages)
		await frames(1)


func test_the_page_opens_on_the_first_untold_episode() -> void:
	# Arrange
	var pages := _pages(Vector2i(1920, 1080), false, {"duel": {"feats": 1, "of": 3}})
	await frames(2)
	# Act
	pages.open("iliad")
	await frames(1)
	# Assert
	eq(pages.first_choice(), "diomedes")
	_done(pages)


func test_the_interface_is_drawn_at_the_scale_the_device_asks_for() -> void:
	# Arrange
	var was := tree.root.content_scale_factor
	Game.mobile = true
	Game.phone = true
	# Act
	Game.apply_settings()
	# Assert: larger on a phone than on a tablet, as the buttons were laid out for.
	near(tree.root.content_scale_factor, 1.7, 0.001, "phone")
	Game.phone = false
	Game.apply_settings()
	near(tree.root.content_scale_factor, 1.3, 0.001, "tablet")
	Game.mobile = false
	Game.apply_settings()
	tree.root.content_scale_factor = was


func test_a_victory_offers_the_next_episode_of_its_poem() -> void:
	# Arrange
	var m := Mission.new()
	m.id = "duel"
	# Act
	var choices := m.victory_choices()
	# Assert
	eq(choices.keys()[0], "Next: Diomedes' Day")
	eq(m.book_line(), "THE ILIAD  ·  BOOK 3")
	m.id = "ithaca"
	eq(m.victory_choices().keys()[0], "Continue", "nothing follows the last")
	eq(m.book_line(), "THE ODYSSEY  ·  BOOKS 21 AND 22")
	m.id = "roam"
	eq(m.book_line(), "", "the walk is told from no book")
	m.free()
